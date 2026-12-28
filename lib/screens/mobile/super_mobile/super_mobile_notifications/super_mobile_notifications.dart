import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/notification_service.dart';
import '../../../../services/push_notification_service.dart';

class SuperMobileNotifications extends StatefulWidget {
  const SuperMobileNotifications({super.key});

  @override
  State<SuperMobileNotifications> createState() =>
      _SuperMobileNotificationsState();
}

class _SuperMobileNotificationsState extends State<SuperMobileNotifications> {
  static const _page = Color(0xFFF3F8FD);
  static const _blue = Color(0xFF0878F9);
  static const _deep = Color(0xFF12447F);
  static const _muted = Color(0xFF7193B7);
  static const Color _deepBlue = Color(0xFF12447F);

  late Stream<DgNotificationFeed> _notifications;
  bool _registeringPush = false;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _notifications = NotificationService.instance.watchNotifications();
  }

  void _refresh() {
    setState(() {
      _notifications = NotificationService.instance.watchNotifications();
    });
  }

  String _date(BuildContext context, DateTime? date) {
    if (date == null) return DgUiText.translate(context, 'Just now');
    final local = date.toLocal();
    final difference = DateTime.now().difference(local);
    if (difference.isNegative) {
      return DgUiText.translate(context, 'Recent');
    }
    if (difference.inMinutes < 1) {
      return DgUiText.translate(context, 'Just now');
    }
    if (difference.inDays < 1) {
      return DgUiText.relativeTime(context, difference);
    }
    return DgUiText.dateLabel(context, local);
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

  Future<void> _enablePush() async {
    setState(() => _registeringPush = true);

    var message = 'Push notifications are enabled on this device.';

    try {
      await PushNotificationService.instance.registerCurrentInstallation();
    } catch (error) {
      message = error is PushNotificationException
          ? error.message
          : 'Push notifications could not be enabled: $error';
    } finally {
      if (mounted) {
        setState(() => _registeringPush = false);
      }
    }

    if (!mounted) return;

    _showMessage(message);
  }

  Future<void> _composeNotification() async {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    final recipientController = TextEditingController();
    var audience = 'all';
    var category = 'General';
    final formKey = GlobalKey<FormState>();

    final submit = await showDialog<bool>(
      context: context,
      barrierDismissible: !_publishing,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const DgText('Create notification'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const DgText(
                      'Publish an app announcement or send a personal account update.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const Gap(14),
                    DropdownButtonFormField<String>(
                      initialValue: audience,
                      decoration: InputDecoration(
                        labelText: DgUiText.translate(context, 'Audience'),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'all',
                          child: DgText('All users'),
                        ),
                        DropdownMenuItem(
                          value: 'personal',
                          child: DgText('One user'),
                        ),
                      ],
                      onChanged: _publishing
                          ? null
                          : (value) =>
                                setDialogState(() => audience = value ?? 'all'),
                    ),
                    if (audience == 'personal') ...[
                      const Gap(10),
                      TextFormField(
                        controller: recipientController,
                        decoration: InputDecoration(
                          labelText: DgUiText.translate(
                            context,
                            'Recipient Firebase UID',
                          ),
                          hintText: DgUiText.translate(
                            context,
                            'Paste the recipient user UID',
                          ),
                        ),
                        validator: (value) =>
                            audience == 'personal' &&
                                (value == null || value.trim().isEmpty)
                            ? DgUiText.translate(context, 'Enter the recipient UID.')
                            : null,
                      ),
                    ],
                    const Gap(10),
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: InputDecoration(
                        labelText: DgUiText.translate(context, 'Category'),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'General',
                          child: DgText('General'),
                        ),
                        DropdownMenuItem(
                          value: 'Maintenance',
                          child: DgText('Maintenance'),
                        ),
                        DropdownMenuItem(
                          value: 'Security',
                          child: DgText('Security'),
                        ),
                        DropdownMenuItem(
                          value: 'Account',
                          child: DgText('Account'),
                        ),
                        DropdownMenuItem(
                          value: 'Product update',
                          child: DgText('Product update'),
                        ),
                      ],
                      onChanged: _publishing
                          ? null
                          : (value) => setDialogState(
                              () => category = value ?? 'General',
                            ),
                    ),
                    const Gap(10),
                    TextFormField(
                      controller: titleController,
                      maxLength: 120,
                      decoration: InputDecoration(
                        labelText: DgUiText.translate(context, 'Title'),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? DgUiText.translate(context, 'Enter a title.')
                          : null,
                    ),
                    const Gap(8),
                    TextFormField(
                      controller: bodyController,
                      maxLength: 1500,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: DgUiText.translate(context, 'Message'),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? DgUiText.translate(context, 'Enter a message.')
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _publishing
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: const DgText('Cancel'),
            ),
            FilledButton(
              onPressed: _publishing
                  ? null
                  : () {
                      if (formKey.currentState?.validate() == true) {
                        Navigator.of(dialogContext).pop(true);
                      }
                    },
              child: const DgText('Publish'),
            ),
          ],
        ),
      ),
    );

    if (submit != true || !mounted) {
      titleController.dispose();
      bodyController.dispose();
      recipientController.dispose();
      return;
    }

    setState(() => _publishing = true);
    try {
      final result = await NotificationService.instance.publish(
        title: titleController.text,
        body: bodyController.text,
        category: category,
        sendToAll: audience == 'all',
        recipientUid: audience == 'personal' ? recipientController.text : null,
      );
      if (!mounted) return;
      _refresh();
      Fluttertoast.showToast(
        msg: DgUiText.translate(
          context,
          result.message ??
              'Notification saved. Push sent to ${result.pushSent} device(s); ${result.pushFailed} failed.',
        ),
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        timeInSecForIosWeb: 3,
        backgroundColor: deepBlue,
        textColor: Colors.white,
        fontSize: 14.0,
      );
    } catch (error) {
      if (mounted) {
        Fluttertoast.showToast(
          msg: DgUiText.translate(
            context,
            'Notification could not be published: $error',
          ),
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          timeInSecForIosWeb: 3,
          backgroundColor: red,
          textColor: Colors.white,
          fontSize: 14.0,
        );
      }
    } finally {
      titleController.dispose();
      bodyController.dispose();
      recipientController.dispose();
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _page,
    appBar: AppBar(
      backgroundColor: _page,
      elevation: 0,
      leading: IconButton(
        tooltip: DgUiText.translate(context, 'Back'),
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        color: _deepBlue,
      ),
      title: const DgText(
        'Notifications',
        style: TextStyle(color: _deep, fontWeight: FontWeight.w800),
      ),
      iconTheme: const IconThemeData(color: _deep),
      actions: [
        IconButton(
          tooltip: DgUiText.translate(context, 'Enable push notifications'),
          onPressed: _registeringPush ? null : _enablePush,
          icon: _registeringPush
              ? SpinKitChasingDots(
            color: deepBlue,
            size: 30,
          )
              : const Icon(Icons.notifications_active_outlined),
        ),
        IconButton(
          tooltip: DgUiText.translate(context, 'Create notification'),
          onPressed: _publishing ? null : _composeNotification,
          icon: const Icon(Icons.add_alert_outlined),
        ),
        const Gap(4),
      ],
    ),
    body: StreamBuilder<DgNotificationFeed>(
      stream: _notifications,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // A denied/unavailable feed is not proof that the device is
          // offline. Keep the same calm illustrated empty inbox.
          return _emptyState(hasSyncIssue: true);
        }
        if (!snapshot.hasData) {
          return const Center(child: SpinKitChasingDots(
            color: _blue,
            size: 20,
          ),);
        }
        final feed = snapshot.data!;
        final items = feed.items;
        if (items.isEmpty) return _emptyState(hasSyncIssue: feed.hasSyncIssue);
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Gap(10),
            itemBuilder: (context, index) => _notificationCard(items[index]),
          ),
        );
      },
    ),
  );

  Widget _notificationCard(DgNotification item) => Material(
    color: item.isRead ? Colors.white : const Color(0xFFEAF5FF),
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: item.isRead
          ? null
          : () async {
              try {
                await NotificationService.instance.markRead(item);
              } catch (error) {
                if (mounted) {
                  Fluttertoast.showToast(
                    msg: DgUiText.translate(
                      context,
                      'Could not mark as read: $error',
                    ),
                    toastLength: Toast.LENGTH_LONG,
                    gravity: ToastGravity.BOTTOM,
                    timeInSecForIosWeb: 3,
                    backgroundColor: red,
                    textColor: Colors.white,
                    fontSize: 14.0,
                  );
                }
              }
            },
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: Color(0xFFDCEEFF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                item.isPersonal
                    ? Icons.person_outline_rounded
                    : Icons.campaign_outlined,
                color: _blue,
              ),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DgText(
                          item.title,
                          style: const TextStyle(
                            color: _deep,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: _blue,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const Gap(5),
                  DgText(
                    item.body,
                    style: const TextStyle(
                      color: Color(0xFF607F9F),
                      height: 1.4,
                      fontSize: 12,
                    ),
                  ),
                  const Gap(8),
                  DgText(
                    '${DgUiText.translate(context, item.isPersonal ? 'Personal' : item.category).toUpperCase()}  ·  ${_date(context, item.createdAt)}',
                    style: const TextStyle(
                      color: Color(0xFF8AA5C0),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .4,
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

  Widget _emptyState({bool hasSyncIssue = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 124,
            height: 108,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE3F1FF),
                    shape: BoxShape.circle,
                  ),
                ),
                const Positioned(
                  top: 8,
                  right: 10,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 17,
                    color: Color(0xFF66B5FF),
                  ),
                ),
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 55,
                  color: _blue,
                ),
                const Positioned(
                  bottom: 9,
                  left: 13,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 22,
                    color: Color(0xFF23B58C),
                  ),
                ),
              ],
            ),
          ),
          const Gap(14),
          const DgText(
            "You're all caught up",
            style: TextStyle(
              color: _deep,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Gap(6),
          const DgText(
            'There are no notifications right now. Announcements and updates for your account will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),
          if (hasSyncIssue) ...[
            const Gap(8),
            const DgText(
              'Some notification sources could not be refreshed. Your inbox is still available.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 10, height: 1.4),
            ),
          ],
        ],
      ),
    ),
  );
}
