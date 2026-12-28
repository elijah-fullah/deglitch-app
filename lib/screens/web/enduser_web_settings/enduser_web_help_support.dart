import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:de_glitch/screens/web/enduser_web_settings/enduser_web_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/support_service.dart';
import '../../../widgets/deglitch_brand.dart';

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

class EndUserWebHelpSupport extends StatefulWidget {
  const EndUserWebHelpSupport({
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
  State<EndUserWebHelpSupport> createState() => _EndUserWebHelpSupportState();
}

class _EndUserWebHelpSupportState extends State<EndUserWebHelpSupport> {
  final _searchController = TextEditingController();
  String _query = '';
  String _category = 'All';
  late List<DgHelpTopic> _topics;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _faqSubscription;
  String? _faqStatus;
  final _supportService = SupportService.instance;
  static const _blue = Color(0xFF087CF0);
  static const _line = Color(0xFFDFE9F5);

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
      context.go('/enduser-web/diagnostics');
    } else if (label == 'Contact support') {
      _openSupportRequest(isReport: false);
    } else if (label == 'Report a problem') {
      _openSupportRequest(isReport: true);
    }
  }

  Future<void> _openSupportRequest({required bool isReport}) async {
    final submitted = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x990D1B36),
      builder: (_) => _SupportRequestDialog(
        isReport: isReport,
        supportService: _supportService,
      ),
    );

    if (submitted == true && mounted) {
      webDgShowMessage(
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
    return WebDgPageScaffold(
      showBackButton: false,
      title: DgUiText.translate(context, 'Help & Support'),
      child: ListView(
        children: [
          const Gap(8),
          WebDgPanel(
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: WebDgColors.paleBlue,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: WebDgColors.blue,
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
                          color: WebDgColors.deepBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Gap(4),
                      DgText(
                        'Find answers or get help with your connection.',
                        style: TextStyle(
                          color: WebDgColors.mutedBlue,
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
          const WebDgSectionHeading('Quick support'),
          LayoutBuilder(
            builder: (context, constraints) {
              final runDiagnostics = _SupportAction(
                icon: Icons.speed_rounded,
                title: DgUiText.translate(context, 'Run diagnostics'),
                onTap: () => _open('Diagnostics', widget.onRunDiagnostics),
              );
              final contactSupport = _SupportAction(
                icon: Icons.chat_bubble_outline_rounded,
                title: DgUiText.translate(context, 'Contact support'),
                onTap: () => _open('Contact support', widget.onContactSupport),
              );
              if (true && constraints.maxWidth < 640) {
                return Column(
                  children: [
                    runDiagnostics,
                    const Gap(10),
                    contactSupport,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: runDiagnostics),
                  const Gap(10),
                  Expanded(child: contactSupport),
                ],
              );
            },
          ),
          const Gap(10),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: OutlinedButton.icon(
              onPressed: () => _open('Report a problem', widget.onReportIssue),
              icon: const Icon(Icons.flag_outlined, size: 19),
              label: DgText(
                DgUiText.translate(context, 'Report a problem'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: WebDgColors.deepBlue,
                backgroundColor: const Color(0xFFE3EDF7),
                side: const BorderSide(color: Color(0xFFB8CDE2), width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
          if (_faqStatus != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: DgText(
                _faqStatus!,
                style: const TextStyle(
                  color: WebDgColors.mutedBlue,
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
          const WebDgSectionHeading('Frequently asked questions'),
          TextField(
            controller: _searchController,
            style: GoogleFonts.montserrat(
                textStyle: TextStyle(
                  color: deglitchNavy,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                )
            ),
            decoration: InputDecoration(
              hintText: DgUiText.translate(context, 'Search help articles'),
              hintStyle: GoogleFonts.montserrat(
                  textStyle: TextStyle(
                    color: deglitchNavy,
                    fontSize: 12,
                  )
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 18,
                color: deglitchNavy,
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => _searchController.clear(),
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.9),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _blue, width: 1.4)),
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
                    selectedColor: WebDgColors.blue,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : WebDgColors.deepBlue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(
                      color: isSelected ? WebDgColors.blue : WebDgColors.line,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const Gap(10),

          if (_visibleTopics.isEmpty)
            // Keep your existing empty-state widget here.
            WebDgEmptyState(
              icon: Icons.search_off_rounded,
              title: DgUiText.translate(context, 'No matching articles'),
              message: DgUiText.translate(
                context,
                'Try another phrase or choose a different category.',
              ),
            )
          else
            WebDgPanel(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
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
                            iconColor: WebDgColors.blue,
                            collapsedIconColor: WebDgColors.mutedBlue,
                            title: DgText(
                              entry.value.question,
                              style: const TextStyle(
                                color: WebDgColors.deepBlue,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: DgText(
                                  entry.value.answer,
                                  style: const TextStyle(
                                    color: WebDgColors.mutedBlue,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (entry.key != _visibleTopics.length - 1)
                            const Divider(height: 1, color: WebDgColors.line),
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
              style: const TextStyle(color: WebDgColors.mutedBlue, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

/// Owns form controllers for the web support dialog lifecycle.
class _SupportRequestDialog extends StatefulWidget {
  const _SupportRequestDialog({
    required this.isReport,
    required this.supportService,
  });

  final bool isReport;
  final SupportService supportService;

  @override
  State<_SupportRequestDialog> createState() => _SupportRequestDialogState();
}

class _SupportRequestDialogState extends State<_SupportRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subjectController;
  late final TextEditingController _descriptionController;
  late String _category;
  bool _submitting = false;
  bool _subjectEdited = false;
  bool _updatingSubjectDefault = false;

  String get _subjectSource =>
      widget.isReport ? 'Report a problem' : 'Support request';
  static const _deep = Color(0xFF14275B);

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
      if (mounted) webDgShowMessageError(context, message);
      debugPrint('Support ticket submit error: $error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final dialogWidth = (viewport.width - 40).clamp(280.0, 720.0).toDouble();
    final dialogHeight = (viewport.height - 40).clamp(300.0, 760.0).toDouble();
    final fieldDecoration = (String label, {String? hint}) => InputDecoration(
      labelText: DgUiText.translate(context, label),
      hintText: hint == null ? null : DgUiText.translate(context, hint),
      filled: true,
      fillColor: const Color(0xFFF7FAFE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: WebDgColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: WebDgColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: WebDgColors.blue, width: 1.3),
      ),
    );

    return Dialog(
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
          border: Border.all(color: WebDgColors.line),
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
                    child: Icon(
                      widget.isReport ? Icons.flag_rounded : Icons.support_agent_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const Gap(12),
                  Expanded(
                    child: DgText(
                      widget.isReport ? 'Report a problem' : 'Contact support',
                      style: const TextStyle(
                        color: WebDgColors.deepBlue,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: DgUiText.translate(context, 'Close'),
                    onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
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
                  'Send a message to the DēGlitch support team. Include enough detail to help us understand the issue.',
                  style: TextStyle(color: WebDgColors.mutedBlue, fontSize: 11, height: 1.5),
                ),
              ),
            ),
            const Gap(14),
            const Divider(height: 1, color: WebDgColors.line),
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: fieldDecoration(DgUiText.translate(context, 'Category')),
                        items: const [
                          'Account & connectivity', 'Billing & plan', 'Bug report', 'Feedback', 'Other',
                        ].map((value) => DropdownMenuItem<String>(value: value, child: DgText(value))).toList(),
                        onChanged: _submitting ? null : (value) => setState(() => _category = value ?? _category),
                      ),
                      const Gap(12),
                      TextFormField(
                        controller: _subjectController,
                        maxLength: 160,
                        decoration: fieldDecoration(DgUiText.translate(context, 'Subject')),
                        validator: (value) => value == null || value.trim().isEmpty
                            ? DgUiText.translate(context, 'Enter a subject.') : null,
                      ),
                      const Gap(8),
                      TextFormField(
                        controller: _descriptionController,
                        minLines: 5,
                        maxLines: 8,
                        maxLength: 6000,
                        decoration: fieldDecoration(
                          DgUiText.translate(context, 'How can we help?'),
                          hint: DgUiText.translate(context, 'Describe the issue or request…'),
                        ).copyWith(alignLabelWithHint: true),
                        validator: (value) => value == null || value.trim().length < 10
                            ? DgUiText.translate(context, 'Please provide at least 10 characters.') : null,
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 4, bottom: 4),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: WebDgColors.paleBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DgText(
                          DgUiText.translate(
                            context,
                            'Available account, device and app details are attached automatically. Passwords, VPN keys and private credentials are never included.',
                          ),
                          style: const TextStyle(color: WebDgColors.mutedBlue, fontSize: 11, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: WebDgColors.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? SpinKitChasingDots(
                        color: _deep,
                        size: 20,
                      )
                      : const Icon(Icons.send_rounded),
                  label: DgText(_submitting ? 'Submitting…' : (widget.isReport ? 'Submit report' : 'Send request')),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF087CF0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
          ],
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
          border: Border.all(color: WebDgColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: WebDgColors.paleBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: WebDgColors.blue),
            ),
            const Gap(12),
            DgText(
              title,
              style: const TextStyle(
                color: WebDgColors.deepBlue,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Gap(3),
            const DgText(
              'Tap to open',
              style: TextStyle(color: WebDgColors.mutedBlue, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
}
