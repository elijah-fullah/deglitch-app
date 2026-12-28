# DēGlitch Hosting + official email logo patch

This is an overlay for the existing Firebase project `deglitch-bcfae`.

## What is included

- `firebase.json`: exact copy of the supplied FlutterFire and Functions config, with Firebase Hosting added.
- `functions/dg_email_templates.js`: email header uses the official logo lockup on a light background for contrast.
- `functions/dg_email_sender.js`: retains CID logo attachment and adds standard auto-generated/bulk headers to discourage automated replies.
- `functions/assets/deglitch-email-logo.png`: combined from the owner's original `logo.png` and `logo_name.png` uploads.

The Gmail Reply button belongs to Gmail's UI and cannot be hidden by an email sender. The new headers are not a guarantee that a person cannot reply.

## 1. Apply files

Copy this patch's `firebase.json` to:

`D:\Studio Projects\de_glitch\firebase.json`

Copy the `functions` folder contents into the corresponding existing `functions` folder, overwriting only those three named files. Do not replace `functions/index.js`, `package.json`, or unrelated assets.

## 2. Verify Flutter route support

`lib/main.dart` should call `usePathUrlStrategy()` on web after `WidgetsFlutterBinding.ensureInitialized()`.
The existing GoRouter should have `/auth/action`, reading `mode` and `oobCode` from `state.uri`, and build `MobilePasswordResetActionScreen`. Do not add duplicate routes/screens.

## 3. Build and deploy Flutter Hosting

From `D:\Studio Projects\de_glitch`:

```powershell
flutter build web --release
firebase deploy --only hosting --project=deglitch-bcfae
```

The Hosting site already exists: `https://deglitch-bcfae.web.app`.
The SPA rewrite maps deep links such as `/auth/action?...` to Flutter's `index.html`.

## 4. Deploy the email branding update

```powershell
cd .\functions
npm run lint
cd ..
firebase deploy --only functions:requestPasswordReset --project=deglitch-bcfae
```

## 5. Verify the route

Open `https://deglitch-bcfae.web.app/auth/action` without an `oobCode` first. Expected: the Flutter app opens and displays an incomplete/invalid reset-link state, not Firebase Hosting's Site Not Found page. Then request a new reset email and use its one-time link.
