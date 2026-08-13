import 'dart:async';
import 'dart:convert';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';

@immutable
class ReleaseConfig {
  const ReleaseConfig({
    required this.cultureLabEnabled,
    required this.outsideRunEnabled,
    required this.hospitalityEnabled,
    required this.funnySoundsEnabled,
    required this.analyticsEnabled,
    required this.accent,
    required this.baristaLines,
    required this.guestPortalBaseUrl,
  });

  static const defaults = ReleaseConfig(
    cultureLabEnabled: true,
    outsideRunEnabled: true,
    hospitalityEnabled: true,
    funnySoundsEnabled: true,
    analyticsEnabled: false,
    accent: AppColors.magenta,
    guestPortalBaseUrl: 'https://fomo-pantry.web.app/#/guest',
    baristaLines: <String>[
      'البريف بيقول Minimal… والتابات المفتوحة عندك بتقول مولد.',
      'القهوة مش هتلم الـScope Creep، بس هتخليك تبصّله بثبات.',
      'العميل قال تعديل سريع… حد يطمن على التيم.',
      'إنت مش محتاج إسبريسو كمان؛ إنت محتاج الـFinal Copy يظهر.',
      'نوتس كراميل، Aftertaste فيدباك، وDeadline بيقرب براحة.',
      'اشرب مياه. نصيحة عادية، بس الكُلى ملهاش ذنب.',
      'هو ده فعلًا آخر تعديل؟ الروليت بتقول: يا مسهّل.',
      'الديزاين هادي أوي… لحد أول Voice Note من العميل.',
      'معلش، الـQuick Call دي داخلة على ساعة ونص ليه؟',
      'الـDeck ممتاز. ناقصه بس العميل يفتحه قبل الميتنج.',
    ],
  );

  final bool cultureLabEnabled;
  final bool outsideRunEnabled;
  final bool hospitalityEnabled;
  final bool funnySoundsEnabled;
  final bool analyticsEnabled;
  final Color accent;
  final List<String> baristaLines;
  final String guestPortalBaseUrl;
}

/// Release-only services deliberately start in the background. The first frame
/// never waits for Remote Config, notifications or Analytics.
class ReleaseConfigController extends ChangeNotifier {
  ReleaseConfigController._();

  static final instance = ReleaseConfigController._();

  ReleaseConfig _config = ReleaseConfig.defaults;
  Future<void>? _bootstrapFuture;

  ReleaseConfig get config => _config;

  Future<void> bootstrap() {
    return _bootstrapFuture ??= _bootstrap();
  }

  Future<void> _bootstrap() async {
    final analytics = FirebaseAnalytics.instance;
    // Privacy is fail-closed. Platform files also disable collection before
    // Flutter starts, so no startup event leaks while Remote Config loads.
    await analytics.setAnalyticsCollectionEnabled(false);

    try {
      final remote = FirebaseRemoteConfig.instance;
      await remote.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 4),
          minimumFetchInterval: kDebugMode
              ? const Duration(minutes: 5)
              : const Duration(hours: 6),
        ),
      );
      await remote.setDefaults(const <String, Object>{
        'culture_lab_enabled': true,
        'outside_run_enabled': true,
        'hospitality_enabled': true,
        'funny_sounds_enabled': true,
        'privacy_analytics_enabled': false,
        'club_accent_hex': '#D90077',
        'barista_lines_json': '[]',
        'guest_portal_base_url': 'https://fomo-pantry.web.app/#/guest',
      });
      await remote.fetchAndActivate();

      final configuredLines = _parseLines(
        remote.getString('barista_lines_json'),
      );
      final next = ReleaseConfig(
        cultureLabEnabled: remote.getBool('culture_lab_enabled'),
        outsideRunEnabled: remote.getBool('outside_run_enabled'),
        hospitalityEnabled: remote.getBool('hospitality_enabled'),
        funnySoundsEnabled: remote.getBool('funny_sounds_enabled'),
        analyticsEnabled: remote.getBool('privacy_analytics_enabled'),
        accent: _parseColor(remote.getString('club_accent_hex')),
        baristaLines: configuredLines.isEmpty
            ? ReleaseConfig.defaults.baristaLines
            : configuredLines,
        guestPortalBaseUrl: _safeGuestPortalUrl(
          remote.getString('guest_portal_base_url'),
        ),
      );
      _config = next;
      await analytics.setAnalyticsCollectionEnabled(next.analyticsEnabled);
      notifyListeners();
    } catch (_) {
      // Local defaults keep every core journey available when Remote Config is
      // slow, offline or not published yet.
    }
  }

  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    if (!_config.analyticsEnabled || !_allowedEvents.contains(name)) return;
    final safe = <String, Object>{};
    for (final entry in (parameters ?? const <String, Object>{}).entries) {
      if (!_allowedParameters.contains(entry.key)) continue;
      final value = entry.value;
      if (value is bool || value is int || value is double) {
        safe[entry.key] = value;
      } else if (value is String && value.length <= 40) {
        safe[entry.key] = value;
      }
    }
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: safe.isEmpty ? null : safe,
      );
    } catch (_) {
      // Measurement must never block a user action.
    }
  }

  static List<String> _parseLines(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return const <String>[];
      return decoded
          .whereType<String>()
          .map((line) => line.trim())
          .where((line) => line.length >= 8 && line.length <= 160)
          .where(_isWorkSafeLine)
          .take(20)
          .toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }

  static bool _isWorkSafeLine(String line) {
    final normalized = line.toLowerCase();
    return !_blockedBaristaTerms.any(normalized.contains);
  }

  static const _blockedBaristaTerms = <String>{
    'sexy',
    'sex',
    'hot girl',
    'hot boy',
    'سكس',
    'مثير جنسي',
  };

  static Color _parseColor(String value) {
    final normalized = value.trim().replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(normalized)) {
      return ReleaseConfig.defaults.accent;
    }
    return Color(int.parse('FF$normalized', radix: 16));
  }

  static String _safeGuestPortalUrl(String value) {
    final candidate = Uri.tryParse(value.trim());
    if (candidate == null ||
        candidate.scheme != 'https' ||
        candidate.host.isEmpty) {
      return ReleaseConfig.defaults.guestPortalBaseUrl;
    }
    return candidate.toString();
  }

  static const _allowedEvents = <String>{
    'order_sent',
    'culture_action',
    'outside_run_action',
    'hospitality_action',
    'notification_open',
  };

  static const _allowedParameters = <String>{
    'action',
    'source',
    'priority',
    'destination',
    'success',
  };
}
