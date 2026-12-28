import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;
import 'package:gap/gap.dart';
import '../../../../constants/colors/colors.dart';
import '../../../../services/ai_endpoint_config_service.dart';
import '../../../../services/ai_assistant_service.dart';
import '../../../../services/ai_forecast_service.dart';
import '../../../../services/android_network_probe_service.dart';
import '../../../../services/dg_ui_text.dart';
import '../../../../services/wireguard_service.dart';

/// A chat-style AI Assistance screen for DēGlitch.
///
/// Supply [onSendMessage] to connect a real assistant service. If no handler is
/// provided, this screen uses short prototype replies and labels them as demo
/// responses so they are not confused with live diagnostics or an AI model.
class SuperMobileAiAssistance extends StatefulWidget {
  const SuperMobileAiAssistance({
    super.key,
    this.onSendMessage,
    this.onGetConnectionContext,
    this.onOpenDiagnostics,
    this.onOpenServers,
  });

  /// Called with the user's message. Return the assistant's reply.
  final Future<String> Function(String message)? onSendMessage;

  /// Optional navigation callbacks for contextual actions in a reply.
  final VoidCallback? onOpenDiagnostics;
  final VoidCallback? onOpenServers;

  /// Retrieves genuine connection information from the local VPN service.
  final Future<String> Function()? onGetConnectionContext;

  @override
  State<SuperMobileAiAssistance> createState() =>
      _SuperMobileAiAssistanceState();
}

class _AssistantMessage {
  const _AssistantMessage({
    required this.text,
    required this.fromUser,
    required this.time,
    this.actionLabel,
    this.actionKey,
    this.isAppGreeting = false,
  });

  final String text;
  final bool fromUser;
  final DateTime time;
  final String? actionLabel;
  final String? actionKey;
  final bool isAppGreeting;
}

class _SuperMobileAiAssistanceState extends State<SuperMobileAiAssistance> {
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _mutedBlue = Color(0xFF7093B9);
  static const Color _page = Color(0xFFF3F8FD);

  final TextEditingController _composer = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  final List<_AssistantMessage> _messages = <_AssistantMessage>[];

  bool _isTyping = false;
  bool _showSuggestions = true;
  String? _errorText;

  bool _isConnectionQuestion(String question) {
    final q = question.toLowerCase();

    return q.contains('current connection') ||
        q.contains('connection status') ||
        q.contains('connection details') ||
        q.contains('am i connected') ||
        q.contains('which server') ||
        q.contains('what server') ||
        q.contains('my current vpn') ||
        q.contains('handshake') ||
        q.contains('received') ||
        q.contains('sent') ||
        q.contains('traffic') ||
        q.contains('slow') ||
        q.contains('latency') ||
        q.contains('lag') ||
        q.contains('packet loss') ||
        q.contains('jitter') ||
        q.contains('dns');
  }

  // Development-only API configuration.
  // The key is supplied when running Flutter, not stored in source code.

  late final AndroidNetworkProbeService _networkProbe =
      AndroidNetworkProbeService();

  late final AiEndpointConfigService _endpointConfig =
      AiEndpointConfigService();

  AiForecastService? _forecastApi;

  /// Resolves the current API endpoint dynamically.
  ///
  /// A refresh fetches the latest configuration from Firestore.
  Future<AiForecastService> _getForecastApi({
    bool refreshConfiguration = false,
  }) async {
    final existing = _forecastApi;

    if (existing != null && !refreshConfiguration) {
      return existing;
    }

    final baseUri = await _endpointConfig.loadForecastApiBaseUri();

    final replacement = AiForecastService(baseUri: baseUri);

    _forecastApi?.close();
    _forecastApi = replacement;

    return replacement;
  }

  bool _isCheckingForecastApi = false;
  bool? _forecastApiReady;
  String _forecastApiMessage = 'Checking the forecasting service...';

  bool get _isDemoMode =>
      widget.onSendMessage == null && widget.onGetConnectionContext == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkForecastApi();
    });
    _messages.add(
      _AssistantMessage(
        text:
            'Hi! I’m DēGlitch Assistant. I can help you understand connection '
            'issues, diagnostics, server choices and connectivity settings. '
            'What would you like help with?',
        fromUser: false,
        time: DateTime.now(),
        isAppGreeting: true,
      ),
    );
  }

  @override
  void dispose() {
    _composer.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _forecastApi?.close();
    super.dispose();
  }

  Future<void> _checkForecastApi() async {
    if (_isCheckingForecastApi) return;

    setState(() {
      _isCheckingForecastApi = true;
      _forecastApiMessage = 'Contacting the local forecasting API...';
    });

    try {
      final forecastApi = await _getForecastApi(refreshConfiguration: true);

      final ready = await forecastApi.checkHealth();
      if (!mounted) return;
      setState(() {
        _forecastApiReady = ready;
        _forecastApiMessage = ready
            ? 'API reachable and both forecast models are loaded. '
                  'The models remain experimental and are not approved '
                  'for automatic VPN switching.'
            : 'The API responded, but it did not report ready with models loaded.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _forecastApiReady = false;
        _forecastApiMessage = error is AiForecastException
            ? error.message
            : error.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isCheckingForecastApi = false);
      }
    }
  }

  bool _isForecastTestRequest(String question) {
    final q = question.toLowerCase();

    return q.contains('run a forecast test') ||
        q.contains('test forecast') ||
        q.contains('predict next window');
  }

  Future<String> _runForecastTest() async {
    if (_forecastApiReady != true) {
      await _checkForecastApi();
    }

    if (_forecastApiReady != true) {
      throw const AiForecastException(
        'The forecasting API is not ready. Check the API connection.',
      );
    }

    final wireGuard = WireGuardService.instance;

    await wireGuard.initialize();

    final initialStatus = await wireGuard.getStatus();

    if (initialStatus == null || initialStatus.state != wg.TunnelState.up) {
      throw const AiForecastException(
        'DēGlitch is not reporting an active secure tunnel. '
        'Connect the VPN before running a forecast.',
      );
    }

    final initialProfileId = wireGuard.activeServerIdNotifier.value;

    var tunnelDownEventObserved = false;
    var statusStreamError = false;

    final statusSubscription = wireGuard.statusStream.listen(
      (event) {
        if (event.name == WireGuardService.tunnelName &&
            event.state != wg.TunnelState.up) {
          tunnelDownEventObserved = true;
        }
      },
      onError: (Object error) {
        statusStreamError = true;
      },
    );

    try {
      // Collect the public egress used by Flutter's HTTPS client.
      // Do not compare against a hardcoded server address.
      final egressCheck = await _networkProbe.checkPublicEgress();

      // Collect actual DNS, TCP and HTTPS measurements.
      final window = await _networkProbe.collectWindow();

      // Check tunnel continuity after collection.
      final finalStatus = await wireGuard.getStatus();

      final finalProfileId = wireGuard.activeServerIdNotifier.value;

      if (tunnelDownEventObserved ||
          finalStatus == null ||
          finalStatus.state != wg.TunnelState.up) {
        throw const AiForecastException(
          'The DēGlitch connection went down during telemetry collection. '
          'The observation was not submitted for forecasting.',
        );
      }

      if (initialProfileId != finalProfileId) {
        throw const AiForecastException(
          'The active VPN profile changed during telemetry collection. '
          'The observation was not submitted.',
        );
      }

      // Submit genuine measured features only.
      // The backend handles unavailable measurements through its imputer.
      final forecastApi = await _getForecastApi();

      final result = await forecastApi.predictNextWindow(
        features: window.features,
        profileId: initialProfileId,
        observedWindowEndUtc: window.completedAtUtc,
      );

      final features = window.features;

      String formatMs(double? value) {
        return value == null ? 'Unavailable' : '${value.toStringAsFixed(2)} ms';
      }

      final warnings = [...window.warnings, ...result.warnings];

      if (statusStreamError) {
        warnings.add('The native connection status stream reported an error.');
      }

      final warningText = warnings.isEmpty
          ? 'No warnings returned.'
          : warnings.map((warning) => '- $warning').join('\n');

      final dnsSuccessPercent = window.dnsQueriesSent == 0
          ? 'Unavailable'
          : '${(window.dnsQueriesSucceeded / window.dnsQueriesSent * 100).toStringAsFixed(1)}%';

      return '''
DĒGLITCH ANDROID TELEMETRY REPORT

OBSERVATION WINDOW

Started: ${window.startedAtUtc.toLocal()}
Completed: ${window.completedAtUtc.toLocal()}

VPN CONNECTION

Tunnel state before collection: UP
Tunnel state after collection: UP
Active profile: ${initialProfileId ?? 'Not recorded'}

A tunnel-down event was observed: No
Status event stream error: ${statusStreamError ? 'Yes' : 'No'}

FLUTTER PUBLIC EGRESS

Observed IPv4:
${egressCheck.ipv4 ?? 'Unavailable'}

IPv4 diagnostic:
${egressCheck.ipv4Error ?? 'Address received successfully.'}

Observed IPv6:
${egressCheck.ipv6 ?? 'Unavailable'}

IPv6 diagnostic:
${egressCheck.ipv6Error ?? 'Address received successfully.'}

Gateway registry verification: NOT YET CONFIGURED

The observed egress addresses have not yet been compared
against the registered addresses of the active gateway.

This diagnostic verifies the egress of its own HTTPS requests.
It does not independently verify every DNS, TCP or HTTPS probe.

DNS MEASUREMENTS

Queries sent: ${window.dnsQueriesSent}
Queries succeeded: ${window.dnsQueriesSucceeded}
DNS success rate: $dnsSuccessPercent
Mean DNS response time: ${formatMs(features.dnsRttMeanMs)}

TCP MEASUREMENTS

Target: 1.1.1.1:443
Connection result: ${window.tcpConnected ? 'SUCCESS' : 'FAILED'}
Connection time: ${formatMs(window.tcpConnectMs)}

HTTPS MEASUREMENTS

Target: www.gstatic.com/generate_204
HTTP status: ${window.httpsStatusCode ?? 'Unavailable'}
HTTPS response time: ${formatMs(window.httpsTotalMs)}

UNAVAILABLE MEASUREMENTS

Gateway RTT: Not measured
Gateway P95 RTT: Not measured
Gateway packet loss: Not measured
Gateway RTT variation: Not measured
Secure tunnel interface packet deltas: Not submitted
Secure tunnel interface byte deltas: Not submitted

No values have been invented for these features.

AI FORECAST

Predicted next-window gateway RTT:
${result.nextGatewayRttMeanMs.toStringAsFixed(3)} ms

Predicted next-window gateway packet loss:
${result.nextGatewayPacketLossPct.toStringAsFixed(3)}%

INPUT COVERAGE

Measured features: ${result.providedFeatureCount}/${result.requiredFeatureCount}

Production approved: ${result.productionApproved}

MODEL WARNINGS

$warningText

The forecasting models remain experimental.
These predictions do not authorize automatic VPN switching.
''';
    } finally {
      await statusSubscription.cancel();
    }
  }

  Future<void> _send([String? suppliedText]) async {
    final text = (suppliedText ?? _composer.text).trim();
    if (text.isEmpty || _isTyping) return;

    _composer.clear();
    _focusNode.unfocus();
    setState(() {
      _errorText = null;
      _showSuggestions = false;
      _messages.add(
        _AssistantMessage(text: text, fromUser: true, time: DateTime.now()),
      );
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      late final String reply;

      if (_isForecastTestRequest(text)) {
        reply = await _runForecastTest();
      } else if (widget.onSendMessage != null) {
        // All ordinary chat messages go to the authenticated cloud assistant.
        // Connectivity questions must not be answered by the local prototype
        // before this callback is considered.
        reply = await widget.onSendMessage!(text);
      } else if (widget.onGetConnectionContext != null &&
          _isConnectionQuestion(text)) {
        // Read-only local detail is retained only for screens that have not
        // yet been configured with a cloud assistant callback.
        reply = await widget.onGetConnectionContext!();
      } else {
        throw StateError(
          'The cloud assistant is not configured for this screen. '
          'No prototype response was generated.',
        );
      }
      if (!mounted) return;
      setState(() {
        _messages.add(
          _AssistantMessage(
            text: reply,
            fromUser: false,
            time: DateTime.now(),
            actionLabel: _suggestActionLabel(text),
            actionKey: _suggestActionKey(text),
          ),
        );
        _isTyping = false;
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      final details = error is AiForecastException
          ? error.message
          : error is AiAssistantException
          ? error.message
          : error.toString();
      setState(() {
        _isTyping = false;
        _errorText = details.length > 220
            ? '${details.substring(0, 220)}…'
            : details;
      });
    }
  }

  String? _suggestActionLabel(String question) {
    final q = question.toLowerCase();
    if (q.contains('server') || q.contains('recommend') || q.contains('best')) {
      return widget.onOpenServers == null ? null : 'View servers';
    }
    if (q.contains('slow') ||
        q.contains('latency') ||
        q.contains('diagnostic')) {
      return widget.onOpenDiagnostics == null ? null : 'Open diagnostics';
    }
    return null;
  }

  String? _suggestActionKey(String question) {
    final q = question.toLowerCase();
    if (_suggestActionLabel(question) == null) return null;
    if (q.contains('server') || q.contains('recommend') || q.contains('best')) {
      return 'servers';
    }
    return 'diagnostics';
  }

  void _runAction(String? actionKey) {
    if (actionKey == 'servers') widget.onOpenServers?.call();
    if (actionKey == 'diagnostics') widget.onOpenDiagnostics?.call();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _resetConversation() {
    setState(() {
      _messages
        ..clear()
        ..add(
          _AssistantMessage(
            text: 'Hi! I’m DēGlitch Assistant. What would you like help with?',
            fromUser: false,
            time: DateTime.now(),
            isAppGreeting: true,
          ),
        );
      _showSuggestions = true;
      _errorText = null;
      _isTyping = false;
    });
    _scrollToBottom();
  }

  String _timeLabel(BuildContext context, DateTime time) {
    return DgUiText.clockLabel(context, time);
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DgText(
              'AI Assistance',
              style: TextStyle(
                color: _deepBlue,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            DgText(
              'Your connectivity companion',
              style: TextStyle(
                color: _mutedBlue,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: DgUiText.translate(context, 'New conversation'),
            onPressed: _resetConversation,
            icon: const Icon(Icons.add_comment_outlined),
            color: _deepBlue,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _ModeBanner(
                isDemoMode: _isDemoMode,
                isConnectionAware: widget.onGetConnectionContext != null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _ForecastApiStatusCard(
                isChecking: _isCheckingForecastApi,
                isReady: _forecastApiReady,
                message: _forecastApiMessage,
                onCheck: _checkForecastApi,
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount:
                    _messages.length +
                    (_isTyping ? 1 : 0) +
                    (_showSuggestions ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_showSuggestions && index == _messages.length) {
                    return _QuickPrompts(onSelected: _send);
                  }
                  if (_isTyping &&
                      index == _messages.length + (_showSuggestions ? 1 : 0)) {
                    return const _TypingBubble();
                  }
                  final message = _messages[index];
                  return _MessageBubble(
                    message: message,
                    timeLabel: _timeLabel(context, message.time),
                    onAction: () => _runAction(message.actionKey),
                  );
                },
              ),
            ),
            if (_errorText != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    const Gap(8),
                    Expanded(
                      child: DgText(
                        _errorText!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _send(_messages.lastWhere((m) => m.fromUser).text),
                      child: const DgText('Retry'),
                    ),
                  ],
                ),
              ),
            _Composer(
              controller: _composer,
              focusNode: _focusNode,
              isBusy: _isTyping,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _ForecastApiStatusCard extends StatelessWidget {
  const _ForecastApiStatusCard({
    required this.isChecking,
    required this.isReady,
    required this.message,
    required this.onCheck,
  });

  final bool isChecking;
  final bool? isReady;
  final String message;
  final VoidCallback onCheck;
  static const _deep = Color(0xFF14275B);

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF0878F9);
    const deepBlue = Color(0xFF12447F);
    const line = Color(0xFFDCEBFA);

    final statusColor = isReady == true
        ? const Color(0xFF159B72)
        : isReady == false
        ? const Color(0xFFD97706)
        : blue;
    final statusLabel = isChecking
        ? 'Checking API...'
        : isReady == true
        ? 'API connected'
        : isReady == false
        ? 'API not connected'
        : 'API not checked';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: isChecking
                ? Padding(
                    padding: EdgeInsets.all(9),
                    child: SpinKitChasingDots(
                      color: _deep,
                      size: 20,
                    ),
                  )
                : Icon(
                    isReady == true
                        ? Icons.cloud_done_rounded
                        : isReady == false
                        ? Icons.cloud_off_rounded
                        : Icons.cloud_queue_rounded,
                    color: statusColor,
                    size: 20,
                  ),
          ),
          const Gap(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DgText(
                  'Forecast API connection',
                  style: TextStyle(
                    color: deepBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Gap(3),
                DgText(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Gap(4),
                DgText(
                  message,
                  style: const TextStyle(
                    color: Color(0xFF7093B9),
                    fontSize: 10,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const Gap(4),
          IconButton(
            tooltip: DgUiText.translate(context, 'Test API connection'),
            onPressed: isChecking ? null : onCheck,
            visualDensity: VisualDensity.compact,
            color: blue,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}

class _ModeBanner extends StatelessWidget {
  const _ModeBanner({
    required this.isDemoMode,
    required this.isConnectionAware,
  });

  final bool isDemoMode;
  final bool isConnectionAware;

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF0878F9);
    const deepBlue = Color(0xFF12447F);
    const line = Color(0xFFDCEBFA);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFE4F2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: blue,
              size: 20,
            ),
          ),
          const Gap(10),
          const Expanded(
            child: DgText(
              'Ask about connection quality, servers or settings',
              style: TextStyle(
                color: deepBlue,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isDemoMode || isConnectionAware)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: isConnectionAware
                    ? const Color(0xFFE4F6EF)
                    : const Color(0xFFFFF1D9),
                borderRadius: BorderRadius.circular(30),
              ),
              child: DgText(
                isConnectionAware ? 'DEVICE DATA' : 'Preview',
                style: TextStyle(
                  color: isConnectionAware
                      ? const Color(0xFF159B72)
                      : const Color(0xFF8B5A0B),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickPrompts extends StatelessWidget {
  const _QuickPrompts({required this.onSelected});

  final ValueChanged<String> onSelected;

  static const _prompts = <String>[
    'Why is my connection slow?',
    'Recommend a server',
    'Explain my diagnostics',
    'How can I save data?',
  ];

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF0878F9);
    const deepBlue = Color(0xFF12447F);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: DgText(
              'SUGGESTED QUESTIONS',
              style: TextStyle(
                color: Color(0xFF7093B9),
                letterSpacing: 0.8,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _prompts
                .map(
                  (prompt) => ActionChip(
                    label: DgText(prompt),
                    avatar: const Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: blue,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFDCEBFA)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    labelStyle: const TextStyle(
                      color: deepBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    onPressed: () => onSelected(prompt),
                  ),
                )
                .toList(),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 12, left: 4),
            child: DgText(
              'You can also type your own question below.',
              style: TextStyle(color: Color(0xFF7093B9), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.timeLabel,
    required this.onAction,
  });

  final _AssistantMessage message;
  final String timeLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF0878F9);
    const deepBlue = Color(0xFF12447F);
    const muted = Color(0xFF7093B9);
    const assistantBubble = Color(0xFFE8F3FF);
    const line = Color(0xFFDCEBFA);
    final isUser = message.fromUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF51C8FF), blue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const Gap(8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isUser ? blue : assistantBubble,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 5),
                      bottomRight: Radius.circular(isUser ? 5 : 18),
                    ),
                    border: isUser ? null : Border.all(color: line),
                  ),
                  child: message.isAppGreeting
                      ? DgText(
                          message.text,
                          style: const TextStyle(
                            color: deepBlue,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        )
                      : Text(
                          message.fromUser
                              ? DgUiText.known(context, message.text)
                              : DgUiText.assistantAnswer(context, message.text),
                          style: TextStyle(
                            color: isUser ? Colors.white : deepBlue,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                ),
                if (!isUser && message.actionLabel != null) ...[
                  const Gap(8),
                  OutlinedButton.icon(
                    onPressed: onAction,
                    icon: Icon(
                      message.actionKey == 'servers'
                          ? Icons.dns_outlined
                          : Icons.health_and_safety_outlined,
                      size: 16,
                    ),
                    label: DgText(message.actionLabel!),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: blue,
                      side: const BorderSide(color: line),
                      backgroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ],
                const Gap(4),
                Text(
                  timeLabel,
                  style: const TextStyle(color: muted, fontSize: 10),
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const Gap(8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: line),
              ),
              child: const Icon(Icons.person_rounded, color: muted, size: 19),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Assistant icon
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Color(0xFF51C8FF),
                  Color(0xFF0878F9),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),

          const Gap(10),

          // Assistant typing animation
          SpinKitChasingDots(
            color: deepBlue,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.isBusy,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isBusy;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF0878F9);
    const deepBlue = Color(0xFF12447F);
    const line = Color(0xFFDCEBFA);

    return Container(
      padding: EdgeInsets.fromLTRB(
        14,
        10,
        14,
        10 + MediaQuery.of(context).viewInsets.bottom * 0.02,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: onSend,
                decoration: InputDecoration(
                  hintText: DgUiText.translate(
                    context,
                    'Ask DēGlitch Assistant…',
                  ),
                  hintStyle: const TextStyle(
                    color: Color(0xFF8AA6C6),
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF3F8FD),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: blue, width: 1.4),
                  ),
                ),
                style: const TextStyle(color: deepBlue, fontSize: 13),
              ),
            ),
            const Gap(8),
            SizedBox(
              height: 48,
              width: 48,
              child: IconButton.filled(
                tooltip: DgUiText.translate(context, 'Send message'),
                onPressed: isBusy ? null : () => onSend(controller.text),
                style: IconButton.styleFrom(
                  backgroundColor: blue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFB8D8FB),
                  shape: const CircleBorder(),
                ),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
