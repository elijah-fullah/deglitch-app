const crypto = require('node:crypto');
const { onRequest } = require('firebase-functions/v2/https');
const { initializeApp, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');

if (getApps().length === 0) initializeApp();

const db = getFirestore();
const auth = getAuth();
const WINDOW_MS = 10 * 60 * 1000;
const IP_LIMIT = 30;
const EMAIL_LIMIT = 6;

function digest(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

async function consumeRateLimit(scope, key, limit) {
  const ref = db.collection('_auth_preflight_rate_limits').doc(digest(`${scope}:${key}`));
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
      expiresAt: Timestamp.fromMillis(windowStartedAt + 24 * 60 * 60 * 1000),
    });
    return true;
  });
}

/**
 * Pre-registration email check for DēGlitch.
 *
 * IMPORTANT: This endpoint uses Firebase Admin. Do not replace it with an
 * unauthenticated client query against /users; Firestore rules intentionally
 * restrict that collection to the profile owner.
 */
exports.checkSignupEmail = onRequest(
  {
    region: 'us-central1',
    cors: true,
    maxInstances: 5,
    timeoutSeconds: 15,
  },
  async (req, res) => {
    res.set('Cache-Control', 'no-store, max-age=0');
    res.set('Vary', 'Origin');

    if (req.method !== 'POST') {
      return res.status(405).json({ error: 'method-not-allowed' });
    }

    const email = String(req.body?.email ?? '').trim().toLowerCase();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 320) {
      return res.status(400).json({ error: 'invalid-email' });
    }

    const forwardedFor = String(req.get('x-forwarded-for') ?? '');
    const clientIp = forwardedFor.split(',')[0].trim() || req.ip || 'unknown';

    try {
      const [ipAllowed, emailAllowed] = await Promise.all([
        consumeRateLimit('ip', clientIp, IP_LIMIT),
        consumeRateLimit('email', email, EMAIL_LIMIT),
      ]);
      if (!ipAllowed || !emailAllowed) {
        return res.status(429).json({ error: 'rate-limited' });
      }

      // Search both the canonical field added by current clients and the
      // existing email field used by legacy DēGlitch profiles.
      const [normalizedProfiles, legacyProfiles] = await Promise.all([
        db.collection('users').where('emailNormalized', '==', email).limit(1).get(),
        db.collection('users').where('email', '==', email).limit(1).get(),
      ]);

      let authAccountExists = false;
      try {
        await auth.getUserByEmail(email);
        authAccountExists = true;
      } catch (error) {
        if (error.code !== 'auth/user-not-found') throw error;
      }

      const profileExists = !normalizedProfiles.empty || !legacyProfiles.empty;
      return res.status(200).json({
        available: !profileExists && !authAccountExists,
      });
    } catch (error) {
      // Do not log the submitted email address or disclose profile details.
      console.error('checkSignupEmail failed:', error.code || error.message);
      return res.status(503).json({ error: 'email-check-unavailable' });
    }
  },
);
