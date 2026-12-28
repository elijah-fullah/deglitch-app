const BRAND = {
  name: "DēGlitch",
  tagline: "Smarter Connectivity. Safer Tomorrow.",
  navy: "#142E61",
  blue: "#0878F9",
  pale: "#F2F8FF",
  border: "#DCEBFA",
  text: "#183A66",
  muted: "#6986A7",
};

/**
 * Escapes user-provided text before it is inserted into an HTML email.
 * @param {*} [value=""] Value to escape.
 * @return {string} HTML-safe text.
 */
function escapeHtml(value = "") {
  return String(value).replace(/[&<>"']/g, (character) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    "\"": "&quot;",
    "'": "&#39;",
  })[character]);
}

/**
 * Renders the shared DēGlitch-branded email layout.
 * @param {Object} options Email content and presentation options.
 * @return {string} Complete HTML email.
 */
function renderBrandedEmail({
  preheader = "A message from DēGlitch",
  title,
  greetingName,
  paragraphs = [],
  ctaLabel,
  actionUrl,
  secondaryNote,
  footer = "If you did not request this message, you can safely ignore it.",
  logoUrl = "cid:deglitch-brand-logo",
}) {
  const safeTitle = escapeHtml(title || BRAND.name);
  const safeName = escapeHtml(greetingName || "there");
  const safeParagraphs = paragraphs
      .map((paragraph) => (
        `<p style="margin:0 0 16px;color:${BRAND.text};` +
        `font-size:15px;line-height:1.7;">` +
        `${escapeHtml(paragraph)}</p>`
      ))
      .join("");

  const cta = ctaLabel && actionUrl ?
    `<tr><td align="center" style="padding:12px 0 24px;">` +
      `<a href="${escapeHtml(actionUrl)}" ` +
      `style="display:inline-block;padding:15px 28px;border-radius:12px;` +
      `background:#0878F9;` +
      `background-image:linear-gradient(110deg,#168BFF,#0866E9);` +
      `color:#ffffff;text-decoration:none;font-size:15px;font-weight:700;">` +
      `${escapeHtml(ctaLabel)}</a></td></tr>` :
    "";

  const note = secondaryNote ?
    `<div style="margin:18px 0 0;padding:14px 16px;` +
      `background:${BRAND.pale};border:1px solid ${BRAND.border};` +
      `border-radius:12px;color:${BRAND.muted};` +
      `font-size:13px;line-height:1.6;">` +
      `${escapeHtml(secondaryNote)}</div>` :
    "";

  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <meta name="color-scheme" content="light">
  <title>${safeTitle}</title>
</head>
<body style="margin:0;padding:0;background:#EEF5FC;
  font-family:Arial,Helvetica,sans-serif;color:${BRAND.text};">
  <div style="display:none;max-height:0;overflow:hidden;opacity:0;
    color:transparent;">${escapeHtml(preheader)}</div>
  <table role="presentation" cellpadding="0" cellspacing="0" border="0"
    width="100%" style="background:#EEF5FC;padding:30px 12px;">
    <tr><td align="center">
      <table role="presentation" cellpadding="0" cellspacing="0"
        border="0" width="600"
        style="width:100%;max-width:600px;border-collapse:separate;
        border-spacing:0;">
        <tr><td align="center"
          style="padding:22px 24px 20px;background:#FFFFFF;
          border:1px solid ${BRAND.border};border-bottom:0;
          border-radius:20px 20px 0 0;">
          <img src="${escapeHtml(logoUrl)}" width="280" alt="DēGlitch"
            style="display:block;width:280px;max-width:88%;height:auto;
            margin:0 auto;border:0;outline:none;text-decoration:none;
            background:#FFFFFF;">
          <div style="padding-top:10px;color:#607B99;font-size:12px;
            letter-spacing:.35px;">${escapeHtml(BRAND.tagline)}</div>
        </td></tr>
        <tr><td
          style="padding:34px 34px 30px;background:#ffffff;
          border:1px solid ${BRAND.border};border-top:0;
          border-radius:0 0 20px 20px;">
          <h1 style="margin:0 0 20px;color:${BRAND.navy};font-size:25px;
            line-height:1.25;font-weight:800;">${safeTitle}</h1>
          <p style="margin:0 0 17px;color:${BRAND.text};font-size:15px;
            line-height:1.7;">Hello ${safeName},</p>
          ${safeParagraphs}
          <table role="presentation" cellpadding="0" cellspacing="0"
            border="0" width="100%">${cta}</table>
          ${note}
          <div style="height:1px;background:${BRAND.border};
            margin:26px 0 18px;"></div>
          <p style="margin:0;color:${BRAND.muted};font-size:12px;
            line-height:1.65;">${escapeHtml(footer)}</p>
        </td></tr>
        <tr><td align="center"
          style="padding:22px 20px;color:#7D96B2;font-size:11px;
          line-height:1.7;">
          DēGlitch · Smarter Connectivity. Safer Tomorrow.<br>
          This is an automated message. Never reply with passwords or
          verification codes.
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>`;
}

/**
 * Builds the branded password-reset email.
 * @param {Object} options Recipient details and password-reset action URL.
 * @return {Object} Email subject, HTML body, and plain-text body.
 */
function renderPasswordResetEmail({displayName, email, actionUrl, logoUrl}) {
  return {
    subject: "Reset your DēGlitch password",
    html: renderBrandedEmail({
      preheader: "Use the secure link to choose a new DēGlitch password.",
      title: "Reset your password",
      greetingName: displayName || email,
      paragraphs: [
        "We received a request to reset the password for your DēGlitch " +
          "account.",
        "Use the button below to choose a new password. For your security, " +
          "this link can only be used once and expires after a limited time.",
      ],
      ctaLabel: "Reset password",
      actionUrl,
      logoUrl,
      secondaryNote: "If you did not request a password reset, you can " +
        "ignore this email. Your password will remain unchanged.",
    }),
    text: [
      `Hello ${displayName || email || "there"},`, "",
      "We received a request to reset your DēGlitch password.",
      `Reset your password: ${actionUrl}`, "",
      "If you did not request this, ignore this email. " +
        "Your password will remain unchanged.", "",
      "DēGlitch — Smarter Connectivity. Safer Tomorrow.",
    ].join("\n"),
  };
}

// Reuse this renderer for welcome, verification, security and support emails.
/**
 * Builds the branded welcome email.
 * @param {Object} options Recipient details and optional welcome action URL.
 * @return {Object} Email subject, HTML body, and plain-text body.
 */
function renderWelcomeEmail({displayName, email, actionUrl, logoUrl}) {
  return {
    subject: "Welcome to DēGlitch",
    html: renderBrandedEmail({
      preheader: "Welcome to smarter, safer connectivity.",
      title: "Welcome to DēGlitch",
      greetingName: displayName || email,
      paragraphs: [
        "Your DēGlitch account is ready. You can now manage your connection " +
          "preferences, review network health and use the tools available " +
          "to your account.",
      ],
      ctaLabel: actionUrl ? "Open DēGlitch" : undefined,
      actionUrl,
      logoUrl,
      footer: "Thank you for choosing DēGlitch.",
    }),
    text: `Welcome to DēGlitch, ${displayName || email || "there"}.\n\n` +
      "Your account is ready.",
  };
}

/**
 * Builds the branded six-digit email verification message for signup.
 * The code is deliberately plain text in the body so mailbox clients can
 * display it clearly and supported operating systems can offer OTP autofill.
 * @param {Object} options Recipient and one-time code details.
 * @return {Object} Email subject, HTML body, and plain-text body.
 */
function renderSignupEmailOtp({
  displayName,
  email,
  code,
  expiresMinutes = 10,
  logoUrl,
}) {
  const greetingName = displayName || email || "there";
  return {
    subject: `${code} is your DēGlitch verification code`,
    html: renderBrandedEmail({
      preheader: "Your one-time DēGlitch signup verification code.",
      title: "Verify your email address",
      greetingName,
      paragraphs: [
        "Use the six-digit verification code below to finish " +
        "creating your DēGlitch account.",
        `Your verification code is: ${code}`,
        `This code expires in ${expiresMinutes} minutes and can only be ` +
        "used once. Do not share it with anyone.",
      ],
      logoUrl,
      secondaryNote: "If you did not request a DēGlitch account, " +
        "you can ignore this email. No account will be activated " +
        "without verification.",
      footer: "For your security, DēGlitch staff will never ask you " +
        "to read out or forward this code.",
    }),
    text: [
      `Hello ${greetingName},`, "",
      "Use this six-digit code to finish creating your DēGlitch account:", "",
      code, "",
      `This code expires in ${expiresMinutes} minutes and can only be ` +
        "used once. Do not share it with anyone.", "",
      "If you did not request a DēGlitch account, ignore this email.", "",
      "DēGlitch — Smarter Connectivity. Safer Tomorrow.",
    ].join("\n"),
  };
}

module.exports = {
  renderBrandedEmail,
  renderPasswordResetEmail,
  renderWelcomeEmail,
  renderSignupEmailOtp,
};
