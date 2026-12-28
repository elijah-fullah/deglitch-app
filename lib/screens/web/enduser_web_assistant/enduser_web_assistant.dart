import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../../constants/colors/colors.dart';
import '../../../services/ai_assistant_service.dart';
import '../../../services/gateway_catalogue_service.dart';
import '../../../services/dg_ui_text.dart';

class EndUserWebAssistant extends StatefulWidget {
  const EndUserWebAssistant({super.key});

  @override
  State<EndUserWebAssistant> createState() => _EndUserWebAssistantState();
}

class _EndUserWebAssistantState extends State<EndUserWebAssistant> {
  static const _navy = Color(0xFF202F68);
  static const _blue = Color(0xFF087CF0);
  static const _muted = Color(0xFF7889A8);
  static const _line = Color(0xFFDFE9F5);

  final _composer = TextEditingController();
  final _scroll = ScrollController();
  late final Stream<GatewayCatalogueSnapshot> _gatewayStream;
  final List<_WebChatMessage> _messages = [];
  bool _sending = false;
  String? _error;

  static const _suggestions = <String>[
    'Why is my connection slow?',
    'Should I change servers?',
    'Explain packet loss and jitter.',
    'How can I improve gaming latency?',
  ];

  @override
  void initState() {
    super.initState();
    _gatewayStream = GatewayCatalogueService().watchPublished().asBroadcastStream();
  }

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? suggested]) async {
    final prompt = (suggested ?? _composer.text).trim();
    if (prompt.isEmpty || _sending) return;

    setState(() {
      _messages.add(_WebChatMessage(prompt, true));
      _composer.clear();
      _sending = true;
      _error = null;
    });
    _scrollToBottom();

    try {
      final answer = await AiAssistantService.instance.sendMessage(prompt);
      if (!mounted) return;
      setState(() => _messages.add(_WebChatMessage(answer, false)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1160;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        width < 900 ? 14 : 26,
        20,
        width < 900 ? 14 : 26,
        34,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DgText(
                          'DĒGLITCH INTELLIGENCE',
                          style: TextStyle(
                            color: Color(0xFF7B91B8),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                        Gap(7),
                        DgText(
                          'AI Connection Assistant',
                          style: TextStyle(
                            color: _navy,
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        Gap(6),
                        DgText(
                          'Understand network conditions, compare gateways and work through connection problems.',
                          style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                  if (width >= 720)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F8F0),
                        border: Border.all(color: const Color(0xFFD4F0E2)),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline_rounded, color: Color(0xFF18A66A), size: 14),
                          Gap(7),
                          DgText(
                            'SIGNED-IN ASSISTANT',
                            style: TextStyle(color: Color(0xFF21845D), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .5),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const Gap(18),
              _intelligenceBanner(),
              const Gap(17),
              StreamBuilder<GatewayCatalogueSnapshot>(
                stream: _gatewayStream,
                builder: (context, gatewaySnapshot) {
                  final chat = _chatPanel();
                  final contextPanel = _liveContextPanel(gatewaySnapshot);
                  final suggestions = _suggestionPanel();
                  if (desktop) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: chat),
                        const Gap(16),
                        Expanded(
                          flex: 3,
                          child: Column(
                            children: [
                              contextPanel,
                              const Gap(14),
                              suggestions,
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      chat,
                      const Gap(14),
                      contextPanel,
                      const Gap(14),
                      suggestions,
                    ],
                  );
                },
              ),
              const Gap(14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8EA),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFF2E0BC)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 17, color: Color(0xFFB17B23)),
                    Gap(8),
                    Expanded(
                      child: DgText(
                        'The assistant receives published gateway health and any measurements the current device can genuinely collect. Browser sessions cannot inspect OS-level VPN counters or perform native packet probes.',
                        style: TextStyle(color: Color(0xFF88652B), fontSize: 10, height: 1.45),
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
  }

  Widget _intelligenceBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 21, 22, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14285E), Color(0xFF1B397A), Color(0xFF10245A)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x24183573), blurRadius: 25, offset: Offset(0, 9)),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 680;
          final intro = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 31,
                    height: 31,
                    decoration: BoxDecoration(
                      color: const Color(0xFF57C9FB).withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: const Color(0x5557C9FB)),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF8DDBFF), size: 17),
                  ),
                  const Gap(9),
                  const DgText(
                    'NETWORK INTELLIGENCE',
                    style: TextStyle(color: Color(0xFF9CC8EF), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                  ),
                ],
              ),
              const Gap(13),
              const DgText(
                'Make sense of your connection.',
                style: TextStyle(color: Colors.white, fontSize: 21, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -.5),
              ),
              const Gap(7),
              const DgText(
                'Ask DēGlitch to explain real network measurements, review gateway health and guide your next troubleshooting step.',
                style: TextStyle(color: Color(0xFFB7C9E7), fontSize: 11, height: 1.5),
              ),
            ],
          );
          final capabilities = Wrap(
            spacing: 7,
            runSpacing: 7,
            children: const [
              _AssistantCapability(icon: Icons.speed_rounded, label: 'Network quality'),
              _AssistantCapability(icon: Icons.public_rounded, label: 'Gateway selection'),
              _AssistantCapability(icon: Icons.build_circle_outlined, label: 'Troubleshooting'),
            ],
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [intro, const Gap(15), capabilities],
            );
          }
          return Row(
            children: [
              Expanded(flex: 7, child: intro),
              const Gap(22),
              Expanded(flex: 5, child: Align(alignment: Alignment.centerRight, child: capabilities)),
            ],
          );
        },
      ),
    );
  }

  Widget _liveContextPanel(AsyncSnapshot<GatewayCatalogueSnapshot> snapshot) {
    final catalogue = snapshot.data;
    final fresh = (catalogue?.endpoints ?? const <GatewayCatalogueEntry>[])
        .where((entry) => entry.isHealthFresh())
        .toList()
      ..sort((a, b) => (a.latencyMs ?? double.infinity)
          .compareTo(b.latencyMs ?? double.infinity));
    GatewayCatalogueEntry? selected;
    for (final entry in fresh) {
      if (entry.isRankable()) {
        selected = entry;
        break;
      }
    }
    selected ??= fresh.isEmpty ? null : fresh.first;

    String show(double? value, String suffix, {int decimals = 1}) {
      if (value == null || !value.isFinite || value < 0) return '—';
      return '${value.toStringAsFixed(decimals)}$suffix';
    }

    Widget reading(String label, String value, IconData icon) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFE),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Icon(icon, color: _blue, size: 15),
            const Gap(8),
            Expanded(child: DgText(label, style: const TextStyle(color: _muted, fontSize: 9))),
            DgText(value, style: const TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.w800)),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _line),
        boxShadow: const [BoxShadow(color: Color(0x091E3B70), blurRadius: 18, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: DgText('Live network context', style: TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w800))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: fresh.isNotEmpty ? const Color(0xFFE8F8F0) : const Color(0xFFF1F6FC),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: DgText(
                  snapshot.hasError ? 'UNAVAILABLE' : fresh.isNotEmpty ? 'LIVE' : 'WAITING',
                  style: TextStyle(
                    color: snapshot.hasError ? const Color(0xFFD9515B) : fresh.isNotEmpty ? const Color(0xFF21845D) : _muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .4,
                  ),
                ),
              ),
            ],
          ),
          const Gap(5),
          DgText(
            snapshot.hasError
                ? 'Gateway health could not be read.'
                : selected == null
                    ? 'No fresh gateway health observation is available yet.'
                    : '${selected.displayName} · ${selected.city}, ${selected.country}',
            style: const TextStyle(color: _muted, fontSize: 9, height: 1.45),
          ),
          const Gap(12),
          if (selected == null) ...[
            const _AssistantContextEmpty(),
          ] else ...[
            reading('Latency', show(selected.latencyMs, ' ms', decimals: 0), Icons.schedule_rounded),
            const Gap(7),
            reading('Packet loss', show(selected.packetLossPercent, '%', decimals: 2), Icons.network_check_rounded),
            const Gap(7),
            reading('Jitter', show(selected.jitterMs, ' ms', decimals: 0), Icons.show_chart_rounded),
            const Gap(7),
            reading('Throughput', show(selected.throughputMbps, ' Mbps'), Icons.speed_rounded),
          ],
          const Gap(10),
          DgText(
            '${catalogue?.endpoints.length ?? 0} published endpoints · ${catalogue?.rankableGatewayCount ?? 0} rankable gateways',
            style: const TextStyle(color: _muted, fontSize: 8),
          ),
        ],
      ),
    );
  }

  Widget _chatPanel() {
    return Container(
      height: 620,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(color: Color(0x0A1E3B70), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF57C9FB), _blue],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 19),
                ),
                const Gap(10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DgText('DēGlitch Assistant', style: TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w800)),
                      Gap(3),
                      DgText('Private connectivity conversation', style: TextStyle(color: _muted, fontSize: 10)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFFE8F8F0), borderRadius: BorderRadius.circular(7)),
                  child: const DgText('CLOUD AI', style: TextStyle(color: Color(0xFF21845D), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: .4)),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(18),
              children: [
                if (_messages.isEmpty)
                  const _AssistantWelcome()
                else
                  for (final message in _messages)
                    _MessageBubble(message: message),
                if (_sending)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SpinKitChasingDots(
                            color: deepBlue,
                            size: 20,
                          ),
                          const Gap(9),
                          DgText('DēGlitch is preparing a response…', style: TextStyle(color: _muted, fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: const Color(0xFFFFF0F0), borderRadius: BorderRadius.circular(10)),
                    child: DgText(_error!, style: const TextStyle(color: Color(0xFFB84249), fontSize: 11)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _composer,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: DgUiText.translate(context, 'Ask a question about your connection…'),
                      hintStyle: const TextStyle(color: _muted, fontSize: 11),
                      filled: true,
                      fillColor: const Color(0xFFF7FAFE),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _line)),
                    ),
                  ),
                ),
                const Gap(9),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: _sending ? null : () => _send(),
                    style: FilledButton.styleFrom(backgroundColor: _blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
                    child: const Icon(Icons.send_rounded, size: 17),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestionPanel() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF7FF),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DgText('Suggested questions', style: TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w800)),
          const Gap(5),
          const DgText('Choose a prompt to get started.', style: TextStyle(color: _muted, fontSize: 10)),
          const Gap(12),
          for (final question in _suggestions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _sending ? null : () => _send(question),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        Expanded(child: DgText(question, style: const TextStyle(color: Color(0xFF526991), fontSize: 10, height: 1.4))),
                        const Gap(7),
                        const Icon(Icons.arrow_outward_rounded, color: _blue, size: 14),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Divider(color: Color(0xFFDCEBFA), height: 20),
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.monitor_heart_outlined, color: _blue),
              title: const DgText('Open diagnostics', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.w700)),
              subtitle: const DgText('Review available network checks', style: TextStyle(color: _muted, fontSize: 9)),
              onTap: () => context.go('/enduser-web/diagnostics'),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.public_rounded, color: _blue),
              title: const DgText('Explore gateways', style: TextStyle(color: _navy, fontSize: 11, fontWeight: FontWeight.w700)),
              subtitle: const DgText('Compare published gateway observations', style: TextStyle(color: _muted, fontSize: 9)),
              onTap: () => context.go('/enduser-web/servers'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssistantCapability extends StatelessWidget {
  const _AssistantCapability({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .09),
          border: Border.all(color: Colors.white.withValues(alpha: .13)),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFF8DDBFF), size: 14),
            const Gap(7),
            DgText(label, style: const TextStyle(color: Color(0xFFE3F1FF), fontSize: 9, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _AssistantContextEmpty extends StatelessWidget {
  const _AssistantContextEmpty();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFE),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE4ECF6)),
        ),
        child: const DgText(
          'The gateway catalogue has not published fresh latency, packet-loss, jitter or throughput values. The assistant will not assume these measurements.',
          style: TextStyle(color: Color(0xFF7889A8), fontSize: 9, height: 1.5),
        ),
      );
}

class _AssistantWelcome extends StatelessWidget {
  const _AssistantWelcome();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 65, horizontal: 18),
        child: Column(
          children: const [
            Icon(Icons.auto_awesome_rounded, color: Color(0xFF087CF0), size: 33),
            Gap(13),
            DgText('How can I help with your connection?', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF202F68), fontSize: 15, fontWeight: FontWeight.w800)),
            Gap(7),
            DgText('Ask a question or choose one of the suggested prompts.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF7889A8), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _WebChatMessage message;

  @override
  Widget build(BuildContext context) {
    final user = message.fromUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 620),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: user ? const Color(0xFFEAF4FF) : const Color(0xFFF5F8FD),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: user ? const Color(0xFFD2E8FC) : const Color(0xFFE3EAF4)),
        ),
        child: Text(
          message.fromUser
                              ? DgUiText.known(context, message.text)
                              : DgUiText.assistantAnswer(context, message.text),
          style: const TextStyle(color: Color(0xFF34476F), fontSize: 11, height: 1.5),
        ),
      ),
    );
  }
}

class _WebChatMessage {
  const _WebChatMessage(this.text, this.fromUser);

  final String text;
  final bool fromUser;
}
