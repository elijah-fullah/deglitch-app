import 'dart:async';
import 'package:flutter/foundation.dart';
import 'ai_assistant_service.dart';
import 'assistant_command_parser.dart';
import 'assistant_command_service.dart';
import 'device_bridge.dart';

enum VoicePhase { closed, listening, working, done, failed }

@immutable
class VoiceState {
  const VoiceState(
    this.phase, {
    this.heard = '',
    this.message = '',
    this.needsSettings = false,
  });

  final VoicePhase phase;

  /// What the phone understood.
  final String heard;

  /// Progress or reply, in English. The screen translates it.
  final String message;
  final bool needsSettings;
}

/// Tap, speak, done. VPN commands run on this phone without the cloud; any
/// other sentence is sent to the DēGlitch assistant.
class VoiceCommandService {
  VoiceCommandService._();
  static final VoiceCommandService instance = VoiceCommandService._();

  static const List<String> _hints = <String>[
    'connect to Singapore',
    'connect to London',
    'connect to New York',
    'disconnect',
    'VPN',
    'DēGlitch',
  ];

  final DgDeviceBridge _bridge = DgDeviceBridge.instance;
  final ValueNotifier<VoiceState> state = ValueNotifier<VoiceState>(
    const VoiceState(VoicePhase.closed),
  );

  int _session = 0;
  Timer? _early;
  String? _earlyCity;

  Future<void> start(String language) async {
    final session = ++_session;
    _clearEarly();
    await _bridge.stopSpeaking();

    final available = await _bridge.voiceAvailable();
    if (session != _session) return;
    if (available != true) {
      return _fail(
        available == null
            ? 'Voice isn\'t set up in this version of the app yet.'
            : 'This phone has no speech service. Install or switch on "Speech Services by Google", or type your request in the assistant.',
      );
    }
    if (!await _bridge.microphonePermission()) {
      if (session != _session) return;
      return _fail(
        'I need the microphone to hear you. Allow it in your phone settings.',
        needsSettings: true,
      );
    }
    if (session != _session) return;

    unawaited(AssistantCommandService.instance.warmUp());
    _bridge.listenToVoice((event) => _onEvent(session, event));
    state.value = const VoiceState(VoicePhase.listening);
    if (!await _bridge.startVoice(language, _hints) && session == _session) {
      _fail('I couldn\'t start listening. Please try again.');
    }
  }

  void close() {
    _session++;
    _clearEarly();
    unawaited(_bridge.cancelVoice());
    unawaited(_bridge.stopSpeaking());
    state.value = const VoiceState(VoicePhase.closed);
  }

  void _clearEarly() {
    _early?.cancel();
    _early = null;
    _earlyCity = null;
  }

  void _fail(String message, {bool needsSettings = false}) {
    state.value = VoiceState(
      VoicePhase.failed,
      message: message,
      needsSettings: needsSettings,
    );
  }

  void _onEvent(int session, Map<Object?, Object?> event) {
    if (session != _session || state.value.phase != VoicePhase.listening) {
      return;
    }
    final raw = event['texts'];
    final texts = raw is List ? raw.whereType<String>().toList() : <String>[];

    switch (event['type']) {
      case 'partial':
        if (texts.isEmpty) return;
        state.value = VoiceState(VoicePhase.listening, heard: texts.first);
        _considerEarly(session, texts);
      case 'final':
        _clearEarly();
        if (texts.isEmpty) return _fail('I didn\'t hear anything. Tap the microphone and try again.');
        unawaited(_handle(session, texts));
      case 'error':
        _clearEarly();
        _fail(switch (event['code']) {
          'nothing_heard' => 'I didn\'t hear anything. Tap the microphone and try again.',
          'network' => 'Your phone\'s speech service needs the internet and couldn\'t reach it. Download offline speech in your phone settings, or type your request in the assistant.',
          'language' => 'Your phone can\'t recognise this language yet. Download it in your phone\'s speech settings.',
          'permission' => 'I need the microphone to hear you. Allow it in your phone settings.',
          _ => 'Listening stopped. Please try again.',
        }, needsSettings: event['code'] == 'permission');
    }
  }

  /// Starts connecting as soon as "connect to London" is clear, without
  /// waiting for the speech service to finish. The short pause lets the user
  /// carry on, for example "connect to London or Singapore?".
  void _considerEarly(int session, List<String> texts) {
    final command = parseAssistantCommand(texts.first);
    if (command?.type != AssistantCommandType.connect) return _clearEarly();
    if (command!.city == _earlyCity) return;
    _clearEarly();
    _earlyCity = command.city;
    _early = Timer(const Duration(milliseconds: 350), () {
      if (session != _session || state.value.phase != VoicePhase.listening) {
        return;
      }
      unawaited(_bridge.cancelVoice());
      unawaited(_run(session, texts.first, command));
    });
  }

  Future<void> _handle(int session, List<String> texts) async {
    final command = parseVoiceCommand(texts);
    if (command != null) return _run(session, texts.first, command);

    final question = texts.first;
    state.value = VoiceState(
      VoicePhase.working,
      heard: question,
      message: 'Let me check…',
    );
    try {
      final answer = await AiAssistantService.instance.sendMessage(question);
      if (session != _session) return;
      state.value = VoiceState(VoicePhase.done, heard: question, message: answer);
    } catch (error) {
      debugPrint('Voice question failed: $error');
      if (session != _session) return;
      _fail('I couldn\'t reach the assistant. Voice commands such as "connect to London" still work.');
    }
  }

  Future<void> _run(int session, String heard, AssistantCommand command) async {
    _clearEarly();
    final service = AssistantCommandService.instance;
    state.value = VoiceState(
      VoicePhase.working,
      heard: heard,
      message: switch (command.type) {
        AssistantCommandType.connect =>
          'Connecting to ${service.cityName(command.city!)}…',
        AssistantCommandType.connectBest => 'Connecting…',
        AssistantCommandType.disconnect => 'Disconnecting…',
        _ => 'Let me check…',
      },
    );
    final reply = await service.run(command);
    // Closing the panel does not undo a command that has already started.
    if (session != _session) return;
    state.value = VoiceState(VoicePhase.done, heard: heard, message: reply);
  }
}
