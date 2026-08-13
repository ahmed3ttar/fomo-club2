import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/club_audio.dart';
import '../../core/ui.dart';
import 'user_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _ambientController;
  late final AnimationController _entranceController;

  bool _hidePassword = true;
  bool _isLoading = false;
  bool _isSendingReset = false;
  bool _motionConfigured = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 11),
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_motionConfigured && reduceMotion == _reduceMotion) return;

    _motionConfigured = true;
    _reduceMotion = reduceMotion;

    if (reduceMotion) {
      _ambientController
        ..stop()
        ..value = 0.5;
      _entranceController.value = 1;
      return;
    }

    if (!_ambientController.isAnimating) {
      _ambientController.repeat(reverse: true);
    }

    if (_entranceController.status == AnimationStatus.dismissed) {
      _entranceController.forward();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _entranceController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      await ref
          .read(firebaseAuthProvider)
          .signInWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      await ClubAudio.playEntry();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      showActionMessage(context, _messageFor(error.code), error: true);
    } catch (_) {
      if (!mounted) return;
      showActionMessage(
        context,
        'السيستم غمز غمزة غريبة. جرّب تدخل تاني.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      showActionMessage(
        context,
        'اكتب إيميل الوكالة الأول عشان نبعتلك لينك جديد.',
        error: true,
      );
      return;
    }

    setState(() => _isSendingReset = true);
    try {
      await ref.read(firebaseAuthProvider).sendPasswordResetEmail(email: email);
      if (!mounted) return;
      showActionMessage(
        context,
        'اللينك اتبعت. بص في الـInbox والـSpam اللي عامل بريء.',
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      showActionMessage(context, _resetMessageFor(error.code), error: true);
    } catch (_) {
      if (!mounted) return;
      showActionMessage(
        context,
        'اللينك تايه في السكة. جرّب تبعته تاني.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isSendingReset = false);
    }
  }

  static String _messageFor(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'الإيميل أو كلمة السر غلط. حتى القهوة مش هتحل دي.';
      case 'invalid-email':
        return 'الإيميل ده مش راكب. جرّب إيميل الوكالة.';
      case 'user-disabled':
        return 'الحساب ده الأدمن موقفه مؤقتًا.';
      case 'too-many-requests':
        return 'محاولات كتير. خد بريك قهوة وجرّب كمان شوية.';
      default:
        return 'الدخول ما تمّش. الفوضى هتستنى شوية.';
    }
  }

  static String _resetMessageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'الإيميل شكله مش صح.';
      case 'user-not-found':
        return 'الإيميل ده مش موجود عندنا.';
      case 'too-many-requests':
        return 'طلبات كتير ورا بعض. ادّيه دقيقة.';
      default:
        return 'لينك تغيير كلمة السر ما اتبعتش. جرّب تاني.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 740 || size.width < 370;
    final busy = _isLoading || _isSendingReset;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _AnimatedAmbientBackdrop(animation: _ambientController),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 14 : 24,
                  vertical: compact ? 14 : 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: _StaggeredReveal(
                    controller: _entranceController,
                    start: 0.02,
                    end: 0.38,
                    distance: 34,
                    child: _LuxuryGlassShell(
                      pulse: _ambientController,
                      compact: compact,
                      child: AutofillGroup(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.05,
                                end: 0.30,
                                distance: 14,
                                child: const _AgencyAccessBadge(),
                              ),
                              SizedBox(height: compact ? 14 : 20),
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.13,
                                end: 0.40,
                                distance: 20,
                                child: _AnimatedBrandMark(
                                  pulse: _ambientController,
                                  compact: compact,
                                ),
                              ),
                              SizedBox(height: compact ? 12 : 18),
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.22,
                                end: 0.49,
                                child: Column(
                                  children: [
                                    BidiText(
                                      'نورت تاني،\nيا بتاع الأفكار الخطيرة.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.white,
                                        fontSize: compact ? 22 : 28,
                                        height: 1.3,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.45,
                                        shadows: [
                                          Shadow(
                                            color: AppColors.magenta.withValues(
                                              alpha: 0.44,
                                            ),
                                            blurRadius: 30,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    BidiText(
                                      'الأفكار عطشانة. ادخل النادي.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.white.withValues(
                                          alpha: 0.58,
                                        ),
                                        fontSize: compact ? 11 : 12.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: compact ? 19 : 28),
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.34,
                                end: 0.62,
                                child: _FrostedCredentialField(
                                  label: 'إيميل الوكالة',
                                  hintText: 'you@fomo.agency',
                                  icon: Icons.alternate_email_rounded,
                                  controller: _emailController,
                                  enabled: !busy,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  validator: (value) {
                                    final email = value?.trim() ?? '';
                                    if (!email.contains('@') ||
                                        !email.contains('.')) {
                                      return 'اكتب إيميل الوكالة صح';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              SizedBox(height: compact ? 13 : 18),
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.46,
                                end: 0.74,
                                child: _FrostedCredentialField(
                                  label: 'كلمة السر',
                                  hintText: 'اكتب كلمة السر',
                                  icon: Icons.lock_outline_rounded,
                                  controller: _passwordController,
                                  enabled: !busy,
                                  obscureText: _hidePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) => _signIn(),
                                  trailing: _PasswordActions(
                                    hidden: _hidePassword,
                                    resetting: _isSendingReset,
                                    onReset: busy ? null : _resetPassword,
                                    onToggleVisibility: busy
                                        ? null
                                        : () {
                                            setState(
                                              () => _hidePassword =
                                                  !_hidePassword,
                                            );
                                          },
                                  ),
                                  validator: (value) => (value ?? '').isEmpty
                                      ? 'اكتب كلمة السر'
                                      : null,
                                ),
                              ),
                              SizedBox(height: compact ? 20 : 28),
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.60,
                                end: 0.88,
                                distance: 20,
                                child: UltraNeonButton(
                                  label: 'ادخل النادي',
                                  icon: Icons.fingerprint_rounded,
                                  isLoading: _isLoading,
                                  onPressed: busy ? null : _signIn,
                                  height: compact ? 58 : 64,
                                ),
                              ),
                              SizedBox(height: compact ? 14 : 19),
                              _StaggeredReveal(
                                controller: _entranceController,
                                start: 0.72,
                                end: 1,
                                distance: 14,
                                child: Text.rich(
                                  TextSpan(
                                    text: 'للأعضاء بس  ',
                                    style: const TextStyle(
                                      color: AppColors.blue,
                                      fontWeight: FontWeight.w900,
                                    ),
                                    children: [
                                      TextSpan(
                                        text:
                                            '•  شغّالين بالكافيين والـDeadlines غير المنطقية.',
                                        style: TextStyle(
                                          color: AppColors.white.withValues(
                                            alpha: 0.42,
                                          ),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                  textDirection: naturalTextDirection(
                                    'للأعضاء بس • شغّالين بالكافيين والـDeadlines غير المنطقية.',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 9.2,
                                    height: 1.45,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedAmbientBackdrop extends StatelessWidget {
  const _AnimatedAmbientBackdrop({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth / constraints.maxHeight > 0.82;
          final image = isWide
              ? 'assets/images/fomo_afterhours_club_wide_v4.webp'
              : 'assets/images/fomo_afterhours_club_portrait_v4.webp';

          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final t = Curves.easeInOutCubic.transform(animation.value);

              return Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: AppColors.black),
                  Transform.scale(
                    scale: 1.025 + (0.025 * t),
                    child: Transform.translate(
                      offset: Offset(
                        isWide ? (t - 0.5) * 12 : 0,
                        isWide ? 0 : (t - 0.5) * 10,
                      ),
                      child: Image.asset(
                        image,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.black),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.black.withValues(
                            alpha: isWide ? 0.28 : 0.20,
                          ),
                          AppColors.black.withValues(
                            alpha: isWide ? 0.34 : 0.30,
                          ),
                          AppColors.black.withValues(
                            alpha: isWide ? 0.62 : 0.55,
                          ),
                        ],
                        stops: const [0, 0.52, 1],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(-0.82 + (0.12 * t), -0.66),
                        radius: 0.92,
                        colors: [
                          AppColors.magenta.withValues(
                            alpha: 0.15 + (0.04 * t),
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.72],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.88 - (0.10 * t), 0.72),
                        radius: 0.88,
                        colors: [
                          AppColors.blue.withValues(
                            alpha: 0.13 + (0.035 * (1 - t)),
                          ),
                          Colors.transparent,
                        ],
                        stops: const [0, 0.74],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: isWide ? 0.70 : 0.98,
                        colors: [
                          Colors.transparent,
                          AppColors.black.withValues(
                            alpha: isWide ? 0.30 : 0.36,
                          ),
                        ],
                        stops: const [0.48, 1],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _LuxuryGlassShell extends StatelessWidget {
  const _LuxuryGlassShell({
    required this.pulse,
    required this.compact,
    required this.child,
  });

  final Animation<double> pulse;
  final bool compact;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      child: PremiumGlassCard(
        padding: EdgeInsets.fromLTRB(
          compact ? 18 : 32,
          compact ? 18 : 28,
          compact ? 18 : 32,
          compact ? 18 : 27,
        ),
        borderRadius: compact ? 30 : 40,
        blurSigma: 15,
        backgroundOpacity: 0.46,
        accent: AppColors.magenta,
        child: child,
      ),
      builder: (context, card) {
        final t = Curves.easeInOut.transform(pulse.value);

        return Transform.translate(
          offset: Offset(0, (t - 0.5) * 4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(compact ? 30 : 40),
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.16 + (0.10 * t)),
                  blurRadius: 64,
                  spreadRadius: -18,
                  offset: const Offset(-22, 28),
                ),
                BoxShadow(
                  color: AppColors.blue.withValues(
                    alpha: 0.13 + (0.09 * (1 - t)),
                  ),
                  blurRadius: 68,
                  spreadRadius: -20,
                  offset: const Offset(24, 30),
                ),
              ],
            ),
            child: card,
          ),
        );
      },
    );
  }
}

class _AnimatedBrandMark extends StatelessWidget {
  const _AnimatedBrandMark({required this.pulse, required this.compact});

  final Animation<double> pulse;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      child: FomoBrand(compact: compact),
      builder: (context, brand) {
        final t = Curves.easeInOut.transform(pulse.value);
        return Transform.scale(
          scale: 0.99 + (0.018 * t),
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.12 + (0.08 * t)),
                  blurRadius: 38,
                  spreadRadius: -8,
                ),
              ],
            ),
            child: brand,
          ),
        );
      },
    );
  }
}

class _AgencyAccessBadge extends StatelessWidget {
  const _AgencyAccessBadge();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.magenta.withValues(alpha: 0.10),
            border: Border.all(
              color: AppColors.magenta.withValues(alpha: 0.36),
            ),
          ),
          child: const Icon(
            Icons.fingerprint_rounded,
            size: 18,
            color: AppColors.magenta,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: BidiText(
            'FOMO // PRIVATE ACCESS',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.15,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: AppColors.blue.withValues(alpha: 0.10),
            border: Border.all(color: AppColors.blue.withValues(alpha: 0.35)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.blue,
                ),
                child: SizedBox.square(dimension: 5),
              ),
              SizedBox(width: 6),
              BidiText(
                'CLUB LIVE',
                style: TextStyle(
                  color: AppColors.blue,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FrostedCredentialField extends StatefulWidget {
  const _FrostedCredentialField({
    required this.label,
    required this.hintText,
    required this.icon,
    required this.controller,
    required this.textInputAction,
    required this.validator,
    this.keyboardType,
    this.autofillHints,
    this.obscureText = false,
    this.enabled = true,
    this.trailing,
    this.onFieldSubmitted,
  });

  final String label;
  final String hintText;
  final IconData icon;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final bool enabled;
  final Widget? trailing;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  State<_FrostedCredentialField> createState() =>
      _FrostedCredentialFieldState();
}

class _FrostedCredentialFieldState extends State<_FrostedCredentialField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.controller.text,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: widget.validator,
      builder: (field) {
        final focused = _focusNode.hasFocus;
        final hasError = field.hasError;
        final borderColor = hasError
            ? AppColors.magenta
            : focused
            ? AppColors.blue
            : AppColors.white.withValues(alpha: 0.17);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: BidiText(
                widget.label,
                style: TextStyle(
                  color: focused
                      ? AppColors.white
                      : AppColors.white.withValues(alpha: 0.62),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.25,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: focused
                    ? [
                        BoxShadow(
                          color: AppColors.magenta.withValues(alpha: 0.26),
                          blurRadius: 30,
                          spreadRadius: -8,
                          offset: const Offset(-7, 11),
                        ),
                        BoxShadow(
                          color: AppColors.blue.withValues(alpha: 0.25),
                          blurRadius: 30,
                          spreadRadius: -8,
                          offset: const Offset(7, 11),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: AppColors.black.withValues(alpha: 0.42),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 1.15),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.white.withValues(
                          alpha: focused ? 0.115 : 0.075,
                        ),
                        AppColors.magenta.withValues(
                          alpha: focused ? 0.085 : 0.035,
                        ),
                        AppColors.blue.withValues(
                          alpha: focused ? 0.075 : 0.028,
                        ),
                        AppColors.black.withValues(alpha: 0.34),
                      ],
                      stops: const [0, 0.34, 0.70, 1],
                    ),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    autofillHints: widget.autofillHints,
                    obscureText: widget.obscureText,
                    obscuringCharacter: '●',
                    enableSuggestions: !widget.obscureText,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    cursorColor: AppColors.magenta,
                    cursorWidth: 1.8,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.15,
                    ),
                    onChanged: field.didChange,
                    onSubmitted: widget.onFieldSubmitted,
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      hintText: widget.hintText,
                      hintStyle: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.30),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                      prefixIcon: Icon(
                        widget.icon,
                        size: 20,
                        color: focused
                            ? AppColors.magenta
                            : AppColors.white.withValues(alpha: 0.54),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minWidth: 54,
                        minHeight: 62,
                      ),
                      suffixIcon: widget.trailing,
                      suffixIconConstraints: widget.trailing == null
                          ? null
                          : const BoxConstraints(minWidth: 0, minHeight: 52),
                      contentPadding: EdgeInsets.only(
                        top: 20,
                        bottom: 20,
                        right: widget.trailing == null ? 20 : 7,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: field.errorText == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(16, 7, 16, 0),
                      child: BidiText(
                        field.errorText!,
                        key: ValueKey(field.errorText),
                        style: const TextStyle(
                          color: AppColors.magenta,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PasswordActions extends StatelessWidget {
  const _PasswordActions({
    required this.hidden,
    required this.resetting,
    required this.onReset,
    required this.onToggleVisibility,
  });

  final bool hidden;
  final bool resetting;
  final VoidCallback? onReset;
  final VoidCallback? onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _EmbeddedResetPill(resetting: resetting, onPressed: onReset),
          const SizedBox(width: 3),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 38, height: 38),
            padding: EdgeInsets.zero,
            tooltip: hidden ? 'ورّيني كلمة السر' : 'خبّي كلمة السر',
            onPressed: onToggleVisibility,
            icon: Icon(
              hidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 18,
              color: AppColors.white.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmbeddedResetPill extends StatelessWidget {
  const _EmbeddedResetPill({required this.resetting, required this.onPressed});

  final bool resetting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !resetting;

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'ابعت لينك كلمة السر',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled || resetting ? 1 : 0.42,
        child: Material(
          color: AppColors.magenta.withValues(alpha: 0.12),
          shape: StadiumBorder(
            side: BorderSide(color: AppColors.magenta.withValues(alpha: 0.34)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            splashColor: AppColors.magenta.withValues(alpha: 0.20),
            highlightColor: AppColors.blue.withValues(alpha: 0.10),
            child: SizedBox(
              height: 34,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Center(
                  child: resetting
                      ? const SizedBox.square(
                          dimension: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: AppColors.white,
                          ),
                        )
                      : const BidiText(
                          'نسيت؟',
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.9,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StaggeredReveal extends StatelessWidget {
  const _StaggeredReveal({
    required this.controller,
    required this.start,
    required this.end,
    required this.child,
    this.distance = 24,
  });

  final AnimationController controller;
  final double start;
  final double end;
  final double distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final raw = ((controller.value - start) / (end - start))
            .clamp(0.0, 1.0)
            .toDouble();
        final value = Curves.easeOutCubic.transform(raw);

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, distance * (1 - value)),
            child: Transform.scale(
              scale: 0.985 + (0.015 * value),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
