// Turns a chat message such as "connect to London" into a VPN command.
///
// Only clear instructions match. Questions ("how do I connect to London?")
// and negatives ("don't connect") go to the assistant as normal messages.

enum AssistantCommandType { connect, connectBest, disconnect, status, unknownPlace }

class AssistantCommand {
  const AssistantCommand(this.type, {this.city, this.place});
  final AssistantCommandType type;

  /// singapore, london or newyork.
  final String? city;

  /// What the user typed when it is not one of our locations.
  final String? place;
}

const Map<String, String> _cityPatterns = <String, String>{
  'singapore': r'singapore|singapour|singapur|sg|新加坡|сингапур[ауом]*',
  'london': r'london|londres|uk|united kingdom|england|britain|伦敦|英国|лондон[ауом]*',
  'newyork':
      r'new\s?york(?: city)?|nueva york|nyc|ny|usa?|united states|america|纽约|美国|нью[- ]?йорк[ауом]*',
};

const String _polite =
    r"(?:(?:hey|hi|hello|ok|okay|now|please|pls|and|then|just|deglitch|dēglitch)[ ,]+)*"
    r"(?:(?:can|could|will|would) (?:you|u) (?:please )?|i want (?:you )?to |i'?d like (?:you )?to |i need to |let'?s |go ahead and )?"
    r"(?:please )?";
const String _verb =
    r"(?:connect|reconnect|konekt|kɔnɛkt|switch|change|move|go|use|join|set|put|conn?ecte[rz]?(?:[- ]moi)?|con[eé]cta(?:r|me|te)?|cambia(?:r)?|подключи(?:сь|ть|ться)?|переключи(?:сь|ть|ться)?)";
const String _object =
    r"(?: (?:me|us|my phone|my laptop|my computer|it|over|the vpn|my vpn|vpn|the server|my server|server|the location|location|back))*";
const String _to =
    r"(?: from [a-z ]{2,20}? to| to| on to| onto| on| through| via| with| into| à| au| a| al| к| на)?";
const String _tail =
    r"(?: (?:server|vpn|gateway|location|please|pls|now|instead|for me|one|right now|again|today|thanks|thank you|s'il vous pla[iî]t|por favor|пожалуйста))*";

RegExp _exact(String pattern) =>
    RegExp('^$pattern\$', caseSensitive: false, unicode: true);

final RegExp _best = _exact(
  '$_polite$_verb$_object$_to (?:the )?(?:best|fastest|quickest|recommended|nearest|closest)(?: available)?(?: one| server| location| vpn| gateway)*$_tail',
);
final RegExp _plainConnect = _exact(
  '$_polite(?:(?:connect|reconnect)(?: me| the vpn| my vpn| vpn| to the vpn| to vpn| to deglitch)*|(?:turn|switch) on (?:the |my )?vpn|(?:turn|switch) (?:the |my )?vpn on|start (?:the |my )?vpn|连接|连接vpn|打开vpn)$_tail',
);
final RegExp _disconnect = _exact(
  '$_polite(?:disconnect(?: me| the vpn| my vpn| vpn| from .{2,25})*|(?:turn|switch) off (?:the |my )?vpn|(?:turn|switch) (?:the |my )?vpn off|(?:stop|end) (?:the |my )?(?:vpn|connection)|断开(?:连接|vpn)?|关闭vpn|déconnecte[rz]?(?:[- ]moi)?|descon[eé]ctame|desconectar|отключи(?:сь|ть|ться)?(?: vpn)?)$_tail',
);
final RegExp _status = _exact(
  "(?:$_polite)?(?:am i (?:still )?(?:connected|online|protected)(?: to .{2,25}| now| right now)?|(?:which|what) (?:server|location) am i (?:on|using|connected to)(?: now| right now)?|(?:what is|what's|show)(?: me)? my (?:vpn status|connection status|current server))",
);
final RegExp _place = _exact(
  '$_polite(?:connect|reconnect|switch)$_object to (?:the )?([\\p{L} .\'-]{2,25}?)(?: server| vpn| location| gateway)*$_tail',
);
final RegExp _notAPlace = RegExp(
  r"^(?:a|an|any|another|different|other|my|your|this|that|it|wi-?fi|internet|network|mobile|data|home|router|hotspot|human|support|someone|person|agent|be|see|check|server|vpn)\b",
  caseSensitive: false,
);

AssistantCommand? parseAssistantCommand(String message) {
  final text = message
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'[.!?。！？,，]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (text.isEmpty || text.length > 90) return null;

  if (_status.hasMatch(text)) {
    return const AssistantCommand(AssistantCommandType.status);
  }
  if (_disconnect.hasMatch(text)) {
    return const AssistantCommand(AssistantCommandType.disconnect);
  }
  for (final entry in _cityPatterns.entries) {
    final city = entry.value;
    final western = _exact('$_polite$_verb$_object$_to (?:the )?(?:$city)$_tail');
    final chinese = _exact(
      '(?:请|帮我|麻烦|给我|我要|我想)*(?:连接|连|切换|换|使用|用)(?:到|至|去)? ?(?:$city)(?:的)?(?:服务器|节点|吧|谢谢)*',
    );
    if (western.hasMatch(text) || chinese.hasMatch(text)) {
      return AssistantCommand(AssistantCommandType.connect, city: entry.key);
    }
  }
  if (_best.hasMatch(text) || _plainConnect.hasMatch(text)) {
    return const AssistantCommand(AssistantCommandType.connectBest);
  }
  final place = _place.firstMatch(text)?.group(1)?.trim();
  if (place != null && !_notAPlace.hasMatch(place)) {
    return AssistantCommand(AssistantCommandType.unknownPlace, place: place);
  }
  return null;
}

final RegExp _voiceFiller = RegExp(
  r"^(?:(?:uh|um|er|erm|hey|hi|ok|okay|the|and)[ ,]+)+",
  caseSensitive: false,
);
final RegExp _voiceVerb = RegExp(
  r"^(?:connected|connecting|connects|connection|kinect|collect|correct|konnect)(?: (?:to|two|2|too))? ",
  caseSensitive: false,
);
final RegExp _voiceTo = RegExp(
  r"^(connect|switch|change) (?:two|2|too) ",
  caseSensitive: false,
);

/// Speech recognition offers several guesses for one sentence. This picks the
/// first guess that is a clear command, and forgives common mishearings such
/// as "connected to London" or "connect two London".
AssistantCommand? parseVoiceCommand(List<String> guesses) {
  AssistantCommand? unknown;
  for (final guess in guesses) {
    final plain = guess.trim().replaceAll(RegExp(r'[.!?。！？,，]+$'), '');
    final short = plain.replaceFirst(_voiceFiller, '');
    final tries = [
      plain,
      short,
      short.replaceFirst(_voiceVerb, 'connect to '),
      short.replaceFirst(_voiceTo, 'connect to '),
      'connect to $short',
    ];
    for (var i = 0; i < tries.length; i++) {
      final command = parseAssistantCommand(tries[i]);
      if (command == null) continue;
      if (command.type == AssistantCommandType.unknownPlace) {
        // "connect to" was only added in the last try, so ignore it there.
        if (i < 2) unknown ??= command;
        continue;
      }
      if (i == 4 && command.type != AssistantCommandType.connect) continue;
      return command;
    }
  }
  return unknown;
}
