import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:de_glitch/screens/mobile/enduser_mobile/enduser_mobile_profile/enduser_mobile_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/support_service.dart';

@immutable
class DgHelpTopic {
  const DgHelpTopic({
    required this.question,
    required this.answer,
    this.category = 'Getting started',
  });
  final String question;
  final String answer;
  final String category;
}

class EndUserMobileHelpSupport extends StatefulWidget {
  const EndUserMobileHelpSupport({
    super.key,
    this.appVersion = '1.1',
    this.onContactSupport,
    this.onReportIssue,
    this.onRunDiagnostics,
    this.topics = const [],
  });

  final String appVersion;
  final VoidCallback? onContactSupport;
  final VoidCallback? onReportIssue;
  final VoidCallback? onRunDiagnostics;
  final List<DgHelpTopic> topics;

  @override
  State<EndUserMobileHelpSupport> createState() => _EndUserMobileHelpSupportState();
}

class _EndUserMobileHelpSupportState extends State<EndUserMobileHelpSupport> {
  final _searchController = TextEditingController();
  String _query = '';
  String _category = 'All';
  late List<DgHelpTopic> _topics;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _faqSubscription;
  String? _faqStatus;
  final _supportService = SupportService.instance;

  @override
  void initState() {
    super.initState();
    _topics = widget.topics.isEmpty ? _defaultTopics : widget.topics;
    _searchController.addListener(
      () =>
          setState(() => _query = _searchController.text.trim().toLowerCase()),
    );
    _faqSubscription = _supportService.watchPublishedFaqs().listen(
      (snapshot) {
        if (!mounted) return;
        final published = snapshot.docs
            .map((doc) {
              final data = doc.data();
              return DgHelpTopic(
                question: data['question'] as String? ?? 'Help article',
                answer: data['answer'] as String? ?? '',
                category: data['category'] as String? ?? 'Getting started',
              );
            })
            .where(
              (topic) =>
                  topic.question.trim().isNotEmpty &&
                  topic.answer.trim().isNotEmpty,
            )
            .toList();
        setState(() {
          if (published.isNotEmpty) _topics = published;
          _faqStatus = published.isEmpty
              ? 'Showing DēGlitch help articles while new published articles are unavailable.'
              : null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(
          () => _faqStatus =
              'Showing the built-in help articles. Published support content could not be refreshed.',
        );
        debugPrint('Support FAQ stream error: $error');
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _faqSubscription?.cancel();
    super.dispose();
  }

  List<DgHelpTopic> get _visibleTopics => _topics.where((topic) {
    final matchesQuery =
        _query.isEmpty ||
        topic.question.toLowerCase().contains(_query) ||
        topic.answer.toLowerCase().contains(_query);
    final matchesCategory = _category == 'All' || topic.category == _category;
    return matchesQuery && matchesCategory;
  }).toList();

  static const _defaultTopics = <DgHelpTopic>[
    DgHelpTopic(
      question: 'How do I connect?',
      answer:
          'Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.',
      category: 'Connection',
    ),
    DgHelpTopic(
      question: 'Why is my connection slow?',
      answer:
          'Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.',
      category: 'Connection',
    ),
    DgHelpTopic(
      question: 'What does Lite Mode do?',
      answer:
          'Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.',
      category: 'Features',
    ),
    DgHelpTopic(
      question: 'How do I change my activity profile?',
      answer:
          'Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.',
      category: 'Features',
    ),
    DgHelpTopic(
      question: 'Where can I review past connections?',
      answer:
          'Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.',
      category: 'Account & data',
    ),
    DgHelpTopic(
      question: 'How is my data handled?',
      answer:
          'Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.',
      category: 'Account & data',
    ),
  ];

  void _open(String label, VoidCallback? callback) {
    if (callback != null) {
      callback();
      return;
    }
    if (label == 'Diagnostics') {
      final isWebWorkspace = GoRouterState.of(
        context,
      ).uri.path.startsWith('/enduser-web/');
      if (isWebWorkspace) {
        context.go('/enduser-web/diagnostics');
      } else {
        context.goNamed('enduser-mobile-diagnostics');
      }
    } else if (label == 'Contact support') {
      _openSupportRequest(isReport: false);
    } else if (label == 'Report a problem') {
      _openSupportRequest(isReport: true);
    }
  }

  Future<void> _openSupportRequest({required bool isReport}) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SupportRequestSheet(
        isReport: isReport,
        supportService: _supportService,
      ),
    );

    if (submitted == true && mounted) {
      dgShowMessage(
        context,
        'Your request has been submitted to DēGlitch support.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      'All',
      ..._topics.map((topic) => topic.category),
    }.toList();
    return DgPageScaffold(
      title: DgUiText.translate(context, 'Help & Support'),
      child: ListView(
        children: [
          const Gap(8),
          DgPanel(
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: DgColors.paleBlue,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: DgColors.blue,
                    size: 30,
                  ),
                ),
                const Gap(12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DgText(
                        'How can we help?',
                        style: TextStyle(
                          color: DgColors.deepBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Gap(4),
                      DgText(
                        'Find answers or get help with your connection.',
                        style: TextStyle(
                          color: DgColors.mutedBlue,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const DgSectionHeading('Quick support'),
          Row(
            children: [
              Expanded(
                child: _SupportAction(
                  icon: Icons.speed_rounded,
                  title: DgUiText.translate(context, 'Run diagnostics'),
                  onTap: () => _open('Diagnostics', widget.onRunDiagnostics),
                ),
              ),
              const Gap(10),
              Expanded(
                child: _SupportAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: DgUiText.translate(context, 'Contact support'),
                  onTap: () =>
                      _open('Contact support', widget.onContactSupport),
                ),
              ),
            ],
          ),
          const Gap(10),
          DgOutlineButton(
            label: DgUiText.translate(context, 'Report a problem'),
            icon: Icons.flag_outlined,
            foregroundColor: DgColors.deepBlue,
            onPressed: () => _open('Report a problem', widget.onReportIssue),
          ),
          if (_faqStatus != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: DgText(
                _faqStatus!,
                style: const TextStyle(
                  color: DgColors.mutedBlue,
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
          const DgSectionHeading('Frequently asked questions'),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: DgUiText.translate(context, 'Search help articles'),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: DgColors.mutedBlue,
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => _searchController.clear(),
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: DgColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: DgColors.line),
              ),
            ),
          ),
          const Gap(10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories.map((category) {
                final isSelected = _category == category;

                return Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: DgText(category),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        _category = category;
                      });
                    },
                    selectedColor: DgColors.blue,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : DgColors.deepBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(
                      color: isSelected ? DgColors.blue : DgColors.line,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const Gap(10),

          if (_visibleTopics.isEmpty)
            // Keep your existing empty-state widget here.
            DgEmptyState(
              icon: Icons.search_off_rounded,
              title: DgUiText.translate(context, 'No matching articles'),
              message: DgUiText.translate(
                context,
                'Try another phrase or choose a different category.',
              ),
            )
          else
            DgPanel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: Column(
                children: _visibleTopics
                    .asMap()
                    .entries
                    .map(
                      (entry) => Column(
                        children: [
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: const EdgeInsets.only(
                              left: 2,
                              right: 2,
                              bottom: 14,
                            ),
                            iconColor: DgColors.blue,
                            collapsedIconColor: DgColors.mutedBlue,
                            title: DgText(
                              entry.value.question,
                              style: const TextStyle(
                                color: DgColors.deepBlue,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: DgText(
                                  entry.value.answer,
                                  style: const TextStyle(
                                    color: DgColors.mutedBlue,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (entry.key != _visibleTopics.length - 1)
                            const Divider(height: 1, color: DgColors.line),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          const Gap(14),
          Center(
            child: DgText(
              'DēGlitch v${widget.appVersion}',
              style: const TextStyle(color: DgColors.mutedBlue, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

/// Owns the form controllers for the complete bottom-sheet route lifecycle.
/// In particular, they remain alive during the reverse-dismiss animation.
class _SupportRequestSheet extends StatefulWidget {
  const _SupportRequestSheet({
    required this.isReport,
    required this.supportService,
  });

  final bool isReport;
  final SupportService supportService;

  @override
  State<_SupportRequestSheet> createState() => _SupportRequestSheetState();
}

class _SupportRequestSheetState extends State<_SupportRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subjectController;
  late final TextEditingController _descriptionController;
  late String _category;
  bool _submitting = false;
  bool _subjectEdited = false;
  bool _updatingSubjectDefault = false;

  String get _subjectSource =>
      widget.isReport ? 'Report a problem' : 'Support request';

  @override
  void initState() {
    super.initState();
    _subjectController = TextEditingController();
    _descriptionController = TextEditingController();
    _subjectController.addListener(_trackSubjectEdit);
    _category = widget.isReport ? 'Bug report' : 'Account & connectivity';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh the app-provided default subject when a runtime translation
    // arrives, but never overwrite text the user has started editing.
    if (!_subjectEdited) {
      final translatedDefault = DgUiText.translate(context, _subjectSource);
      if (_subjectController.text != translatedDefault) {
        _updatingSubjectDefault = true;
        _subjectController.value = TextEditingValue(
          text: translatedDefault,
          selection: TextSelection.collapsed(offset: translatedDefault.length),
        );
        _updatingSubjectDefault = false;
      }
    }
  }

  void _trackSubjectEdit() {
    if (!_updatingSubjectDefault) _subjectEdited = true;
  }

  @override
  void dispose() {
    _subjectController.removeListener(_trackSubjectEdit);
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    try {
      await widget.supportService.createTicket(
        category: _category,
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      final message = error is SupportServiceException
          ? error.message
          : error is FirebaseException && error.code == 'permission-denied'
          ? 'We could not submit your request. Please sign in again and retry.'
          : 'We could not submit your request. Please check your connection and try again.';
      if (mounted) dgShowMessageError(context, message);
      debugPrint('Support ticket submit error: $error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: ListView(
              shrinkWrap: true,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: DgColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const Gap(16),
                DgText(
                  widget.isReport ? 'Report a problem' : 'Contact support',
                  style: const TextStyle(
                    color: DgColors.deepBlue,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: DgUiText.translate(context, 'Category'),
                  ),
                  items:
                      const [
                        'Account & connectivity',
                        'Billing & plan',
                        'Bug report',
                        'Feedback',
                        'Other',
                      ].map((value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: DgText(value),
                        );
                      }).toList(),
                  onChanged: _submitting
                      ? null
                      : (value) =>
                            setState(() => _category = value ?? _category),
                ),
                const Gap(10),
                TextFormField(
                  controller: _subjectController,
                  maxLength: 160,
                  decoration: InputDecoration(
                    labelText: DgUiText.translate(context, 'Subject'),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? DgUiText.translate(context, 'Enter a subject.')
                      : null,
                ),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 4,
                  maxLines: 7,
                  maxLength: 6000,
                  decoration: InputDecoration(
                    labelText: DgUiText.translate(context, 'How can we help?'),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) =>
                      value == null || value.trim().length < 10
                      ? DgUiText.translate(
                          context,
                          'Please provide at least 10 characters.',
                        )
                      : null,
                ),
                Container(
                  margin: const EdgeInsets.only(top: 4, bottom: 14),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: DgColors.paleBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DgText(
                    DgUiText.translate(
                      context,
                      'Available account, device and app details are attached automatically. Passwords, VPN keys and private credentials are never included.',
                    ),
                    style: const TextStyle(
                      color: DgColors.mutedBlue,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ),
                const Gap(12),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? SpinKitChasingDots(
                        color: deepBlue,
                        size: 30,
                      )
                      : const Icon(Icons.send_rounded),
                  label: DgText(
                    _submitting
                        ? 'Submitting…'
                        : (widget.isReport ? 'Submit report' : 'Send request'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SupportAction extends StatelessWidget {
  const _SupportAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DgColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: DgColors.paleBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: DgColors.blue),
            ),
            const Gap(12),
            DgText(
              title,
              style: const TextStyle(
                color: DgColors.deepBlue,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap(3),
            const DgText(
              'Tap to open',
              style: TextStyle(color: DgColors.mutedBlue, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}
