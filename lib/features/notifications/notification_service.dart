import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/release_config.dart';
import '../../core/ui.dart';
import '../../firebase_options.dart';
import '../auth/app_user.dart';
import '../culture_lab/culture_lab_screen.dart';
import '../employee/employee_home_screen.dart';
import '../hospitality/hospitality_screen.dart';
import '../outside_run/outside_run_screen.dart';
import '../pantry/command_center_screen.dart';

@pragma('vm:entry-point')
Future<void> fomoMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();
  static final navigatorKey = GlobalKey<NavigatorState>();

  StreamSubscription<String>? _tokenSubscription;
  RemoteMessage? _pendingMessage;
  AppUserProfile? _profile;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: false,
            badge: true,
            sound: false,
          );
      FirebaseMessaging.onMessage.listen(_showForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_openMessage);
      _pendingMessage = await FirebaseMessaging.instance.getInitialMessage();
    } catch (_) {
      // Messaging is optional on unsupported desktop targets and on web builds
      // that do not yet have a VAPID key.
    }
  }

  Future<void> bindProfile(AppUserProfile profile) async {
    _profile = profile;
    final pending = _pendingMessage;
    if (pending != null) {
      _pendingMessage = null;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openMessage(pending),
      );
    }

    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) await _saveToken(profile, token);
      await _tokenSubscription?.cancel();
      _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
        (token) => unawaited(_saveToken(profile, token)),
      );
    } catch (_) {
      // A denied permission or unavailable push service must not block login.
    }
  }

  Future<void> unbindProfile(String userId) async {
    if (_profile?.uid != userId) return;
    _profile = null;
    await _tokenSubscription?.cancel();
    _tokenSubscription = null;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await FirebaseFirestore.instance
          .collection('notification_tokens')
          .doc(_tokenId(token))
          .delete();
    } catch (_) {
      // Expired tokens are also removed by the backend after a failed send.
    }
  }

  Future<void> _saveToken(AppUserProfile profile, String token) {
    return FirebaseFirestore.instance
        .collection('notification_tokens')
        .doc(_tokenId(token))
        .set({
          'user_id': profile.uid,
          'token': token,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
          'active': true,
          'release': '7.0.0',
          'updated_at': FieldValue.serverTimestamp(),
        });
  }

  void _showForegroundMessage(RemoteMessage message) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    final notification = message.notification;
    final body = notification?.body?.trim();
    final title = notification?.title?.trim();
    final copy = [
      if (title?.isNotEmpty == true) title!,
      if (body?.isNotEmpty == true) body!,
    ].join(' — ');
    showActionMessage(
      context,
      copy.isEmpty ? 'في تحديث جديد مستنيك جوّه FOMO Club.' : copy,
    );
  }

  void _openMessage(RemoteMessage message) {
    final profile = _profile;
    final navigator = navigatorKey.currentState;
    if (profile == null || navigator == null) {
      _pendingMessage = message;
      return;
    }
    final destination = (message.data['destination'] ?? 'orders').toString();
    final config = ReleaseConfigController.instance.config;
    final disabled =
        (destination == 'boost' || destination == 'culture') &&
            !config.cultureLabEnabled ||
        destination == 'outside_run' && !config.outsideRunEnabled ||
        destination == 'hospitality' && !config.hospitalityEnabled;
    if (disabled) {
      final context = navigatorKey.currentContext;
      if (context != null) {
        showActionMessage(
          context,
          'الجزء ده واخد بريك صغير دلوقتي. جرّب بعدين.',
        );
      }
      return;
    }
    final route = switch (destination) {
      'culture' || 'boost' => MaterialPageRoute<void>(
        builder: (_) => CultureLabScreen(profile: profile),
      ),
      'outside_run' => MaterialPageRoute<void>(
        builder: (_) => OutsideRunScreen(profile: profile),
      ),
      'hospitality' when profile.role == AppRole.employee =>
        MaterialPageRoute<void>(
          builder: (_) => HospitalityHubScreen(profile: profile),
        ),
      'hospitality' => MaterialPageRoute<void>(
        builder: (_) => CommandCenterScreen(
          profile: profile,
          canManageUsers: profile.role == AppRole.admin,
          initialIndex: 1,
        ),
      ),
      _ when profile.role == AppRole.employee => MaterialPageRoute<void>(
        builder: (_) => EmployeeHomeScreen(profile: profile, initialIndex: 3),
      ),
      _ => MaterialPageRoute<void>(
        builder: (_) => CommandCenterScreen(
          profile: profile,
          canManageUsers: profile.role == AppRole.admin,
        ),
      ),
    };
    unawaited(navigator.push<void>(route));
    unawaited(
      ReleaseConfigController.instance.logEvent(
        'notification_open',
        parameters: <String, Object>{'destination': destination},
      ),
    );
  }

  static String _tokenId(String token) =>
      sha256.convert(utf8.encode(token)).toString();
}

class NotificationProfileBinding extends StatefulWidget {
  const NotificationProfileBinding({
    super.key,
    required this.profile,
    required this.child,
  });

  final AppUserProfile profile;
  final Widget child;

  @override
  State<NotificationProfileBinding> createState() =>
      _NotificationProfileBindingState();
}

class _NotificationProfileBindingState
    extends State<NotificationProfileBinding> {
  @override
  void initState() {
    super.initState();
    unawaited(NotificationService.instance.bindProfile(widget.profile));
  }

  @override
  void didUpdateWidget(covariant NotificationProfileBinding oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.uid != widget.profile.uid) {
      unawaited(
        NotificationService.instance.unbindProfile(oldWidget.profile.uid),
      );
      unawaited(NotificationService.instance.bindProfile(widget.profile));
    }
  }

  @override
  void dispose() {
    unawaited(NotificationService.instance.unbindProfile(widget.profile.uid));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
