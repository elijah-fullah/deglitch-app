import 'dart:async';
import 'package:de_glitch/screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/connectivity_preferences_service.dart';
import '../../../../services/connectivity_advisor_service.dart';
import '../../../../services/dg_ui_text.dart';

@immutable
class ActivityPreferencesData {
  const ActivityPreferencesData({
    required this.activity,
    required this.preferLowLatency,
    required this.preferStability,
    required this.allowBackgroundChecks,
    required this.adaptiveRecommendations,
  });

  final String activity;
  final bool preferLowLatency;
  final bool preferStability;
  final bool allowBackgroundChecks;
  final bool adaptiveRecommendations;
}

class _ActivityOption {
  const _ActivityOption(this.name, this.subtitle, this.icon, this.hint);
  final String name;
  final String subtitle;
  final IconData icon;
  final String hint;
}

/// Activity profiles let users express priorities. They do not change routing
/// until the recommendation service is connected to [onSave].
class EndUserMobileActivityPreferences extends StatefulWidget {
  const EndUserMobileActivityPreferences({
    super.key,
    this.initialActivity = 'Gaming',
    this.initialPreferLowLatency = true,
    this.initialPreferStability = true,
    this.initialAllowBackgroundChecks = false,
    this.initialAdaptiveRecommendations = true,
    this.onSave,
  });

  final String initialActivity;
  final bool initialPreferLowLatency;
  final bool initialPreferStability;
  final bool initialAllowBackgroundChecks;
  final bool initialAdaptiveRecommendations;
  final Future<void> Function(ActivityPreferencesData data)? onSave;

  @override
  State<EndUserMobileActivityPreferences> createState() =>
      _EndUserMobileActivityPreferencesState();
}

class _EndUserMobileActivityPreferencesState
    extends State<EndUserMobileActivityPreferences> {
  static const _options = <_ActivityOption>[
    _ActivityOption(
      'Gaming',
      'Low latency · Low jitter',
      Icons.sports_esports_rounded,
      'Prioritize responsive connections for online play.',
    ),
    _ActivityOption(
      'Video Call',
      'Stability · Low packet loss',
      Icons.video_call_rounded,
      'Prefer consistent quality for meetings and calls.',
    ),
    _ActivityOption(
      'Streaming',
      'Bandwidth · Stability',
      Icons.play_circle_outline_rounded,
      'Balance throughput and stable playback.',
    ),
    _ActivityOption(
      'Studying',
      'Stable · Low latency',
      Icons.menu_book_rounded,
      'Support learning platforms and research sessions.',
    ),
    _ActivityOption(
      'Development',
      'Reliable connection',
      Icons.code_rounded,
      'Favor reliable access to development tools.',
    ),
    _ActivityOption(
      'Browsing',
      'Balanced · Data efficient',
      Icons.public_rounded,
      'Use a balanced profile for everyday browsing.',
    ),
    _ActivityOption(
      'Travel',
      'Roaming · Stability',
      Icons.flight_takeoff_rounded,
      'Favor predictable connectivity while moving.',
    ),
    _ActivityOption(
      'Custom',
      'Your saved network-profile priorities',
      Icons.tune_rounded,
      'Use priorities from a custom network profile.',
    ),
  ];

  late String _activity;
  late bool _lowLatency;
  late bool _stability;
  late bool _backgroundChecks;
  late bool _adaptive;
  bool _saving = false;
  bool _evaluatingPriorities = false;
  String? _priorityMessage;
  String? _priorityReport;
  String? _syncNotice;
  StreamSubscription<ConnectivityPreferences>? _preferencesSubscription;

  final ConnectivityPreferencesService _preferencesService =
      ConnectivityPreferencesService();

  bool _loadingPreferences = true;

  @override
  void initState() {
    super.initState();
    _activity = _options.any((o) => o.name == widget.initialActivity)
        ? widget.initialActivity
        : 'Browsing';
    _lowLatency = widget.initialPreferLowLatency;
    _stability = widget.initialPreferStability;
    _backgroundChecks = widget.initialAllowBackgroundChecks;
    _adaptive = widget.initialAdaptiveRecommendations;
    _loadSavedPreferences();
  }

  Future<void> _loadSavedPreferences({bool showLoading = false}) async {
    await _preferencesSubscription?.cancel();
    if (showLoading && mounted) {
      setState(() {
        _loadingPreferences = true;
      });
    }

    _preferencesSubscription = _preferencesService.watch().listen(
      (saved) {
        if (!mounted) return;
        setState(() {
          _activity = saved.activity;
          _lowLatency = saved.preferLowLatency;
          _stability = saved.preferStability;
          _backgroundChecks = saved.allowBackgroundChecks;
          _adaptive = saved.adaptiveRecommendations;
          _loadingPreferences = false;
          _syncNotice = _preferencesService.lastLoadUsedLocalFallback
              ? 'Showing your saved device preferences. Account sync will resume when Firestore owner access is available.'
              : null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _loadingPreferences = false;
          _syncNotice =
              'Showing your saved device preferences. Account sync is temporarily unavailable.';
        });
        debugPrint('Activity preference stream error: $error');
      },
    );
  }

  @override
  void dispose() {
    _preferencesSubscription?.cancel();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _loadingPreferences) {
      return;
    }

    final data = ActivityPreferencesData(
      activity: _activity,
      preferLowLatency: _lowLatency,
      preferStability: _stability,
      allowBackgroundChecks: _backgroundChecks,
      adaptiveRecommendations: _adaptive,
    );

    setState(() => _saving = true);

    try {
      await _preferencesService.save(
        ConnectivityPreferences(
          activity: data.activity,
          preferLowLatency: data.preferLowLatency,
          preferStability: data.preferStability,
          allowBackgroundChecks: data.allowBackgroundChecks,
          adaptiveRecommendations: data.adaptiveRecommendations,
        ),
      );

      await widget.onSave?.call(data);

      if (mounted) {
        dgShowMessage(context, 'Activity preferences saved successfully.');
      }
    } on ConnectivityPreferencesSyncException catch (error) {
      if (mounted) {
        setState(() => _syncNotice = error.message);
        dgShowMessage(
          context,
          'Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.',
        );
      }
    } catch (error) {
      if (mounted) {
        dgShowMessageError(context, 'Could not save preferences: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _evaluatePriorities() async {
    if (_evaluatingPriorities || _saving) return;
    setState(() {
      _evaluatingPriorities = true;
      _priorityMessage = null;
      _priorityReport = null;
    });
    try {
      await _preferencesService.save(
        ConnectivityPreferences(
          activity: _activity,
          preferLowLatency: _lowLatency,
          preferStability: _stability,
          allowBackgroundChecks: _backgroundChecks,
          adaptiveRecommendations: _adaptive,
        ),
      );
      final result = await ConnectivityAdvisorService()
          .recommendCurrentConnection();
      if (!mounted) return;
      setState(() {
        _priorityMessage = result.toUserMessage('evaluate my connection');
        _priorityReport = result.toReport();
      });
    } on ConnectivityPreferencesSyncException catch (error) {
      if (mounted) setState(() => _syncNotice = error.message);
      // The service cached the preference locally; still run device probes.
      try {
        final result = await ConnectivityAdvisorService()
            .recommendCurrentConnection();
        if (mounted) {
          setState(() {
            _priorityMessage = result.toUserMessage('evaluate my connection');
            _priorityReport = result.toReport();
          });
        }
      } catch (probeError) {
        if (mounted) {
          setState(
            () => _priorityMessage =
                'Saved locally, but the connection test could not finish: $probeError',
          );
        }
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _priorityMessage = 'Could not evaluate these priorities: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _evaluatingPriorities = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingPreferences) {
      return DgPageScaffold(
        title: DgUiText.translate(context, 'Activity Preferences'),
        child: const Center(child: SpinKitChasingDots(
          color: deepBlue,
          size: 20,
        ),),
      );
    }

    return DgPageScaffold(
      title: DgUiText.translate(context, 'Activity Preferences'),
      child: ListView(
        children: [
          const Gap(8),
          const DgPanel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.tune_rounded, color: DgColors.blue, size: 28),
                Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DgText(
                        'Choose your activity',
                        style: TextStyle(
                          color: DgColors.deepBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Gap(5),
                      DgText(
                        'Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.',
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
                  height: 1.35,
                ),
              ),
            ),
          const DgSectionHeading('Activity profile'),
          ..._options.map(_buildOption),
          const DgSectionHeading('Connection priorities'),
          DgPanel(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
            child: Column(
              children: [
                _PreferenceSwitch(
                  icon: Icons.speed_rounded,
                  title: DgUiText.translate(context, 'Prefer low latency'),
                  subtitle: DgUiText.translate(
                    context,
                    'Give response time higher weight',
                  ),
                  value: _lowLatency,
                  onChanged: (v) => setState(() => _lowLatency = v),
                ),
                const Divider(height: 1, color: deepBlue),
                _PreferenceSwitch(
                  icon: Icons.shield_moon_outlined,
                  title: DgUiText.translate(context, 'Prefer stability'),
                  subtitle: DgUiText.translate(
                    context,
                    'Give consistency and low loss higher weight',
                  ),
                  value: _stability,
                  onChanged: (v) => setState(() => _stability = v),
                ),
                const Divider(height: 1, color: deepBlue),
                _PreferenceSwitch(
                  icon: Icons.auto_awesome_rounded,
                  title: DgUiText.translate(
                    context,
                    'Adaptive recommendations',
                  ),
                  subtitle: DgUiText.translate(
                    context,
                    'Allow suggestions to reflect this profile',
                  ),
                  value: _adaptive,
                  onChanged: (v) => setState(() => _adaptive = v),
                ),
                const Divider(height: 1, color: deepBlue),
                _PreferenceSwitch(
                  icon: Icons.sync_rounded,
                  title: DgUiText.translate(context, 'Background checks'),
                  subtitle: DgUiText.translate(
                    context,
                    'Permit non-essential periodic checks',
                  ),
                  value: _backgroundChecks,
                  onChanged: (v) => setState(() => _backgroundChecks = v),
                ),
              ],
            ),
          ),
          const Gap(12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: deepBlue, // Text and icon color
              side: const BorderSide(
                color: deepBlue, // Outline color
                width: 1.5,
              ),
            ),
            onPressed: _evaluatingPriorities || _saving
                ? null
                : _evaluatePriorities,
            icon: _evaluatingPriorities
                ? SpinKitChasingDots(
                  color: deepBlue,
                  size: 30,
                )
                : const Icon(Icons.analytics_outlined),
            label: DgText(
              _evaluatingPriorities
                  ? 'Testing current priorities…'
                  : 'Test connection priorities',
            ),
          ),
          if (_priorityMessage != null) ...[
            const Gap(10),
            DgPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DgText(
                    _priorityMessage!,
                    style: const TextStyle(
                      color: DgColors.deepBlue,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  if (_priorityReport != null) ...[
                    const Gap(8),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const DgText(
                        'Measurement details',
                        style: TextStyle(
                          color: DgColors.blue,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: DgSelectableText(
                            _priorityReport!,
                            style: const TextStyle(
                              color: DgColors.mutedBlue,
                              fontSize: 10,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const Gap(10),
          DgPrimaryButton(
            label: DgUiText.translate(context, 'Save preferences'),
            icon: Icons.check_rounded,
            isLoading: _saving,
            onPressed: _save,
          ),
          const Gap(8),
          const DgText(
            'Your preferences decide which server is recommended. When Auto-connect is on, DēGlitch also connects to that server.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DgColors.mutedBlue,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(_ActivityOption option) {
    final selected = _activity == option.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: selected ? const Color(0xFFE9F5FF) : Colors.white,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () => setState(() => _activity = option.name),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: selected ? DgColors.blue : DgColors.line,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: selected ? DgColors.blue : DgColors.paleBlue,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    option.icon,
                    color: selected ? Colors.white : DgColors.blue,
                    size: 23,
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DgText(
                        option.name,
                        style: const TextStyle(
                          color: DgColors.deepBlue,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const Gap(3),
                      DgText(
                        option.subtitle,
                        style: const TextStyle(
                          color: DgColors.mutedBlue,
                          fontSize: 12,
                        ),
                      ),
                      if (selected) ...[
                        const Gap(5),
                        DgText(
                          option.hint,
                          style: const TextStyle(
                            color: DgColors.deepBlue,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? DgColors.blue : DgColors.mutedBlue,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreferenceSwitch extends StatelessWidget {
  const _PreferenceSwitch({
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
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Icon(icon, color: DgColors.blue, size: 23),
        const Gap(10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DgText(
                title,
                style: const TextStyle(
                  color: DgColors.deepBlue,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Gap(2),
              DgText(
                subtitle,
                style: const TextStyle(
                  color: DgColors.mutedBlue,
                  fontSize: 11,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeColor: DgColors.blue,
        ),
      ],
    ),
  );
}
