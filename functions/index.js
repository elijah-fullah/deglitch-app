/**
 * Firebase Cloud Functions for DēGlitch.
 */
const {setGlobalOptions} = require("firebase-functions");
setGlobalOptions({maxInstances: 10});

const {checkSignupEmail} = require("./check_signup_email");
exports.checkSignupEmail = checkSignupEmail;

const {requestPasswordReset} = require("./request_password_reset");
exports.requestPasswordReset = requestPasswordReset;

const {
  sendSignupEmailOtp,
  verifySignupEmailOtp,
  completeSignupEmailOtp,
} = require("./signup_email_otp");
exports.sendSignupEmailOtp = sendSignupEmailOtp;
exports.verifySignupEmailOtp = verifySignupEmailOtp;
exports.completeSignupEmailOtp = completeSignupEmailOtp;
