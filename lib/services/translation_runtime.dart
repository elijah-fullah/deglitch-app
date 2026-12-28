import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runtime translation queue for app-owned UI copy.
///
/// The service batches cache misses and calls the dedicated translation route.
/// AI assistant answers are sent line by line with numbers and IP addresses
/// masked, and their translations are never written to disk.
class TranslationRuntime extends ChangeNotifier {
  TranslationRuntime._();

  static final TranslationRuntime instance = TranslationRuntime._();

  static const String _apiBaseUrl = String.fromEnvironment(
    'DEGLITCH_TRANSLATION_API_BASE_URL',
    defaultValue: 'https://deglitch-api.duckdns.org:8443',
  );
  static const Duration _debounce = Duration(milliseconds: 120);
  static const Duration _requestTimeout = Duration(seconds: 75);
  static const int _batchSize = 40;
  static const int _maxCacheEntries = 1800;

  final Map<String, Map<String, String>> _cache = {};
  final Map<String, Set<String>> _pending = {};
  final Map<String, Timer> _timers = {};
  final Map<String, DateTime> _retryAfter = {};
  final Map<String, Future<void>> _cacheLoads = {};
  // package:http selects IOClient on native platforms and BrowserClient on
  // Flutter Web. Do not construct dart:io HttpClient from a shared UI service.
  final http.Client _http = http.Client();

  bool _disposed = false;
  final Set<String> _memoryOnly = {};
  Timer? _retryTimer;
  int _failures = 0;

  String translateOrQueue({
    required String source,
    required String targetLanguage,
    required String fallback,
    bool saveOnDevice = true,
  }) {
    if (targetLanguage == 'en' || source.trim().isEmpty) return source;

    if (!saveOnDevice) _memoryOnly.add(source);

    final key = _cacheKey(targetLanguage, source);
    final translated = _cache[targetLanguage]?[source];
    if (translated != null && translated.isNotEmpty) {
      final isUppercaseLabel =
          RegExp(r'[A-Za-z]').hasMatch(source) &&
          source == source.toUpperCase();
      return isUppercaseLabel ? translated.toUpperCase() : translated;
    }

    final retryAt = _retryAfter[key];
    if (retryAt != null && DateTime.now().isBefore(retryAt)) {
      return fallback;
    }

    unawaited(
      _ensureCacheLoaded(targetLanguage).then((_) {
        if (_cache[targetLanguage]?[source] == null) {
          _enqueue(source, targetLanguage);
        }
      }),
    );

    return fallback;
  }

  String _cacheKey(String locale, String source) => '$locale\u0000$source';

  Future<void> _ensureCacheLoaded(String locale) {
    return _cacheLoads.putIfAbsent(locale, () async {
      try {
        final preferences = await SharedPreferences.getInstance();
        final raw = preferences.getString(
          'deglitch.translation.cache.v2.$locale',
        );
        if (raw == null || raw.isEmpty) return;
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _cache[locale] = decoded.map(
            (key, value) => MapEntry(key, value.toString()),
          );
          // Cached values must repaint DgText and direct DgUiText consumers.
          if (!_disposed) notifyListeners();
        }
      } catch (_) {
        // A corrupt or unavailable local cache must never prevent the app opening.
      }
    });
  }

  void _enqueue(String source, String locale) {
    if (_disposed || source.trim().isEmpty || source.length > 4000) return;
    final values = _pending.putIfAbsent(locale, () => <String>{});
    if (values.contains(source) ||
        _cache[locale]?.containsKey(source) == true) {
      return;
    }
    values.add(source);
    _timers[locale]?.cancel();
    _timers[locale] = Timer(_debounce, () => unawaited(_flush(locale)));
  }

  Future<void> _flush(String locale) async {
    if (_disposed) return;
    final queue = _pending[locale];
    if (queue == null || queue.isEmpty) return;

    final batch = queue.take(_batchSize).toList(growable: false);
    queue.removeAll(batch);
    if (queue.isEmpty) _pending.remove(locale);

    try {
      final base = Uri.tryParse(_apiBaseUrl.trim());
      if (base == null || !base.isAbsolute || base.host.isEmpty) {
        throw const FormatException('Translation API base URL is invalid.');
      }

      final user = FirebaseAuth.instance.currentUser;
      final token = await user?.getIdToken();
      final endpoint = base.resolve('/v1/translation/translate');
      final response = await _http
          .post(
            endpoint,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json; charset=utf-8',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'texts': batch,
              'source_language': 'en',
              'target_language': locale,
            }),
          )
          .timeout(_requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
          'Translation API returned HTTP ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> ||
          decoded['translations'] is! List) {
        throw const FormatException('Translation API response is invalid.');
      }

      final translated = (decoded['translations'] as List)
          .map((value) => value.toString())
          .toList(growable: false);

      if (translated.length != batch.length) {
        throw const FormatException(
          'Translation API returned an incomplete batch.',
        );
      }

      final localeCache = _cache.putIfAbsent(locale, () => <String, String>{});
      for (var index = 0; index < batch.length; index++) {
        final value = translated[index].trim();
        if (value.isNotEmpty) {
          localeCache[batch[index]] = value;
          _retryAfter.remove(_cacheKey(locale, batch[index]));
        }
      }

      while (localeCache.length > _maxCacheEntries) {
        localeCache.remove(localeCache.keys.first);
      }

      try {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString(
          'deglitch.translation.cache.v2.$locale',
          jsonEncode({
            for (final entry in localeCache.entries)
              if (!_memoryOnly.contains(entry.key)) entry.key: entry.value,
          }),
        );
      } catch (_) {
        // Translation remains available in memory if disk caching fails.
      }

      _failures = 0;
      if (!_disposed) notifyListeners();
    } catch (error) {
      debugPrint('DēGlitch translation request failed: $error');
      // Wait 30 s, then 1, 2, 4 and at most 8 minutes between attempts.
      final delay = Duration(seconds: 30 * (1 << _failures.clamp(0, 4)));
      _failures++;
      final retryTime = DateTime.now().add(delay);
      for (final source in batch) {
        _retryAfter[_cacheKey(locale, source)] = retryTime;
      }
      // Repaint after the wait, so text still on screen asks again by itself.
      _retryTimer?.cancel();
      _retryTimer = Timer(delay + const Duration(seconds: 1), () {
        if (!_disposed) notifyListeners();
      });
    }

    if (_pending[locale]?.isNotEmpty == true) {
      _timers[locale]?.cancel();
      _timers[locale] = Timer(
        const Duration(milliseconds: 40),
        () => unawaited(_flush(locale)),
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _retryTimer?.cancel();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _http.close();
    super.dispose();
  }
}
