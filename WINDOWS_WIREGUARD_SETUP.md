# DēGlitch Windows Native VPN Connection Patch

## What this patch changes

This patch enables the existing DēGlitch desktop dashboard and Servers page to use the native
Windows implementation of `flutter_wireguard` instead of treating Windows as browser-only.

Changed Dart files:

- `lib/screens/web/super_web_dashboard/super_web_dashboard.dart`
  - Windows is recognized as a native VPN platform.
  - Connect/Disconnect checks the actual Windows tunnel status.
  - The first status request is deferred until the user uses a VPN control, so opening the
    dashboard does not itself request UAC elevation.
  - Traffic counter polling runs only while the tunnel is reported up.
  - Windows connection/disconnection messages are shown only after native status confirmation.
- `lib/screens/web/super_web_servers/super_web_servers.dart`
  - Windows Connect is enabled for catalogue entries mapped to a local client profile.
  - Windows status is checked strictly after the connection request.
- `lib/services/wireguard_service.dart`
  - Adds opt-in strict status reads for desktop connection actions.
  - Enumerates `wg.tunnelNames()` before calling `wg.status('deglitch')`. If the tunnel has not been created yet, status returns `null` as the expected disconnected state; it does not abort the first connection attempt with `unknown tunnel 'deglitch'`.
  - Permission, broker and driver failures still propagate to the UI instead of being mistaken for a disconnected tunnel.
  - Existing mobile call sites keep the existing `getStatus()` null-on-error behavior.

No mobile screen source files, dashboard layout, AI Assistant layout, or Windows runner source
files were changed.

## Confirmed from the supplied project files

- `pubspec.yaml` declares `flutter_wireguard: ^0.2.2`.
- The Windows generated plugin CMake list and plugin registrant already include
  `flutter_wireguard`.
- The Windows plugin registrant also includes `flutter_secure_storage_windows`.
- The Windows runner manifest does not force the entire Flutter app to run elevated. This is
  intentional: `flutter_wireguard` uses its own elevated Windows helper for tunnel operations.
- `pubspec.yaml` declares `assets/wireguard/dev/` as a Flutter asset directory.
- The supplied WireGuard archive contains the development profile files under `wireguard/dev/`.
  They must be copied into the path declared by the pubspec.

## Install the development profiles locally

The six `.conf` files contain private WireGuard credentials. They are deliberately NOT copied
into this patch archive.

From the supplied `wireguard(1).zip`, copy the `.conf` files from:

`wireguard/dev/`

to this folder in your Flutter project:

`assets/wireguard/dev/`

The final paths must include:

- `assets/wireguard/dev/deglitch-client-04-v2.conf`
- `assets/wireguard/dev/Singapore-01.conf`
- `assets/wireguard/dev/Singapore-02.conf`
- `assets/wireguard/dev/Singapore-03.conf`
- `assets/wireguard/dev/Singapore-04.conf`
- `assets/wireguard/dev/Singapore-05.conf`

Do not commit these files to Git or distribute them in public APK/EXE builds. Rotate/re-provision
the credentials before public release. The current `BundledDevelopmentProfileProvider` rejects
bundled test credentials in release mode; production requires a secure per-install provisioning
provider.

## Run the Windows desktop application

Open PowerShell in the project root:

```powershell
cd "D:\Studio Projects\de_glitch"
flutter doctor -v
flutter pub get
flutter devices
flutter run -d windows
```

Use the **Windows** target. Do not launch Chrome when testing the operating-system VPN.

The `windows/flutter/ephemeral/.plugin_symlinks/` paths in the supplied Windows archive are
generated references to a local Pub cache. `flutter pub get` regenerates these references for
the current machine. Do not hand-edit the generated plugin registrant or symlink entries.

## First Windows connection

The `flutter_wireguard` Windows backend uses the WireGuard NT driver and an elevated helper.
The first native status/start/stop operation may display a Windows User Account Control (UAC)
prompt. Approve it to allow DēGlitch to manage the tunnel. The Flutter UI process itself does not
need to run permanently as Administrator.

The dashboard defers this first native status request until the user presses a VPN control.
The first status request enumerates registered tunnel names. If `deglitch` is not yet present,
that is treated as a normal disconnected state and the Connect flow proceeds to `wg.start()`.
If Windows access is denied, the app must show an unavailable/error state; it must not claim that
the tunnel connected.

## Test sequence

1. Launch `flutter run -d windows`.
2. Open the Overview dashboard.
3. Press **Connect VPN**. Approve the UAC prompt if Windows requests it.
4. Confirm the dashboard changes to the adapter-reported active state.
5. Confirm the selected profile is the expected local profile.
6. Press **Disconnect VPN**.
7. Confirm Windows reports the tunnel is no longer up.

`TunnelState.up` confirms that the local WireGuard tunnel is running. It does not by itself prove
that a recent handshake succeeded or that every destination is reachable. Those are separate
connection-health checks.

## Browser behavior

`flutter run -d chrome` remains browser-only. A normal Chrome page cannot start/stop a Windows
WireGuard tunnel or load the Windows native plugin. The existing supported-device dialog remains
correct for Chrome. To control the Windows tunnel from Chrome, DēGlitch still needs a separately
designed and installed native-messaging companion/extension (or an authenticated loopback bridge
provided by the running Windows desktop app). That Chrome bridge is not included in this patch.

## Build and verification status

The source-level patch and supplied Windows plugin registration were inspected. The package API
documentation lists `tunnelNames()` and `status()` as supported calls, and the first-connect path
now checks the registered names before querying status. This environment does not contain the
Dart/Flutter SDK or the full project asset tree, so `dart format`, `flutter analyze`,
`flutter run -d windows`, and a live WireGuard handshake could not be run here. Please run the
commands above on the Windows development machine and share any new error verbatim.
