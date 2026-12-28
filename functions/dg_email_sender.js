const path = require("node:path");

/**
 * Sends DēGlitch HTML/text emails with the official logo embedded as a CID
 * attachment. Automatic-response headers discourage machine-generated replies.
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
