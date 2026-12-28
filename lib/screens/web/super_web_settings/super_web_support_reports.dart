import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:get/get.dart';
import '../../../controllers/auth_controller.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/support_service.dart';
import 'super_web_settings_components.dart';

/// Desktop/web support-report console for authorized super administrators.
/// Uses the same SupportService and SupportReport model as the mobile screen.
class SuperWebSupportReports extends StatefulWidget {
  const SuperWebSupportReports({super.key});

  @override
  State<SuperWebSupportReports> createState() =>
      _SuperWebSupportReportsState();
}

class _SuperWebSupportReportsState
    extends State<SuperWebSupportReports> {
  final SupportService _service = SupportService.instance;
  final List<SupportReport> _reports = <SupportReport>[];

  String? _nextCursor;
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadReports(reset: true);
  }

  Future<void> _loadReports({bool reset = false}) async {
    if (_loadingMore || (_loading && !reset)) return;

    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _nextCursor = null;
        _reports.clear();
      });
    } else {
      if (_nextCursor == null) return;

      setState(() {
        _loadingMore = true;
        _error = null;
      });
    }

    try {
      final page = await _service.fetchAdminReports(
        limit: 50,
        cursor: reset ? null : _nextCursor,
      );

      if (!mounted) return;

      setState(() {
        _reports.addAll(page.items);
        _nextCursor = page.nextCursor;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _refresh() => _loadReports(reset: true);

  bool _isSuper(String? role) {
    final normalized = (role ?? '').toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );

    return {'super', 'superadmin', 'superuser'}
        .contains(normalized);
  }

  String _dateLabel(DateTime? value) {
    if (value == null) {
      return DgUiText.translate(context, 'Date unavailable');
    }

    final local = value.toLocal();

    final date =
        '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';

    final time =
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';

    return '$date · $time';
  }

  String _display(
      dynamic value, {
        String fallback = 'Not available',
      }) {
    final text = value?.toString().trim() ?? '';

    return text.isEmpty
        ? DgUiText.translate(context, fallback)
        : text;
  }

  Color _statusColor(String status) {
    final value = status.toLowerCase().trim();

    if (value.contains('resolved') || value.contains('closed')) {
      return WebDgColors.green;
    }

    if (value.contains('pending') ||
        value.contains('open') ||
        value.contains('review')) {
      return WebDgColors.amber;
    }

    return WebDgColors.blue;
  }

  // ---------------------------------------------------------------------------
  // Report details dialog
  // ---------------------------------------------------------------------------

  void _openDetails(SupportReport report) {
    final reporter = report.reporter;
    final metadata = report.metadata;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final dialogHeight =
        (MediaQuery.sizeOf(dialogContext).height - 48)
            .clamp(360.0, 760.0)
            .toDouble();

        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: SizedBox(
            width: 920,
            height: dialogHeight,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    24, 20, 16, 16,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: WebDgColors.paleBlue,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.assignment_outlined,
                          color: WebDgColors.blue,
                          size: 23,
                        ),
                      ),
                      const Gap(13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.subject,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: WebDgColors.deepBlue,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Gap(8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                WebDgStatusPill(
                                  report.category,
                                  color: WebDgColors.blue,
                                ),
                                WebDgStatusPill(
                                  report.status.toUpperCase(),
                                  color: _statusColor(report.status),
                                ),
                                WebDgStatusPill(
                                  _dateLabel(report.createdAt),
                                  color: WebDgColors.mutedBlue,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Gap(8),
                      IconButton(
                        tooltip: DgUiText.translate(context, 'Close'),
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: WebDgColors.mutedBlue,
                      ),
                    ],
                  ),
                ),

                const Divider(
                  height: 1,
                  color: WebDgColors.line,
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      24, 18, 24, 24,
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        WebDgSectionHeading(
                          DgUiText.translate(
                            dialogContext,
                            'Report details',
                          ),
                        ),

                        WebDgPanel(
                          child: SelectableText(
                            report.description,
                            style: const TextStyle(
                              color: WebDgColors.deepBlue,
                              fontSize: 13,
                              height: 1.55,
                            ),
                          ),
                        ),

                        const Gap(4),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final reporterPanel = _detailPanel(
                              title: 'Reporter',
                              icon: Icons.person_outline_rounded,
                              children: [
                                _ReportDetailRow(
                                  'Name',
                                  _display(
                                    reporter['display_name'],
                                  ),
                                ),
                                _ReportDetailRow(
                                  'Email',
                                  _display(reporter['email']),
                                ),
                                _ReportDetailRow(
                                  'Phone',
                                  _display(reporter['phone']),
                                ),
                                _ReportDetailRow(
                                  'Country',
                                  _display(reporter['country']),
                                ),
                                _ReportDetailRow(
                                  'Account role',
                                  _display(reporter['role']),
                                ),
                                _ReportDetailRow(
                                  'Account type',
                                  _display(reporter['account_type']),
                                ),
                                _ReportDetailRow(
                                  'Account status',
                                  _display(
                                    reporter['account_status'],
                                  ),
                                ),
                                _ReportDetailRow(
                                  'Email verified',
                                  reporter['email_verified'] == true
                                      ? 'Yes'
                                      : 'No / not available',
                                ),
                                _ReportDetailRow(
                                  'User UID',
                                  _display(reporter['uid']),
                                ),
                              ],
                            );

                            final devicePanel = _detailPanel(
                              title: 'Device & app information',
                              icon: Icons.devices_other_rounded,
                              children: [
                                _ReportDetailRow(
                                  'Device',
                                  _display(
                                    metadata['device_model'],
                                  ),
                                ),
                                _ReportDetailRow(
                                  'Manufacturer',
                                  _display(
                                    metadata['manufacturer'],
                                  ),
                                ),
                                _ReportDetailRow(
                                  'Platform',
                                  _display(metadata['platform']),
                                ),
                                _ReportDetailRow(
                                  'OS version',
                                  _display(metadata['os_version']),
                                ),
                                _ReportDetailRow(
                                  'App version',
                                  _display(metadata['app_version']),
                                ),
                                _ReportDetailRow(
                                  'Build',
                                  _display(metadata['app_build']),
                                ),
                                _ReportDetailRow(
                                  'Locale',
                                  _display(metadata['locale']),
                                ),
                                _ReportDetailRow(
                                  'Timezone',
                                  _display(metadata['timezone']),
                                ),
                              ],
                            );

                            if (constraints.maxWidth < 720) {
                              return Column(
                                children: [
                                  reporterPanel,
                                  const Gap(14),
                                  devicePanel,
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Expanded(child: reporterPanel),
                                const Gap(14),
                                Expanded(child: devicePanel),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(
                  height: 1,
                  color: WebDgColors.line,
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20, 12, 20, 14,
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                      ),
                      label: DgText(
                        DgUiText.translate(
                          dialogContext,
                          'Close',
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: WebDgColors.deepBlue,
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailPanel({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebDgSectionHeading(
          title,
          trailing: Icon(
            icon,
            size: 17,
            color: WebDgColors.mutedBlue,
          ),
        ),
        WebDgPanel(
          child: Column(children: children),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Web page header
  // ---------------------------------------------------------------------------

  Widget _buildHeader() {
    return WebDgPanel(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;

          final intro = Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: WebDgColors.paleBlue,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFD5E9FC),
                  ),
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: WebDgColors.blue,
                  size: 26,
                ),
              ),
              const Gap(13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DgText(
                      DgUiText.translate(
                        context,
                        'Support reports',
                      ),
                      style: const TextStyle(
                        color: WebDgColors.deepBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Gap(4),
                    DgText(
                      DgUiText.translate(
                        context,
                        'Review reports submitted through Help & Support.',
                      ),
                      style: const TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final summary = Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              WebDgStatusPill(
                '${_reports.length} ${DgUiText.translate(context, 'loaded')}',
                color: WebDgColors.blue,
              ),
              if (_nextCursor != null)
                WebDgStatusPill(
                  DgUiText.translate(context, 'More available'),
                  color: WebDgColors.green,
                ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                intro,
                const Gap(14),
                summary,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: intro),
              const Gap(18),
              summary,
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Individual report card
  // ---------------------------------------------------------------------------

  Widget _buildReportCard(SupportReport report) {
    final reporterName = _display(
      report.reporter['display_name'],
      fallback: _display(
        report.reporter['email'],
        fallback: 'DēGlitch user',
      ),
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _openDetails(report),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: WebDgColors.line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x070F4380),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WebDgColors.deepBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const Gap(8),
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: WebDgColors.mutedBlue,
                  ),
                ],
              ),

              const Gap(8),

              Expanded(
                child: Text(
                  report.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WebDgColors.mutedBlue,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),

              const Gap(10),

              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  WebDgStatusPill(
                    report.category,
                    color: WebDgColors.blue,
                  ),
                  WebDgStatusPill(
                    report.status.toUpperCase(),
                    color: _statusColor(report.status),
                  ),
                ],
              ),

              const Gap(12),

              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 15,
                    color: WebDgColors.mutedBlue,
                  ),
                  const Gap(5),
                  Expanded(
                    child: Text(
                      reporterName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WebDgColors.deepBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Gap(8),
                  DgText(
                    _dateLabel(report.createdAt),
                    style: const TextStyle(
                      color: WebDgColors.mutedBlue,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Reports list, loading, empty and error states
  // ---------------------------------------------------------------------------

  Widget _buildContent() {
    if (_loading && _reports.isEmpty) {
      return const Center(
        child: SpinKitChasingDots(
          color: WebDgColors.blue,
          size: 30,
        ),
      );
    }

    if (_error != null && _reports.isEmpty) {
      return WebDgEmptyState(
        icon: Icons.cloud_off_rounded,
        title: DgUiText.translate(
          context,
          'Reports could not be loaded',
        ),
        message: _error!,
        action: OutlinedButton.icon(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: DgText(
            DgUiText.translate(context, 'Try again'),
          ),
        ),
      );
    }

    if (_reports.isEmpty) {
      return WebDgEmptyState(
        icon: Icons.inbox_outlined,
        title: DgUiText.translate(context, 'No reports yet'),
        message: DgUiText.translate(
          context,
          'New reports submitted through Help & Support will appear here.',
        ),
        action: TextButton.icon(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: DgText(
            DgUiText.translate(context, 'Refresh reports'),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      color: WebDgColors.blue,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: 12,
                top: 2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: DgText(
                      '${_reports.length} ${DgUiText.translate(context, 'reports loaded')}',
                      style: const TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_loadingMore)
                    SpinKitChasingDots(
                      color: WebDgColors.blue,
                      size: 30,
                    ),
                ],
              ),
            ),
          ),

          SliverGrid(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildReportCard(_reports[index]),
              childCount: _reports.length,
            ),
            gridDelegate:
            const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 620,
              mainAxisExtent: 220,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                top: 18,
                bottom: 24,
              ),
              child: Column(
                children: [
                  if (_error != null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: DgText(
                        'More reports could not be loaded',
                        style: TextStyle(
                          color: WebDgColors.red,
                          fontSize: 12,
                        ),
                      ),
                    ),

                  if (_nextCursor != null)
                    OutlinedButton.icon(
                      onPressed: _loadingMore
                          ? null
                          : () => _loadReports(),
                      icon: _loadingMore
                          ? SpinKitChasingDots(
                            color: WebDgColors.blue,
                            size: 30,
                          )
                          : const Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                      ),
                      label: DgText(
                        DgUiText.translate(
                          context,
                          _loadingMore
                              ? 'Loading…'
                              : 'Load more reports',
                        ),
                      ),
                    )
                  else
                    DgText(
                      DgUiText.translate(
                        context,
                        'You are all caught up',
                      ),
                      style: const TextStyle(
                        color: WebDgColors.mutedBlue,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Page
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AuthController>()) {
      return WebDgPageScaffold(
        showBackButton: false,
        title: DgUiText.translate(context, 'Support Reports'),
        child: WebDgEmptyState(
          icon: Icons.lock_outline_rounded,
          title: DgUiText.translate(context, 'Access unavailable'),
          message: DgUiText.translate(
            context,
            'Your account session could not be loaded.',
          ),
        ),
      );
    }

    return Obx(() {
      final profile = Get.find<AuthController>().myUser.value;

      if (!_isSuper(profile.role)) {
        return WebDgPageScaffold(
          showBackButton: false,
          title: DgUiText.translate(context, 'Support Reports'),
          child: WebDgEmptyState(
            icon: Icons.lock_outline_rounded,
            title: DgUiText.translate(context, 'Access restricted'),
            message: DgUiText.translate(
              context,
              'This area is available to authorized super administrators only.',
            ),
          ),
        );
      }

      return WebDgPageScaffold(
        showBackButton: false,
        title: DgUiText.translate(context, 'Support Reports'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: IconButton(
              tooltip: DgUiText.translate(
                context,
                'Refresh reports',
              ),
              onPressed: (_loading || _loadingMore)
                  ? null
                  : _refresh,
              icon: const Icon(
                Icons.refresh_rounded,
                color: WebDgColors.deepBlue,
              ),
            ),
          ),
        ],
        child: Column(
          children: [
            _buildHeader(),
            const Gap(18),
            Expanded(child: _buildContent()),
          ],
        ),
      );
    });
  }
}

// -----------------------------------------------------------------------------
// Report detail row
// -----------------------------------------------------------------------------

class _ReportDetailRow extends StatelessWidget {
  const _ReportDetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: DgText(
              DgUiText.translate(context, label),
              style: const TextStyle(
                color: WebDgColors.mutedBlue,
                fontSize: 11,
              ),
            ),
          ),
          const Gap(8),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                color: WebDgColors.deepBlue,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
