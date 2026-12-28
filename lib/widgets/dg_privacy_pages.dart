import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

import '../services/app_protection_service.dart';
import '../services/data_export_service.dart';
import '../services/device_bridge.dart';
import '../services/dg_ui_text.dart';
import '../services/kill_switch_service.dart';
import '../services/tunnel_options_service.dart';

const Color _blue = Color(0xFF0878F9);
const Color _deepBlue = Color(0xFF12447F);
const Color _muted = Color(0xFF5F7F9F);
const Color _line = Color(0xFFDDEBFA);
const Color _pageColor = Color(0xFFF3F8FD);

const TextStyle _titleStyle = TextStyle(
  color: _deepBlue,
  fontSize: 14,
  fontWeight: FontWeight.w700,
);
const TextStyle _bodyStyle = TextStyle(color: _muted, fontSize: 13, height: 1.45);

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _pageColor,
    appBar: AppBar(
      backgroundColor: _pageColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        tooltip: DgUiText.translate(context, 'Back'),
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        color: _deepBlue,
      ),
      title: DgText(
        title,
        style: const TextStyle(
          color: _deepBlue,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: child,
        ),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _line),
    ),
    child: child,
  );
}

class _Info extends StatelessWidget {
  const _Info(this.title, this.text);
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DgText(title, style: _titleStyle),
        const Gap(6),
        DgText(text, style: _bodyStyle),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// App permissions
// ---------------------------------------------------------------------------

class DgAppPermissionsPage extends StatefulWidget {
  const DgAppPermissionsPage({super.key});

  @override
  State<DgAppPermissionsPage> createState() => _DgAppPermissionsPageState();
}

class _DgAppPermissionsPageState extends State<DgAppPermissionsPage>
    with WidgetsBindingObserver {
  static const List<(List<String>, String, String)> _known = [
    (
      ['android.permission.POST_NOTIFICATIONS'],
      'Notifications',
      'Lets DēGlitch show alerts about your account and connection.',
    ),
    (
      ['android.permission.RECORD_AUDIO'],
      'Microphone',
      'Used only after you tap the microphone button to speak.',
    ),
    (
      ['android.permission.CAMERA'],
      'Camera',
      'Used only if you take a new profile picture.',
    ),
    (
      [
        'android.permission.READ_MEDIA_IMAGES',
        'android.permission.READ_EXTERNAL_STORAGE',
      ],
      'Photos',
      'Used only if you choose a profile picture.',
    ),
    (
      [
        'android.permission.ACCESS_FINE_LOCATION',
        'android.permission.ACCESS_COARSE_LOCATION',
      ],
      'Location',
      'Android asks for this before an app can read Wi-Fi details.',
    ),
  ];

  Map<String, Object?>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user may have changed a permission in the phone settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final data = await DgDeviceBridge.instance.permissions();
    if (!mounted) return;
    setState(() {
      _data = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final granted = data?['permissions'];
    return _Page(
      title: 'App permissions',
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                if (data == null || granted is! Map)
                  const _Info(
                    'Check permissions in your device settings',
                    'DēGlitch can\'t read the list on this device. Open your system settings, find DēGlitch, and look under Permissions.',
                  )
                else ...[
                  _row(
                    'VPN connection',
                    'Lets DēGlitch create the secure tunnel. Without it, the VPN can\'t start.',
                    data['vpnAllowed'] == true,
                  ),
                  for (final (names, title, text) in _known)
                    if (names.any(granted.containsKey))
                      _row(title, text, names.any((n) => granted[n] == true)),
                  const Gap(4),
                  FilledButton.icon(
                    onPressed: DgDeviceBridge.instance.openAppSettings,
                    icon: const Icon(Icons.settings_outlined, size: 19),
                    label: const DgText('Change in phone settings'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _row(String title, String text, bool allowed) => _Card(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DgText(title, style: _titleStyle),
              const Gap(4),
              DgText(text, style: _bodyStyle),
            ],
          ),
        ),
        const Gap(12),
        DgText(
          allowed ? 'Allowed' : 'Not allowed',
          style: TextStyle(
            color: allowed ? const Color(0xFF0C8A63) : _muted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Privacy details. Keep this in step with what the app really does.
// ---------------------------------------------------------------------------

class DgPrivacyDetailsPage extends StatelessWidget {
  const DgPrivacyDetailsPage({super.key});

  @override
  Widget build(BuildContext context) => _Page(
    title: 'Privacy details',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: const [
        _Info(
          'Your account',
          'We keep your name, email, country, phone number if you add one, and profile picture so you can sign in and manage your account.',
        ),
        _Info(
          'Your settings',
          'Your activity choice, network profiles, app and privacy settings are saved so they follow you to your other devices. The list of apps you keep outside the VPN stays on this phone.',
        ),
        _Info(
          'Connection history',
          'For each session we save the server, start time, length, activity and the amount of data. You can clear it at any time, or have sessions older than 30 days deleted when you open the app.',
        ),
        _Info(
          'Connection tests',
          'A test measures delay, loss and speed. It contacts DēGlitch servers and public test services run by Google and Cloudflare. Results are saved to your account only if you switch on "Share client quality measurements".',
        ),
        _Info(
          'DēGlitch Assistant',
          'Your message, VPN status and any test you ask for are sent to the DēGlitch assistant so it can answer. It can remember the name you like, your birthday (day and month), your main activity and how much detail you want. Say "forget my details" to delete them.',
        ),
        _Info(
          'Voice commands',
          'DēGlitch listens only after you tap the microphone, and stops when you finish speaking. Your phone\'s speech service turns your voice into text, and may use the internet to do so. DēGlitch does not save the recording. Questions, but not connect or disconnect commands, are then sent to the assistant as text.',
        ),
        _Info(
          'Website names (DNS)',
          'With Secure DNS on, the names of the sites you open are looked up through the VPN by Cloudflare\'s malware-blocking service. DēGlitch does not save those names in your account.',
        ),
        _Info(
          'What we don\'t put in your account',
          'The pages you visit, the content of your traffic, your passwords and your VPN keys.',
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Export my data
// ---------------------------------------------------------------------------

class DgExportDataPage extends StatefulWidget {
  const DgExportDataPage({super.key});

  @override
  State<DgExportDataPage> createState() => _DgExportDataPageState();
}

class _DgExportDataPageState extends State<DgExportDataPage> {
  bool _working = false;
  String? _message;

  Future<void> _export() async {
    setState(() {
      _working = true;
      _message = null;
    });
    String message;
    try {
      message = switch (await DataExportService.instance.export()) {
        DataExportResult.saved => 'Your data was saved.',
        DataExportResult.copied =>
          'Your data was copied. Paste it into a note or document to keep it.',
        DataExportResult.cancelled => 'Nothing was saved.',
      };
    } catch (_) {
      message =
          'Your data could not be collected. Check your connection and try again.';
    }
    if (!mounted) return;
    setState(() {
      _working = false;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) => _Page(
    title: 'Export my data',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        const _Info(
          'What you get',
          'One file with your account details, settings, network profiles, connection history, support requests and notifications. Passwords and VPN keys are never included.',
        ),
        const _Info(
          'Keep it safe',
          'The file is not locked. Anyone who opens it can read your details.',
        ),
        FilledButton.icon(
          onPressed: _working ? null : _export,
          icon: const Icon(Icons.file_download_outlined, size: 20),
          label: DgText(_working ? 'Preparing…' : 'Export my data'),
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            minimumSize: const Size.fromHeight(50),
          ),
        ),
        if (_message != null) ...[
          const Gap(14),
          DgText(_message!, textAlign: TextAlign.center, style: _bodyStyle),
        ],
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Split Tunneling
// ---------------------------------------------------------------------------

class DgSplitTunnelPage extends StatefulWidget {
  const DgSplitTunnelPage({super.key});

  @override
  State<DgSplitTunnelPage> createState() => _DgSplitTunnelPageState();
}

class _DgSplitTunnelPageState extends State<DgSplitTunnelPage> {
  List<DgInstalledApp>? _apps;
  final Set<String> _excluded = <String>{};
  String _query = '';
  bool _loading = true;
  bool _saving = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await TunnelOptionsService.instance.excludedApps();
    final apps = await DgDeviceBridge.instance.installedApps();
    if (!mounted) return;
    setState(() {
      _excluded.addAll(saved);
      _apps = apps;
      _loading = false;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await TunnelOptionsService.instance.saveExcludedApps(_excluded);
    await AppProtectionService.reconnect();
    if (!mounted) return;
    setState(() {
      _saving = false;
      _changed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final apps = _apps;
    if (_loading) {
      return const _Page(
        title: 'Split Tunneling',
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (apps == null) {
      return _Page(
        title: 'Split Tunneling',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: const [
            _Info(
              'Not available on this device',
              'Choosing apps works in the DēGlitch app on Android. Here, all traffic uses the VPN while you are connected.',
            ),
          ],
        ),
      );
    }

    final query = _query.toLowerCase();
    final visible = apps
        .where((app) => app.label.toLowerCase().contains(query))
        .toList();
    return _Page(
      title: 'Split Tunneling',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                _Info(
                  _excluded.isEmpty
                      ? 'All apps use the VPN'
                      : '${_excluded.length} ${DgUiText.translate(context, 'outside the VPN')}',
                  'Switch an app off to let it use your normal internet. It will not be protected by DēGlitch or its kill switch. If you use Android\'s "Block connections without VPN", apps switched off here will have no internet.',
                ),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: DgUiText.translate(context, 'Search apps'),
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: _line),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final app = visible[index];
                final icon = app.icon;
                return SwitchListTile(
                  secondary: icon == null
                      ? const Icon(Icons.apps_rounded, color: _blue)
                      : Image.memory(icon, width: 34, height: 34),
                  title: Text(app.label, style: _titleStyle),
                  subtitle: DgText(
                    _excluded.contains(app.package)
                        ? 'Normal internet'
                        : 'Uses the VPN',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  value: !_excluded.contains(app.package),
                  onChanged: _saving
                      ? null
                      : (usesVpn) => setState(() {
                          usesVpn
                              ? _excluded.remove(app.package)
                              : _excluded.add(app.package);
                          _changed = true;
                        }),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: FilledButton(
              onPressed: _changed && !_saving ? _save : null,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                minimumSize: const Size.fromHeight(50),
              ),
              child: DgText(_saving ? 'Applying…' : 'Save and apply'),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shown on every screen while the kill switch is blocking traffic
// ---------------------------------------------------------------------------

class DgKillSwitchBanner extends StatelessWidget {
  const DgKillSwitchBanner({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: KillSwitchService.instance.blocking,
    child: child,
    builder: (context, blocking, child) => Column(
      children: [
        if (blocking)
          Material(
            color: const Color(0xFF9B2C35),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: DgText(
                        'Kill switch: the VPN dropped, so your internet is blocked. Connect again on Home, or unblock.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: KillSwitchService.instance.release,
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      child: const DgText('Unblock'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(child: child!),
      ],
    ),
  );
}
