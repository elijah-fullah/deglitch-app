const crypto = require("node:crypto");
const nodemailer = require("nodemailer");
const {onRequest} = require("firebase-functions/v2/https");
const {defineSecret} = require("firebase-functions/params");
const {initializeApp, getApps} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore, Timestamp} = require("firebase-admin/firestore");
const {renderPasswordResetEmail} = require("./dg_email_templates");
const {sendDgBrandedEmail} = require("./dg_email_sender");

if (getApps().length === 0) initializeApp();

const db = getFirestore();
const auth = getAuth();

const SMTP_HOST = defineSecret("SMTP_HOST");
const SMTP_PORT = defineSecret("SMTP_PORT");
const SMTP_USER = defineSecret("SMTP_USER");
const SMTP_PASSWORD = defineSecret("SMTP_PASSWORD");
const EMAIL_FROM = defineSecret("EMAIL_FROM");

const WINDOW_MS = 60 * 60 * 1000;
const IP_LIMIT = 30;
const EMAIL_LIMIT = 10;

/**
 * Creates a SHA-256 digest for a rate-limit key.
 * @param {string} value Value to hash.
 * @return {string} Hexadecimal digest.
 */
function digest(value) {
  return crypto.createHash("sha256").update(value).digest("hex");
}

/**
 * Atomically checks and consumes a rate-limit allowance.
 * @param {string} scope Rate-limit category.
 * @param {string} key Rate-limit subject.
 * @param {number} limit Maximum requests in the active window.
 * @return {Promise<boolean>} Whether the request is allowed.
 */
async function consumeRateLimit(scope, key, limit) {
  const rateLimitKey = digest(`password-reset:${scope}:${key}`);
  const ref = db.collection("_auth_preflight_rate_limits")
      .doc(rateLimitKey);
  const now = Date.now();

  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const data = snapshot.exists ? snapshot.data() : null;
    const startedAt = data?.windowStartedAt?.toMillis?.() ?? 0;
    const inWindow = startedAt > 0 && now - startedAt < WINDOW_MS;
    const count = inWindow ? Number(data?.count ?? 0) : 0;
    if (count >= limit) return false;

    const windowStartedAt = inWindow ? startedAt : now;
    transaction.set(ref, {
      count: count + 1,
      windowStartedAt: Timestamp.fromMillis(windowStartedAt),
      expiresAt: Timestamp.fromMillis(
          windowStartedAt + 24 * 60 * 60 * 1000,
      ),
    });
    return true;
  });
}

/**
 * Loads and validates the SMTP settings without exposing secret values.
 * @return {{host: string, port: number, user: string, password: string,
 *   fromAddress: string}} Validated SMTP settings.
 */
function getSmtpSettings() {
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
  if (!user || !storedPassword || !fromAddress) {
    throw new Error("smtp-credentials-incomplete");
  }
  if (/[\r\n]/.test(user) || /[\r\n]/.test(fromAddress)) {
    throw new Error("smtp-address-invalid");
  }

  // Google displays App Passwords in groups for readability. Remove those
  // display spaces when Gmail is the configured SMTP host.
  const password = host === "smtp.gmail.com" ?
    storedPassword.replace(/\s+/g, "") : storedPassword;

  return {host, port, user, password, fromAddress};
}

/**
 * Creates an SMTP transport from validated settings.
 * @param {{host: string, port: number, user: string, password: string}}
 *   settings SMTP settings.
 * @return {object} Configured SMTP transport.
 */
function createTransport(settings) {
  return nodemailer.createTransport({
    host: settings.host,
    port: settings.port,
    secure: settings.port === 465,
    requireTLS: settings.port === 587,
    auth: {
      user: settings.user,
      pass: settings.password,
    },
    tls: {minVersion: "TLSv1.2"},
    connectionTimeout: 20000,
    greetingTimeout: 20000,
    socketTimeout: 30000,
  });
}

/**
 * Extracts the Firebase one-time action code from a generated reset URL.
 * @param {string} actionLink Firebase-generated password-reset URL.
 * @return {?string} One-time action code, or null if it is not present.
 */
function extractOobCode(actionLink) {
  try {
    const parsed = new URL(actionLink);
    const directCode = parsed.searchParams.get("oobCode");
    if (directCode) return directCode;

    const nestedLink = parsed.searchParams.get("link");
    if (nestedLink) {
      const nested = new URL(nestedLink);
      return nested.searchParams.get("oobCode");
    }
  } catch (_) {
    return null;
  }
  return null;
}

/**
 * Extracts useful SMTP or Firebase error fields without logging credentials.
 * @param {Error} error Error thrown during request processing.
 * @return {Object} Safe diagnostic fields.
 */
function getSafeErrorDetails(error) {
  return {
    code: error?.code || null,
    originalCode: error?.originalCode || null,
    errno: error?.errno || null,
    syscall: error?.syscall || null,
    hostname: error?.hostname || null,
    command: error?.command || null,
    responseCode: error?.responseCode || null,
    timeoutType: error?.timeoutType || null,
    message: String(error?.message || "Unknown error")
        .replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi, "[redacted-email]")
        .slice(0, 400),
  };
}

/**
 * Generates a Firebase reset code and sends a DēGlitch-branded email.
 * Unknown addresses receive the same generic success response.
 */
exports.requestPasswordReset = onRequest(
    {
      region: "us-central1",
      cors: true,
      maxInstances: 5,
      timeoutSeconds: 60,
      secrets: [SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD, EMAIL_FROM],
    },
    async (req, res) => {
      res.set("Cache-Control", "no-store, max-age=0");
      res.set("Vary", "Origin");

      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const email = String(req.body?.email ?? "").trim().toLowerCase();
      const genericSuccess = () => res.status(200).json({ok: true});
      const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      if (!emailPattern.test(email) || email.length > 320) {
        return genericSuccess();
      }

      const forwardedFor = String(req.get("x-forwarded-for") ?? "");
      const forwardedIp = forwardedFor.split(",")[0].trim();
      const clientIp = forwardedIp || req.ip || "unknown";
      let failureStage = "rate-limit";
      let transporter;

      try {
        const [ipAllowed, emailAllowed] = await Promise.all([
          consumeRateLimit("ip", clientIp, IP_LIMIT),
          consumeRateLimit("email", email, EMAIL_LIMIT),
        ]);
        if (!ipAllowed || !emailAllowed) {
          res.set("Retry-After", String(WINDOW_MS / 1000));
          return res.status(429).json({error: "rate-limited"});
        }

        failureStage = "user-lookup";
        let userRecord;
        try {
          userRecord = await auth.getUserByEmail(email);
        } catch (error) {
          if (error.code === "auth/user-not-found") return genericSuccess();
          throw error;
        }

        // Do not filter by provider. Existing Google, Apple, phone, and
        // email/password users can all receive a reset link at their email.
        failureStage = "generate-reset-link";
        const firebaseActionLink = await auth.generatePasswordResetLink(email);
        const oobCode = extractOobCode(firebaseActionLink);
        if (!oobCode) {
          throw new Error("firebase-reset-link-missing-oob-code");
        }

        const resetActionUrl = new URL(
            "https://deglitch-bcfae.web.app/auth/action",
        );
        resetActionUrl.searchParams.set("mode", "resetPassword");
        resetActionUrl.searchParams.set("oobCode", oobCode);

        const displayName = userRecord.displayName || email.split("@")[0];
        const message = renderPasswordResetEmail({
          displayName,
          email,
          actionUrl: resetActionUrl.toString(),
          logoUrl: "cid:deglitch-brand-logo",
        });

        failureStage = "smtp-configuration";
        const smtpSettings = getSmtpSettings();

        // Let Nodemailer perform its normal hostname resolution while opening
        // the SMTP connection. A separate dns.lookup pre-check was producing
        // EDNS failures before Nodemailer could establish the connection.
        failureStage = "smtp-send";
        transporter = createTransport(smtpSettings);
        await sendDgBrandedEmail({
          transporter,
          fromAddress: smtpSettings.fromAddress,
          to: email,
          subject: message.subject,
          text: message.text,
          html: message.html,
          messageId: crypto.randomUUID(),
        });

        return genericSuccess();
      } catch (error) {
        // Never log the submitted email, SMTP credentials, or reset link.
        console.error("requestPasswordReset failed:", {
          stage: failureStage,
          ...getSafeErrorDetails(error),
        });
        return res.status(503).json({error: "email-delivery-unavailable"});
      } finally {
        if (transporter) transporter.close();
      }
    },
);
