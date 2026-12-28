import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/notification_service.dart';

class SuperWebNotifications extends StatefulWidget {
  const SuperWebNotifications({super.key});

  @override
  State<SuperWebNotifications> createState() => _SuperWebNotificationsState();
}

class _SuperWebNotificationsState extends State<SuperWebNotifications> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _line = Color(0xFFDFE9F5);

  final _service = NotificationService.instance;
  bool _publishing = false;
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

  Future<void> _compose() async {
    final title = TextEditingController();
    final body = TextEditingController();
    final recipient = TextEditingController();
    var category = 'General';
    var sendToAll = true;
    String? dialogError;

    final result = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x990D1B36),
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final viewport = MediaQuery.sizeOf(dialogContext);
          final dialogWidth = (viewport.width - 36)
              .clamp(260.0, 620.0)
              .toDouble();
          final dialogHeight = (viewport.height - 36)
              .clamp(280.0, 660.0)
              .toDouble();
          final fieldDecoration = (String label, {String? hint}) => InputDecoration(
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
                  borderSide: const BorderSide(color: _blue, width: 1.3),
                ),
              );

          return Theme(
            data: Theme.of(dialogContext).copyWith(
              colorScheme: Theme.of(dialogContext).colorScheme.copyWith(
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 16, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFF57C9FB), Color(0xFF087CF0)],
                              ),
                              borderRadius: BorderRadius.all(Radius.circular(12)),
                            ),
                            child: const Icon(
                              Icons.campaign_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const Gap(12),
                          const Expanded(
                            child: DgText(
                              'Publish notification',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: DgUiText.translate(context, 'Close'),
                            onPressed: () => Navigator.pop(dialogContext, false),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 22),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: DgText(
                          'Create an announcement for all users or send an account-specific notice.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const Gap(14),
                    const Divider(height: 1, color: _line),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: title,
                              maxLength: 120,
                              decoration: fieldDecoration('Title'),
                            ),
                            const Gap(12),
                            TextField(
                              controller: body,
                              minLines: 4,
                              maxLines: 7,
                              maxLength: 1500,
                              decoration: fieldDecoration(
                                'Message',
                                hint: 'Write the notification message…',
                              ),
                            ),
                            const Gap(12),
                            DropdownButtonFormField<String>(
                              initialValue: category,
                              decoration: fieldDecoration('Category'),
                              items: const [
                                DropdownMenuItem(value: 'General', child: DgText('General')),
                                DropdownMenuItem(value: 'Security', child: DgText('Security')),
                                DropdownMenuItem(value: 'Maintenance', child: DgText('Maintenance')),
                                DropdownMenuItem(value: 'Update', child: DgText('Update')),
                              ],
                              onChanged: (value) => setDialogState(
                                () => category = value ?? 'General',
                              ),
                            ),
                            const Gap(12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7FAFE),
                                border: Border.all(color: _line),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        DgText(
                                          'Send to all users',
                                          style: TextStyle(
                                            color: _navy,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Gap(3),
                                        DgText(
                                          'Turn off to target one account.',
                                          style: TextStyle(
                                            color: _muted,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: sendToAll,
                                    activeColor: _blue,
                                    activeThumbColor: Colors.white,
                                    activeTrackColor: _blue,
                                    onChanged: (value) => setDialogState(
                                      () => sendToAll = value,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!sendToAll) ...[
                              const Gap(12),
                              TextField(
                                controller: recipient,
                                decoration: fieldDecoration(
                                  'Recipient account ID',
                                  hint: 'Enter the recipient Firebase UID',
                                ),
                              ),
                            ],
                            if (dialogError != null) ...[
                              const Gap(10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F1),
                                  border: Border.all(color: const Color(0xFFF3C6C8)),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: DgText(
                                  dialogError!,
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                      child: Row(
                        children: [
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            child: const DgText(
                              'Cancel',
                              style: TextStyle(color: _blue, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const Gap(8),
                          FilledButton.icon(
                            onPressed: () {
                              if (title.text.trim().isEmpty ||
                                  body.text.trim().isEmpty ||
                                  (!sendToAll && recipient.text.trim().isEmpty)) {
                                setDialogState(() {
                                  dialogError = sendToAll
                                      ? 'Enter both a title and message before publishing.'
                                      : 'Enter a title, message and recipient account ID.';
                                });
                                return;
                              }
                              Navigator.pop(dialogContext, true);
                            },
                            icon: const Icon(Icons.send_rounded, size: 15),
                            label: const DgText('Publish'),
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
        },
      ),
    );

    if (result != true) {
      title.dispose();
      body.dispose();
      recipient.dispose();
      return;
    }

    setState(() => _publishing = true);
    try {
      final published = await _service.publish(
        title: title.text.trim(),
        body: body.text.trim(),
        category: category,
        sendToAll: sendToAll,
        recipientUid: sendToAll ? null : recipient.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: DgText(DgUiText.translate(context, published.saved
                ? 'Notification saved. Push sent: ${published.pushSent}; failed: ${published.pushFailed}.'
                : 'The notification was not confirmed as saved.',)),
            backgroundColor: _deep,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(18),
          ),
        );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: DgText(DgUiText.translate(context, 'Could not publish the notification. Check your connection and try again.')),
              backgroundColor: red,
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(18),
            ),
          );
      }
    } finally {
      title.dispose();
      body.dispose();
      recipient.dispose();
      if (mounted) setState(() => _publishing = false);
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
                      FilledButton.icon(
                        onPressed: _publishing ? null : _compose,
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 18,
                        ),
                        label: DgText(
                          'Create notice',
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0878F9),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFDCE8F6),
                          disabledForegroundColor: const Color(0xFF879BB5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                          elevation: 2,
                          shadowColor: const Color(0xFF0878F9).withValues(alpha: 0.22),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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
                  const DgText('Publishing is handled by the authenticated DēGlitch API. The server checks the active Super role and saves the notification before attempting FCM delivery.', style: TextStyle(color: _muted, fontSize: 10, height: 1.5)),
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
