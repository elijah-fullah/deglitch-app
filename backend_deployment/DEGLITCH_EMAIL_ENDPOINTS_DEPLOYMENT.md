# DēGlitch authentication endpoints and custom reset action

This package is an **overlay for the existing Firebase project** `deglitch-bcfae`.
It is not a standalone Firebase Functions project and must not replace the
existing `functions/index.js`, `functions/package.json`, `firebase.json`, or
the Flutter Hosting build.

## Why the two screenshots show errors

The current Flutter clients call these Gen 2 HTTP functions in `us-central1`:

- `checkSignupEmail`
- `requestPasswordReset`

The uploaded backend archive contained function source files plus an export
snippet, but not the live project's `functions/index.js` or full
`functions/package.json`. If the functions are not exported from the active
entry point and deployed, Firebase returns HTTP 404. The country picker and
phone number are unrelated to this 404.

## 1. Merge the Functions into the existing project

1. Extract this bundle.
2. Copy the `functions` folder contents into the existing project's
   `functions` folder, preserving the `assets` subfolder.
3. From the project root, run:

```powershell
powershell -ExecutionPolicy Bypass -File .\apply_backend_additions.ps1
```

The script:
- refuses to create/replace the Functions entry point;
- copies the four function modules and logo;
- appends exports only when they are missing;
- preserves existing dependencies and adds Nodemailer;
- sets the Functions Node runtime to 22.

If the current project uses `functions/src/index.ts` rather than CommonJS
`functions/index.js`, do not run the script. Merge the export snippet manually
into the actual TypeScript entry point using ES module imports/exports instead.

Then inspect the diff in `functions/index.js` and `functions/package.json`.
Do not overwrite unrelated functions or dependencies.

## 2. Install packages

Check Node.js first:

```powershell
node --version
```

Use Node.js 22 for this Functions package. Then:

```powershell
cd functions
npm install firebase-admin@^14.6.0 firebase-functions@^7.4.0 nodemailer@^7.0.9
cd ..
```

If the existing project already uses newer compatible `firebase-admin` or
`firebase-functions` versions, keep the newer versions instead of downgrading.

## 3. Configure SMTP secrets

The password-reset function uses Firebase Secret Manager. Set these values
interactively from the project root:

```powershell
firebase use deglitch-bcfae
firebase functions:secrets:set SMTP_HOST --project=deglitch-bcfae
firebase functions:secrets:set SMTP_PORT --project=deglitch-bcfae
firebase functions:secrets:set SMTP_USER --project=deglitch-bcfae
firebase functions:secrets:set SMTP_PASSWORD --project=deglitch-bcfae
firebase functions:secrets:set EMAIL_FROM --project=deglitch-bcfae
```

Use credentials from an SMTP provider you control. `EMAIL_FROM` must be a sender
address that your provider has verified. Do not put SMTP passwords in source,
Git, screenshots, or ordinary environment files.

Port 587 uses STARTTLS; port 465 uses implicit TLS. The function selects TLS
mode based on the configured port.

## 4. Deploy only the two new endpoints

From the project root:

```powershell
firebase deploy --only functions:checkSignupEmail,functions:requestPasswordReset --project=deglitch-bcfae
```

The deployed default URLs should be:

```text
https://us-central1-deglitch-bcfae.cloudfunctions.net/checkSignupEmail
https://us-central1-deglitch-bcfae.cloudfunctions.net/requestPasswordReset
```

Use the exact URLs printed by Firebase if the deployment reports different
Gen 2 URLs. The Flutter services already support overrides through:

- `DEGLITCH_SIGNUP_EMAIL_CHECK_URL`
- `DEGLITCH_PASSWORD_RESET_URL`

For a local Android test build, pass the actual URLs:

```powershell
flutter run `
  --dart-define=DEGLITCH_SIGNUP_EMAIL_CHECK_URL=https://us-central1-deglitch-bcfae.cloudfunctions.net/checkSignupEmail `
  --dart-define=DEGLITCH_PASSWORD_RESET_URL=https://us-central1-deglitch-bcfae.cloudfunctions.net/requestPasswordReset
```

For release builds, use the same defines with `flutter build apk`, `flutter build appbundle`,
or `flutter build web` as appropriate. If the default URLs are correct, no overrides
are needed.

## 5. Verify that both functions are deployed

```powershell
firebase functions:list --project=deglitch-bcfae
```

You must see both `checkSignupEmail` and `requestPasswordReset`, in region
`us-central1`, with HTTP/HTTPS triggers.

Safe signup endpoint test (use a non-personal test address):

```powershell
$body = @{ email = "deglitch-endpoint-test@example.invalid" } | ConvertTo-Json
Invoke-RestMethod `
  -Method Post `
  -Uri "https://us-central1-deglitch-bcfae.cloudfunctions.net/checkSignupEmail" `
  -ContentType "application/json" `
  -Body $body
```

Expected: HTTP 200 and `{ "available": true }` unless that exact test address
exists in Auth or Firestore.

Do not call `requestPasswordReset` repeatedly during testing: for a known
password account it sends a real email and is rate-limited. Use the Forgot
Password screen once after SMTP is configured.

## 6. How the branded reset email reaches the DēGlitch screen

The reset function now:
1. verifies that the account exists and has a password provider (while always
   returning a generic response to prevent account enumeration);
2. asks Firebase Admin to generate a genuine, single-use reset action link;
3. extracts the `oobCode` from that link;
4. constructs a DēGlitch-owned link:
   `https://deglitch-bcfae.web.app/auth/action?mode=resetPassword&oobCode=...`;
5. sends it in the DēGlitch HTML email, with the supplied logo embedded as a
   CID attachment.

The current Flutter source already has:
- the public `/auth/action` GoRouter route;
- the `MobilePasswordResetActionScreen`;
- code verification and password update via Firebase Auth;
- the shared password-strength checker.

The Flutter `main.dart` update in the accompanying source patch enables
path-style URLs on web so `/auth/action` reaches GoRouter.

## 7. Hosting requirements

The uploaded `hosting-public` archive is an **overlay containing only**
`email-assets/deglitch-email-logo.png` and `email-preview.html`. Do not deploy it
as the complete Hosting public folder; it does not contain the Flutter build.

Build the Flutter web app:

```powershell
flutter build web
```

If `firebase.json` uses `build/web` as the Hosting public directory, copy the
overlay files into that existing output folder:

```powershell
New-Item -ItemType Directory -Force .\build\web\email-assets | Out-Null
Copy-Item .\hosting-public\email-assets\deglitch-email-logo.png .\build\web\email-assets\ -Force
Copy-Item .\hosting-public\email-preview.html .\build\web\email-preview.html -Force
```

If your Hosting `public` directory is different, copy them there instead.

Ensure the existing `firebase.json` Hosting configuration includes a SPA
rewrite (preserve any existing function/API rewrites and keep the catch-all
last):

```json
"rewrites": [
  { "source": "**", "destination": "/index.html" }
]
```

Firebase Hosting must serve `index.html` for `/auth/action`; otherwise the reset
email's direct Flutter route will return a Hosting 404.

Only after building and confirming the public directory is the Flutter web
build, deploy Hosting:

```powershell
firebase deploy --only hosting --project=deglitch-bcfae
```

## 8. Expected outcomes

- Signup check: HTTP 200 with `available` true/false. A 404 means the
  function is not deployed under that name/URL; it is not a phone-country issue.
- Reset request before function deployment: HTTP 404.
- Reset request after function deployment but before valid SMTP secrets:
  HTTP 503 `email-delivery-unavailable`.
- Reset request after SMTP setup: HTTP 200 `{ "ok": true }`; known password
  accounts receive the branded email. Unknown addresses still receive the
  generic success response.
- Clicking Reset password opens the DēGlitch Flutter `/auth/action` screen,
  not Firebase's generic action page.

## Important preservation rules

- Keep the existing Firebase project ID `deglitch-bcfae`.
- Do not create a new Firebase project.
- Do not replace the existing Functions entry point.
- Do not replace the existing Hosting public directory with this partial overlay.
- Do not loosen Firestore security rules for email availability.
- Never log or share SMTP secrets, generated password-reset links, OOB codes,
  or real user email addresses.
