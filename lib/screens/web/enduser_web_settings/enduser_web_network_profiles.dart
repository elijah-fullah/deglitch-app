import 'dart:async';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:de_glitch/screens/web/enduser_web_settings/enduser_web_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/network_profile_service.dart';
import '../../../services/connectivity_preferences_service.dart';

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
class EndUserWebNetworkProfiles extends StatefulWidget {
  const EndUserWebNetworkProfiles({
    super.key,
    this.profiles,
    this.onProfilesChanged,
    this.onProfileSelected,
  });

  final List<DgNetworkProfile>? profiles;
  final ValueChanged<List<DgNetworkProfile>>? onProfilesChanged;
  final ValueChanged<DgNetworkProfile>? onProfileSelected;

  @override
  State<EndUserWebNetworkProfiles> createState() =>
      _EndUserWebNetworkProfilesState();
}

class _EndUserWebNetworkProfilesState
    extends State<EndUserWebNetworkProfiles> {
  late List<DgNetworkProfile> _profiles;
  String? _activeId;
  bool _isPreview = true;
  bool _seedAttempted = false;
  bool _working = false;
  bool _restoredSelection = false;
  String? _syncNotice;
  static const _deep = Color(0xFF14275B);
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
        final visibleProfiles = _mergeStarterProfiles(mapped);
        final persistedId = _restoredSelection
            ? null
            : await _profileService.loadSelectedProfileId();
        if (!mounted) return;
        final mostRecentlyUsed = visibleProfiles
            .where((profile) => profile.lastUsedAt != null)
            .toList()
          ..sort((a, b) => b.lastUsedAt!.compareTo(a.lastUsedAt!));
        setState(() {
          _profiles = visibleProfiles;
          _isPreview = false;
          if (!_restoredSelection) {
            _activeId = visibleProfiles.any(
                  (profile) => profile.id == persistedId,
            )
                ? persistedId
                : mostRecentlyUsed.isNotEmpty
                ? mostRecentlyUsed.first.id
                : visibleProfiles
                .firstWhere(
                  (profile) => profile.isDefault,
              orElse: () => visibleProfiles.first,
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
        webDgShowMessageError(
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
      if (mounted)
        setState(
          () => _syncNotice =
              'Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.',
        );
      debugPrint('Could not seed network profiles: $error');
      webDgShowMessageError(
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
  void didUpdateWidget(covariant EndUserWebNetworkProfiles oldWidget) {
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

  List<DgNetworkProfile> _mergeStarterProfiles(
      List<DgNetworkProfile> savedProfiles,
      ) {
    final starters = _previewProfiles();
    final starterIds = starters.map((p) => p.id).toSet();

    final savedById = {
      for (final profile in savedProfiles) profile.id: profile,
    };

    final mergedStarters = starters.map((starter) {
      final saved = savedById.remove(starter.id);

      if (saved == null) return starter;

      final savedName = saved.name.trim();
      final savedDescription = saved.description.trim();

      return saved.copyWith(
        name: savedName.isEmpty || savedName == 'My profile'
            ? starter.name
            : saved.name,
        description: savedDescription.isEmpty
            ? starter.description
            : saved.description,
        icon: saved.icon == Icons.tune_rounded
            ? starter.icon
            : saved.icon,
      );
    }).toList();

    return [
      ...mergedStarters,
      ...savedProfiles.where(
            (profile) => !starterIds.contains(profile.id),
      ),
    ];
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
    DgNetworkProfile(
      id: 'streaming',
      name: 'Streaming',
      description: 'Video · Stable playback',
      activity: 'Streaming',
      networkType: 'Any available',
      icon: Icons.play_circle_outline_rounded,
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
    'streaming': 'Streaming',
  };

  static const Set<String> _starterDescriptions = <String>{
    'Wi-Fi · Performance',
    'Campus Wi-Fi · Reliability',
    '3G/4G/5G · Data efficient',
    'Roaming · Stability',
    'Low latency · High performance',
    'Video · Stable playback',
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
    final result = await showDialog<DgNetworkProfile>(
      context: context,
      barrierColor: const Color(0x990D1B36),
      builder: (_) => _NetworkProfileEditorDialog(profile: profile),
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
      if (mounted)
        webDgShowMessage(
          context,
          profile == null
              ? 'Network profile created.'
              : 'Network profile updated.',
        );
    } on NetworkProfileSyncException catch (error) {
      if (mounted) {
        setState(
          () => _syncNotice =
              'Profile saved on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
        webDgShowMessage(
          context,
          'Profile saved on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
      }
      debugPrint('Network profile Firestore sync failure: $error');
    } catch (error) {
      if (mounted) {
        webDgShowMessageError(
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
      webDgShowMessage(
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

          webDgShowMessage(context, 'Network profile deleted successfully.');
        } catch (error) {
          debugPrint('Network profile delete error: $error');

          if (mounted) {
            webDgShowMessageError(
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
        webDgShowMessage(context, 'Default profile updated.');
      }
    } catch (error) {
      if (mounted)
        setState(
          () => _syncNotice =
              'Default profile saved locally; Firestore sync needs updated owner rules.',
        );
      debugPrint('Network profile default error: $error');
      webDgShowMessageError(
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
        webDgShowMessage(
          context,
          'Selected profile applied to your activity preferences.',
        );
      }
    } on ConnectivityPreferencesSyncException catch (error) {
      // The preference service saves locally before attempting Firestore.
      // Treat a cloud-only failure as a successful local profile application.
      widget.onProfileSelected?.call(profile);
      if (mounted) {
        webDgShowMessage(
          context,
          'Profile applied on this device. Cloud sync is unavailable until the Firestore owner rules are configured.',
        );
      }
      debugPrint(
        'Network profile applied locally; cloud sync unavailable: $error',
      );
    } catch (error) {
      if (mounted) {
        webDgShowMessageError(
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

  Widget _buildWebProfileCard(BuildContext context, DgNetworkProfile profile) {
    final active = profile.id == _activeId;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active ? WebDgColors.blue : WebDgColors.line,
          width: active ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x071B477C),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _apply(profile),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: active ? WebDgColors.blue : WebDgColors.paleBlue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        profile.icon,
                        color: active ? Colors.white : WebDgColors.blue,
                        size: 24,
                      ),
                    ),
                    const Gap(13),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                _displayProfileName(context, profile),
                                style: const TextStyle(
                                  color: WebDgColors.deepBlue,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (profile.isDefault)
                                const WebDgStatusPill(
                                  'DEFAULT',
                                  color: WebDgColors.green,
                                ),
                            ],
                          ),
                          const Gap(5),
                          Text(
                            _displayProfileDescription(context, profile),
                            style: const TextStyle(
                              color: WebDgColors.mutedBlue,
                              fontSize: 12,
                            ),
                          ),
                          const Gap(5),
                          DgText(
                            '${_displayProfileOption(context, profile.activity)} · ${_displayProfileOption(context, profile.networkType)}',
                            style: const TextStyle(
                              color: WebDgColors.deepBlue,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(8),
                    Icon(
                      active
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: active ? WebDgColors.blue : WebDgColors.mutedBlue,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: WebDgColors.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () => _makeDefault(profile),
                  icon: const Icon(Icons.push_pin_outlined, size: 16),
                  label: const DgText('Set default', style: TextStyle(fontSize: 10)),
                  style: TextButton.styleFrom(
                    foregroundColor: WebDgColors.deepBlue,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: DgUiText.translate(context, 'Edit profile'),
                  onPressed: () => _createOrEdit(profile: profile),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: WebDgColors.mutedBlue,
                  ),
                ),
                IconButton(
                  tooltip: DgUiText.translate(context, 'Delete profile'),
                  onPressed: () => _delete(profile),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: WebDgColors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => WebDgPageScaffold(
    showBackButton: false,
    title: DgUiText.translate(context, 'Network Profiles'),
    actions: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: IconButton(
          tooltip: DgUiText.translate(context, 'Add profile'),
          onPressed: _working ? null : () => _createOrEdit(),
          icon: const Icon(Icons.add_rounded, color: WebDgColors.deepBlue),
        ),
      ),
    ],
    child: Column(
      children: [
        const Gap(8),
        WebDgPanel(
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: WebDgColors.paleBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.settings_ethernet_rounded,
                  color: WebDgColors.blue,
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
                        color: WebDgColors.deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Gap(4),
                    DgText(
                      'Save preference presets for different places and activities.',
                      style: TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              WebDgStatusPill(
                '${_profiles.length} ${DgUiText.translate(context, 'profiles')}',
                color: WebDgColors.blue,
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
                  color: WebDgColors.mutedBlue,
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
          ),
        if (_working)
          const LinearProgressIndicator(
            minHeight: 3,
            backgroundColor: grey,
            color: _deep,
          ),
        if (_isPreview)
          const Padding(
            padding: EdgeInsets.only(top: 9),
            child: Align(
              alignment: Alignment.centerLeft,
              child: DgText(
                'Starter suggestions · saved to your DēGlitch account when available',
                style: TextStyle(color: WebDgColors.mutedBlue, fontSize: 11),
              ),
            ),
          ),
        const WebDgSectionHeading(
          'Saved profiles',
          trailing: DgText(
            'Tap to select',
            style: TextStyle(color: WebDgColors.mutedBlue, fontSize: 11),
          ),
        ),
  Expanded(
      child: _profiles.isEmpty
          ? WebDgEmptyState(
        icon: Icons.layers_clear_rounded,
        title: DgUiText.translate(context, 'No profiles yet'),
        message: 'Create a profile to save your preferred activity and network settings.',
        action: WebDgOutlineButton(
          label: DgUiText.translate(context, 'Create profile'),
          icon: Icons.add_rounded,
          onPressed: _working ? null : () => _createOrEdit(),
        ),
      ) : LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 920 ? 2 : 1;
          return GridView.builder(
            padding: const EdgeInsets.only(bottom: 14),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 14,
              mainAxisSpacing: 12,
              mainAxisExtent: 178,
            ),
            itemCount: _profiles.length,
            itemBuilder: (context, index) =>
                _buildWebProfileCard(context, _profiles[index]),
          );
          },
      )
  ),
        WebDgPrimaryButton(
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
  const _NetworkProfileEditorSheet() : profile = null;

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
      webDgShowMessage(context, 'Enter a profile name.');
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
                      color: WebDgColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const Gap(18),
                DgText(
                  isEditing ? 'Edit network profile' : 'Create network profile',
                  style: const TextStyle(
                    color: WebDgColors.deepBlue,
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
                WebDgPrimaryButton(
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
          borderSide: const BorderSide(color: WebDgColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: WebDgColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: WebDgColors.blue, width: 1.5),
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
      color: WebDgColors.page,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: WebDgColors.line),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        hint: DgText(
          label,
          style: TextStyle(color: deepBlue),
        ),
        items: values
            .map(
              (v) => DropdownMenuItem<T>(
            value: v,
            child: DgText(
              '$v',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        )
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
        validator: (selected) =>
        selected == null || selected.toString().trim().isEmpty
            ? DgUiText.translate(context, 'Please select.')
            : null,
        decoration: InputDecoration(
          labelText: DgUiText.translate(context, label),
          labelStyle: TextStyle(color: deepBlue),
          border: InputBorder.none,
        ),
      ),
    ),
  );
}


class _NetworkProfileEditorDialog extends StatefulWidget {
  const _NetworkProfileEditorDialog({this.profile});

  final DgNetworkProfile? profile;

  @override
  State<_NetworkProfileEditorDialog> createState() =>
      _NetworkProfileEditorDialogState();
}

class _NetworkProfileEditorDialogState
    extends State<_NetworkProfileEditorDialog> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _line = Color(0xFFDFE9F5);

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late String _activity;
  late String _networkType;
  late IconData _icon;

  String? _dialogError;

  @override
  void initState() {
    super.initState();

    final profile = widget.profile;

    _nameController = TextEditingController(
      text: profile?.name ?? '',
    );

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

  InputDecoration _fieldDecoration(
      String label, {
        String? hint,
      }) {
    return InputDecoration(
      labelText: DgUiText.translate(context, label),
      hintText: hint == null ? null : DgUiText.translate(context, hint),
      filled: true,
      fillColor: const Color(0xFFF7FAFE),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: _line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _blue,
          width: 1.3,
        ),
      ),
    );
  }

  void _submit() {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _dialogError = 'Enter a profile name.';
      });
      return;
    }

    final profile = widget.profile;

    Navigator.of(context).pop(
      DgNetworkProfile(
        id: profile?.id ??
            'custom-${DateTime.now().microsecondsSinceEpoch}',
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

    final viewport = MediaQuery.sizeOf(context);

    final dialogWidth = (viewport.width - 36)
        .clamp(260.0, 620.0)
        .toDouble();

    final dialogHeight = (viewport.height - 36)
        .clamp(280.0, 660.0)
        .toDouble();

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: _blue,
          secondary: _blue,
        ),
      ),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(18),
        elevation: 0,
        child: Container(
          width: dialogWidth,
          height: dialogHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26182F5B),
                blurRadius: 32,
                offset: Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 16, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF57C9FB),
                            Color(0xFF087CF0),
                          ],
                        ),
                        borderRadius: BorderRadius.all(
                          Radius.circular(12),
                        ),
                      ),
                      child: const Icon(
                        Icons.settings_ethernet_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const Gap(12),
                    Expanded(
                      child: DgText(
                        isEditing
                            ? 'Edit network profile'
                            : 'Create network profile',
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: DgUiText.translate(context, 'Close'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),

              // Description
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DgText(
                    isEditing
                        ? 'Update your connection preferences and profile details.'
                        : 'Create a profile for a specific place, activity or network preference.',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ),
              ),

              const Gap(14),
              const Divider(height: 1, color: _line),

              // Form
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _nameController,
                        maxLength: 80,
                        decoration: _fieldDecoration(
                          'Profile name',
                          hint: 'e.g. Office, Gaming or Home',
                        ),
                      ),

                      const Gap(12),

                      TextField(
                        controller: _descriptionController,
                        maxLength: 240,
                        decoration: _fieldDecoration(
                          'Short description',
                          hint: 'Describe what this profile is for...',
                        ),
                      ),

                      const Gap(12),

                      DropdownButtonFormField<String>(
                        initialValue: _activity,
                        decoration: _fieldDecoration('Activity'),
                        items: const [
                          'Gaming',
                          'Video Call',
                          'Streaming',
                          'Studying',
                          'Development',
                          'Browsing',
                          'Travel',
                          'Custom',
                        ].map((value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: DgText(
                              DgUiText.translate(context, value),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _activity = value;
                              _dialogError = null;
                            });
                          }
                        },
                      ),

                      const Gap(12),

                      DropdownButtonFormField<String>(
                        initialValue: _networkType,
                        decoration: _fieldDecoration(
                          'Network preference',
                        ),
                        items: const [
                          'Any available',
                          'Wi-Fi',
                          'Mobile data',
                        ].map((value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: DgText(
                              DgUiText.translate(context, value),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _networkType = value;
                              _dialogError = null;
                            });
                          }
                        },
                      ),

                      if (_dialogError != null) ...[
                        const Gap(12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F1),
                            border: Border.all(
                              color: const Color(0xFFF3C6C8),
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: DgText(
                            _dialogError!,
                            style: const TextStyle(
                              color: Color(0xFFB84249),
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const Divider(height: 1, color: _line),

              // Footer actions
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Row(
                  children: [
                    const Spacer(),

                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const DgText(
                        'Cancel',
                        style: TextStyle(
                          color: _blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const Gap(8),

                    FilledButton.icon(
                      onPressed: _submit,
                      icon: Icon(
                        isEditing
                            ? Icons.save_rounded
                            : Icons.add_rounded,
                        size: 15,
                      ),
                      label: DgText(
                        isEditing ? 'Save changes' : 'Create profile',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

