import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:get/get.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../controllers/auth_controller.dart';
import 'package:go_router/go_router.dart';
import '../../../../model/de_glitch_server.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/more_preferences_service.dart';
import '../../../../services/connection_history_service.dart';
import '../../../../services/wireguard_service.dart';
import '../../../../widgets/mobile_header_name.dart';
import '../../../../widgets/gateway_quality_panel.dart';

class EndUserMobileHome extends StatefulWidget {
  const EndUserMobileHome({super.key});

  @override
  State<EndUserMobileHome> createState() => _EndUserMobileHomeState();
}

class _EndUserMobileHomeState extends State<EndUserMobileHome>
    with WidgetsBindingObserver {
  final WireGuardService _wireGuard = WireGuardService.instance;
  StreamSubscription<wg.TunnelStatus>? _statusSubscription;
  Timer? _statusPollTimer;
  StreamSubscription<MorePreferences>? _morePreferencesSubscription;
  StreamSubscription<MorePreferences>? _moreLocalPreferencesSubscription;
  Duration _statusPollInterval = const Duration(seconds: 3);
  Duration _connectivityProbeInterval = const Duration(seconds: 8);
  DateTime? _lastHistoryWriteAt;
  bool _refreshInProgress = false;
  bool _probeInProgress = false;
  bool _hasLoadedStatus = false;
  bool internetReachable = false;
  DateTime? _lastConnectivityProbe;

  bool isTunnelActive = false;
  bool isBusy = false;
  int selectedTab = 0;
  int receivedBytes = 0;
  int sentBytes = 0;
  int handshakeTimestamp = 0;
  String selectedServerId = DeGlitchServerCatalogue.defaultServerId;
  String? activeServerId;
  String? _profileSetupError;

  DeGlitchServer get _displayServer =>
      DeGlitchServerCatalogue.byId(activeServerId ?? selectedServerId);
  String get serverLabel => _displayServer.name;
  String get _serverFlag => _displayServer.flag;

  bool get hasHandshake => handshakeTimestamp > 0;

  // A running interface alone does not prove the peer is reachable. A reported
  // handshake, received tunnel traffic, or a successful internet probe does.
  bool get isConnected =>
      isTunnelActive &&
      (hasHandshake || receivedBytes > 0 || internetReachable);

  String get connectionLabel {
    if (isBusy) return 'Connecting...';
    if (!_hasLoadedStatus) return 'Checking tunnel status...';
    if (!isTunnelActive) return 'Disconnected';
    if (isConnected) {
      return internetReachable && !hasHandshake
          ? 'Connected — internet verified'
          : 'Connected';
    }
    return 'Tunnel active — checking server response';
  }

  Color get connectionColor {
    if (isBusy) return primaryBlue;
    if (isConnected) return green;
    if (isTunnelActive) return Colors.orange.shade800;
    return Colors.redAccent;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wireGuard.selectedServerIdNotifier.addListener(
      _handleServerSelectionChanged,
    );
    _wireGuard.activeServerIdNotifier.addListener(
      _handleServerSelectionChanged,
    );
    _statusSubscription = _wireGuard.statusStream.listen(
      (status) {
        if (status.name == WireGuardService.tunnelName) {
          _applyTunnelStatus(status);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Status stream error: $error');
      },
    );
    _morePreferencesSubscription = MorePreferencesService.instance
        .watch()
        .listen(
          _applyMorePreferences,
          onError: (Object error) =>
              debugPrint('More preferences stream error: $error'),
        );
    _moreLocalPreferencesSubscription = MorePreferencesService
        .instance
        .localChanges
        .listen(_applyMorePreferences);
    _loadSavedConfigurationAndStatus();
    _startStatusPolling();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Android may keep the VpnService alive while DēGlitch is backgrounded.
      // Always query native state again when the user returns to the app.
      _lastConnectivityProbe = null;
      unawaited(() async {
        await _refreshTunnelStatus();
        // App-level GatewayAutoConnectSupervisor handles reconnects even when
        // this Home route is not mounted.
      }());
      _startStatusPolling();
    } else {
      _statusPollTimer?.cancel();
      _statusPollTimer = null;
    }
  }

  void _startStatusPolling() {
    _statusPollTimer?.cancel();
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _statusPollTimer = Timer.periodic(_statusPollInterval, (_) {
      if (!mounted || !_hasLoadedStatus) return;
      // This timer refreshes the Home UI only. Reconnect is coordinated once
      // at app scope so navigating away from Home does not disable it and two
      // independent loops cannot race to start the same WireGuard profile.
      if (isTunnelActive) unawaited(_refreshTunnelStatus());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statusPollTimer?.cancel();
    _statusSubscription?.cancel();
    _morePreferencesSubscription?.cancel();
    _moreLocalPreferencesSubscription?.cancel();
    _wireGuard.selectedServerIdNotifier.removeListener(
      _handleServerSelectionChanged,
    );
    _wireGuard.activeServerIdNotifier.removeListener(
      _handleServerSelectionChanged,
    );
    super.dispose();
  }

  void _handleServerSelectionChanged() {
    if (!mounted) return;
    final nextSelected = _wireGuard.selectedServerIdNotifier.value;
    final nextActive = _wireGuard.activeServerIdNotifier.value;
    if (selectedServerId == nextSelected && activeServerId == nextActive) {
      return;
    }
    setState(() {
      selectedServerId = nextSelected;
      activeServerId = nextActive;
    });
  }

  void _applyMorePreferences(MorePreferences preferences) {
    final nextStatusInterval = preferences.liteMode || preferences.dataSaver
        ? const Duration(seconds: 12)
        : const Duration(seconds: 3);
    final nextProbeInterval = preferences.dataSaver
        ? const Duration(seconds: 30)
        : preferences.liteMode
        ? const Duration(seconds: 18)
        : const Duration(seconds: 8);
    final changed =
        nextStatusInterval != _statusPollInterval ||
        nextProbeInterval != _connectivityProbeInterval;
    _statusPollInterval = nextStatusInterval;
    _connectivityProbeInterval = nextProbeInterval;
    if (changed) _startStatusPolling();
  }

  Future<void> _loadSavedConfigurationAndStatus() async {
    try {
      await _wireGuard.initialize();
      final selectedId = await _wireGuard.getSelectedServerId();
      final activeId = await _wireGuard.getActiveServerId();
      if (!mounted) return;
      setState(() {
        selectedServerId = selectedId;
        activeServerId = activeId;
        _profileSetupError = null;
      });
      // Lite Mode and Data Saver still tune Home's foreground polling. The
      // app-level Auto-connect supervisor owns all reconnect attempts.
      try {
        final appPreferences = await MorePreferencesService.instance.load();
        _applyMorePreferences(appPreferences);
      } catch (error) {
        debugPrint(
          'App preferences are unavailable; using normal polling: $error',
        );
      }

      // Android can preserve the VPN service while the Flutter process is
      // stopped. Ensure that an already-running real tunnel has a history row.
      final restoredStatus = await _wireGuard.getStatus();
      final restoredProfileId = await _wireGuard.getActiveServerId();
      if (restoredStatus?.state == wg.TunnelState.up &&
          restoredProfileId != null &&
          DeGlitchServerCatalogue.containsId(restoredProfileId)) {
        try {
          await ConnectionHistoryService.instance.startSession(
            DeGlitchServerCatalogue.byId(restoredProfileId),
          );
        } catch (error) {
          // A Firestore history failure must not block the VPN status display.
          debugPrint(
            'Could not restore the active connection history row: $error',
          );
        }
      }

      await _refreshTunnelStatus();
    } catch (error) {
      debugPrint('Could not initialize built-in DēGlitch connection profiles: $error');
      if (mounted) {
        setState(() => _profileSetupError = _friendlyError(error));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showMessage(
              'Built-in profiles are not ready: $_profileSetupError',
            );
          }
        });
        await _refreshTunnelStatus();
      }
    }
  }

  void _applyTunnelStatus(wg.TunnelStatus status) {
    if (!mounted) return;
    setState(() {
      if (status.state == wg.TunnelState.up) {
        isTunnelActive = true;
      } else if (status.state == wg.TunnelState.down) {
        isTunnelActive = false;
        internetReachable = false;
        activeServerId = null;
        unawaited(_wireGuard.markDisconnected());
      }
      receivedBytes = status.rx;
      sentBytes = status.tx;
      handshakeTimestamp = status.handshake;
      _hasLoadedStatus = true;
    });

  }

  void _recordLiveHistoryCounters(wg.TunnelStatus status) {
    if (status.state != wg.TunnelState.up) return;
    final now = DateTime.now();
    final last = _lastHistoryWriteAt;
    if (last != null && now.difference(last) < const Duration(seconds: 30)) {
      return;
    }
    _lastHistoryWriteAt = now;
    unawaited(
      ConnectionHistoryService.instance
          .updateActiveSession(bytesReceived: status.rx, bytesSent: status.tx)
          .catchError((Object error) {
            debugPrint('Live connection history update failed: $error');
          }),
    );
  }

  Future<void> _refreshTunnelStatus() async {
    if (_refreshInProgress) return;
    _refreshInProgress = true;
    try {
      final status = await _wireGuard.getStatus();
      if (status != null) {
        _applyTunnelStatus(status);
        _recordLiveHistoryCounters(status);
        // Some native/platform combinations can reports an active interface
        // before a useful handshake timestamp is available. Verify that the
        // OS data path can actually reach the internet instead of guessing.
        if (isTunnelActive && !hasHandshake && receivedBytes == 0) {
          await _probeInternetIfDue();
        }
      } else if (mounted && !_hasLoadedStatus) {
        setState(() => _hasLoadedStatus = true);
      }
    } catch (error) {
      debugPrint('Could not read status: $error');
      if (mounted && !_hasLoadedStatus) {
        setState(() => _hasLoadedStatus = true);
      }
    } finally {
      _refreshInProgress = false;
    }
  }

  Future<void> _probeInternetIfDue({bool force = false}) async {
    if (!isTunnelActive || _probeInProgress) return;
    final now = DateTime.now();
    final last = _lastConnectivityProbe;
    if (!force &&
        last != null &&
        now.difference(last) < _connectivityProbeInterval) {
      return;
    }
    _lastConnectivityProbe = now;
    _probeInProgress = true;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    var reachable = false;
    try {
      final request = await client
          .getUrl(Uri.parse('https://www.gstatic.com/generate_204'))
          .timeout(const Duration(seconds: 5));
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 5),
      );
      await response.drain<void>();
      reachable =
          response.statusCode == 204 ||
          (response.statusCode >= 200 && response.statusCode < 400);
    } catch (_) {
      // Do not expose raw network errors or treat a failed probe as connected.
      reachable = false;
    } finally {
      client.close(force: true);
      _probeInProgress = false;
    }
    if (mounted && internetReachable != reachable) {
      setState(() => internetReachable = reachable);
    }
  }

  Future<void> _handlePowerButton() async {
    if (isBusy) return;

    setState(() => isBusy = true);
    try {
      if (isTunnelActive) {
        await _wireGuard.disconnect();
        await _refreshTunnelStatus();
        if (mounted) {
          _showMessage('Disconnected from $serverLabel. Auto-connect is paused; re-enable it in More when you want automatic reconnection.');
        }
      } else {
        // The profile is selected from the built-in catalogue. No file picker
        // is shown to the user; the service loads the packaged/provisioned
        // profile and stores it in platform-protected storage.
        await _wireGuard.connectToServer(selectedServerId);
        await _refreshTunnelStatus();
        if (mounted) {
          _showMessage(
            isConnected
                ? 'Connection verified to $serverLabel.'
                : 'Tunnel started for $serverLabel. Waiting for server response.',
          );
        }
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Connection failed: ${_friendlyError(error)}');
      }
    } finally {
      if (mounted) setState(() => isBusy = false);
      await _refreshTunnelStatus();
    }
  }

  void _showServerOptions() {
    context.goNamed('enduser-mobile-servers');
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    // Native/plugin exceptions can contain implementation details; keep UI errors concise.
    return text.length > 160 ? '${text.substring(0, 157)}...' : text;
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KiB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MiB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GiB';
  }

  String _formatHandshake(BuildContext context, int timestamp) {
    if (timestamp <= 0) return DgUiText.translate(context, 'Waiting');
    // Tolerate epoch seconds or epoch milliseconds returned by a native backend.
    final millis = timestamp < 100000000000 ? timestamp * 1000 : timestamp;
    final date = DateTime.fromMillisecondsSinceEpoch(millis);
    final age = DateTime.now().difference(date);
    if (age.isNegative) return DgUiText.translate(context, 'Recent');
    return DgUiText.relativeTime(context, age);
  }

  Widget _initialsAvatar(
    String? firstName,
    String? lastName,
    String? username,
  ) {
    final first = (firstName ?? '').trim();
    final last = (lastName ?? '').trim();
    final initials = first.isNotEmpty || last.isNotEmpty
        ? '${first.isNotEmpty ? first[0] : ''}${last.isNotEmpty ? last[0] : ''}'
              .toUpperCase()
        : ((username ?? 'D').trim().isNotEmpty
              ? (username ?? 'D').trim()[0].toUpperCase()
              : 'D');
    return Container(
      color: const Color(0xFFE0F0FF),
      alignment: Alignment.center,
      child: DgText(
        initials,
        style: const TextStyle(
          color: Color(0xFF0878F9),
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF064184), Color(0xFF00346F)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                SliverAppBar(
                  floating: true,
                  pinned: true,
                  snap: true,
                  automaticallyImplyLeading: false,
                  backgroundColor: Color(0xFF064184),
                  surfaceTintColor: Colors.transparent,
                  title: Obx(() {
                    final profile = Get.find<AuthController>().myUser.value;
                    final fullName =
                        '${profile.firstName ?? ''} ${profile.lastName ?? ''}'
                            .trim();
                    final displayName = fullName.isEmpty
                        ? (profile.username ?? 'DēGlitch user')
                        : fullName;
                    final accountType = (profile.accountType ?? 'free')
                        .toUpperCase();
                    final photo = profile.pic;
                    return Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: background, width: 2),
                            color: const Color(0xFFE0F0FF),
                          ),
                          child: ClipOval(
                            child: photo != null && photo.startsWith('http')
                                ? Image.network(
                                    photo,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => _initialsAvatar(
                                      profile.firstName,
                                      profile.lastName,
                                      profile.username,
                                    ),
                                  )
                                : _initialsAvatar(
                                    profile.firstName,
                                    profile.lastName,
                                    profile.username,
                                  ),
                          ),
                        ),
                        const Gap(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MobileHeaderText(text: displayName),
                              const Gap(5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: premium,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified,
                                      color: primary,
                                      size: 16,
                                    ),
                                    const Gap(5),
                                    DgText(
                                      DgUiText.accountTypeLabel(
                                        context,
                                        accountType,
                                      ),
                                      style: TextStyle(
                                        color: primary,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              context.pushNamed('enduser-mobile-notifications'),
                          icon: Icon(
                            Icons.notifications_outlined,
                            color: premium,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const Gap(10),

                    // Connection card, Quick Access and statistics
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.9,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Connection card
                          Positioned(
                            top: 0,
                            left: 15,
                            right: 15,
                            child: _buildConnectionCard(),
                          ),

                          // Quick Access panel
                          Positioned(
                            top: 280,
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(
                                15,
                                65,
                                15,
                                20,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.96),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(24),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Gap(10),
                                  _buildQuickAccessTitle(),
                                  const Gap(20),
                                  _buildQuickAccess(),
                                ],
                              ),
                            ),
                          ),

                          // Statistics card above both panels
                          Positioned(
                            top: 265,
                            left: 30,
                            right: 30,
                            child: Material(
                              elevation: 3,
                              color: const Color(0xFFFBFDFF),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE2F2FF),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: StatItem(
                                        value: _formatBytes(receivedBytes),
                                        label: DgUiText.translate(
                                          context,
                                          'Received',
                                        ),
                                      ),
                                    ),
                                    const StatDivider(),
                                    Expanded(
                                      child: StatItem(
                                        value: _formatBytes(sentBytes),
                                        label: DgUiText.translate(
                                          context,
                                          'Sent',
                                        ),
                                      ),
                                    ),
                                    const StatDivider(),
                                    Expanded(
                                      child: StatItem(
                                        value: _formatHandshake(
                                          context,
                                          handshakeTimestamp,
                                        ),
                                        label: DgUiText.translate(
                                          context,
                                          'Last handshake',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Gap(12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: GatewayQualityPanel(
                        selectedEndpointId: _displayServer.endpointId,
                        showRunButton: true,
                        onTap: () => context.goNamed('enduser-mobile-diagnostics'),
                      ),
                    ),
                    const Gap(16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Main VPN connection card
  Widget _buildConnectionCard() {
    return Transform.translate(
      offset: const Offset(0, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFE1F1FF)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3A94E8).withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            SizedBox(
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glow rings
                  Container(
                    height: 128,
                    width: 128,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD8F1FF),
                        width: 3,
                      ),
                    ),
                  ),
                  Container(
                    height: 108,
                    width: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFB9E8FF),
                        width: 4,
                      ),
                    ),
                  ),
                  Container(
                    height: 88,
                    width: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF149AFF), Color(0xFF005CE5)],
                      ),
                      border: Border.all(
                        color: const Color(0xFF6AD4FF),
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primaryBlue.withValues(alpha: 0.3),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: isBusy ? null : _handlePowerButton,
                        child: isBusy
                            ? SpinKitChasingDots(
                              color: background,
                              size: 30,
                            )
                            : const Icon(
                                Icons.power_settings_new,
                                color: Colors.white,
                                size: 37,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Connection status
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isConnected
                      ? Icons.check_circle
                      : isTunnelActive
                      ? Icons.sync
                      : Icons.cancel,
                  color: connectionColor,
                  size: 19,
                ),
                const Gap(6),
                Flexible(
                  child: DgText(
                    connectionLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isConnected ? textBlue : connectionColor,
                      fontWeight: FontWeight.w800,
                      fontSize: connectionLabel.startsWith('Tunnel active')
                          ? 11
                          : 15,
                    ),
                  ),
                ),
              ],
            ),
            const Gap(7),

            InkWell(
              onTap: _showServerOptions,
              borderRadius: BorderRadius.circular(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DgText(_serverFlag, style: const TextStyle(fontSize: 17)),
                  const Gap(6),
                  Flexible(
                    child: DgText(
                      serverLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF24548C),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Gap(4),
                  const Icon(
                    Icons.edit_outlined,
                    size: 13,
                    color: Color(0xFF477DB4),
                  ),
                ],
              ),
            ),
            const Gap(20),
          ],
        ),
      ),
    );
  }

  void _showMessage(String message) {
    Fluttertoast.showToast(
      msg: DgUiText.translate(context, message),
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 3,
      backgroundColor: deepBlue,
      textColor: Colors.white,
      fontSize: 14.0,
    );
  }

  Widget _buildQuickAccessTitle() {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(left: 12),
        child: DgText(
          'Quick Access',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: textBlue,
          ),
        ),
      ),
    );
  }

  // Quick access cards
  Widget _buildQuickAccess() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0F0FF)),
      ),
      child: Column(
        children: [
          QuickAccessTile(
            icon: Icons.alt_route_rounded,
            title: DgUiText.translate(context, 'Server Recommendation'),
            subtitle: DgUiText.translate(
              context,
              'Chooses a server using your activity preferences and live measurements',
            ),
            onTap: () => context.goNamed('enduser-mobile-servers'),
          ),
          _tileDivider(),
          QuickAccessTile(
            icon: Icons.radio_button_checked,
            title: DgUiText.translate(context, 'Run Diagnostics'),
            subtitle: DgUiText.translate(
              context,
              'Check your connection health',
            ),
            onTap: () => context.goNamed('enduser-mobile-diagnostics'),
          ),
          _tileDivider(),
          QuickAccessTile(
            icon: Icons.history_rounded,
            title: DgUiText.translate(context, 'View Connection History'),
            subtitle: DgUiText.translate(context, 'See past connections'),
            onTap: () => context.goNamed('enduser-mobile-connection-history'),
          ),
        ],
      ),
    );
  }

  Widget _tileDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Divider(height: 1, color: const Color(0xFFEAF3FC)),
    );
  }
}

// Reusable statistics widget
class StatItem extends StatelessWidget {
  final String value;
  final String label;

  const StatItem({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
      child: Column(
        children: [
          DgText(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: textBlue,
            ),
          ),
          const Gap(4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: DgText(
              label,
              style: const TextStyle(
                fontSize: 9,
                color: mutedBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatDivider extends StatelessWidget {
  const StatDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 40, width: 1, color: const Color(0xFFD9ECFC));
  }
}

// Reusable quick access tile
class QuickAccessTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const QuickAccessTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          child: Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE6F5FF), Color(0xFFD3EDFF)],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFD4EBFF)),
                ),
                child: Icon(icon, color: primaryBlue, size: 21),
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: textBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Gap(4),
                    DgText(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: mutedBlue,
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(5),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Color(0xFF477DB4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
