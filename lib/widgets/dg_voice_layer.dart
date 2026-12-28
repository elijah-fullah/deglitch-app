import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/device_bridge.dart';
import '../services/dg_ui_text.dart';
import '../services/voice_command_service.dart';

/// Puts a microphone button on every screen while a user is signed in.
/// It can be dragged out of the way, and stays where the user leaves it.
class DgVoiceLayer extends StatefulWidget {
  const DgVoiceLayer({super.key, required this.child});
  final Widget child;

  @override
  State<DgVoiceLayer> createState() => _DgVoiceLayerState();
}

class _DgVoiceLayerState extends State<DgVoiceLayer>
    with WidgetsBindingObserver {
  static const Color _blue = Color(0xFF0878F9);
  static const Color _deepBlue = Color(0xFF12447F);
  static const Color _muted = Color(0xFF5F7F9F);
  static const double _size = 50;
  static const String _positionKey = 'deglitch.voice.position.v1';
  static const String _speakKey = 'deglitch.voice.speak.v1';

  final VoiceCommandService _voice = VoiceCommandService.instance;
  final Stream<User?> _user = FirebaseAuth.instance.authStateChanges();
  Offset? _position; // fractions of the free space
  bool _speak = true;
  Timer? _autoClose;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _voice.state.addListener(_onVoice);
    unawaited(_restore());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _voice.state.removeListener(_onVoice);
    _autoClose?.cancel();
    super.dispose();
  }

  /// Never keep listening when the app is no longer on screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        _voice.state.value.phase == VoicePhase.listening) {
      _voice.close();
    }
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_positionKey);
    final x = saved?.length == 2 ? double.tryParse(saved![0]) : null;
    final y = saved?.length == 2 ? double.tryParse(saved![1]) : null;
    if (!mounted) return;
    setState(() {
      _speak = prefs.getBool(_speakKey) ?? true;
      if (x != null && y != null) _position = Offset(x, y);
    });
  }

  Future<void> _savePosition() async {
    final value = _position;
    if (value == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_positionKey, ['${value.dx}', '${value.dy}']);
  }

  Future<void> _toggleSpeak() async {
    setState(() => _speak = !_speak);
    if (!_speak) unawaited(DgDeviceBridge.instance.stopSpeaking());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_speakKey, _speak);
  }

  String get _language =>
      switch (Localizations.localeOf(context).languageCode) {
        'zh' => 'zh-CN',
        'es' => 'es-ES',
        'fr' => 'fr-FR',
        'ru' => 'ru-RU',
        _ => 'en-US',
      };

  void _onVoice() {
    if (!mounted) return;
    _autoClose?.cancel();
    final value = _voice.state.value;
    if (value.phase == VoicePhase.done) {
      final text = DgUiText.assistantAnswer(context, value.message);
      if (_speak) {
        unawaited(
          DgDeviceBridge.instance.speak(text.replaceAll('**', ''), _language),
        );
      }
      if (text.length < 120) {
        _autoClose = Timer(const Duration(seconds: 7), _voice.close);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!DgDeviceBridge.instance.isAndroid) return widget.child;
    return LayoutBuilder(
      builder: (context, box) {
        final media = MediaQuery.of(context);
        final keyboardOpen = media.viewInsets.bottom > 0;
        final top = media.padding.top + 8;
        final freeX = math.max(1.0, box.maxWidth - _size - 24);
        final freeY = math.max(
          1.0,
          box.maxHeight - top - media.padding.bottom - _size - 12,
        );
        // Bottom left, just above the navigation bar, until it is moved.
        final spot =
            _position ??
            Offset(0, (1 - 96 / freeY).clamp(0.0, 1.0).toDouble());

        return Stack(
          children: [
            // Keeps the app's own state when the button appears or goes away.
            Positioned.fill(child: widget.child),
            Positioned.fill(
              child: StreamBuilder<User?>(
                stream: _user,
                initialData: FirebaseAuth.instance.currentUser,
                builder: (context, user) {
                  if (user.data == null) return const SizedBox.shrink();
                  return ValueListenableBuilder<VoiceState>(
                    valueListenable: _voice.state,
                    builder: (context, voice, _) => Stack(
                      children: [
                        if (voice.phase == VoicePhase.closed && !keyboardOpen)
                          Positioned(
                            left: 12 + spot.dx * freeX,
                            top: top + spot.dy * freeY,
                            child: GestureDetector(
                              onPanUpdate: (drag) => setState(() {
                                _position = Offset(
                                  (spot.dx + drag.delta.dx / freeX)
                                      .clamp(0.0, 1.0)
                                      .toDouble(),
                                  (spot.dy + drag.delta.dy / freeY)
                                      .clamp(0.0, 1.0)
                                      .toDouble(),
                                );
                              }),
                              onPanEnd: (_) => unawaited(_savePosition()),
                              child: _micButton(context),
                            ),
                          ),
                        if (voice.phase != VoicePhase.closed)
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom:
                                12 +
                                math.max(
                                  media.padding.bottom,
                                  media.viewInsets.bottom,
                                ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 460),
                                child: _panel(context, voice),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _micButton(BuildContext context) => Semantics(
    button: true,
    label: DgUiText.translate(context, 'Speak to DēGlitch'),
    child: Material(
      color: _blue,
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => unawaited(_voice.start(_language)),
        child: const SizedBox.square(
          dimension: _size,
          child: Icon(Icons.mic_rounded, color: Colors.white, size: 25),
        ),
      ),
    ),
  );

  Widget _panel(BuildContext context, VoiceState voice) {
    final listening = voice.phase == VoicePhase.listening;
    final working = voice.phase == VoicePhase.working;
    final message = listening
        ? DgUiText.translate(context, 'Listening…')
        : voice.phase == VoicePhase.done
        ? DgUiText.assistantAnswer(context, voice.message).replaceAll('**', '')
        : DgUiText.translate(context, voice.message);
    return Material(
      color: Colors.white,
      elevation: 12,
      shadowColor: const Color(0x33102A43),
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    voice.heard.isEmpty
                        ? DgUiText.translate(
                            context,
                            'Try "connect to London"',
                          )
                        : '“${voice.heard}”',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                ),
                IconButton(
                  onPressed: _toggleSpeak,
                  icon: Icon(
                    _speak
                        ? Icons.volume_up_outlined
                        : Icons.volume_off_outlined,
                    semanticLabel: DgUiText.translate(
                      context,
                      _speak ? 'Turn spoken replies off' : 'Turn spoken replies on',
                    ),
                    size: 20,
                    color: _muted,
                  ),
                ),
                IconButton(
                  onPressed: _voice.close,
                  icon: Icon(
                    Icons.close_rounded,
                    semanticLabel: DgUiText.translate(context, 'Close'),
                    size: 21,
                    color: _muted,
                  ),
                ),
              ],
            ),
            const Gap(4),
            Row(
              children: [
                if (listening || working)
                  const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: _blue,
                      ),
                    ),
                  ),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: SingleChildScrollView(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          style: const TextStyle(
                            color: _deepBlue,
                            fontSize: 16,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Gap(10),
              ],
            ),
            if (voice.phase == VoicePhase.done ||
                voice.phase == VoicePhase.failed) ...[
              const Gap(12),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => unawaited(_voice.start(_language)),
                    icon: const Icon(Icons.mic_rounded, size: 18),
                    label: const DgText('Speak again'),
                    style: FilledButton.styleFrom(backgroundColor: _blue),
                  ),
                  if (voice.needsSettings)
                    TextButton(
                      onPressed: DgDeviceBridge.instance.openAppSettings,
                      child: const DgText('Open phone settings'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
