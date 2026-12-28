import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:get/get.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/support_service.dart';
import 'super_mobile_settings_components.dart';

class SuperMobileSupportReports extends StatefulWidget {
  const SuperMobileSupportReports({super.key});

  @override
  State<SuperMobileSupportReports> createState() =>
      _SuperMobileSupportReportsState();
}

class _SuperMobileSupportReportsState extends State<SuperMobileSupportReports> {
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
    return {'super', 'superadmin', 'superuser'}.contains(normalized);
  }

  String _dateLabel(DateTime? value) {
    if (value == null) return DgUiText.translate(context, 'Date unavailable');
    final local = value.toLocal();
    final date =
        '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
    final time =
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
    return '$date · $time';
  }

  String _display(dynamic value, {String fallback = 'Not available'}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? DgUiText.translate(context, fallback) : text;
  }

  void _openDetails(SupportReport report) {
    final reporter = report.reporter;
    final metadata = report.metadata;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.82,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
              Text(
                report.subject,
                style: const TextStyle(
                  color: DgColors.deepBlue,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Gap(8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ReportPill(label: report.category),
                  _ReportPill(label: report.status.toUpperCase()),
                  _ReportPill(label: _dateLabel(report.createdAt)),
                ],
              ),
              DgSectionHeading(DgUiText.translate(context, 'Report details')),
              DgPanel(
                child: SelectableText(
                  report.description,
                  style: const TextStyle(
                    color: DgColors.deepBlue,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
              DgSectionHeading(DgUiText.translate(context, 'Reporter')),
              DgPanel(
                child: Column(
                  children: [
                    _ReportDetailRow(
                      'Name',
                      _display(reporter['display_name']),
                    ),
                    _ReportDetailRow('Email', _display(reporter['email'])),
                    _ReportDetailRow('Phone', _display(reporter['phone'])),
                    _ReportDetailRow('Country', _display(reporter['country'])),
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
                      _display(reporter['account_status']),
                    ),
                    _ReportDetailRow(
                      'Email verified',
                      reporter['email_verified'] == true
                          ? 'Yes'
                          : 'No / not available',
                    ),
                    _ReportDetailRow('User UID', _display(reporter['uid'])),
                  ],
                ),
              ),
              DgSectionHeading(
                DgUiText.translate(context, 'Device & app information'),
              ),
              DgPanel(
                child: Column(
                  children: [
                    _ReportDetailRow(
                      'Device',
                      _display(metadata['device_model']),
                    ),
                    _ReportDetailRow(
                      'Manufacturer',
                      _display(metadata['manufacturer']),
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
                    _ReportDetailRow('Build', _display(metadata['app_build'])),
                    _ReportDetailRow('Locale', _display(metadata['locale'])),
                    _ReportDetailRow(
                      'Timezone',
                      _display(metadata['timezone']),
                    ),
                  ],
                ),
              ),
              const Gap(16),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: DgText(DgUiText.translate(sheetContext, 'Close')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading && _reports.isEmpty) {
      return Center(
        child: SpinKitChasingDots(
          color: deepBlue,
          size: 30,
        ),
      );
    }
    if (_error != null && _reports.isEmpty) {
      return _ReportsMessage(
        icon: Icons.cloud_off_rounded,
        title: DgUiText.translate(context, 'Reports could not be loaded'),
        message: _error!,
        action: TextButton.icon(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded),
          label: DgText(DgUiText.translate(context, 'Try again')),
        ),
      );
    }
    if (_reports.isEmpty) {
      return _ReportsMessage(
        icon: Icons.inbox_outlined,
        title: DgUiText.translate(context, 'No reports yet'),
        message: DgUiText.translate(
          context,
          'New reports submitted through Help & Support will appear here.',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      color: DgColors.blue,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _reports.length + 2,
        separatorBuilder: (_, __) => const Gap(10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: DgText(
                '${_reports.length} report${_reports.length == 1 ? '' : 's'} loaded · Pull down to refresh',
                style: const TextStyle(
                  color: DgColors.mutedBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }
          if (index == _reports.length + 1) {
            if (_nextCursor == null && !_loadingMore) {
              return _error == null
                  ? const Gap(10)
                  : DgText(
                      'More reports could not be loaded: $_error',
                      style: const TextStyle(color: DgColors.red, fontSize: 11),
                    );
            }
            return Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 18),
              child: Center(
                child: OutlinedButton.icon(
                  onPressed: _loadingMore || _nextCursor == null
                      ? null
                      : () => _loadReports(),
                  icon: _loadingMore
                      ? SpinKitChasingDots(
                        color: deepBlue,
                        size: 30,
                      )
                      : const Icon(Icons.expand_more_rounded),
                  label: DgText(
                    DgUiText.translate(
                      context,
                      _loadingMore ? 'Loading…' : 'Load more reports',
                    ),
                  ),
                ),
              ),
            );
          }

          final report = _reports[index - 1];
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
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: DgColors.line),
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
                              color: DgColors.deepBlue,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: DgColors.mutedBlue,
                        ),
                      ],
                    ),
                    const Gap(7),
                    Text(
                      report.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: DgColors.mutedBlue,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const Gap(12),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _ReportPill(label: report.category),
                        _ReportPill(label: report.status.toUpperCase()),
                      ],
                    ),
                    const Gap(10),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          size: 15,
                          color: DgColors.mutedBlue,
                        ),
                        const Gap(5),
                        Expanded(
                          child: Text(
                            reporterName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: DgColors.deepBlue,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        DgText(
                          _dateLabel(report.createdAt),
                          style: const TextStyle(
                            color: DgColors.mutedBlue,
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
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final profile = Get.find<AuthController>().myUser.value;
      if (!_isSuper(profile.role)) {
        return DgPageScaffold(
          title: DgUiText.translate(context, 'Support Reports'),
          child: _ReportsMessage(
            icon: Icons.lock_outline_rounded,
            title: DgUiText.translate(context, 'Access restricted'),
            message: DgUiText.translate(
              context,
              'This area is available to authorized super administrators only.',
            ),
          ),
        );
      }
      return DgPageScaffold(
        title: DgUiText.translate(context, 'Support Reports'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: IconButton(
              tooltip: DgUiText.translate(context, 'Refresh reports'),
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded, color: DgColors.deepBlue),
            ),
          ),
        ],
        child: _buildContent(),
      );
    });
  }
}

class _ReportsMessage extends StatelessWidget {
  const _ReportsMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: DgColors.blue, size: 42),
            const Gap(12),
            DgText(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: DgColors.deepBlue,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap(7),
            DgText(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: DgColors.mutedBlue,
                fontSize: 12,
                height: 1.45,
              ),
            ),
            if (action != null) ...[const Gap(12), action!],
          ],
        ),
      ),
    );
  }
}

class _ReportPill extends StatelessWidget {
  const _ReportPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: DgColors.paleBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DgText(
        label,
        style: const TextStyle(
          color: DgColors.deepBlue,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ReportDetailRow extends StatelessWidget {
  const _ReportDetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: DgText(
              DgUiText.translate(context, label),
              style: const TextStyle(color: DgColors.mutedBlue, fontSize: 11),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                color: DgColors.deepBlue,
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
