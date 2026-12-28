import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:gap/gap.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/connection_history_service.dart';
import '../../../../services/gateway_auto_connect_service.dart';
import '../../../../model/de_glitch_server.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/more_preferences_service.dart';
import '../../../../services/server_recommendation_service.dart';
import '../../../../services/wireguard_service.dart';
import '../../../../widgets/gateway_quality_panel.dart';

/// Built-in directory of the three independent DēGlitch VPN gateways.
///
/// Each location has its own VPS, WireGuard server identity, client profile,
/// IPv4 subnet and IPv6 subnet. Live metrics remain hidden until a trusted
/// source provides fresh observations.
class EndUserMobileServers extends StatefulWidget {
  const EndUserMobileServers({
    super.key,
    this.initialServerId = DeGlitchServerCatalogue.defaultServerId,
    this.connectedServerId,
  });

  final String initialServerId;
  final String? connectedServerId;

  @override
  State<EndUserMobileServers> createState() => _EndUserMobileServersState();
}

class _EndUserMobileServersState extends State<EndUserMobileServers> {
  static const Color _blue = Color(0xFF0878F9);
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7093B9);
  static const Color _page = Color(0xFFF4F8FC);
  static const Color _line = Color(0xFFDCEBFA);
  static const Color _green = Color(0xFF10B981);

  final WireGuardService _wireGuard = WireGuardService.instance;
  StreamSubscription<wg.TunnelStatus>? _statusSubscription;
  StreamSubscription<List<String>>? _recentServersSubscription;

  late String _selectedId;
  String? _activeId;
  List<String> _recentServerIds = <String>[];
  int _filterIndex = 0;
  bool _connecting = false;
  bool _autoConnecting = false;
  bool _autoConnectEnabled = false;
  StreamSubscription<MorePreferences>? _preferenceSubscription;
  StreamSubscription<MorePreferences>? _localPreferenceSubscription;
  bool _tunnelUp = false;

  List<DeGlitchServer> get _servers => DeGlitchServerCatalogue.servers;

  DeGlitchServer get _selected => DeGlitchServerCatalogue.byId(_selectedId);

  List<DeGlitchServer> get _visibleServers {
    if (_filterIndex == 2) {
      final recentSet = _recentServerIds
          .where(DeGlitchServerCatalogue.containsId)
          .map(DeGlitchServerCatalogue.canonicalId)
          .toSet();
      return _servers
          .where((server) => recentSet.contains(server.id))
          .toList();
    }
    if (_filterIndex == 1) return _servers;
    return _servers.where((server) => server.id != _recommendedServer.id).toList();
  }

  final ServerRecommendationService _recommendations =
      ServerRecommendationService.instance;

  DeGlitchServer get _recommendedServer => _recommendations.serverOrDefault;

  bool get _selectedIsActive => _tunnelUp && _activeId == _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = DeGlitchServerCatalogue.containsId(widget.initialServerId)
        ? DeGlitchServerCatalogue.canonicalId(widget.initialServerId)
        : DeGlitchServerCatalogue.defaultServerId;

    if (widget.connectedServerId != null &&
        DeGlitchServerCatalogue.containsId(widget.connectedServerId!)) {
      _activeId = DeGlitchServerCatalogue.canonicalId(widget.connectedServerId!);
    }

    _recommendations.current.addListener(_handleRecommendationChanged);
    _recommendations.attach();
    // Follows the switch in More and a manual disconnect as well.
    _localPreferenceSubscription = MorePreferencesService.instance.localChanges
        .listen(_applyAutoConnectPreference);
    _preferenceSubscription = MorePreferencesService.instance.watch().listen(
      _applyAutoConnectPreference,
      onError: (Object error) =>
          debugPrint('Auto-connect setting could not be read: $error'),
    );
    _wireGuard.selectedServerIdNotifier.addListener(_handleServiceStateChanged);
    _wireGuard.activeServerIdNotifier.addListener(_handleServiceStateChanged);
    _recentServersSubscription = ConnectionHistoryService.instance
        .watchRecentlyUsedServerIds()
        .listen(
          (ids) {
            if (mounted) setState(() => _recentServerIds = ids);
          },
          onError: (Object error) {
            debugPrint('Could not load recent server locations: $error');
          },
        );
    _statusSubscription = _wireGuard.statusStream.listen((status) {
      if (status.name == WireGuardService.tunnelName) {
        _applyTunnelStatus(status);
      }
    });
    unawaited(_loadInitialState());
  }

  @override
  void dispose() {
    _recommendations.current.removeListener(_handleRecommendationChanged);
    _recommendations.detach();
    _preferenceSubscription?.cancel();
    _localPreferenceSubscription?.cancel();
    _wireGuard.selectedServerIdNotifier.removeListener(
      _handleServiceStateChanged,
    );
    _wireGuard.activeServerIdNotifier.removeListener(
      _handleServiceStateChanged,
    );
    _recentServersSubscription?.cancel();
    _statusSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialState() async {
    try {
      await _wireGuard.initialize();
      final selectedId = await _wireGuard.getSelectedServerId();
      final activeId = await _wireGuard.getActiveServerId();
      final status = await _wireGuard.getStatus();
      if (!mounted) return;
      setState(() {
        _selectedId = selectedId;
        _activeId = activeId;
        _tunnelUp = status?.state == wg.TunnelState.up;
      });
      if (!_tunnelUp && activeId != null) {
        await _wireGuard.markDisconnected();
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Built-in server locations are not ready: ${_friendlyError(error)}');
    }
  }

  void _applyAutoConnectPreference(MorePreferences value) {
    if (!mounted || _autoConnectEnabled == value.autoConnect) return;
    setState(() => _autoConnectEnabled = value.autoConnect);
  }

  void _handleRecommendationChanged() {
    if (mounted) setState(() {});
  }

  void _handleServiceStateChanged() {
    if (!mounted) return;
    final selectedId = _wireGuard.selectedServerIdNotifier.value;
    final activeId = _wireGuard.activeServerIdNotifier.value;
    if (_selectedId == selectedId && _activeId == activeId) return;
    setState(() {
      _selectedId = selectedId;
      _activeId = activeId;
    });
  }

  void _applyTunnelStatus(wg.TunnelStatus status) {
    if (!mounted) return;
    final isUp = status.state == wg.TunnelState.up;
    setState(() {
      _tunnelUp = isUp;
      if (!isUp) _activeId = null;
    });
    if (!isUp) unawaited(_wireGuard.markDisconnected());
  }

  Future<void> _selectServer(DeGlitchServer server) async {
    setState(() => _selectedId = server.id);
    try {
      await _wireGuard.selectServer(server.id);
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Could not select ${server.name}: ${_friendlyError(error)}',
        );
      }
    }
  }

  Future<void> _connectSelected() async {
    if (_connecting) return;

    setState(() => _connecting = true);
    try {
      await _wireGuard.initialize();
      final nativeStatus = await _wireGuard.getStatusStrict();
      final nativeTunnelUp = nativeStatus?.state == wg.TunnelState.up;
      final nativeActiveId = nativeTunnelUp
          ? await _wireGuard.getActiveServerId()
          : null;

      if (nativeTunnelUp && nativeActiveId != _selectedId) {
        final activeName = nativeActiveId == null
            ? 'your current DēGlitch gateway'
            : DeGlitchServerCatalogue.byId(nativeActiveId).name;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const DgText('Switch DēGlitch gateway?'),
            content: DgText(
              'You are connected to $activeName. Switching to ${_selected.name} briefly stops the current tunnel and may interrupt internet access. Continue?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const DgText('Keep current server'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const DgText('Switch server'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
      }

      await _wireGuard.connectToServer(_selectedId);
      final status = await _wireGuard.getStatus();
      if (!mounted) return;
      setState(() {
        _activeId = _wireGuard.activeServerIdNotifier.value;
        _tunnelUp = status?.state == wg.TunnelState.up;
      });
      _showMessage(
        _tunnelUp
            ? 'Tunnel started for ${_selected.name}. Waiting for peer verification.'
            : 'Connection requested for ${_selected.name}. Checking tunnel status.',
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          'Could not connect to ${_selected.name}: ${_friendlyError(error)}',
        );
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _autoConnect() async {
    if (_connecting || _autoConnecting || _autoConnectEnabled) return;
    if (kIsWeb || !const {
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }.contains(defaultTargetPlatform)) {
      _showMessage('Best-server Auto-connect requires a supported native DēGlitch app.');
      return;
    }

    setState(() => _autoConnecting = true);
    try {
      final outcome = await GatewayAutoConnectService().enable();
      final status = await _wireGuard.getStatus();
      if (!mounted) return;
      setState(() {
        _selectedId = outcome.server?.id ?? _selectedId;
        _activeId = _wireGuard.activeServerIdNotifier.value;
        _tunnelUp = status?.state == wg.TunnelState.up;
      });

      final name = outcome.server?.name;
      _showMessage(
        name == null
            ? 'Auto-connect is on. Your current connection was kept.'
            : outcome.selectedByMeasuredRanking
            ? 'Auto-connect is on. Connected to $name, the best server for you right now.'
            : 'Auto-connect is on. Connected to $name. Other servers could not be compared yet.',
      );
      unawaited(_recommendations.refresh());
    } catch (error) {
      if (mounted) {
        _showMessage('Auto-connect could not be enabled: ${_friendlyError(error)}');
      }
    } finally {
      if (mounted) setState(() => _autoConnecting = false);
    }
  }

  Widget _buildAutoConnectButton() {
    final supported = !kIsWeb && const {
      TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.windows,
      TargetPlatform.macOS, TargetPlatform.linux,
    }.contains(defaultTargetPlatform);
    final label = _autoConnecting
        ? 'Enabling auto-connect…'
        : _autoConnectEnabled
        ? 'Auto-connect is on'
        : 'Auto-connect: best available server';
    return Container(
      color: _page,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: (!supported ||
                      _connecting ||
                      _autoConnecting ||
                      _autoConnectEnabled)
                  ? null
                  : _autoConnect,
              icon: _autoConnecting
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _autoConnectEnabled
                          ? Icons.check_circle_rounded
                          : Icons.bolt_rounded,
                      size: 18,
                    ),
              label: DgText(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,
                disabledForegroundColor: _autoConnectEnabled ? _green : null,
                side: BorderSide(
                  color: (_autoConnectEnabled ? _green : _blue).withValues(
                    alpha: 0.55,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          const Gap(5),
          DgText(
            _autoConnectEnabled
                ? 'To turn it off, use the switch in More or disconnect the VPN.'
                : 'DēGlitch picks the best server for your activity and network profile. It stays on a server for at least 30 minutes, unless the connection stops working or you change your settings.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: _mutedBlue, fontSize: 9),
          ),
        ],
      ),
    );
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    return text.length > 150 ? '${text.substring(0, 147)}...' : text;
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

  @override
  Widget build(BuildContext context) {
    final selected = _selected;

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const DgText(
          'Server Recommendation',
          style: TextStyle(
            color: _deepBlue,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                children: [
                  _buildFilterTabs(),
                  const Gap(32),
                  if (_filterIndex == 0) ...[
                    const Row(
                      children: [
                        Icon(Icons.stars_rounded, color: _green, size: 16),
                        Gap(6),
                        DgText(
                          'Recommended server',
                          style: TextStyle(
                            color: _deepBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const Gap(8),
                    _buildRecommendedCard(
                      _recommendedServer,
                    ),
                    const Gap(22),
                    const DgText(
                      'Other Available Locations',
                      style: TextStyle(
                        color: _deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const Gap(8),
                  ] else if (_filterIndex == 1) ...[
                    const DgText(
                      'All Available Locations',
                      style: TextStyle(
                        color: _deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const Gap(8),
                  ] else ...[
                    const DgText(
                      'Recently used locations',
                      style: TextStyle(
                        color: _deepBlue,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const Gap(8),
                    if (_visibleServers.isEmpty) _buildEmptyFavorites(),
                  ],
                  _buildServerList(_visibleServers),
                  const Gap(12),
                  GatewayQualityPanel(
                    selectedEndpointId: _selected.endpointId,
                    showRunButton: true,
                    compact: true,
                  ),
                  const Gap(12),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildConnectButton(selected),
                _buildAutoConnectButton(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    const labels = ['Recommended', 'All', 'Favorites'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4FD),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final selected = _filterIndex == index;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: selected ? _blue : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _filterIndex = index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 3,
                    ),
                    child: Center(
                      child: DgText(
                        labels[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? Colors.white : _mutedBlue,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildRecommendedCard(DeGlitchServer server) {
    final selected = server.id == _selectedId;
    final active = _tunnelUp && _activeId == server.id;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: selected ? const Color(0xFF9AEAE0) : _line,
          width: selected ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _selectServer(server),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            children: [
              Row(
                children: [
                  _flagBadge(server.flag, recommended: true),
                  const Gap(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DgText(
                          server.name,
                          style: const TextStyle(
                            color: _deepBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Gap(3),
                        DgText(
                          _recommendations.current.value?.reason ??
                              'Suggested while the servers are being compared',
                          style: const TextStyle(
                            color: _mutedBlue,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _statusPill(active ? 'Active' : 'Recommended', active: active),
                ],
              ),
              const Gap(15),
              Row(
                children: [
                  Expanded(child: _metric(server.country, 'Location')),
                  _verticalDivider(),
                  Expanded(child: _metric('Secure tunnel', 'Protection')),
                  _verticalDivider(),
                  Expanded(child: _metric('IPv4 + IPv6', 'Dual-stack')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServerList(List<DeGlitchServer> servers) {
    if (servers.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _blue.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < servers.length; i++) ...[
            _buildServerTile(servers[i]),
            if (i != servers.length - 1)
              const Padding(
                padding: EdgeInsets.only(left: 58, right: 12),
                child: Divider(height: 1, color: Color(0xFFEAF2FA)),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildServerTile(DeGlitchServer server) {
    final selected = server.id == _selectedId;
    final active = _tunnelUp && server.id == _activeId;
    final favorite = _recentServerIds
        .where(DeGlitchServerCatalogue.containsId)
        .map(DeGlitchServerCatalogue.canonicalId)
        .contains(server.id);

    return Material(
      color: selected ? const Color(0xFFF0F8FF) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _selectServer(server),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 9, 10),
          child: Row(
            children: [
              _flagBadge(server.flag),
              const Gap(10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      server.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _deepBlue,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Gap(4),
                    DgText(
                      server.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _mutedBlue, fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              if (active) ...[
                _statusPill('Active', active: true),
                const Gap(3),
              ],
              if (favorite)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 7),
                  child: Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: Color(0xFFF2B544),
                  ),
                ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: selected ? _blue : const Color(0xFFE2F3FF),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  selected ? Icons.check_rounded : Icons.chevron_right_rounded,
                  color: selected ? Colors.white : _blue,
                  size: 17,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyFavorites() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Column(
        children: [
          Icon(Icons.star_border_rounded, size: 30, color: _mutedBlue),
          Gap(8),
          DgText(
            'No recent locations yet',
            style: TextStyle(color: _deepBlue, fontWeight: FontWeight.w800),
          ),
          Gap(4),
          DgText(
            'Connect to a server location and DēGlitch will add it here automatically.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedBlue, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectButton(DeGlitchServer selected) {
    final active = _selectedIsActive;
    final anotherProfileActive = _tunnelUp && _activeId != null && !active;
    final label = active
        ? 'Tunnel Active'
        : anotherProfileActive
        ? 'Switch to ${selected.name}'
        : 'Connect to ${selected.name}';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: _page,
        border: Border(top: BorderSide(color: Color(0xFFE6EFF8))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: (_connecting || active) ? null : _connectSelected,
            style: ElevatedButton.styleFrom(
              backgroundColor: active ? _green : _blue,
              disabledBackgroundColor: _blue.withValues(alpha: 0.6),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            child: _connecting
                ? SpinKitChasingDots(
              color: background,
              size: 20,
            )
                : DgText(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _flagBadge(String flag, {bool recommended = false}) {
    return Container(
      width: recommended ? 34 : 30,
      height: recommended ? 34 : 30,
      decoration: BoxDecoration(
        color: recommended ? const Color(0xFFE9F8F5) : const Color(0xFFF1F7FC),
        shape: BoxShape.circle,
        border: Border.all(color: _line),
      ),
      alignment: Alignment.center,
      child: DgText(flag, style: TextStyle(fontSize: recommended ? 19 : 17)),
    );
  }

  Widget _statusPill(String label, {bool active = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: active ? _green : const Color(0xFFEAF4FD),
        borderRadius: BorderRadius.circular(7),
      ),
      child: DgText(
        label,
        style: TextStyle(
          color: active ? Colors.white : _deepBlue,
          fontWeight: FontWeight.w800,
          fontSize: 8,
        ),
      ),
    );
  }

  Widget _metric(String value, String label) {
    return Column(
      children: [
        DgText(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _deepBlue,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Gap(4),
        DgText(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _mutedBlue, fontSize: 9),
        ),
      ],
    );
  }

  Widget _verticalDivider() => Container(
    height: 35,
    width: 1,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    color: _line,
  );
}
