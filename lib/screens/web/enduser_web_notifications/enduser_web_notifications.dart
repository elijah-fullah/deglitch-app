import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/notification_service.dart';

class EndUserWebNotifications extends StatefulWidget {
  const EndUserWebNotifications({super.key});

  @override
  State<EndUserWebNotifications> createState() => _EndUserWebNotificationsState();
}

class _EndUserWebNotificationsState extends State<EndUserWebNotifications> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _line = Color(0xFFDFE9F5);

  final _service = NotificationService.instance;
  static const _deep = Color(0xFF14275B);

  Future<void> _markRead(DgNotification item) async {
    if (item.isRead) return;
    try {
      await _service.markRead(item);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText(DgUiText.translate(context, 'Could not update this notification. Please try again.')),
            backgroundColor: red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return StreamBuilder<DgNotificationFeed>(
      stream: _service.watchNotifications(),
      builder: (context, snapshot) {
        final feed = snapshot.data;
        final items = feed?.items ?? const <DgNotification>[];
        final unread = items.where((item) => !item.isRead).length;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(width < 900 ? 16 : 28, 24, width < 900 ? 16 : 28, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DgText('ACCOUNT UPDATES', style: TextStyle(color: Color(0xFF7B91B8), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                            Gap(7),
                            DgText('Notifications', style: TextStyle(color: _navy, fontSize: 27, fontWeight: FontWeight.w800)),
                            Gap(5),
                            DgText('General announcements and personal account notices.', style: TextStyle(color: _muted, fontSize: 12)),
                          ],
                        ),
                      ),
                                          ],
                  ),
                  const Gap(18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _Summary(label: 'Notifications', value: '${items.length}'),
                      _Summary(label: 'Unread', value: '$unread'),
                      _Summary(label: 'Personal', value: '${items.where((e) => e.isPersonal).length}'),
                    ],
                  ),
                  const Gap(16),
                  if (snapshot.hasError || feed?.hasSyncIssue == true)
                    const _Notice('Your inbox could not be fully synchronized. Check your connection and refresh the page.')
                  else if (snapshot.connectionState == ConnectionState.waiting && feed == null)
                    const _Loading()
                  else if (items.isEmpty)
                    const _Empty()
                  else
                    Container(
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _line), borderRadius: BorderRadius.circular(15)),
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            _NotificationRow(item: items[i], onTap: () => _markRead(items[i])),
                            if (i != items.length - 1) const Divider(height: 1, indent: 18, endIndent: 18),
                          ],
                        ],
                      ),
                    ),
                  const Gap(12),
                  const DgText('Your account announcements and service updates appear here.', style: TextStyle(color: _muted, fontSize: 10, height: 1.5)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.item, required this.onTap});
  final DgNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFEAF4FF), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.campaign_outlined, color: Color(0xFF087CF0))),
              const Gap(12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: DgText(item.title, style: TextStyle(color: const Color(0xFF202F68), fontSize: 13, fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800))), if (!item.isRead) Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF087CF0), shape: BoxShape.circle))]),
                const Gap(5),
                DgText(item.body, style: const TextStyle(color: Color(0xFF66799B), fontSize: 11, height: 1.45)),
                const Gap(7),
                DgText('${item.category.toUpperCase()}  ·  ${item.isPersonal ? 'PERSONAL' : 'GENERAL'}  ·  ${item.createdAt?.toLocal().toString() ?? 'Date unavailable'}', style: const TextStyle(color: Color(0xFF93A2BB), fontSize: 9)),
              ])),
              const Gap(8),
              Icon(item.isRead ? Icons.check_circle_outline : Icons.mark_email_unread_outlined, color: const Color(0xFF8EA0BC), size: 17),
            ],
          ),
        ),
      );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFDFE9F5)), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisSize: MainAxisSize.min, children: [DgText('$label  ', style: const TextStyle(color: Color(0xFF7889A8), fontSize: 10)), DgText(value, style: const TextStyle(color: Color(0xFF202F68), fontSize: 12, fontWeight: FontWeight.w800))]));
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFFFF8EA), border: Border.all(color: const Color(0xFFF2E0BC)), borderRadius: BorderRadius.circular(12)), child: DgText(message, style: const TextStyle(color: Color(0xFF88652B), fontSize: 11)));
}

class _Loading extends StatelessWidget {
  const _Loading();
  static const _deep = Color(0xFF14275B);
  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.all(42), child: Center(
      child: SpinKitChasingDots(
        color: _deep,
        size: 20,
      )
  )
  );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) =>
      const Padding(
          padding: EdgeInsets.all(48),
          child: Center(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                        Icons.notifications_off_outlined,
                        color: Color(0xFF9AAAC2),
                        size: 36
                    ),
                    Gap(9),
                    DgText(
                        'You’re all caught up.',
                        style: TextStyle(
                            color: Color(0xFF7889A8),
                            fontSize: 12
                        )
                    )
                  ]
              )
          )
      );
}
