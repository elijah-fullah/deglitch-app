const crypto = require("node:crypto");
const nodemailer = require("nodemailer");
const {onRequest} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const {initializeApp, getApps} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore, Timestamp} = require("firebase-admin/firestore");
const {renderSignupEmailOtp} = require("./dg_email_templates");
const {sendDgBrandedEmail} = require("./dg_email_sender");

if (getApps().length === 0) initializeApp();

const db = getFirestore();
const auth = getAuth();
const SMTP_HOST = defineSecret("SMTP_HOST");
const SMTP_PORT = defineSecret("SMTP_PORT");
const SMTP_USER = defineSecret("SMTP_USER");
const SMTP_PASSWORD = defineSecret("SMTP_PASSWORD");
const EMAIL_FROM = defineSecret("EMAIL_FROM");
const EMAIL_OTP_HMAC_KEY = defineSecret("EMAIL_OTP_HMAC_KEY");

const CODE_TTL_MS = 10 * 60 * 1000;
const RESEND_COOLDOWN_MS = 60 * 1000;
const PENDING_SIGNUP_TTL_MS = 30 * 60 * 1000;
const RATE_WINDOW_MS = 60 * 60 * 1000;
const EMAIL_SEND_LIMIT = 5;
const IP_SEND_LIMIT = 20;
const MAX_CODE_ATTEMPTS = 5;

const otpCollection = db.collection("_email_signup_otp");
const rateCollection = db.collection("_email_signup_otp_rate_limits");
const pendingCollection = db.collection("_email_signup_pending");
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const smtpSecrets = [
  SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD, EMAIL_FROM,
];

/**
 * Creates a SHA-256 digest for a value.
 * @param {string} value Value to hash.
 * @return {string} Hex-encoded digest.
 */
function digest(value) {
  return crypto.createHash("sha256").update(value).digest("hex");
}

/**
 * Creates the keyed digest stored for a signup verification code.
 * @param {string} email Normalized signup email address.
 * @param {string} challengeId Unique challenge identifier.
 * @param {string} code Six-digit verification code.
 * @return {string} Hex-encoded HMAC digest.
 */
function codeDigest(email, challengeId, code) {
  const pepper = EMAIL_OTP_HMAC_KEY.value();
  if (!pepper || pepper.length < 32) {
    throw new Error("email-otp-hmac-key-not-configured");
  }
  return crypto.createHmac("sha256", pepper)
      .update(`${email}:${challengeId}:${code}`)
      .digest("hex");
}

/**
 * Compares two hexadecimal digests without timing-dependent comparison.
 * @param {string} left First digest.
 * @param {string} right Second digest.
 * @return {boolean} Whether the digests match.
 */
function safeEqual(left, right) {
  const a = Buffer.from(String(left), "hex");
  const b = Buffer.from(String(right), "hex");
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

/**
 * Gets the best available client IP address from an HTTP request.
 * @param {Object} req Express request.
 * @return {string} Client IP address or unknown.
 */
function getClientIp(req) {
  const forwarded = String(req.get("x-forwarded-for") || "");
  return forwarded.split(",")[0].trim() || req.ip || "unknown";
}

/**
 * Sanitizes the name used to address a signup email recipient.
 * @param {string} value Submitted display name.
 * @param {string} email Recipient email address.
 * @return {string} Safe display name.
 */
function cleanDisplayName(value, email) {
  const name = String(value || "")
      .trim()
      .replace(/[\r\n\t]/g, " ")
      .slice(0, 100);
  return name || email.split("@")[0];
}

/**
 * Reads and validates the configured SMTP settings.
 * @return {Object} Validated SMTP connection settings.
 */
function smtpSettings() {
  const host = SMTP_HOST.value().trim().toLowerCase();
  const portValue = SMTP_PORT.value().trim();
  const port = Number(portValue || 587);
  const user = SMTP_USER.value().trim();
  const storedPassword = SMTP_PASSWORD.value();
  const fromAddress = EMAIL_FROM.value().trim();

  if (!host || host.includes("://") || /[\s/]/.test(host)) {
    throw new Error("smtp-host-invalid");
  }
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error("smtp-port-invalid");
  }
  if (!user || !storedPassword || !fromAddress || /[\r\n]/.test(fromAddress)) {
    throw new Error("smtp-credentials-incomplete");
  }

  const password = host === "smtp.gmail.com" ?
    storedPassword.replace(/\s+/g, "") : storedPassword;
  return {host, port, user, password, fromAddress};
}

/**
 * Creates the Nodemailer SMTP transport.
 * @param {Object} settings Validated SMTP connection settings.
 * @return {Object} Nodemailer transport instance.
 */
function createTransport(settings) {
  return nodemailer.createTransport({
    host: settings.host,
    port: settings.port,
    secure: settings.port === 465,
    requireTLS: settings.port === 587,
    auth: {user: settings.user, pass: settings.password},
    tls: {minVersion: "TLSv1.2"},
    connectionTimeout: 20000,
    greetingTimeout: 20000,
    socketTimeout: 30000,
  });
}

/**
 * Extracts non-secret diagnostic fields from an error.
 * @param {Error} error Error raised by the operation.
 * @return {Object} Safe diagnostic details.
 */
function safeErrorDetails(error) {
  return {
    code: error?.code || null,
    originalCode: error?.originalCode || null,
    errno: error?.errno || null,
    syscall: error?.syscall || null,
    hostname: error?.hostname || null,
    command: error?.command || null,
    responseCode: error?.responseCode || null,
    timeoutType: error?.timeoutType || null,
    message: String(error?.message || "Unknown error").slice(0, 300),
  };
}

/**
 * Checks both normalized and legacy profile email fields.
 * @param {string} email Normalized email address.
 * @return {Promise<boolean>} Whether a matching profile exists.
 */
async function hasProfileForEmail(email) {
  const users = db.collection("users");
  const [normalized, legacy] = await Promise.all([
    users.where("emailNormalized", "==", email).limit(1).get(),
    users.where("email", "==", email).limit(1).get(),
  ]);
  return !normalized.empty || !legacy.empty;
}

/**
 * Determines whether an unverified password-only user can resume signup.
 * @param {Object} userRecord Firebase Auth user record.
 * @return {boolean} Whether the existing user can safely be reused.
 */
function isRecoverableUnverifiedUser(userRecord) {
  if (!userRecord || userRecord.emailVerified) return false;
  const providers = userRecord.providerData || [];
  // Resume only unfinished email/password registrations. Never take over a
  // Google, Apple, phone, or other provider account through this flow.
  return providers.every((provider) => provider.providerId === "password");
}

/**
 * Checks whether an email can be used for a new or resumed signup.
 * @param {string} email Normalized email address.
 * @return {Promise<boolean>} Whether signup may proceed.
 */
async function ensureSignupEmailCanBeUsed(email) {
  if (await hasProfileForEmail(email)) return false;
  try {
    const existing = await auth.getUserByEmail(email);
    return isRecoverableUnverifiedUser(existing);
  } catch (error) {
    if (error.code === "auth/user-not-found") return true;
    throw error;
  }
}

/**
 * Reserves an OTP challenge subject to email, IP, and resend limits.
 * @param {string} email Normalized signup email address.
 * @param {string} ip Client IP address.
 * @param {string} code Six-digit verification code.
 * @return {Promise<Object>} Reservation result and challenge metadata.
 */
async function reserveOtpSend(email, ip, code) {
  const emailKey = digest(`email:${email}`);
  const ipKey = digest(`ip:${ip}`);
  const emailRef = rateCollection.doc(emailKey);
  const ipRef = rateCollection.doc(ipKey);
  const challengeRef = otpCollection.doc(digest(email));
  const now = Date.now();
  const challengeId = crypto.randomUUID();
  const hashedCode = codeDigest(email, challengeId, code);

  return db.runTransaction(async (transaction) => {
    const [emailSnapshot, ipSnapshot, challengeSnapshot] = await Promise.all([
      transaction.get(emailRef),
      transaction.get(ipRef),
      transaction.get(challengeRef),
    ]);

    const readCount = (snapshot) => {
      const data = snapshot.exists ? snapshot.data() : {};
      const startedAt = data.windowStartedAt?.toMillis?.() || 0;
      const active = startedAt > 0 && now - startedAt < RATE_WINDOW_MS;
      return {
        count: active ? Number(data.count || 0) : 0,
        startedAt: active ? startedAt : now,
      };
    };
    const emailRate = readCount(emailSnapshot);
    const ipRate = readCount(ipSnapshot);
    if (emailRate.count >= EMAIL_SEND_LIMIT || ipRate.count >= IP_SEND_LIMIT) {
      return {allowed: false, retryAfter: Math.ceil(RATE_WINDOW_MS / 1000)};
    }

    const challenge = challengeSnapshot.exists ? challengeSnapshot.data() : {};
    const lastSentAt = challenge.lastSentAt?.toMillis?.() || 0;
    if (lastSentAt > 0 && now - lastSentAt < RESEND_COOLDOWN_MS) {
      return {
        allowed: false,
        retryAfter: Math.ceil((RESEND_COOLDOWN_MS - (now - lastSentAt)) / 1000),
      };
    }

    const expiresAt = now + CODE_TTL_MS;
    const rateExpiry = now + 24 * RATE_WINDOW_MS;
    transaction.set(emailRef, {
      count: emailRate.count + 1,
      windowStartedAt: Timestamp.fromMillis(emailRate.startedAt),
      expiresAt: Timestamp.fromMillis(rateExpiry),
    });
    transaction.set(ipRef, {
      count: ipRate.count + 1,
      windowStartedAt: Timestamp.fromMillis(ipRate.startedAt),
      expiresAt: Timestamp.fromMillis(rateExpiry),
    });
    transaction.set(challengeRef, {
      challengeId,
      codeHash: hashedCode,
      attempts: 0,
      used: false,
      createdAt: Timestamp.fromMillis(now),
      lastSentAt: Timestamp.fromMillis(now),
      expiresAt: Timestamp.fromMillis(expiresAt),
    });
    return {allowed: true, challengeRef, challengeId, expiresAt};
  });
}

exports.sendSignupEmailOtp = onRequest(
    {
      region: "us-central1",
      cors: true,
      maxInstances: 5,
      timeoutSeconds: 60,
      secrets: [...smtpSecrets, EMAIL_OTP_HMAC_KEY],
    },
    async (req, res) => {
      res.set("Cache-Control", "no-store, max-age=0");
      res.set("Vary", "Origin");
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const email = String(req.body?.email || "").trim().toLowerCase();
      if (!emailPattern.test(email) || email.length > 320) {
        return res.status(400).json({error: "invalid-email"});
      }

      let transporter;
      let challengeRef;
      let challengeId;
      let stage = "availability-check";
      try {
        const available = await ensureSignupEmailCanBeUsed(email);
        if (!available) return res.status(409).json({error: "email-in-use"});

        stage = "rate-limit";
        const code = String(crypto.randomInt(100000, 1000000));
        const reserved = await reserveOtpSend(email, getClientIp(req), code);
        if (!reserved.allowed) {
          res.set("Retry-After", String(reserved.retryAfter));
          return res.status(429).json({
            error: "rate-limited",
            retryAfterSeconds: reserved.retryAfter,
          });
        }
        challengeRef = reserved.challengeRef;
        challengeId = reserved.challengeId;

        stage = "smtp-configuration";
        const settings = smtpSettings();
        transporter = createTransport(settings);
        const message = renderSignupEmailOtp({
          displayName: cleanDisplayName(req.body?.displayName, email),
          email,
          code,
          expiresMinutes: CODE_TTL_MS / 60000,
          logoUrl: "cid:deglitch-brand-logo",
        });

        stage = "smtp-send";
        await sendDgBrandedEmail({
          transporter,
          fromAddress: settings.fromAddress,
          to: email,
          subject: message.subject,
          text: message.text,
          html: message.html,
          messageId: crypto.randomUUID(),
        });

        return res.status(200).json({
          ok: true,
          expiresInSeconds: CODE_TTL_MS / 1000,
        });
      } catch (error) {
        if (challengeRef && challengeId) {
          try {
            await db.runTransaction(async (transaction) => {
              const snapshot = await transaction.get(challengeRef);
              if (snapshot.exists &&
                  snapshot.data().challengeId === challengeId) {
                transaction.update(challengeRef, {
                  used: true,
                  deliveryFailed: true,
                });
              }
            });
          } catch (_) {
            // The original delivery error is the useful failure to report.
          }
        }
        console.error("sendSignupEmailOtp failed:", {
          stage,
          ...safeErrorDetails(error),
        });
        return res.status(503).json({error: "email-delivery-unavailable"});
      } finally {
        if (transporter) transporter.close();
      }
    },
);

exports.verifySignupEmailOtp = onRequest(
    {
      region: "us-central1",
      cors: true,
      maxInstances: 5,
      timeoutSeconds: 30,
      secrets: [EMAIL_OTP_HMAC_KEY],
    },
    async (req, res) => {
      res.set("Cache-Control", "no-store, max-age=0");
      res.set("Vary", "Origin");
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const email = String(req.body?.email || "").trim().toLowerCase();
      const code = String(req.body?.code || "").trim();
      if (!emailPattern.test(email) || email.length > 320 ||
          !/^\d{6}$/.test(code)) {
        return res.status(400).json({error: "invalid-code"});
      }

      try {
        // Re-check the DēGlitch profile store immediately before consuming the
        // OTP so an account created while the email was waiting cannot be
        // duplicated.
        if (await hasProfileForEmail(email)) {
          return res.status(409).json({error: "email-in-use"});
        }

        const challengeRef = otpCollection.doc(digest(email));
        const outcome = await db.runTransaction(async (transaction) => {
          const snapshot = await transaction.get(challengeRef);
          if (!snapshot.exists) {
            return {
              ok: false,
              status: 400,
              error: "invalid-or-expired-code",
            };
          }
          const data = snapshot.data();
          const now = Date.now();
          const expiresAt = data.expiresAt?.toMillis?.() || 0;
          if (data.used === true || expiresAt <= now) {
            return {ok: false, status: 410, error: "code-expired"};
          }
          const attempts = Number(data.attempts || 0);
          if (attempts >= MAX_CODE_ATTEMPTS) {
            transaction.update(challengeRef, {used: true});
            return {ok: false, status: 429, error: "too-many-code-attempts"};
          }

          const suppliedHash = codeDigest(email, data.challengeId, code);
          if (!safeEqual(data.codeHash, suppliedHash)) {
            const nextAttempts = attempts + 1;
            transaction.update(challengeRef, {
              attempts: nextAttempts,
              ...(nextAttempts >= MAX_CODE_ATTEMPTS ? {used: true} : {}),
            });
            return {
              ok: false,
              status: nextAttempts >= MAX_CODE_ATTEMPTS ? 429 : 400,
              error: nextAttempts >= MAX_CODE_ATTEMPTS ?
                "too-many-code-attempts" : "invalid-code",
            };
          }

          transaction.update(challengeRef, {
            used: true,
            verifiedAt: Timestamp.fromMillis(now),
          });
          return {ok: true};
        });
        if (!outcome.ok) {
          return res.status(outcome.status).json({error: outcome.error});
        }

        // A previous interrupted attempt may have left an unverified,
        // unfinished email/password user. Reuse only that safe incomplete UID.
        let userRecord;
        try {
          userRecord = await auth.getUserByEmail(email);
          if (userRecord.emailVerified ||
              !isRecoverableUnverifiedUser(userRecord)) {
            return res.status(409).json({error: "email-in-use"});
          }
        } catch (error) {
          if (error.code !== "auth/user-not-found") throw error;
          userRecord = await auth.createUser({
            email,
            emailVerified: false,
            disabled: false,
          });
        }

        const pendingRef = pendingCollection.doc(userRecord.uid);
        await pendingRef.set({
          email,
          createdAt: Timestamp.now(),
          expiresAt: Timestamp.fromMillis(Date.now() + PENDING_SIGNUP_TTL_MS),
        });
        const customToken = await auth.createCustomToken(userRecord.uid, {
          emailOtpSignup: true,
        });
        return res.status(200).json({customToken});
      } catch (error) {
        console.error("verifySignupEmailOtp failed:", safeErrorDetails(error));
        return res.status(503).json({error: "verification-unavailable"});
      }
    },
);

exports.completeSignupEmailOtp = onRequest(
    {
      region: "us-central1",
      cors: true,
      maxInstances: 5,
      timeoutSeconds: 30,
    },
    async (req, res) => {
      res.set("Cache-Control", "no-store, max-age=0");
      res.set("Vary", "Origin");
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const authorization = String(req.get("authorization") || "");
      const match = authorization.match(/^Bearer\s+(.+)$/i);
      if (!match) {
        return res.status(401).json({error: "authentication-required"});
      }

      try {
        const decoded = await auth.verifyIdToken(match[1]);
        const pendingRef = pendingCollection.doc(decoded.uid);
        const pendingSnapshot = await pendingRef.get();
        if (!pendingSnapshot.exists) {
          return res.status(403).json({
            error: "signup-verification-not-pending",
          });
        }

        const pending = pendingSnapshot.data();
        const expiresAt = pending.expiresAt?.toMillis?.() || 0;
        if (expiresAt <= Date.now()) {
          await pendingRef.delete();
          return res.status(410).json({error: "signup-verification-expired"});
        }

        const userRecord = await auth.getUser(decoded.uid);
        if (!userRecord.email ||
            userRecord.email.toLowerCase() !==
            String(pending.email).toLowerCase()) {
          return res.status(403).json({error: "signup-email-mismatch"});
        }
        const hasPasswordProvider = (userRecord.providerData || [])
            .some((provider) => provider.providerId === "password");
        if (!hasPasswordProvider) {
          return res.status(409).json({error: "password-provider-not-linked"});
        }

        await auth.updateUser(decoded.uid, {emailVerified: true});
        await pendingRef.delete();
        return res.status(200).json({ok: true, emailVerified: true});
      } catch (error) {
        console.error("completeSignupEmailOtp failed:",
            safeErrorDetails(error));
        return res.status(401).json({error: "signup-verification-failed"});
      }
    },
);
