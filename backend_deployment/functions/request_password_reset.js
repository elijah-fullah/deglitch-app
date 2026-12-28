const crypto = require('node:crypto');
const nodemailer = require('nodemailer');
const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const { initializeApp, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const { renderPasswordResetEmail } = require('./dg_email_templates');
const { sendDgBrandedEmail } = require('./dg_email_sender');

if (getApps().length === 0) initializeApp();

const db = getFirestore();
const auth = getAuth();

const SMTP_HOST = defineSecret('SMTP_HOST');
const SMTP_PORT = defineSecret('SMTP_PORT');
const SMTP_USER = defineSecret('SMTP_USER');
const SMTP_PASSWORD = defineSecret('SMTP_PASSWORD');
const EMAIL_FROM = defineSecret('EMAIL_FROM');

const WINDOW_MS = 60 * 60 * 1000;
const IP_LIMIT = 12;
const EMAIL_LIMIT = 3;

function digest(value) {
  return crypto.createHash('sha256').update(value).digest('hex');
}

async function consumeRateLimit(scope, key, limit) {
  const ref = db.collection('_auth_preflight_rate_limits')
    .doc(digest(`password-reset:${scope}:${key}`));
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

function createTransport() {
  const port = Number(SMTP_PORT.value() || 587);
  return nodemailer.createTransport({
    host: SMTP_HOST.value(),
    port,
    secure: port === 465,
    auth: { user: SMTP_USER.value(), pass: SMTP_PASSWORD.value() },
    connectionTimeout: 12000,
    greetingTimeout: 12000,
    socketTimeout: 18000,
  });
}


function extractOobCode(actionLink) {
  try {
    const parsed = new URL(actionLink);
    const directCode = parsed.searchParams.get('oobCode');
    if (directCode) return directCode;

    // Be tolerant of Firebase link wrappers that contain the action link in
    // a nested `link` parameter.
    const nestedLink = parsed.searchParams.get('link');
    if (nestedLink) {
      const nested = new URL(nestedLink);
      return nested.searchParams.get('oobCode');
    }
  } catch (_) {
    return null;
  }
  return null;
}

/**
 * Creates a Firebase password-reset action code and sends it in a DēGlitch
 * branded email. Unknown addresses receive the same generic success response.
 */
exports.requestPasswordReset = onRequest(
  {
    region: 'us-central1',
    cors: true,
    maxInstances: 5,
    timeoutSeconds: 30,
    secrets: [SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD, EMAIL_FROM],
  },
  async (req, res) => {
    res.set('Cache-Control', 'no-store, max-age=0');
    res.set('Vary', 'Origin');

    if (req.method !== 'POST') {
      return res.status(405).json({ error: 'method-not-allowed' });
    }

    const email = String(req.body?.email ?? '').trim().toLowerCase();
    const genericSuccess = () => res.status(200).json({ ok: true });
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 320) {
      return genericSuccess();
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

      let userRecord;
      try {
        userRecord = await auth.getUserByEmail(email);
      } catch (error) {
        if (error.code === 'auth/user-not-found') return genericSuccess();
        throw error;
      }

      // Google/Apple/phone-only identities do not have a password to reset.
      const hasPasswordProvider = (userRecord.providerData || [])
        .some((provider) => provider.providerId === 'password');
      if (!hasPasswordProvider) return genericSuccess();

      // Generate a genuine Firebase one-time reset code, then route the
      // recipient directly to DēGlitch's Flutter action screen. Do not email
      // the generated Firebase-hosted action URL: that would show Google's
      // default action handler instead of the DēGlitch reset UI.
      const firebaseActionLink = await auth.generatePasswordResetLink(email);
      const oobCode = extractOobCode(firebaseActionLink);
      if (!oobCode) {
        throw new Error('firebase-reset-link-missing-oob-code');
      }

      const resetActionUrl = new URL(
        'https://deglitch-bcfae.web.app/auth/action',
      );
      resetActionUrl.searchParams.set('mode', 'resetPassword');
      resetActionUrl.searchParams.set('oobCode', oobCode);

      const displayName = userRecord.displayName || email.split('@')[0];
      const message = renderPasswordResetEmail({
        displayName,
        email,
        actionUrl: resetActionUrl.toString(),
        logoUrl: 'cid:deglitch-brand-logo',
      });
      const transporter = createTransport();

      await sendDgBrandedEmail({
        transporter,
        fromAddress: EMAIL_FROM.value(),
        to: email,
        subject: message.subject,
        text: message.text,
        html: message.html,
        messageId: crypto.randomUUID(),
      });

      return genericSuccess();
    } catch (error) {
      // Never log the submitted email or generated one-time action link.
      console.error('requestPasswordReset failed:', error.code || error.message);
      return res.status(503).json({ error: 'email-delivery-unavailable' });
    }
  },
);
