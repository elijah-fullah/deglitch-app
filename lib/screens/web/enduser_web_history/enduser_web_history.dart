import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/connection_history_service.dart';
import '../../../services/dg_ui_text.dart';

class EndUserWebHistory extends StatefulWidget {
  const EndUserWebHistory({super.key});

  @override
  State<EndUserWebHistory> createState() => _EndUserWebHistoryState();
}

class _EndUserWebHistoryState extends State<EndUserWebHistory> {
  final _service = ConnectionHistoryService.instance;
  final ScrollController _horizontalTableController = ScrollController();
  bool _clearing = false;
  static const _deep = Color(0xFF14275B);

  @override
  void dispose() {
    _horizontalTableController.dispose();
    super.dispose();
  }


  Future<void> _clear() async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x990D1B36),
      builder: (dialogContext) {
        const navy = Color(0xFF202F68);
        const blue = Color(0xFF087CF0);
        const muted = Color(0xFF7889A8);
        const line = Color(0xFFDFE9F5);
        const red = Color(0xFFD94350);

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(18),
          elevation: 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: line),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26182F5B),
                    blurRadius: 32,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                            Icons.history_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const Gap(12),
                        const Expanded(
                          child: DgText(
                            'Clear connection history',
                            style: TextStyle(
                              color: navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: DgUiText.translate(context, 'Close'),
                          onPressed: () =>
                              Navigator.pop(dialogContext, false),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),

                  // Description
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: DgText(
                        'Manage your saved connection activity.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),

                  const Gap(14),
                  const Divider(height: 1, color: line),

                  // Confirmation content
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DgText(
                          'Are you sure?',
                          style: TextStyle(
                            color: navy,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Gap(7),
                        const DgText(
                          'This removes the saved connection-history '
                              'records for your account. It does not disconnect '
                              'an active tunnel.',
                          style: TextStyle(
                            color: muted,
                            fontSize: 11,
                            height: 1.6,
                          ),
                        ),
                        const Gap(16),

                        // Warning panel
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF5F4),
                            border: Border.all(
                              color: const Color(0xFFF3D5D3),
                            ),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: red,
                                size: 19,
                              ),
                              Gap(10),
                              Expanded(
                                child: DgText(
                                  'This action cannot be undone. '
                                      'Your active VPN connection will remain '
                                      'unaffected.',
                                  style: TextStyle(
                                    color: Color(0xFF9F444A),
                                    fontSize: 10,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1, color: line),

                  // Footer actions
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
                        const Spacer(),
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, false),
                          child: const DgText(
                            'Cancel',
                            style: TextStyle(
                              color: blue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Gap(8),
                        FilledButton.icon(
                          onPressed: () =>
                              Navigator.pop(dialogContext, true),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 15,
                          ),
                          label: const DgText('Clear history'),
                          style: FilledButton.styleFrom(
                            backgroundColor: red,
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
      },
    );

    if (confirm != true) return;

    setState(() => _clearing = true);

    try {
      await _service.clear();

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: DgText('Connection history cleared.'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: _deep,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: DgText('Could not clear history: $error'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: red,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _clearing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.watch(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(width < 900 ? 16 : 28, 24, width < 900 ? 16 : 28, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      DgText('CONNECTION RECORDS', style: TextStyle(color: Color(0xFF7B91B8), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                      Gap(7),
                      DgText('Connection history', style: TextStyle(color: Color(0xFF202F68), fontSize: 27, fontWeight: FontWeight.w800)),
                      Gap(5),
                      DgText('Review session duration, gateway and traffic counters.', style: TextStyle(color: Color(0xFF7889A8), fontSize: 12)),
                    ])),
                    OutlinedButton.icon(
                      onPressed: _clearing || docs.isEmpty ? null : _clear,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                      ),
                      label: const DgText('Clear history'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: red,
                        disabledForegroundColor: Colors.grey,
                        side: BorderSide(color: red),
                        textStyle: GoogleFonts.montserrat(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ]),
                  const Gap(18),
                  if (snapshot.hasError)
                    _HistoryNotice('Connection history could not be loaded: ${snapshot.error}')
                  else if (snapshot.connectionState == ConnectionState.waiting && snapshot.data == null)
                    const Padding(
                        padding: EdgeInsets.all(42),
                        child: Center(
                            child: SpinKitChasingDots(
                              color: _deep,
                              size: 20,
                            ),
                        )
                    )
                  else if (docs.isEmpty)
                    const _HistoryNotice('No connection sessions have been recorded yet.')
                  else
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDFE9F5)), borderRadius: BorderRadius.circular(14)),
                      child: Scrollbar(
                        controller: _horizontalTableController,
                        thumbVisibility: true,
                        trackVisibility: true,
                        notificationPredicate: (notification) =>
                            notification.metrics.axis == Axis.horizontal,
                        child: SingleChildScrollView(
                          controller: _horizontalTableController,
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 1120),
                            child: DataTable(
                              headingRowHeight: 58,
                              dataRowMinHeight: 58,
                              dataRowMaxHeight: 66,
                              horizontalMargin: 24,
                              columnSpacing: 34,
                              headingTextStyle: const TextStyle(
                                color: Color(0xFF202F68),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                              dataTextStyle: const TextStyle(
                                color: Color(0xFF34415F),
                                fontSize: 13,
                              ),
                              columns: const [
                                DataColumn(label: DgText('Gateway')),
                                DataColumn(label: DgText('Activity')),
                                DataColumn(label: DgText('Status')),
                                DataColumn(label: DgText('Started')),
                                DataColumn(label: DgText('Duration')),
                                DataColumn(label: DgText('Received')),
                                DataColumn(label: DgText('Sent')),
                              ],
                              rows: [for (final doc in docs) _row(doc)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  const Gap(12),
                  const DgText('Traffic counters are recorded from device telemetry. Missing values remain blank rather than being estimated.', style: TextStyle(color: Color(0xFF8C9BB4), fontSize: 10)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  DataRow _row(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final started = _date(data['startedAt']);
    final duration = data['durationSeconds'];
    return DataRow(cells: [
      DataCell(DgText((data['serverName'] ?? data['serverId'] ?? 'Unknown').toString())),
      DataCell(DgText((data['activity'] ?? '—').toString())),
      DataCell(DgText((data['status'] ?? '—').toString())),
      DataCell(DgText(started?.toLocal().toString() ?? '—')),
      DataCell(DgText(duration is num ? _duration(duration.toInt()) : '—')),
      DataCell(DgText(_bytes(data['bytesReceived']))),
      DataCell(DgText(_bytes(data['bytesSent']))),
    ]);
  }

  DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : value is DateTime ? value : null;
  String _bytes(Object? value) => value is num ? '${(value / (1024 * 1024)).toStringAsFixed(2)} MB' : '—';
  String _duration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remaining = seconds % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m ${remaining}s';
    return '${remaining}s';
  }
}

class _HistoryNotice extends StatelessWidget {
  const _HistoryNotice(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDFE9F5)), borderRadius: BorderRadius.circular(13)), child: DgText(message, style: const TextStyle(color: Color(0xFF7889A8), fontSize: 11)));
}
