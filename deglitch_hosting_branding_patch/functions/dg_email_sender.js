const path = require("node:path");

/**
 * Sends any DēGlitch HTML/text email using the shared brand logo as a CID
 * attachment. Reuse this from password-reset, welcome, verification and
 * security-notification Functions so the envelope remains consistent.
 */
async function sendDgBrandedEmail({
  transporter,
  fromAddress,
  to,
  subject,
  text,
  html,
  messageId,
}) {
  if (!transporter) throw new Error("email-transporter-required");
  if (!fromAddress || !to || !subject || !html) {
    throw new Error("email-required-fields-missing");
  }

  return transporter.sendMail({
    from: `"DēGlitch" <${fromAddress}>`,
    to,
    subject,
    text: text || "",
    html,
    headers: {
      "Auto-Submitted": "auto-generated",
      "Precedence": "bulk",
      "X-Auto-Response-Suppress": "All",
      ...(messageId ? {"X-Entity-Ref-ID": messageId} : {}),
    },
    attachments: [{
      filename: "deglitch-email-logo.png",
      path: path.join(__dirname, "assets", "deglitch-email-logo.png"),
      cid: "deglitch-brand-logo",
      contentType: "image/png",
    }],
  });
}

module.exports = {sendDgBrandedEmail};
