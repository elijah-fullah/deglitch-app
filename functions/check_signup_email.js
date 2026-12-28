const crypto = require("node:crypto");
const {onRequest} = require("firebase-functions/v2/https");
const {initializeApp, getApps} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore, Timestamp} = require("firebase-admin/firestore");

if (getApps().length === 0) initializeApp();

const db = getFirestore();
const auth = getAuth();
const WINDOW_MS = 10 * 60 * 1000;
const IP_LIMIT = 30;
const EMAIL_LIMIT = 6;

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
 * @param {string} key Hashed or normalized rate-limit subject.
 * @param {number} limit Maximum requests in the active window.
 * @return {Promise<boolean>} Whether the request is allowed.
 */
async function consumeRateLimit(scope, key, limit) {
  const rateLimitKey = digest(`${scope}:${key}`);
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
 * Checks whether an email is available before DēGlitch starts signup OTP.
 *
 * Uses Firebase Admin to check Authentication and both current and legacy
 * Firestore profile email fields. Do not replace this with an unauthenticated
 * client query against /users; Firestore rules restrict profiles to owners.
 */
exports.checkSignupEmail = onRequest(
    {
      region: "us-central1",
      cors: true,
      maxInstances: 5,
      timeoutSeconds: 60,
    },
    async (req, res) => {
      res.set("Cache-Control", "no-store, max-age=0");
      res.set("Vary", "Origin");

      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const email = String(req.body?.email ?? "").trim().toLowerCase();
      const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      if (!emailPattern.test(email) || email.length > 320) {
        return res.status(400).json({error: "invalid-email"});
      }

      const forwardedFor = String(req.get("x-forwarded-for") ?? "");
      const forwardedIp = forwardedFor.split(",")[0].trim();
      const clientIp = forwardedIp || req.ip || "unknown";

      try {
        const [ipAllowed, emailAllowed] = await Promise.all([
          consumeRateLimit("ip", clientIp, IP_LIMIT),
          consumeRateLimit("email", email, EMAIL_LIMIT),
        ]);
        if (!ipAllowed || !emailAllowed) {
          return res.status(429).json({error: "rate-limited"});
        }

        // Check both the canonical field and the legacy profile field.
        const users = db.collection("users");
        const [normalizedProfiles, legacyProfiles] = await Promise.all([
          users.where("emailNormalized", "==", email).limit(1).get(),
          users.where("email", "==", email).limit(1).get(),
        ]);

        let authAccountExists = false;
        try {
          const existingAuthUser = await auth.getUserByEmail(email);
          const hasNonPasswordProvider = (existingAuthUser.providerData || [])
              .some((provider) => provider.providerId !== "password");
          // Allow a user to resume an interrupted email-OTP signup only when
          // the Auth record is still unverified and has no other provider.
          authAccountExists = existingAuthUser.emailVerified ||
            hasNonPasswordProvider;
        } catch (error) {
          if (error.code !== "auth/user-not-found") throw error;
        }

        const profileExists =
          !normalizedProfiles.empty || !legacyProfiles.empty;
        return res.status(200).json({
          available: !profileExists && !authAccountExists,
        });
      } catch (error) {
        // Do not log the submitted email or disclose profile details.
        const errorCode = error.code || error.message;
        console.error("checkSignupEmail failed:", errorCode);
        return res.status(503).json({error: "email-check-unavailable"});
      }
    },
);
