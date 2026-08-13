import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/club_audio.dart';
import '../../core/ui.dart';
import '../employee/employee_home_screen.dart';
import '../notifications/notification_service.dart';
import '../pantry/command_center_screen.dart';
import 'app_user.dart';
import 'login_screen.dart';
import 'user_repository.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) => user == null || user.isAnonymous
          ? const LoginScreen()
          : ProfileBootstrap(key: ValueKey(user.uid), user: user),
      loading: () => const FullPageLoader(),
      error: (error, _) => const AccessErrorScreen(
        title: 'الدخول واقف لحظة',
        message: 'جرّب تاني كمان شوية. بياناتك تمام، بس الاتصال بيهزر.',
      ),
    );
  }
}

class ProfileBootstrap extends ConsumerStatefulWidget {
  const ProfileBootstrap({super.key, required this.user});

  final User user;

  @override
  ConsumerState<ProfileBootstrap> createState() => _ProfileBootstrapState();
}

class _ProfileBootstrapState extends ConsumerState<ProfileBootstrap> {
  late Future<void> _bootstrap;

  @override
  void initState() {
    super.initState();
    _bootstrap = _createProfileIfNeeded();
  }

  Future<void> _createProfileIfNeeded() {
    return ref.read(userRepositoryProvider).ensureProfile(widget.user);
  }

  void _retry() {
    setState(() => _bootstrap = _createProfileIfNeeded());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootstrap,
      builder: (context, bootstrapSnapshot) {
        if (bootstrapSnapshot.connectionState != ConnectionState.done) {
          return const FullPageLoader(label: 'بنجهّز دخولك للنادي');
        }

        if (bootstrapSnapshot.hasError) {
          return AccessErrorScreen(
            title: 'تجهيز العضوية وقف لحظة',
            message:
                'جرّب تاني. لو فضلت واقفة، مسؤول التطبيق يراجع إعدادات النسخة.',
            onRetry: _retry,
          );
        }

        final profileState = ref.watch(userProfileProvider(widget.user.uid));
        return profileState.when(
          data: (profile) {
            if (profile == null) {
              return AccessErrorScreen(
                title: 'الحساب ده مش متسجل',
                message: 'مفيش عضوية FOMO Club مربوطة بالحساب ده.',
                onRetry: _retry,
              );
            }
            if (!profile.isActive) return AccessPausedScreen(profile: profile);

            final dashboard = switch (profile.role) {
              AppRole.employee => EmployeeHomeScreen(profile: profile),
              AppRole.pantry => CommandCenterScreen(profile: profile),
              AppRole.admin => CommandCenterScreen(
                profile: profile,
                canManageUsers: true,
              ),
            };
            return NotificationProfileBinding(
              profile: profile,
              child: dashboard,
            );
          },
          loading: () => const FullPageLoader(label: 'بنشوف صلاحيتك'),
          error: (error, _) => AccessErrorScreen(
            title: 'فحص العضوية معلّق',
            message: 'جرّب تاني بعد لحظة. مفيش تفاصيل تقنية محتاج تشوفها هنا.',
            onRetry: _retry,
          ),
        );
      },
    );
  }
}

class AccessPausedScreen extends ConsumerWidget {
  const AccessPausedScreen({super.key, required this.profile});

  final AppUserProfile profile;

  void _refreshAccess(BuildContext context, WidgetRef ref) {
    showActionMessage(context, 'بنشوف العضوية رجعت للمود الصح ولا لسه…');
    ref.invalidate(userProfileProvider(profile.uid));
  }

  Future<void> _showFirstAdminGuide(BuildContext context) {
    final projectId = Firebase.app().options.projectId;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: GlassCard(
                  borderColor: AppColors.gold.withValues(alpha: 0.42),
                  blurSigma: 18,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: BidiText(
                              'تجهيز أول أدمن',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      BidiText(
                        'افتح مشروع Firebase بتاع “$projectId”، وبعدها Firestore Database ← users. افتح الملف اللي رقمه هو نفس الـUID اللي تحت.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _SetupValue(
                        label: 'رقم الملف / UID',
                        value: profile.uid,
                        trailing: IconButton(
                          tooltip: 'انسخ UID',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: profile.uid),
                            );
                            if (sheetContext.mounted) {
                              showActionMessage(sheetContext, 'الـUID اتنسخ.');
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 19),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const _SetupValue(label: 'role · STRING', value: 'admin'),
                      const SizedBox(height: 10),
                      const _SetupValue(
                        label: 'active · BOOLEAN',
                        value: 'true',
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.24),
                          ),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              color: AppColors.gold,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: BidiText(
                                'عدّل ملف Firestore نفسه، مش حساب Authentication. قيمة active لازم تبقى Boolean مش كلمة “true”. احفظ وارجع هنا وجرب الدخول تاني.',
                                style: TextStyle(
                                  color: AppColors.white,
                                  height: 1.45,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.check_rounded),
                        label: const BidiText('تمام، فهمت'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isKnownAdmin = profile.role == AppRole.admin;

    return Scaffold(
      body: ClubSceneBackdrop(
        overlayStrength: 0.68,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  children: [
                    const FomoBrand(compact: true),
                    const SizedBox(height: 24),
                    GlassCard(
                      borderColor: AppColors.gold.withValues(alpha: 0.38),
                      blurSigma: 18,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.gold.withValues(alpha: 0.12),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.38),
                              ),
                            ),
                            child: const Icon(
                              Icons.hourglass_top_rounded,
                              color: AppColors.gold,
                              size: 34,
                            ),
                          ),
                          const SizedBox(height: 20),
                          BidiText(
                            isKnownAdmin
                                ? '${profile.greetingName}، الحساب لسه مستني التفعيل.'
                                : '${profile.greetingName}، فاضل تكة وتدخل.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 19,
                              height: 1.35,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.05,
                            ),
                          ),
                          const SizedBox(height: 12),
                          BidiText(
                            isKnownAdmin
                                ? 'بيانات الدخول شغالة، بس الحساب نفسه لسه مش متفعّل.'
                                : 'الدخول تمام. العضوية بس مستنية تتفعّل، ومش مطلوب منك تعمل حاجة تقنية.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 9,
                            runSpacing: 9,
                            children: [
                              _AccessChip(
                                icon: Icons.badge_outlined,
                                label: profile.role.label,
                                color: isKnownAdmin
                                    ? AppColors.gold
                                    : AppColors.blue,
                              ),
                              const _AccessChip(
                                icon: Icons.schedule_rounded,
                                label: 'مستني التفعيل',
                                color: AppColors.gold,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _refreshAccess(context, ref),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const BidiText('جرّب الدخول تاني'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (isKnownAdmin)
                            TextButton.icon(
                              onPressed: () => _showFirstAdminGuide(context),
                              icon: const Icon(
                                Icons.admin_panel_settings_outlined,
                              ),
                              label: const BidiText('إعداد مسؤول النظام الأول'),
                            ),
                          TextButton.icon(
                            onPressed: () async {
                              await ClubAudio.playExit();
                              await FirebaseAuth.instance.signOut();
                            },
                            icon: const Icon(Icons.logout_rounded),
                            label: const BidiText('استخدم حساب تاني'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccessChip extends StatelessWidget {
  const _AccessChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 7),
          BidiText(
            label.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupValue extends StatelessWidget {
  const _SetupValue({required this.label, required this.value, this.trailing});

  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BidiText(
                  label,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class AccessErrorScreen extends StatelessWidget {
  const AccessErrorScreen({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: GlassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_person_outlined,
                      color: AppColors.danger,
                      size: 48,
                    ),
                    const SizedBox(height: 18),
                    BidiText(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    BidiText(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (onRetry != null)
                      FilledButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const BidiText('جرّب تاني'),
                      ),
                    TextButton(
                      onPressed: () async {
                        await ClubAudio.playExit();
                        await FirebaseAuth.instance.signOut();
                      },
                      child: const BidiText('استخدم حساب تاني'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
