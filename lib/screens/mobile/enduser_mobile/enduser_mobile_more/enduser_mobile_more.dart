import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../../services/app_protection_service.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/more_preferences_service.dart';

/// DēGlitch More hub.
///
/// This screen groups useful tools and Firebase-backed app preferences.
/// Optional callbacks preserve compatibility with alternate shell hosts; the
/// normal app path uses the registered GoRouter routes and preference service.
class EndUserMobileMore extends StatefulWidget {
  const EndUserMobileMore({
    super.key,
    this.onDiagnostics,
    this.onServerRecommendation,
    this.onConnectionHistory,
    this.onNetworkProfiles,
    this.onSecurityPrivacy,
    this.onHelpSupport,
    this.onAbout,
    this.onAutoConnectChanged,
    this.onLiteModeChanged,
    this.onDataSaverChanged,
    this.onSplitTunneling,
    this.initialAutoConnect = false,
    this.initialLiteMode = false,
    this.initialDataSaver = false,
  });

  final VoidCallback? onDiagnostics;
  final VoidCallback? onServerRecommendation;
  final VoidCallback? onConnectionHistory;
  final VoidCallback? onNetworkProfiles;
  final VoidCallback? onSecurityPrivacy;
  final VoidCallback? onHelpSupport;
  final VoidCallback? onAbout;
  final ValueChanged<bool>? onAutoConnectChanged;
  final ValueChanged<bool>? onLiteModeChanged;
  final ValueChanged<bool>? onDataSaverChanged;
  final VoidCallback? onSplitTunneling;
  final bool initialAutoConnect;
  final bool initialLiteMode;
  final bool initialDataSaver;

  @override
  State<EndUserMobileMore> createState() => _EndUserMobileMoreState();
}

class _EndUserMobileMoreState extends State<EndUserMobileMore> {
  static const Color _blue = Color(0xFF0878F9);
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7193B7);
  static const Color _page = Color(0xFFF3F8FD);
  static const Color _line = Color(0xFFDDEBFA);

  late bool _autoConnect;
  late bool _liteMode;
  late bool _dataSaver;
  StreamSubscription<MorePreferences>? _preferencesSubscription;
  bool _preferencesLoading = true;
  String? _preferencesError;

  @override
  void initState() {
    super.initState();
    _autoConnect = widget.initialAutoConnect;
    _liteMode = widget.initialLiteMode;
    _dataSaver = widget.initialDataSaver;
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    setState(() {
      _preferencesLoading = true;
      _preferencesError = null;
    });
    await _preferencesSubscription?.cancel();
    try {
      final saved = await MorePreferencesService.instance.load();
      if (!mounted) return;
      setState(() {
        _autoConnect = saved.autoConnect;
        _liteMode = saved.liteMode;
        _dataSaver = saved.dataSaver;
        _preferencesLoading = false;
      });
      // Subscribe after the initial read so controls are not enabled with
      // defaults that could overwrite another device's saved preferences.
      _preferencesSubscription = MorePreferencesService.instance.watch().listen(
        (latest) {
          if (!mounted) return;
          setState(() {
            _autoConnect = latest.autoConnect;
            _liteMode = latest.liteMode;
            _dataSaver = latest.dataSaver;
          });
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(
            () => _preferencesError =
                'Showing your saved device preferences. Cloud sync is temporarily unavailable.',
          );
          debugPrint('Could not watch More preferences: $error');
        },
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // Keep the existing More screen and its defaults visible. A local
        // preference store failure must not replace the hub with an error.
        _preferencesLoading = false;
        _preferencesError = null;
      });
      debugPrint('More preferences fell back to defaults: $error');
    }
  }

  @override
  void dispose() {
    _preferencesSubscription?.cancel();
    super.dispose();
  }

  Future<bool> _persistPreferences() async {
    try {
      await MorePreferencesService.instance.save(
        MorePreferences(
          autoConnect: _autoConnect,
          liteMode: _liteMode,
          dataSaver: _dataSaver,
        ),
      );
      if (mounted) _showMessage('Preference saved to your account.');
      return true;
    } on MorePreferencesSyncException catch (error) {
      if (mounted) {
        setState(() => _preferencesError = error.message);
        _showMessage(
          'Preference saved on this device. Account sync is not available yet.',
        );
      }
      return true;
    } catch (error) {
      if (mounted) _showMessage('Could not save preference: $error');
      return false;
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DgText(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _open(String label, VoidCallback? callback) {
    if (callback != null) {
      callback();
    } else {
      final route = switch (label) {
        'Diagnostics' => 'enduser-mobile-diagnostics',
        'Server Recommendation' => 'enduser-mobile-servers',
        'Connection History' => 'enduser-mobile-connection-history',
        'Network Profiles' => 'enduser-mobile-network-profiles',
        'Security & Privacy' => 'enduser-mobile-security-privacy',
        'Help & Support' => 'enduser-mobile-help-support',
        'About DēGlitch' => 'enduser-mobile-about-deglitch',
        _ => null,
      };
      if (route != null) {
        context.goNamed(route);
      } else {
        _showMessage('$label is not available.');
      }
    }
  }

  Future<void> _setAutoConnect(bool value) async {
    final previous = _autoConnect;
    setState(() => _autoConnect = value);
    if (await _persistPreferences()) {
      widget.onAutoConnectChanged?.call(value);
    } else if (mounted) {
      setState(() => _autoConnect = previous);
    }
  }

  Future<void> _setLiteMode(bool value) async {
    final previous = _liteMode;
    setState(() => _liteMode = value);
    if (await _persistPreferences()) {
      widget.onLiteModeChanged?.call(value);
    } else if (mounted) {
      setState(() => _liteMode = previous);
    }
  }

  Future<void> _setDataSaver(bool value) async {
    final previous = _dataSaver;
    setState(() => _dataSaver = value);
    if (await _persistPreferences()) {
      widget.onDataSaverChanged?.call(value);
    } else if (mounted) {
      setState(() => _dataSaver = previous);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_preferencesLoading) {
      return const Scaffold(
        backgroundColor: _page,
        body: Center(child: SpinKitChasingDots(
          color: _blue,
          size: 30,
        ),),
      );
    }
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const DgText(
          'More',
          style: TextStyle(
            color: _deepBlue,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _buildIntroCard(),
            if (_preferencesError != null) ...[
              const Gap(8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: DgText(
                  _preferencesError!,
                  style: const TextStyle(
                    color: _mutedBlue,
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ),
            ],
            const Gap(22),
            _SectionHeading(title: DgUiText.translate(context, 'QUICK TOOLS')),
            const Gap(10),
            _buildQuickTools(),
            const Gap(22),
            _SectionHeading(
              title: DgUiText.translate(context, 'CONNECTION PREFERENCES'),
            ),
            const Gap(10),
            _buildPreferenceCard(),
            const Gap(22),
            _SectionHeading(title: DgUiText.translate(context, 'MORE OPTIONS')),
            const Gap(10),
            _buildMoreOptions(),
            const Gap(22),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAF6FF), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1674C8),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: _blue.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFCFE8FF)),
            ),
            child: const Icon(Icons.grid_view_rounded, color: _blue, size: 28),
          ),
          const Gap(14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(
                  'Your connectivity toolkit',
                  style: TextStyle(
                    color: _deepBlue,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Gap(5),
                DgText(
                  'Manage tools, connection behavior and support.',
                  style: TextStyle(
                    color: _mutedBlue,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTools() {
    return Row(
      children: [
        Expanded(
          child: _QuickToolCard(
            icon: Icons.speed_rounded,
            title: DgUiText.translate(context, 'Diagnostics'),
            subtitle: DgUiText.translate(context, 'Check connection'),
            onTap: () => _open('Diagnostics', widget.onDiagnostics),
          ),
        ),
        const Gap(10),
        Expanded(
          child: _QuickToolCard(
            icon: Icons.alt_route_rounded,
            title: DgUiText.translate(context, 'Recommend'),
            subtitle: DgUiText.translate(context, 'Find a better route'),
            onTap: () =>
                _open('Server Recommendation', widget.onServerRecommendation),
          ),
        ),
        const Gap(10),
        Expanded(
          child: _QuickToolCard(
            icon: Icons.history_rounded,
            title: DgUiText.translate(context, 'History'),
            subtitle: DgUiText.translate(context, 'Past sessions'),
            onTap: () =>
                _open('Connection History', widget.onConnectionHistory),
          ),
        ),
      ],
    );
  }

  Widget _buildPreferenceCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          _PreferenceTile(
            icon: Icons.power_settings_new_rounded,
            title: DgUiText.translate(context, 'Auto-connect'),
            subtitle: DgUiText.translate(
              context,
              'Continuously compare eligible gateways using independent, fresh measurements. DēGlitch connects to the best available server, switches only when another is consistently better, and attempts recovery after unexpected drops. Manual disconnect pauses Auto-connect. Background operation depends on the platform VPN service and operating-system permissions.',
            ),
            value: _autoConnect,
            onChanged: _setAutoConnect,
          ),
          const _SoftDivider(),
          _PreferenceTile(
            icon: Icons.battery_saver_rounded,
            title: DgUiText.translate(context, 'Lite Mode'),
            subtitle: DgUiText.translate(
              context,
              'Reduce optional foreground polling and diagnostics checks',
            ),
            value: _liteMode,
            onChanged: _setLiteMode,
          ),
          const _SoftDivider(),
          _PreferenceTile(
            icon: Icons.data_saver_on_rounded,
            title: DgUiText.translate(context, 'Data Saver'),
            subtitle: DgUiText.translate(
              context,
              'Reduce how often optional connection probes run',
            ),
            value: _dataSaver,
            onChanged: _setDataSaver,
          ),
        ],
      ),
    );
  }

  Widget _buildMoreOptions() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          _OptionTile(
            icon: Icons.settings_ethernet_rounded,
            title: DgUiText.translate(context, 'Network Profiles'),
            subtitle: DgUiText.translate(
              context,
              'Manage saved connection preferences',
            ),
            onTap: () => _open('Network Profiles', widget.onNetworkProfiles),
          ),
          const _SoftDivider(),
          _OptionTile(
            icon: Icons.call_split_rounded,
            title: DgUiText.translate(context, 'Split Tunneling'),
            subtitle: DgUiText.translate(
              context,
              'Choose which apps use the VPN',
            ),
            onTap: () {
              if (widget.onSplitTunneling != null) {
                widget.onSplitTunneling!();
              } else {
                AppProtectionService.instance.openPage(
                  context,
                  'Split Tunneling',
                );
              }
            },
          ),
          const _SoftDivider(),
          _OptionTile(
            icon: Icons.security_rounded,
            title: DgUiText.translate(context, 'Security & Privacy'),
            subtitle: DgUiText.translate(
              context,
              'Review permissions and data controls',
            ),
            onTap: () => _open('Security & Privacy', widget.onSecurityPrivacy),
          ),
          const _SoftDivider(),
          _OptionTile(
            icon: Icons.help_outline_rounded,
            title: DgUiText.translate(context, 'Help & Support'),
            subtitle: DgUiText.translate(context, 'Troubleshooting and FAQs'),
            onTap: () => _open('Help & Support', widget.onHelpSupport),
          ),
          const _SoftDivider(),
          _OptionTile(
            icon: Icons.info_outline_rounded,
            title: DgUiText.translate(context, 'About DēGlitch'),
            subtitle: DgUiText.translate(
              context,
              'Version, app information and credits',
            ),
            onTap: () => _open('About DēGlitch', widget.onAbout),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F3FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.shield_moon_outlined, color: _blue, size: 22),
        ),
        const Gap(9),
        const DgText(
          'DēGlitch',
          style: TextStyle(
            color: _deepBlue,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const Gap(3),
        DgText(
          'Detect. Adapt. Connect. · Release details in About DēGlitch.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _mutedBlue, fontSize: 11),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 3),
      child: DgText(
        title,
        style: const TextStyle(
          color: _EndUserMobileMoreState._deepBlue,
          fontSize: 11,
          letterSpacing: 0.7,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _QuickToolCard extends StatelessWidget {
  const _QuickToolCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 116),
          padding: const EdgeInsets.fromLTRB(9, 13, 9, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCEBFA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F4FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: const Color(0xFF0878F9), size: 20),
              ),
              const Gap(10),
              DgText(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF12447F),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Gap(4),
              DgText(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF7193B7),
                  fontSize: 9,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 9, 8, 9),
      child: Row(
        children: [
          _LeadingIcon(icon: icon),
          const Gap(11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DgText(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF12447F),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Gap(3),
                DgText(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF7193B7),
                    fontSize: 10,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: const Color(0xFF0878F9),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              _LeadingIcon(icon: icon),
              const Gap(11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF12447F),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Gap(4),
                    DgText(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF7193B7),
                        fontSize: 10,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const Gap(6),
                trailing!,
              ] else ...[
                const Gap(6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 21,
                  color: Color(0xFF7193B7),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE9F6FF), Color(0xFFDCEFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD6EBFF)),
      ),
      child: Icon(icon, color: const Color(0xFF0878F9), size: 20),
    );
  }
}

class _SoftDivider extends StatelessWidget {
  const _SoftDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 13),
      child: Divider(height: 1, thickness: 1, color: Color(0xFFEAF2FB)),
    );
  }
}
