import 'dart:async';
import 'dart:convert';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/connection_history_service.dart';
import '../../../../services/dg_ui_text.dart';

/// Outcome recorded for a completed or interrupted DēGlitch session.
enum ConnectionHistoryStatus { active, successful, issue }

/// A connection-history record suitable for mapping to local persistence later.
class ConnectionHistoryEntry {
  const ConnectionHistoryEntry({
    required this.id,
    this.serverId,
    required this.serverName,
    required this.country,
    required this.flag,
    required this.startedAt,
    required this.duration,
    required this.activity,
    this.healthScore,
    required this.status,
    this.bytesReceived = 0,
    this.bytesSent = 0,
    this.note,
  });

  final String id;
  final String? serverId;
  final String serverName;
  final String country;
  final String flag;
  final DateTime startedAt;
  final Duration duration;
  final String activity;
  final int? healthScore;
  final ConnectionHistoryStatus status;
  final int bytesReceived;
  final int bytesSent;
  final String? note;
}

enum _HistoryFilter { all, successful, issues }

enum _HistoryRange { allTime, today, sevenDays, thirtyDays }

/// Connection History screen for DēGlitch.
///
/// When [entries] is omitted, the screen subscribes to the signed-in user's
/// Firestore connection history. Pass an explicit list only for tests.
/// Use [onClearHistory] to delete stored records.
class EndUserMobileConnectionHistory extends StatefulWidget {
  const EndUserMobileConnectionHistory({
    super.key,
    this.entries,
    this.onClearHistory,
    this.onSessionSelected,
  });

  final List<ConnectionHistoryEntry>? entries;
  final Future<void> Function()? onClearHistory;
  final ValueChanged<ConnectionHistoryEntry>? onSessionSelected;

  @override
  State<EndUserMobileConnectionHistory> createState() =>
      _EndUserMobileConnectionHistoryState();
}

class _EndUserMobileConnectionHistoryState
    extends State<EndUserMobileConnectionHistory> {
  static const Color _blue = Color(0xFF0878F9);
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7093B9);
  static const Color _page = Color(0xFFF3F8FD);
  static const Color _line = Color(0xFFDCEBFA);
  static const Color _green = Color(0xFF10A879);
  static const Color _red = Color(0xFFE45C66);
  static const Color _amber = Color(0xFFE9A23B);

  late List<ConnectionHistoryEntry> _sessions;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _historySubscription;
  StreamSubscription<void>? _localHistorySubscription;
  Timer? _durationTicker;
  _HistoryFilter _filter = _HistoryFilter.all;
  _HistoryRange _range = _HistoryRange.allTime;
  bool _isClearing = false;
  String? _historySyncIssue;

  String get _historyCacheKey =>
      'deglitch_connection_history_${FirebaseAuth.instance.currentUser?.uid ?? 'signed_out'}';

  @override
  void initState() {
    super.initState();
    _sessions = List<ConnectionHistoryEntry>.of(widget.entries ?? const []);
    if (widget.entries == null) {
      unawaited(_restoreCachedHistory());
      _subscribeToHistory();
      _localHistorySubscription = ConnectionHistoryService.instance.localChanges
          .listen((_) {
            unawaited(_applyLocalHistoryChanges());
          });
    }
    _durationTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted ||
          !_sessions.any((s) => s.status == ConnectionHistoryStatus.active)) {
        return;
      }
      final now = DateTime.now();
      setState(() {
        _sessions = _sessions.map((session) {
          if (session.status != ConnectionHistoryStatus.active) return session;
          final liveDuration = now.difference(session.startedAt);
          return ConnectionHistoryEntry(
            id: session.id,
            serverId: session.serverId,
            serverName: session.serverName,
            country: session.country,
            flag: session.flag,
            startedAt: session.startedAt,
            duration: liveDuration.isNegative ? Duration.zero : liveDuration,
            activity: session.activity,
            healthScore: session.healthScore,
            status: session.status,
            bytesReceived: session.bytesReceived,
            bytesSent: session.bytesSent,
            note: session.note,
          );
        }).toList();
      });
    });
  }

  @override
  void didUpdateWidget(covariant EndUserMobileConnectionHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entries != oldWidget.entries && widget.entries != null) {
      _historySubscription?.cancel();
      _sessions = List<ConnectionHistoryEntry>.of(widget.entries!);
    }
  }

  void _subscribeToHistory() {
    _historySubscription?.cancel();
    _historySubscription = ConnectionHistoryService.instance.watch().listen(
      (snapshot) => unawaited(_applyHistorySnapshot(snapshot)),
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _historySyncIssue = _sessions.isEmpty
              ? 'Connection history is saved on this device. Account sync is temporarily unavailable.'
              : 'Showing your saved sessions on this device. Account sync is temporarily unavailable.';
        });
        debugPrint('Connection history stream error: $error');
      },
    );
  }

  Future<void> _applyHistorySnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    final cloudEntries = snapshot.docs.map(_fromDocument).toList();
    final localEntries = await _readCachedHistory();
    if (!mounted) return;

    // Keep genuine device-recorded sessions if Firestore is still empty (for
    // example, because the user's owner rules have not been published yet).
    // Match by server and start time to avoid duplicating sessions that have
    // already reached the account history collection.
    final merged = List<ConnectionHistoryEntry>.of(cloudEntries);
    for (final local in localEntries) {
      final alreadyInCloud = cloudEntries.any((cloud) {
        final sameServer = local.serverId != null && cloud.serverId != null
            ? local.serverId == cloud.serverId
            : local.serverName == cloud.serverName &&
                  local.country == cloud.country;
        final timeDifference = cloud.startedAt
            .difference(local.startedAt)
            .abs();
        return sameServer && timeDifference <= const Duration(minutes: 3);
      });
      if (!alreadyInCloud) merged.add(local);
    }
    merged.sort((a, b) => b.startedAt.compareTo(a.startedAt));

    setState(() {
      _sessions = merged;
      _historySyncIssue = localEntries.isNotEmpty && cloudEntries.isEmpty
          ? 'Showing sessions saved on this device. They are not yet available to your other devices.'
          : localEntries.any(
              (local) => !cloudEntries.any(
                (cloud) =>
                    local.serverId == cloud.serverId &&
                    cloud.startedAt.difference(local.startedAt).abs() <=
                        const Duration(minutes: 3),
              ),
            )
          ? 'Some recent sessions are still saved only on this device.'
          : null;
    });
    unawaited(_cacheHistory(merged));
  }

  Future<List<ConnectionHistoryEntry>> _readCachedHistory() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_historyCacheKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((item) => _fromLocalMap(Map<String, dynamic>.from(item)))
          .toList();
    } catch (error) {
      debugPrint('Could not read local connection history: $error');
      return const [];
    }
  }

  Future<void> _applyLocalHistoryChanges() async {
    final cached = await _readCachedHistory();
    if (!mounted) return;
    setState(() {
      _sessions = cached;
    });
  }

  Future<void> _restoreCachedHistory() async {
    final cached = await _readCachedHistory();
    if (!mounted || _sessions.isNotEmpty || cached.isEmpty) return;
    setState(() {
      _sessions = cached;
      _historySyncIssue =
          'Showing the last saved sessions on this device while account sync reconnects.';
    });
  }

  Future<void> _cacheHistory(List<ConnectionHistoryEntry> entries) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _historyCacheKey,
        jsonEncode(entries.take(100).map(_toLocalMap).toList()),
      );
    } catch (error) {
      debugPrint('Could not cache connection history: $error');
    }
  }

  Map<String, dynamic> _toLocalMap(ConnectionHistoryEntry entry) => {
    'id': entry.id,
    'serverId': entry.serverId,
    'serverName': entry.serverName,
    'country': entry.country,
    'flag': entry.flag,
    'startedAt': entry.startedAt.toIso8601String(),
    'durationSeconds': entry.duration.inSeconds,
    'activity': entry.activity,
    'healthScore': entry.healthScore,
    'status': entry.status.name,
    'bytesReceived': entry.bytesReceived,
    'bytesSent': entry.bytesSent,
    'note': entry.note,
  };

  ConnectionHistoryEntry _fromLocalMap(Map<String, dynamic> data) {
    final statusName = data['status'] as String? ?? 'issue';
    final status = ConnectionHistoryStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => ConnectionHistoryStatus.issue,
    );
    return ConnectionHistoryEntry(
      id: data['id'] as String? ?? '',
      serverId: data['serverId'] as String?,
      serverName: data['serverName'] as String? ?? 'DēGlitch profile',
      country: data['country'] as String? ?? 'Unknown location',
      flag: data['flag'] as String? ?? '🌐',
      startedAt:
          DateTime.tryParse(data['startedAt'] as String? ?? '') ??
          DateTime.now(),
      duration: Duration(
        seconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      ),
      activity: data['activity'] as String? ?? 'Not recorded',
      healthScore: (data['healthScore'] as num?)?.toInt(),
      status: status,
      bytesReceived: (data['bytesReceived'] as num?)?.toInt() ?? 0,
      bytesSent: (data['bytesSent'] as num?)?.toInt() ?? 0,
      note: data['note'] as String?,
    );
  }

  ConnectionHistoryEntry _fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    DateTime readDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return DateTime.now();
    }

    final started = readDate(data['startedAt'] ?? data['startedAtClient']);
    final status = data['status'] as String? ?? 'interrupted';
    final durationSeconds = data['durationSeconds'];
    final ended = data['endedAt'];
    final duration = durationSeconds is num
        ? Duration(seconds: durationSeconds.toInt())
        : status == 'active'
        ? DateTime.now().difference(started)
        : ended == null
        ? Duration.zero
        : readDate(ended).difference(started);
    return ConnectionHistoryEntry(
      id: doc.id,
      serverId: data['serverId'] as String?,
      serverName: data['serverName'] as String? ?? 'DēGlitch profile',
      country: data['country'] as String? ?? 'Unknown location',
      flag: data['flag'] as String? ?? '🌐',
      startedAt: started,
      duration: duration.isNegative ? Duration.zero : duration,
      activity: data['activity'] as String? ?? 'Not recorded',
      healthScore: null,
      status: status == 'active'
          ? ConnectionHistoryStatus.active
          : status == 'completed'
          ? ConnectionHistoryStatus.successful
          : ConnectionHistoryStatus.issue,
      bytesReceived: (data['bytesReceived'] as num?)?.toInt() ?? 0,
      bytesSent: (data['bytesSent'] as num?)?.toInt() ?? 0,
      note: status == 'active'
          ? 'This connection is currently active.'
          : status == 'interrupted'
          ? 'The session ended unexpectedly or its final status was not recorded.'
          : null,
    );
  }

  List<ConnectionHistoryEntry> get _filteredSessions {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    return _sessions.where((session) {
      final matchesFilter = switch (_filter) {
        _HistoryFilter.all => true,
        _HistoryFilter.successful =>
          session.status == ConnectionHistoryStatus.successful ||
              session.status == ConnectionHistoryStatus.active,
        _HistoryFilter.issues =>
          session.status == ConnectionHistoryStatus.issue,
      };

      final matchesRange = switch (_range) {
        _HistoryRange.allTime => true,
        _HistoryRange.today => !session.startedAt.isBefore(startOfToday),
        _HistoryRange.sevenDays => !session.startedAt.isBefore(
          now.subtract(const Duration(days: 7)),
        ),
        _HistoryRange.thirtyDays => !session.startedAt.isBefore(
          now.subtract(const Duration(days: 30)),
        ),
      };
      return matchesFilter && matchesRange;
    }).toList()..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  int? get _averageHealth {
    final measured = _sessions
        .where((s) => s.healthScore != null)
        .map((s) => s.healthScore!)
        .toList();
    if (measured.isEmpty) return null;
    return (measured.reduce((a, b) => a + b) / measured.length).round();
  }

  Duration get _totalDuration => _sessions.fold<Duration>(
    Duration.zero,
    (total, session) => total + session.duration,
  );

  Future<void> _clearHistory() async {
    if (_sessions.isEmpty || _isClearing) return;
    final confirmed = await AwesomeDialog(
      context: context,
      dialogType: DialogType.warning,
      animType: AnimType.topSlide,
      showCloseIcon: true,
      title: DgUiText.translate(context, 'Clear connection history?'),
      dialogBorderRadius: BorderRadius.circular(20),
      dialogBackgroundColor: background,
      dismissOnBackKeyPress: true,
      dismissOnTouchOutside: true,
      desc: DgUiText.translate(
        context,
        'This will remove ${_sessions.length} saved session${_sessions.length == 1 ? '' : 's'}. This action cannot be undone.',
      ),
      btnOkOnPress: () {
        Navigator.pop(context);
      },
      btnOkColor: red,
    ).show();
    if (confirmed != true || !mounted) return;

    setState(() => _isClearing = true);
    try {
      if (widget.onClearHistory != null) {
        await widget.onClearHistory!.call();
      } else {
        await ConnectionHistoryService.instance.clear();
      }
      if (!mounted) return;
      setState(() {
        _sessions.clear();
        _historySyncIssue = null;
      });
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_historyCacheKey);
      _showMessage('Connection history cleared.');
    } catch (error) {
      if (mounted) {
        _showMessageError('Could not clear history. ${_shortError(error)}');
      }
    } finally {
      if (mounted) setState(() => _isClearing = false);
    }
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

  void _showMessageError(String message) {
    Fluttertoast.showToast(
      msg: DgUiText.translate(context, message),
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 3,
      backgroundColor: red,
      textColor: Colors.white,
      fontSize: 14.0,
    );
  }

  String _shortError(Object error) {
    final value = error.toString().replaceFirst('Exception: ', '').trim();
    return value.length > 90 ? '${value.substring(0, 87)}...' : value;
  }

  void _openDetails(ConnectionHistoryEntry session) {
    widget.onSessionSelected?.call(session);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SessionDetailsSheet(
        session: session,
        deepBlue: _deepBlue,
        blue: _blue,
        green: _green,
        red: _red,
        line: _line,
        mutedBlue: _mutedBlue,
      ),
    );
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    _localHistorySubscription?.cancel();
    _durationTicker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleSessions = _filteredSessions;
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: DgUiText.translate(context, 'Back'),
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _deepBlue,
        ),
        title: const DgText(
          'Connection History',
          style: TextStyle(
            color: _deepBlue,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: DgUiText.translate(context, 'Clear history'),
            onPressed: _sessions.isEmpty || _isClearing ? null : _clearHistory,
            icon: _isClearing
                ? SpinKitChasingDots(
                  color: deepBlue,
                  size: 20,
                )
                : const Icon(Icons.delete_outline_rounded),
            color: _deepBlue,
          ),
          const Gap(4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  _buildSummary(),
                  if (_historySyncIssue != null) ...[
                    const Gap(9),
                    _buildSyncNotice(_historySyncIssue!),
                  ],
                  const Gap(20),
                  _buildOutcomeFilters(),
                  const Gap(12),
                  _buildRangeFilter(),
                  const Gap(18),
                  Row(
                    children: [
                      const Expanded(
                        child: DgText(
                          'Recent sessions',
                          style: TextStyle(
                            color: _deepBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      DgText(
                        '${visibleSessions.length} session${visibleSessions.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          color: _mutedBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Gap(10),
                  if (visibleSessions.isEmpty)
                    _buildEmptyState()
                  else
                    ...visibleSessions.map(
                      (session) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildSessionCard(session),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncNotice(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF5FF),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _line),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.cloud_off_outlined, color: _mutedBlue, size: 16),
        const Gap(8),
        Expanded(
          child: DgText(
            message,
            style: const TextStyle(
              color: _mutedBlue,
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildSummary() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE6F3FF), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_rounded, color: _blue, size: 21),
              Gap(8),
              DgText(
                'Your connections at a glance',
                style: TextStyle(
                  color: _deepBlue,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const Gap(15),
          Row(
            children: [
              Expanded(
                child: _SummaryValue(
                  value: '${_sessions.length}',
                  label: DgUiText.translate(context, 'Sessions'),
                  icon: Icons.swap_vert_rounded,
                  color: _blue,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _SummaryValue(
                  value: _averageHealth == null ? '—' : '$_averageHealth/100',
                  label: DgUiText.translate(context, 'Avg. measured health'),
                  icon: Icons.shield_outlined,
                  color: _green,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _SummaryValue(
                  value: _sessions.isEmpty
                      ? '—'
                      : DgUiText.formatDuration(context, _totalDuration),
                  label: DgUiText.translate(context, 'Total time'),
                  icon: Icons.schedule_rounded,
                  color: _mutedBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() => Container(
    width: 1,
    height: 53,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    color: _line,
  );

  Widget _buildOutcomeFilters() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FC),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          _outcomeTab('All', _HistoryFilter.all),
          _outcomeTab('Successful', _HistoryFilter.successful),
          _outcomeTab('Issues', _HistoryFilter.issues),
        ],
      ),
    );
  }

  Widget _outcomeTab(String label, _HistoryFilter filter) {
    final selected = _filter == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = filter),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
          decoration: BoxDecoration(
            color: selected ? _blue : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DgText(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : _mutedBlue,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRangeFilter() {
    const labels = ['All time', 'Today', '7 days', '30 days'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_HistoryRange.values.length, (index) {
          final range = _HistoryRange.values[index];
          final selected = _range == range;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _range = range),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFDCEEFF) : Colors.white,
                  border: Border.all(color: selected ? _blue : _line),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DgText(
                  labels[index],
                  style: TextStyle(
                    color: selected ? _blue : _mutedBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSessionCard(ConnectionHistoryEntry session) {
    final isIssue = session.status == ConnectionHistoryStatus.issue;
    final isActive = session.status == ConnectionHistoryStatus.active;
    final statusColor = isIssue ? _red : _green;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openDetails(session),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: _line),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: DgText(
                      session.flag,
                      style: const TextStyle(fontSize: 23),
                    ),
                  ),
                  const Gap(11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DgText(
                          session.serverName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _deepBlue,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Gap(4),
                        DgText(
                          '${DgUiText.dateLabel(context, session.startedAt)} · ${DgUiText.clockLabel(context, session.startedAt)}',
                          style: const TextStyle(
                            color: _mutedBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .11),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DgText(
                      isIssue
                          ? 'Interrupted'
                          : isActive
                          ? 'Active'
                          : 'Success',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const Gap(13),
              Container(height: 1, color: _line),
              const Gap(12),
              Row(
                children: [
                  Expanded(
                    child: _CompactMetric(
                      icon: Icons.timelapse_rounded,
                      label: DgUiText.translate(context, 'Duration'),
                      value: DgUiText.formatDuration(context, session.duration),
                    ),
                  ),
                  Expanded(
                    child: _CompactMetric(
                      icon: Icons.sports_esports_rounded,
                      label: DgUiText.translate(context, 'Activity'),
                      value: session.activity,
                    ),
                  ),
                  if (session.healthScore != null)
                    Expanded(
                      child: _CompactMetric(
                        icon: Icons.shield_outlined,
                        label: DgUiText.translate(context, 'Health'),
                        value: '${session.healthScore}/100',
                        valueColor: _healthColor(session.healthScore!),
                      ),
                    ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _mutedBlue,
                    size: 21,
                  ),
                ],
              ),
              if (isIssue && session.note != null) ...[
                const Gap(10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: _red,
                        size: 17,
                      ),
                      const Gap(7),
                      Expanded(
                        child: DgText(
                          session.note!,
                          style: const TextStyle(
                            color: Color(0xFF9C343C),
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasAnySessions = _sessions.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 34, 22, 34),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF5FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.history_rounded, color: _blue, size: 34),
          ),
          const Gap(15),
          DgText(
            hasAnySessions
                ? 'No matching sessions'
                : 'No connection history yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _deepBlue,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Gap(7),
          DgText(
            hasAnySessions
                ? 'Try another status or date range to see more sessions.'
                : 'Your saved connection sessions will appear here after you connect.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _mutedBlue,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          if (hasAnySessions) ...[
            const Gap(14),
            TextButton(
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.all(green),
                textStyle: WidgetStateProperty.all(
                  const TextStyle(color: green, fontWeight: FontWeight.bold),
                ),
              ),
              onPressed: () => setState(() {
                _filter = _HistoryFilter.all;
                _range = _HistoryRange.allTime;
              }),
              child: DgText('Reset filters'),
            ),
          ],
        ],
      ),
    );
  }

  Color _healthColor(int score) {
    if (score >= 80) return _green;
    if (score >= 60) return _amber;
    return _red;
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 19),
        const Gap(6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: DgText(
            value,
            style: const TextStyle(
              color: Color(0xFF12447F),
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const Gap(3),
        DgText(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFF7093B9),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFF12447F),
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFF7093B9), size: 14),
            const Gap(4),
            Flexible(
              child: DgText(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF7093B9), fontSize: 10),
              ),
            ),
          ],
        ),
        const Gap(5),
        DgText(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _SessionDetailsSheet extends StatelessWidget {
  const _SessionDetailsSheet({
    required this.session,
    required this.deepBlue,
    required this.blue,
    required this.green,
    required this.red,
    required this.line,
    required this.mutedBlue,
  });

  final ConnectionHistoryEntry session;
  final Color deepBlue;
  final Color blue;
  final Color green;
  final Color red;
  final Color line;
  final Color mutedBlue;

  @override
  Widget build(BuildContext context) {
    final statusColor = session.status == ConnectionHistoryStatus.issue
        ? red
        : green;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF5F9FD),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const Gap(20),
              Row(
                children: [
                  DgText(session.flag, style: const TextStyle(fontSize: 34)),
                  const Gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DgText(
                          session.serverName,
                          style: TextStyle(
                            color: deepBlue,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        DgText(
                          session.country,
                          style: TextStyle(color: mutedBlue, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DgText(
                      session.status == ConnectionHistoryStatus.active
                          ? 'Active'
                          : session.status == ConnectionHistoryStatus.successful
                          ? 'Successful'
                          : 'Issue',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const Gap(20),
              const DgText(
                'SESSION DETAILS',
                style: TextStyle(
                  color: Color(0xFF7093B9),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const Gap(8),
              _DetailRow(
                label: DgUiText.translate(context, 'Started'),
                value:
                    '${DgUiText.dateLabel(context, session.startedAt)} · ${DgUiText.clockLabel(context, session.startedAt)}',
              ),
              _DetailRow(
                label: DgUiText.translate(context, 'Duration'),
                value: DgUiText.formatDuration(context, session.duration),
              ),
              _DetailRow(
                label: DgUiText.translate(context, 'Activity profile'),
                value: session.activity,
              ),
              _DetailRow(
                label: DgUiText.translate(context, 'Connection health'),
                value: session.healthScore == null
                    ? 'Not measured'
                    : '${session.healthScore}/100',
              ),
              _DetailRow(
                label: DgUiText.translate(context, 'Data received'),
                value: _formatBytes(session.bytesReceived),
              ),
              _DetailRow(
                label: DgUiText.translate(context, 'Data sent'),
                value: _formatBytes(session.bytesSent),
              ),
              if (session.note != null) ...[
                const Gap(12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEEEE),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF9C8CC)),
                  ),
                  child: DgText(
                    session.note!,
                    style: const TextStyle(
                      color: Color(0xFF9C343C),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              const Gap(20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: blue,
                    side: BorderSide(color: line),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const DgText('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatBytes(int bytes) {
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(2)} GB';
    if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
    if (bytes >= kb) return '${(bytes / kb).toStringAsFixed(1)} KB';
    return '$bytes B';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFDCEBFA))),
      ),
      child: Row(
        children: [
          Expanded(
            child: DgText(
              label,
              style: const TextStyle(color: Color(0xFF7093B9), fontSize: 12),
            ),
          ),
          const Gap(12),
          Flexible(
            child: DgText(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF12447F),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
