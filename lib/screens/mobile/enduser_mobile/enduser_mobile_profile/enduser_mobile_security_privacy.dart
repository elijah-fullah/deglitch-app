import 'dart:async';
import 'package:de_glitch/screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/app_protection_service.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/security_privacy_settings_service.dart';

@immutable
class SecurityPrivacySettings {
  const SecurityPrivacySettings({
    required this.killSwitch,
    required this.secureDns,
    required this.minimizeDiagnostics,
    required this.clearHistoryAfterThirtyDays,
    this.shareClientQualityTelemetry = false,
  });

  final bool killSwitch;
  final bool secureDns;
  final bool minimizeDiagnostics;
  final bool clearHistoryAfterThirtyDays;
  final bool shareClientQualityTelemetry;
}

/// Privacy controls UI. Switches update local state and emit [onChanged];
/// connect them to supported platform services before implying enforcement.
class EndUserMobileSecurityPrivacy extends StatefulWidget {
  const EndUserMobileSecurityPrivacy({
    super.key,
    this.initialKillSwitch = false,
    this.initialSecureDns = true,
    this.initialMinimizeDiagnostics = true,
    this.initialClearHistoryAfterThirtyDays = false,
    this.initialShareClientQualityTelemetry = false,
    this.onChanged,
    this.onManagePermissions,
    this.onViewPrivacyDetails,
    this.onExportData,
  });

  final bool initialKillSwitch;
  final bool initialSecureDns;
  final bool initialMinimizeDiagnostics;
  final bool initialClearHistoryAfterThirtyDays;
  final bool initialShareClientQualityTelemetry;
  final ValueChanged<SecurityPrivacySettings>? onChanged;
  final VoidCallback? onManagePermissions;
  final VoidCallback? onViewPrivacyDetails;
  final VoidCallback? onExportData;

  @override
  State<EndUserMobileSecurityPrivacy> createState() =>
      _EndUserMobileSecurityPrivacyState();
}

class _EndUserMobileSecurityPrivacyState
    extends State<EndUserMobileSecurityPrivacy> {
  late bool _killSwitch;
  late bool _secureDns;
  late bool _minimizeDiagnostics;
  late bool _clearHistory;
  late bool _shareClientQualityTelemetry;
  bool _saving = false;
  String? _syncNotice;
  StreamSubscription<DgSecurityPrivacySettings>? _settingsSubscription;
  final _settingsService = SecurityPrivacySettingsService.instance;

  @override
  void initState() {
    super.initState();
    _killSwitch = widget.initialKillSwitch;
    _secureDns = widget.initialSecureDns;
    _minimizeDiagnostics = widget.initialMinimizeDiagnostics;
    _clearHistory = widget.initialClearHistoryAfterThirtyDays;
    _shareClientQualityTelemetry = widget.initialShareClientQualityTelemetry;
    _settingsSubscription = _settingsService.watch().listen(
      (saved) {
        if (!mounted) return;
        setState(() {
          _killSwitch = saved.killSwitchPreference;
          _secureDns = saved.secureDnsPreference;
          _minimizeDiagnostics = saved.minimizeDiagnostics;
          _clearHistory = saved.clearHistoryAfterThirtyDays;
          _shareClientQualityTelemetry = saved.shareClientQualityTelemetry;
          _syncNotice = null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(
          () => _syncNotice =
              'Showing the last saved device preferences. Firestore sync is currently unavailable.',
        );
        debugPrint('Security preferences stream error: $error');
        dgShowMessageError(
          context,
          'Unable to sync security preferences. Showing the settings saved on this device.',
        );
      },
    );
  }

  @override
  void dispose() {
    _settingsSubscription?.cancel();
    super.dispose();
  }

  void _emit() => widget.onChanged?.call(
    SecurityPrivacySettings(
      killSwitch: _killSwitch,
      secureDns: _secureDns,
      minimizeDiagnostics: _minimizeDiagnostics,
      clearHistoryAfterThirtyDays: _clearHistory,
      shareClientQualityTelemetry: _shareClientQualityTelemetry,
    ),
  );

  Future<void> _toggle(
    String label,
    bool value,
    ValueChanged<bool> setter,
  ) async {
    setState(() {
      setter(value);
      _saving = true;
    });
    _emit();
    final settings = DgSecurityPrivacySettings(
      killSwitchPreference: _killSwitch,
      secureDnsPreference: _secureDns,
      minimizeDiagnostics: _minimizeDiagnostics,
      clearHistoryAfterThirtyDays: _clearHistory,
      shareClientQualityTelemetry: _shareClientQualityTelemetry,
    );
    try {
      await _settingsService.save(settings);
      if (mounted) setState(() => _syncNotice = null);
    } on SecurityPrivacySyncException catch (error) {
      if (mounted) {
        setState(
          () => _syncNotice =
              'Security preference saved on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
        dgShowMessage(
          context,
          'Security preference saved on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
      }
      debugPrint('Security preference Firestore sync failure: $error');
    } catch (error) {
      if (mounted) {
        setState(
          () => _syncNotice =
              'Could not save this security preference. Please try again.',
        );
        dgShowMessageError(
          context,
          'Could not save this security preference. Please try again.',
        );
      }
      debugPrint('Security preference local save failure: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (widget.onChanged == null && mounted && _syncNotice == null) {
      dgShowMessage(context, 'Preference saved.');
    }
    if (mounted) {
      await AppProtectionService.instance.onSwitchChanged(context, label, value);
    }
  }

  void _open(String title, VoidCallback? callback) {
    if (callback != null) {
      callback();
    } else {
      AppProtectionService.instance.openPage(context, title);
    }
  }

  @override
  Widget build(BuildContext context) => DgPageScaffold(
    title: DgUiText.translate(context, 'Security & Privacy'),
    child: ListView(
      children: [
        const Gap(8),
        DgPanel(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: DgColors.paleBlue,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: DgColors.blue,
                  size: 28,
                ),
              ),
              const Gap(12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      'Your privacy, your control',
                      style: TextStyle(
                        color: DgColors.deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Gap(5),
                    DgText(
                      'Choose what DēGlitch should retain and review security controls available on your platform.',
                      style: TextStyle(
                        color: DgColors.mutedBlue,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_syncNotice != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: DgText(
              _syncNotice!,
              style: const TextStyle(
                color: DgColors.mutedBlue,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
        if (_saving)
          const LinearProgressIndicator(minHeight: 2, backgroundColor: grey,
            valueColor: AlwaysStoppedAnimation<Color>(
              Color(0xFF06468E),
            ),),
        const DgSectionHeading('Connection protection'),
        DgPanel(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
          child: Column(
            children: [
              _SecuritySwitch(
                icon: Icons.power_settings_new_rounded,
                title: DgUiText.translate(context, 'Kill switch'),
                subtitle: DgUiText.translate(
                  context,
                  'Blocks the internet if the VPN drops, until it reconnects (Android)',
                ),
                value: _killSwitch,
                onChanged: _saving
                    ? null
                    : (v) => _toggle('Kill switch', v, (b) => _killSwitch = b),
              ),
              const Divider(height: 1, color: DgColors.line),
              _SecuritySwitch(
                icon: Icons.dns_outlined,
                title: DgUiText.translate(context, 'Secure DNS preference'),
                subtitle: DgUiText.translate(
                  context,
                  'Look up websites through the VPN and block known harmful sites',
                ),
                value: _secureDns,
                onChanged: _saving
                    ? null
                    : (v) => _toggle(
                        'Secure DNS preference',
                        v,
                        (b) => _secureDns = b,
                      ),
              ),
            ],
          ),
        ),
        const DgSectionHeading('Data and diagnostics'),
        DgPanel(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
          child: Column(
            children: [
              _SecuritySwitch(
                icon: Icons.visibility_off_outlined,
                title: DgUiText.translate(context, 'Minimize diagnostic data'),
                subtitle:
                    'Avoid collecting browsing content or unnecessary personal data',
                value: _minimizeDiagnostics,
                onChanged: _saving
                    ? null
                    : (v) => _toggle(
                        'Diagnostic data preference',
                        v,
                        (b) => _minimizeDiagnostics = b,
                      ),
              ),
              const Divider(height: 1, color: DgColors.line),
              _SecuritySwitch(
                icon: Icons.cloud_upload_outlined,
                title: DgUiText.translate(context, 'Share client quality measurements'),
                subtitle: DgUiText.translate(
                  context,
                  'Optional. When enabled, pressing Measure sends summarized gateway RTT and probe results to your account. Raw samples, target IPs, browsing content and VPN keys are not sent. You can turn this off at any time.',
                ),
                value: _shareClientQualityTelemetry,
                onChanged: _saving
                    ? null
                    : (v) => _toggle(
                        'Client quality telemetry sharing',
                        v,
                        (b) => _shareClientQualityTelemetry = b,
                      ),
              ),
              const Divider(height: 1, color: DgColors.line),
              _SecuritySwitch(
                icon: Icons.auto_delete_outlined,
                title: DgUiText.translate(
                  context,
                  'Clear history after 30 days',
                ),
                subtitle: DgUiText.translate(
                  context,
                  'Deletes older sessions when you open the app',
                ),
                value: _clearHistory,
                onChanged: _saving
                    ? null
                    : (v) => _toggle(
                        'History retention preference',
                        v,
                        (b) => _clearHistory = b,
                      ),
              ),
            ],
          ),
        ),
        const DgSectionHeading('Your data'),
        DgPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              DgSettingsTile(
                icon: Icons.admin_panel_settings_outlined,
                title: DgUiText.translate(context, 'App permissions'),
                subtitle: DgUiText.translate(
                  context,
                  'Review permissions requested by your device',
                ),
                onTap: () =>
                    _open('App permissions', widget.onManagePermissions),
              ),
              const Divider(height: 1, color: DgColors.line, indent: 64),
              DgSettingsTile(
                icon: Icons.policy_outlined,
                title: DgUiText.translate(context, 'Privacy details'),
                subtitle: DgUiText.translate(
                  context,
                  'What is collected and why',
                ),
                onTap: () =>
                    _open('Privacy details', widget.onViewPrivacyDetails),
              ),
              const Divider(height: 1, color: DgColors.line, indent: 64),
              DgSettingsTile(
                icon: Icons.file_download_outlined,
                title: DgUiText.translate(context, 'Export my data'),
                subtitle: DgUiText.translate(
                  context,
                  'Save a copy of your account data, settings and history',
                ),
                onTap: () => _open('Export my data', widget.onExportData),
              ),
            ],
          ),
        ),
        const Gap(14),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6E6),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFF5DDAA)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: DgColors.amber, size: 20),
              Gap(9),
              Expanded(
                child: DgText(
                  'For full kill switch protection on Android, also switch on Always-on VPN and Block connections without VPN in your phone settings.',
                  style: TextStyle(
                    color: Color(0xFF79521A),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SecuritySwitch extends StatelessWidget {
  const _SecuritySwitch({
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: DgColors.paleBlue,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: DgColors.blue, size: 20),
        ),
        const Gap(10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DgText(
                title,
                style: const TextStyle(
                  color: DgColors.deepBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const Gap(3),
              DgText(
                subtitle,
                style: const TextStyle(
                  color: DgColors.mutedBlue,
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          activeColor: DgColors.blue,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}
