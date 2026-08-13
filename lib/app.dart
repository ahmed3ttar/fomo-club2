import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'core/release_config.dart';
import 'core/ui.dart';
import 'features/auth/auth_gate.dart';
import 'features/guest/guest_portal_screen.dart';
import 'features/notifications/notification_service.dart';

class FomoClubApp extends StatelessWidget {
  const FomoClubApp({super.key, this.firebaseError});

  final Object? firebaseError;

  @override
  Widget build(BuildContext context) {
    final guestLink = GuestPassLink.fromUri(Uri.base);
    return AnimatedBuilder(
      animation: ReleaseConfigController.instance,
      builder: (context, _) => MaterialApp(
        navigatorKey: NotificationService.navigatorKey,
        title: 'FOMO Club',
        debugShowCheckedModeBanner: false,
        // The product keeps a fixed visual direction. Arabic copy is rendered
        // naturally inside each text widget without mirroring cards, icons,
        // navigation order or branded compositions.
        locale: const Locale('en'),
        supportedLocales: const <Locale>[Locale('ar', 'EG'), Locale('en')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
        theme: AppTheme.darkFor(ReleaseConfigController.instance.config.accent),
        home: firebaseError == null
            ? guestLink == null
                  ? const AuthGate()
                  : GuestPortalScreen(link: guestLink)
            : FirebaseUnavailableScreen(error: firebaseError!),
      ),
    );
  }
}

class FirebaseUnavailableScreen extends StatelessWidget {
  const FirebaseUnavailableScreen({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.danger,
                size: 48,
              ),
              const SizedBox(height: 20),
              const BidiText(
                'النادي واخد بريك صغير',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              const BidiText(
                'واضح إن الاتصال مش في أحسن حالاته. اقفل التطبيق وافتحه تاني بعد لحظة، والدنيا هترجع للمود الطبيعي.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
