import 'package:flutter/foundation.dart';
import 'package:flutter_wireguard/flutter_wireguard.dart' as wg;

import '../model/de_glitch_server.dart';
import 'assistant_command_parser.dart';
import 'server_recommendation_service.dart';
import 'wireguard_service.dart';

/// Carries out VPN commands typed in the assistant chat, on this device.
///
/// The cloud never controls the VPN: only words the signed-in user types here
/// can start or stop it.
class AssistantCommandService {
  AssistantCommandService._();
  static final AssistantCommandService instance = AssistantCommandService._();

  final WireGuardService _wireGuard = WireGuardService.instance;
  bool _busy = false;

  static const String _locations = 'Singapore, London or New York City';

  /// Returns the reply, or null when [message] is not a VPN command.
  Future<String?> tryHandle(String message) async {
    final command = parseAssistantCommand(message);
    return command == null ? null : run(command);
  }

  /// Gets the server profiles ready while the user is still speaking.
  Future<void> warmUp() async {
    if (kIsWeb) return;
    try {
      await Future.wait([
        for (final server in DeGlitchServerCatalogue.servers)
          _wireGuard.prepareProfile(server.id),
      ]);
    } catch (error) {
      debugPrint('Server profiles were not prepared early: $error');
    }
  }

  String cityName(String city) => _serverFor(city).name;

  Future<String> run(AssistantCommand command) async {
    if (command.type == AssistantCommandType.unknownPlace) {
      return 'I don\'t have a server in ${_capitalise(command.place!)}. I can connect you to $_locations. Which one would you like?';
    }
    if (kIsWeb) {
      return 'A browser can\'t control the VPN on your device. Open the DēGlitch app on your phone or computer and ask me there.';
    }
    if (_busy) return 'I\'m still changing your connection. Please wait a moment.';
    _busy = true;
    try {
      return switch (command.type) {
        AssistantCommandType.connect => await _connect(_serverFor(command.city!)),
        AssistantCommandType.connectBest => await _connectBest(),
        AssistantCommandType.disconnect => await _disconnect(),
        AssistantCommandType.status => await _statusReply(),
        AssistantCommandType.unknownPlace => '',
      };
    } catch (error) {
      debugPrint('Assistant VPN command failed: $error');
      return 'I couldn\'t change your connection. If your phone asked for VPN permission, allow it and try again. You can also use the Servers screen.';
    } finally {
      _busy = false;
    }
  }

  DeGlitchServer _serverFor(String city) {
    final key = switch (city) {
      'singapore' => 'singapore',
      'london' => 'london',
      _ => 'new york',
    };
    return DeGlitchServerCatalogue.servers.firstWhere(
      (server) => server.city.toLowerCase().startsWith(key),
    );
  }

  Future<String?> _activeId() async {
    final status = await _wireGuard.getStatus();
    if (status?.state != wg.TunnelState.up) return null;
    return _wireGuard.getActiveServerId();
  }

  Future<String> _connectBest() async {
    final active = await _activeId();
    final suggested =
        ServerRecommendationService.instance.current.value?.server;
    final server =
        suggested ??
        DeGlitchServerCatalogue.byId(await _wireGuard.getSelectedServerId());
    if (active != null && suggested == null) return _statusReply();
    return _connect(server);
  }

  Future<String> _connect(DeGlitchServer target) async {
    final previous = await _activeId();
    if (previous == target.id && await _answers()) {
      return 'You\'re already connected to ${target.name}.';
    }

    await _wireGuard.connectToServer(target.id);
    if (await _answers()) {
      return 'Done! You\'re connected to ${target.name}, ${target.country}.';
    }

    // The tunnel started but the server never replied, so nothing would load.
    if (previous != null && previous != target.id) {
      final old = DeGlitchServerCatalogue.byId(previous);
      await _wireGuard.connectToServer(old.id);
      return '${target.name} isn\'t answering right now, so I put you back on ${old.name}.';
    }
    await _wireGuard.stopForSwitch();
    final others = DeGlitchServerCatalogue.servers
        .where((server) => server.id != target.id)
        .map((server) => server.name)
        .join(' or ');
    return '${target.name} isn\'t answering right now, so I stopped that connection. You could try $others.';
  }

  /// A recent handshake proves that the server really replied.
  Future<bool> _answers() async {
    // Look often at first, so a quick server is reported at once.
    final started = DateTime.now();
    while (DateTime.now().difference(started) < const Duration(seconds: 8)) {
      final status = await _wireGuard.getStatus();
      final handshake = status?.handshake ?? 0;
      if (status?.state == wg.TunnelState.up && handshake > 0) {
        final age = DateTime.now().millisecondsSinceEpoch - handshake;
        if (age < const Duration(minutes: 3).inMilliseconds) return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    return false;
  }

  Future<String> _disconnect() async {
    if (await _activeId() == null) return 'The VPN is already off.';
    await _wireGuard.disconnect();
    return 'The VPN is off now. Your internet traffic is no longer protected by DēGlitch, and Auto-connect is paused.';
  }

  Future<String> _statusReply() async {
    final active = await _activeId();
    if (active == null) {
      return 'You\'re not connected to the VPN. Say "connect to London" and I\'ll connect you.';
    }
    final name = DeGlitchServerCatalogue.byId(active).name;
    return await _answers()
        ? 'Yes, you\'re connected to $name.'
        : 'The VPN is on with $name, but the server hasn\'t answered in the last few minutes. Try another location, for example "connect to London".';
  }

  String _capitalise(String value) => value
      .split(' ')
      .map((word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1))
      .join(' ');
}
