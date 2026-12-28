import 'dart:async';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:de_glitch/screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/network_profile_service.dart';
import '../../../../services/connectivity_preferences_service.dart';

@immutable
class DgNetworkProfile {
  const DgNetworkProfile({
    required this.id,
    required this.name,
    required this.description,
    required this.activity,
    required this.networkType,
    required this.icon,
    this.isDefault = false,
    this.lastUsedAt,
  });

  final String id;
  final String name;
  final String description;
  final String activity;
  final String networkType;
  final IconData icon;
  final bool isDefault;
  final DateTime? lastUsedAt;

  DgNetworkProfile copyWith({
    String? name,
    String? description,
    String? activity,
    String? networkType,
    IconData? icon,
    bool? isDefault,
    DateTime? lastUsedAt,
  }) => DgNetworkProfile(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    activity: activity ?? this.activity,
    networkType: networkType ?? this.networkType,
    icon: icon ?? this.icon,
    isDefault: isDefault ?? this.isDefault,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );
}

/// Manage named connection preference profiles. Profiles store preferences only;
/// applying one does not create or select a real endpoint unless callbacks do so.
class EndUserMobileNetworkProfiles extends StatefulWidget {
  const EndUserMobileNetworkProfiles({
    super.key,
    this.profiles,
    this.onProfilesChanged,
    this.onProfileSelected,
  });

  final List<DgNetworkProfile>? profiles;
  final ValueChanged<List<DgNetworkProfile>>? onProfilesChanged;
  final ValueChanged<DgNetworkProfile>? onProfileSelected;

  @override
  State<EndUserMobileNetworkProfiles> createState() =>
      _EndUserMobileNetworkProfilesState();
}

class _EndUserMobileNetworkProfilesState
    extends State<EndUserMobileNetworkProfiles> {
  late List<DgNetworkProfile> _profiles;
  String? _activeId;
  bool _isPreview = true;
  bool _seedAttempted = false;
  bool _working = false;
  bool _restoredSelection = false;
  String? _syncNotice;
  StreamSubscription<List<SavedNetworkProfile>>? _profilesSubscription;
  final NetworkProfileService _profileService = NetworkProfileService.instance;

  @override
  void initState() {
    super.initState();
    _isPreview = widget.profiles == null;
    _profiles = List<DgNetworkProfile>.of(
      widget.profiles ?? _previewProfiles(),
    );
    _activeId = _profiles.isEmpty
        ? null
        : _profiles
              .firstWhere((p) => p.isDefault, orElse: () => _profiles.first)
              .id;
    if (widget.profiles == null) {
      _subscribeToSavedProfiles();
    } else {
      _restoredSelection = true;
    }
  }

  void _subscribeToSavedProfiles() {
    _profilesSubscription?.cancel();
    _profilesSubscription = _profileService.watch().listen(
      (savedProfiles) async {
        if (!mounted) return;
        if (savedProfiles.isEmpty && !_seedAttempted) {
          _seedAttempted = true;
          _seedStarterProfiles();
          return;
        }
        final mapped = savedProfiles
            .map(
              (profile) => DgNetworkProfile(
                id: profile.id,
                name: profile.name,
                description: profile.description,
                activity: profile.activity,
                networkType: profile.networkType,
                icon: profile.icon,
                isDefault: profile.isDefault,
                lastUsedAt: profile.lastUsedAt,
              ),
            )
            .toList();
        final persistedId = _restoredSelection
            ? null
            : await _profileService.loadSelectedProfileId();
        if (!mounted) return;
        final mostRecentlyUsed = mapped
            .where((profile) => profile.lastUsedAt != null)
            .toList()
          ..sort((a, b) => b.lastUsedAt!.compareTo(a.lastUsedAt!));
        setState(() {
          _profiles = mapped;
          _isPreview = false;
          if (!_restoredSelection) {
            _activeId = mapped.any((profile) => profile.id == persistedId)
                ? persistedId
                : mostRecentlyUsed.isNotEmpty
                    ? mostRecentlyUsed.first.id
                    : mapped.isEmpty
                        ? null
                        : mapped
                              .firstWhere(
                                (profile) => profile.isDefault,
                                orElse: () => mapped.first,
                              )
                              .id;
            _restoredSelection = true;
          } else if (!_profiles.any((p) => p.id == _activeId)) {
            _activeId = _profiles.isEmpty
                ? null
                : _profiles
                      .firstWhere(
                        (p) => p.isDefault,
                        orElse: () => _profiles.first,
                      )
                      .id;
          }
          _syncNotice = null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(
          () => _syncNotice =
              'Your saved profiles are not syncing right now. The screen remains available on this device.',
        );
        debugPrint('Network profile stream error: $error');
        dgShowMessageError(
          context,
          'Unable to sync saved network profiles. Showing the profiles saved on this device.',
        );
      },
    );
  }

  Future<void> _seedStarterProfiles() async {
    final defaults = _previewProfiles()
        .map(
          (p) => SavedNetworkProfile(
            id: p.id,
            name: p.name,
            activity: p.activity,
            description: p.description,
            networkType: p.networkType,
            icon: p.icon,
            isDefault: p.isDefault,
          ),
        )
        .toList();
    try {
      await _profileService.saveStarterProfiles(defaults);
    } catch (error) {
      if (mounted) {
        setState(
          () => _syncNotice =
              'Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.',
        );
      }
      debugPrint('Could not seed network profiles: $error');
      dgShowMessageError(
        context,
        'Unable to sync saved network profiles. Showing the profiles saved on this device.',
      );
    }
    final selectedId = await _profileService.loadSelectedProfileId();
    if (mounted) {
      setState(() {
        _profiles = _previewProfiles();
        _isPreview = false;
        _activeId = _profiles.any((profile) => profile.id == selectedId)
            ? selectedId
            : _profiles.first.id;
        _restoredSelection = true;
      });
    }
  }

  @override
  void dispose() {
    _profilesSubscription?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant EndUserMobileNetworkProfiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profiles != oldWidget.profiles && widget.profiles != null) {
      _isPreview = false;
      _profiles = List<DgNetworkProfile>.of(widget.profiles!);
      _restoredSelection = true;
      if (!_profiles.any((p) => p.id == _activeId)) {
        _activeId = _profiles.isEmpty ? null : _profiles.first.id;
      }
    }
  }

  List<DgNetworkProfile> _previewProfiles() => const [
    DgNetworkProfile(
      id: 'home',
      name: 'Home',
      description: 'Wi-Fi · Performance',
      activity: 'Browsing',
      networkType: 'Wi-Fi',
      icon: Icons.home_rounded,
      isDefault: true,
    ),
    DgNetworkProfile(
      id: 'university',
      name: 'University',
      description: 'Campus Wi-Fi · Reliability',
      activity: 'Studying',
      networkType: 'Wi-Fi',
      icon: Icons.school_rounded,
    ),
    DgNetworkProfile(
      id: 'mobile',
      name: 'Mobile Data',
      description: '3G/4G/5G · Data efficient',
      activity: 'Browsing',
      networkType: 'Mobile data',
      icon: Icons.signal_cellular_alt_rounded,
    ),
    DgNetworkProfile(
      id: 'travel',
      name: 'Travel',
      description: 'Roaming · Stability',
      activity: 'Travel',
      networkType: 'Any available',
      icon: Icons.flight_takeoff_rounded,
    ),
    DgNetworkProfile(
      id: 'gaming',
      name: 'Gaming',
      description: 'Low latency · High performance',
      activity: 'Gaming',
      networkType: 'Any available',
      icon: Icons.sports_esports_rounded,
    ),
  ];

  void _notifyChanged() =>
      widget.onProfilesChanged?.call(List.unmodifiable(_profiles));

  // Profile names/descriptions entered by the user remain private, editable
  // content. Only the fixed starter names, fixed descriptions and controlled
  // activity/network enums are localized.
  static const Set<String> _profileOptionLabels = <String>{
    'Gaming',
    'Video Call',
    'Streaming',
    'Studying',
    'Development',
    'Browsing',
    'Travel',
    'Custom',
    'Wi-Fi',
    'Mobile data',
    'Any available',
  };

  static const Map<String, String> _starterProfileNames = <String, String>{
    'home': 'Home',
    'university': 'University',
    'mobile': 'Mobile Data',
    'travel': 'Travel',
    'gaming': 'Gaming',
  };

  static const Set<String> _starterDescriptions = <String>{
    'Wi-Fi · Performance',
    'Campus Wi-Fi · Reliability',
    '3G/4G/5G · Data efficient',
    'Roaming · Stability',
    'Low latency · High performance',
  };

  String _displayProfileName(BuildContext context, DgNetworkProfile profile) {
    final starterName = _starterProfileNames[profile.id];
    if (starterName != null && profile.name == starterName) {
      return DgUiText.translate(context, starterName);
    }
    return profile.name;
  }

  String _displayProfileOption(BuildContext context, String value) {
    if (!_profileOptionLabels.contains(value)) return value;
    return DgUiText.translate(context, value);
  }

  String _displayProfileDescription(
    BuildContext context,
    DgNetworkProfile profile,
  ) {
    final isGeneratedPreset =
        profile.description == '${profile.networkType} · ${profile.activity}';
    if (isGeneratedPreset) {
      final network = _displayProfileOption(context, profile.networkType);
      final activity = _displayProfileOption(context, profile.activity);
      return '$network · $activity';
    }
    if (_starterDescriptions.contains(profile.description)) {
      return DgUiText.translate(context, profile.description);
    }
    // Custom descriptions are user-entered content and are intentionally not
    // sent to external translation providers.
    return profile.description;
  }

  Future<void> _createOrEdit({DgNetworkProfile? profile}) async {
    // The editor owns its controllers. Flutter keeps the modal subtree mounted
    // while the bottom-sheet reverse animation runs, so the controllers must
    // not be disposed when showModalBottomSheet's result future first completes.
    final result = await showModalBottomSheet<DgNetworkProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NetworkProfileEditorSheet(profile: profile),
    );
    if (result == null || !mounted) return;

    setState(() {
      final index = _profiles.indexWhere((p) => p.id == result.id);
      if (index >= 0) {
        _profiles[index] = result;
      } else {
        _profiles.add(result);
      }
    });
    _notifyChanged();
    try {
      setState(() => _working = true);
      await _profileService.save(
        id: result.id,
        name: result.name,
        description: result.description,
        activity: result.activity,
        networkType: result.networkType,
        icon: result.icon,
        makeDefault: result.isDefault || _profiles.length == 1,
      );
      if (mounted) {
        dgShowMessage(
          context,
          profile == null
              ? 'Network profile created.'
              : 'Network profile updated.',
        );
      }
    } on NetworkProfileSyncException catch (error) {
      if (mounted) {
        setState(
          () => _syncNotice =
              'Profile saved on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
        dgShowMessage(
          context,
          'Profile saved on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
      }
      debugPrint('Network profile Firestore sync failure: $error');
    } catch (error) {
      if (mounted) {
        dgShowMessageError(
          context,
          'Could not save this profile. Check the profile details and try again.',
        );
      }
      debugPrint('Network profile local save failure: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _delete(DgNetworkProfile profile) async {
    if (profile.isDefault && _profiles.length > 1) {
      dgShowMessage(
        context,
        'Choose another default profile before deleting this one.',
      );
      return;
    }

    AwesomeDialog(
      context: context,
      dialogType: DialogType.warning,
      animType: AnimType.topSlide,
      showCloseIcon: true,
      title: DgUiText.translate(context, 'Delete profile?'),
      dialogBorderRadius: BorderRadius.circular(20),
      dialogBackgroundColor: background,
      dismissOnBackKeyPress: true,
      dismissOnTouchOutside: true,
      desc: DgUiText.translate(
        context,
        'Remove “${profile.name}” from the saved profile list?',
      ),
      btnCancelText: DgUiText.translate(context, 'Cancel'),
      btnCancelOnPress: () {},
      btnOkText: DgUiText.translate(context, 'Delete'),
      btnOkColor: red,
      btnCancelColor: deepBlue,
      btnOkOnPress: () async {
        if (!mounted) return;

        setState(() => _working = true);

        try {
          await _profileService.delete(profile.id);

          if (!mounted) return;

          setState(() {
            _profiles.removeWhere((p) => p.id == profile.id);

            if (_activeId == profile.id) {
              _activeId = _profiles.isEmpty ? null : _profiles.first.id;
            }
          });

          _notifyChanged();

          dgShowMessage(context, 'Network profile deleted successfully.');
        } catch (error) {
          debugPrint('Network profile delete error: $error');

          if (mounted) {
            dgShowMessageError(
              context,
              'Could not delete the network profile. Please try again.',
            );
          }
        } finally {
          if (mounted) {
            setState(() => _working = false);
          }
        }
      },
    ).show();
  }

  Future<void> _makeDefault(DgNetworkProfile profile) async {
    setState(() {
      _working = true;
    });
    try {
      await _profileService.setDefault(profile.id);
      if (mounted) {
        dgShowMessage(context, 'Default profile updated.');
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _syncNotice =
              'Default profile saved locally; Firestore sync needs updated owner rules.',
        );
      }
      debugPrint('Network profile default error: $error');
      dgShowMessageError(
        context,
        'Default profile updated on this device. Cloud sync is unavailable until Firestore owner rules are configured.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _profiles = _profiles
              .map((p) => p.copyWith(isDefault: p.id == profile.id))
              .toList();
          _working = false;
        });
      }
    }
    _notifyChanged();
  }

  Future<void> _apply(DgNetworkProfile profile) async {
    setState(() {
      _activeId = profile.id;
      _working = true;
    });
    try {
      await _profileService.apply(
        SavedNetworkProfile(
          id: profile.id,
          name: profile.name,
          activity: profile.activity,
          description: profile.description,
          networkType: profile.networkType,
          icon: profile.icon,
          isDefault: profile.isDefault,
        ),
      );
      widget.onProfileSelected?.call(profile);
      if (mounted) {
        dgShowMessage(
          context,
          'Selected profile applied to your activity preferences.',
        );
      }
    } on ConnectivityPreferencesSyncException catch (error) {
      // The preference service saves locally before attempting Firestore.
      // Treat a cloud-only failure as a successful local profile application.
      widget.onProfileSelected?.call(profile);
      if (mounted) {
        dgShowMessage(
          context,
          'Profile applied on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
      }
      debugPrint(
        'Network profile applied locally; cloud sync unavailable: $error',
      );
    } catch (error) {
      if (mounted) {
        dgShowMessageError(
          context,
          'Could not apply this profile. Please try again.',
        );
      }
      debugPrint('Network profile apply error: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _useSelected() {
    DgNetworkProfile? selected;
    for (final profile in _profiles) {
      if (profile.id == _activeId) {
        selected = profile;
        break;
      }
    }
    if (selected != null) _apply(selected);
  }

  @override
  Widget build(BuildContext context) => DgPageScaffold(
    title: DgUiText.translate(context, 'Network Profiles'),
    actions: [
      IconButton(
        tooltip: DgUiText.translate(context, 'Add profile'),
        onPressed: _working ? null : () => _createOrEdit(),
        icon: const Icon(Icons.add_rounded, color: DgColors.deepBlue),
      ),
    ],
    child: Column(
      children: [
        const Gap(8),
        DgPanel(
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: DgColors.paleBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.settings_ethernet_rounded,
                  color: DgColors.blue,
                  size: 25,
                ),
              ),
              const Gap(12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      'Connection profiles',
                      style: TextStyle(
                        color: DgColors.deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Gap(4),
                    DgText(
                      'Save preference presets for different places and activities.',
                      style: TextStyle(
                        color: DgColors.mutedBlue,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              DgStatusPill(
                '${_profiles.length} ${DgUiText.translate(context, 'profiles')}',
                color: DgColors.blue,
              ),
            ],
          ),
        ),
        if (_syncNotice != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: DgText(
                _syncNotice!,
                style: const TextStyle(
                  color: DgColors.mutedBlue,
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
          ),
        if (_working)
          const LinearProgressIndicator(minHeight: 2, backgroundColor: grey,
              valueColor: AlwaysStoppedAnimation<Color>(
                Color(0xFF06468E),
              ),),
        if (_isPreview)
          const Padding(
            padding: EdgeInsets.only(top: 9),
            child: Align(
              alignment: Alignment.centerLeft,
              child: DgText(
                'Starter suggestions · saved to your DēGlitch account when available',
                style: TextStyle(color: DgColors.mutedBlue, fontSize: 11),
              ),
            ),
          ),
        const DgSectionHeading(
          'Saved profiles',
          trailing: DgText(
            'Tap to select',
            style: TextStyle(color: DgColors.mutedBlue, fontSize: 11),
          ),
        ),
        Expanded(
          child: _profiles.isEmpty
              ? DgEmptyState(
                  icon: Icons.layers_clear_rounded,
                  title: DgUiText.translate(context, 'No profiles yet'),
                  message:
                      'Create a profile to save your preferred activity and network settings.',
                  action: DgOutlineButton(
                    label: DgUiText.translate(context, 'Create profile'),
                    icon: Icons.add_rounded,
                    onPressed: _working ? null : () => _createOrEdit(),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 14),
                  itemCount: _profiles.length,
                  separatorBuilder: (_, __) => const Gap(10),
                  itemBuilder: (context, index) {
                    final profile = _profiles[index];
                    final active = profile.id == _activeId;
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: active ? DgColors.blue : DgColors.line,
                          width: active ? 1.4 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => _apply(profile),
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.all(13),
                              child: Row(
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: active
                                          ? DgColors.blue
                                          : DgColors.paleBlue,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      profile.icon,
                                      color: active
                                          ? Colors.white
                                          : DgColors.blue,
                                      size: 24,
                                    ),
                                  ),
                                  const Gap(12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                _displayProfileName(
                                                  context,
                                                  profile,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: DgColors.deepBlue,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            if (profile.isDefault) ...[
                                              const Gap(7),
                                              const DgStatusPill(
                                                'DEFAULT',
                                                color: DgColors.green,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const Gap(4),
                                        Text(
                                          _displayProfileDescription(
                                            context,
                                            profile,
                                          ),
                                          style: const TextStyle(
                                            color: DgColors.mutedBlue,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const Gap(4),
                                        DgText(
                                          '${_displayProfileOption(context, profile.activity)} · ${_displayProfileOption(context, profile.networkType)}',
                                          style: const TextStyle(
                                            color: DgColors.deepBlue,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    active
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: active
                                        ? DgColors.blue
                                        : DgColors.mutedBlue,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 1, color: DgColors.line),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Row(
                              children: [
                                TextButton.icon(
                                  onPressed: () => _makeDefault(profile),
                                  style: TextButton.styleFrom(
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(
                                    Icons.push_pin_outlined,
                                    size: 16,
                                  ),
                                  label: const DgText(
                                    'Set default',
                                    style: TextStyle(
                                      fontSize: 9,
                                      overflow: TextOverflow.clip,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: DgUiText.translate(
                                    context,
                                    'Edit profile',
                                  ),
                                  onPressed: () =>
                                      _createOrEdit(profile: profile),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                    color: DgColors.mutedBlue,
                                  ),
                                ),
                                IconButton(
                                  tooltip: DgUiText.translate(
                                    context,
                                    'Delete profile',
                                  ),
                                  onPressed: () => _delete(profile),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: DgColors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        DgPrimaryButton(
          label: DgUiText.translate(context, 'Use selected profile'),
          icon: Icons.check_rounded,
          onPressed: _activeId == null ? null : _useSelected,
        ),
        const Gap(4),
      ],
    ),
  );
}

/// Stateful owner for the create/edit sheet.
///
/// Its controllers stay alive for the complete modal route lifecycle,
/// including the reverse transition after the sheet is dismissed.
class _NetworkProfileEditorSheet extends StatefulWidget {
  const _NetworkProfileEditorSheet({this.profile});

  final DgNetworkProfile? profile;

  @override
  State<_NetworkProfileEditorSheet> createState() =>
      _NetworkProfileEditorSheetState();
}

class _NetworkProfileEditorSheetState
    extends State<_NetworkProfileEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late String _activity;
  late String _networkType;
  late IconData _icon;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    _descriptionController = TextEditingController(
      text: profile?.description ?? '',
    );
    _activity = profile?.activity ?? 'Browsing';
    _networkType = profile?.networkType ?? 'Any available';
    _icon = profile?.icon ?? Icons.tune_rounded;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_nameController.text.trim().isEmpty) {
      dgShowMessage(context, 'Enter a profile name.');
      return;
    }

    final profile = widget.profile;
    Navigator.of(context).pop(
      DgNetworkProfile(
        id: profile?.id ?? 'custom-${DateTime.now().microsecondsSinceEpoch}',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? '$_networkType · $_activity'
            : _descriptionController.text.trim(),
        activity: _activity,
        networkType: _networkType,
        icon: _icon,
        isDefault: profile?.isDefault ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.profile != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DgColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const Gap(18),
                DgText(
                  isEditing ? 'Edit network profile' : 'Create network profile',
                  style: const TextStyle(
                    color: DgColors.deepBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(16),
                _ProfileInput(
                  controller: _nameController,
                  label: 'Profile name',
                  maxLength: 80,
                ),
                const Gap(12),
                _ProfileInput(
                  controller: _descriptionController,
                  label: 'Short description',
                  maxLength: 240,
                ),
                const Gap(12),
                _ProfileDropdown<String>(
                  label: 'Activity',
                  value: _activity,
                  values: const [
                    'Gaming',
                    'Video Call',
                    'Streaming',
                    'Studying',
                    'Development',
                    'Browsing',
                    'Travel',
                    'Custom',
                  ],
                  onChanged: (value) => setState(() => _activity = value),
                ),
                const Gap(12),
                _ProfileDropdown<String>(
                  label: 'Network preference',
                  value: _networkType,
                  values: const ['Any available', 'Wi-Fi', 'Mobile data'],
                  onChanged: (value) => setState(() => _networkType = value),
                ),
                const Gap(18),
                DgPrimaryButton(
                  label: isEditing ? 'Save profile' : 'Create profile',
                  icon: Icons.check_rounded,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileInput extends StatelessWidget {
  const _ProfileInput({
    required this.controller,
    required this.label,
    this.maxLength,
  });
  final TextEditingController controller;
  final String label;
  final int? maxLength;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: MediaQuery.of(context).size.width / 1.02,
    child: TextField(
      controller: controller,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: DgUiText.translate(context, label),
        filled: true,
        labelStyle: GoogleFonts.openSans(
          textStyle: TextStyle(
            color: deepBlue,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        fillColor: Colors.white,
        hintStyle: GoogleFonts.openSans(
          textStyle: TextStyle(color: deepBlue, fontWeight: FontWeight.bold),
        ),
        focusColor: deepBlue,
        helperStyle: GoogleFonts.openSans(
          textStyle: TextStyle(color: deepBlue, fontWeight: FontWeight.bold),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DgColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DgColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: DgColors.blue, width: 1.5),
        ),
      ),
    ),
  );
}

class _ProfileDropdown<T> extends StatelessWidget {
  const _ProfileDropdown({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });
  final String label;
  final T value;
  final List<T> values;
  final ValueChanged<T> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: DgColors.page,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: DgColors.line),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        isExpanded: true,
        value: value,
        hint: DgText(label),
        items: values
            .map(
              (v) => DropdownMenuItem<T>(
                value: v,
                child: DgText('$v', style: const TextStyle(fontSize: 13)),
              ),
            )
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    ),
  );
}
