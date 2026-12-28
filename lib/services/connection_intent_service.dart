import 'package:flutter/foundation.dart';

import 'connectivity_preferences_service.dart';
import 'network_profile_service.dart';
import 'network_state_probe.dart';

/// What the user needs from a server right now.
class ConnectionIntent {
  const ConnectionIntent({
    required this.activity,
    required this.preferLowLatency,
    required this.preferStability,
    this.networkProfileName,
  });

  final String activity;
  final bool preferLowLatency;
  final bool preferStability;

  /// Set when a saved network profile decided the activity.
  final String? networkProfileName;

  /// Two intents with the same key always rank servers the same way.
  String get key => '$activity|$preferLowLatency|$preferStability';
}

/// Combines Activity Preferences with the saved Network Profiles.
///
/// The activity saved last (directly, or by applying a profile) is used. When
/// the selected profile is for Wi-Fi or mobile data and the device is now on
/// the other one, a saved profile made for the current network takes over.
///
/// Only the device copy is read, so a slow account sync can never delay or
/// block a connection.
class ConnectionIntentService {
  ConnectionIntentService._();

  static final ConnectionIntentService instance = ConnectionIntentService._();

  final NetworkStateProbe _network = const NetworkStateProbe();

  Future<ConnectionIntent> load() async {
    final saved = await ConnectivityPreferencesService.instance.loadCached();
    var activity = saved.activityWasDeclared ? saved.activity : 'Browsing';
    String? profileName;

    try {
      final match = await _profileForCurrentNetwork();
      if (match != null) {
        activity = match.activity;
        profileName = match.name;
      }
    } catch (error) {
      debugPrint('Network profile matching skipped: $error');
    }

    return ConnectionIntent(
      activity: activity,
      preferLowLatency: saved.preferLowLatency,
      preferStability: saved.preferStability,
      networkProfileName: profileName,
    );
  }

  Future<SavedNetworkProfile?> _profileForCurrentNetwork() async {
    final service = NetworkProfileService.instance;
    final profiles = await service.loadCached();
    final selectedId = await service.loadCachedSelectedProfileId();
    final selected = profiles.where((item) => item.id == selectedId).toList();
    if (selected.isEmpty) return null;

    final wanted = selected.first.networkType;
    if (wanted != 'Wi-Fi' && wanted != 'Mobile data') return null;

    final current = switch (await _network.currentKind()) {
      NetworkKind.wifi => 'Wi-Fi',
      NetworkKind.mobile => 'Mobile data',
      NetworkKind.unknown => null,
    };
    if (current == null || current == wanted) return null;

    final matching = profiles
        .where((item) => item.networkType == current)
        .toList();
    if (matching.isEmpty) return null;
    return matching.firstWhere(
      (item) => item.isDefault,
      orElse: () => matching.first,
    );
  }
}
