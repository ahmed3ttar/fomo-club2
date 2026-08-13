import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../features/auth/app_user.dart';
import 'app_theme.dart';

class GlowBackdrop extends StatelessWidget {
  const GlowBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.black),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(1.15, -1.1),
                radius: 1.15,
                colors: [Color(0x2AD90077), Color(0x00000000)],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-1.15, 1.1),
                radius: 1.15,
                colors: [Color(0x24005CFF), Color(0x00000000)],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Builds tabs on first visit, then keeps visited tabs alive while giving index
/// changes a short reveal. Heavy streams and lists no longer start at launch.
class SmoothIndexedStack extends StatefulWidget {
  const SmoothIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 360),
  });

  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  State<SmoothIndexedStack> createState() => _SmoothIndexedStackState();
}

class _SmoothIndexedStackState extends State<SmoothIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  final Set<int> _visitedIndices = <int>{};
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _visitedIndices.add(widget.index);
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0.42, end: 1).animate(curve);
    _offset = Tween<Offset>(
      begin: const Offset(0.018, 0.035),
      end: Offset.zero,
    ).animate(curve);
    _controller.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant SmoothIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visitedIndices.add(widget.index);
    if (oldWidget.index != widget.index) {
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lazyChildren = List<Widget>.generate(widget.children.length, (index) {
      return _visitedIndices.contains(index)
          ? widget.children[index]
          : const SizedBox.shrink();
    }, growable: false);
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: IndexedStack(index: widget.index, children: lazyChildren),
      ),
    );
  }
}

class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.975,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
        onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
        onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? widget.pressedScale : 1,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 130),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

class ClubSceneBackdrop extends StatelessWidget {
  const ClubSceneBackdrop({
    super.key,
    required this.child,
    this.overlayStrength = 0.58,
  });

  final Widget child;
  final double overlayStrength;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth / constraints.maxHeight > 0.82;
        final image = isWide
            ? 'assets/images/fomo_afterhours_club_wide_v4.webp'
            : 'assets/images/fomo_afterhours_club_portrait_v4.webp';
        final topOpacity = (overlayStrength - 0.07).clamp(0.0, 1.0).toDouble();
        final bottomOpacity = (overlayStrength + 0.18)
            .clamp(0.0, 1.0)
            .toDouble();

        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.black),
            Image.asset(
              image,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: AppColors.black),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.black.withValues(alpha: topOpacity),
                    AppColors.black.withValues(alpha: overlayStrength),
                    AppColors.black.withValues(alpha: bottomOpacity),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: isWide ? 0.58 : 0.88,
                  colors: [
                    Colors.transparent,
                    AppColors.black.withValues(alpha: isWide ? 0.22 : 0.32),
                  ],
                ),
              ),
            ),
            child,
          ],
        );
      },
    );
  }
}

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderColor,
    this.onTap,
    this.blurSigma = 0,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: blurSigma > 0 ? 0.74 : 0.82),
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.11),
        ),
      ),
      child: child,
    );
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 34,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: panel,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: radius, child: content),
    );
  }
}

/// FOMO's high-contrast glass surface. This intentionally stays independent
/// from Material's Card so the blur, border and light falloff remain identical
/// across Android, iOS and web.
class PremiumGlassCard extends StatelessWidget {
  const PremiumGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 28,
    this.blurSigma = 22,
    this.accent = AppColors.magenta,
    this.onTap,
    this.backgroundOpacity = 0.72,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final Color accent;
  final VoidCallback? onTap;
  final double backgroundOpacity;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final content = Padding(padding: padding, child: child);
    final interactiveContent = onTap == null
        ? content
        : Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              splashColor: accent.withValues(alpha: 0.12),
              highlightColor: accent.withValues(alpha: 0.06),
              child: content,
            ),
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.12),
            blurRadius: 34,
            spreadRadius: -8,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.72),
            blurRadius: 38,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.black.withValues(alpha: backgroundOpacity),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.105),
                accent.withValues(alpha: 0.07),
                AppColors.blue.withValues(alpha: 0.045),
                Colors.white.withValues(alpha: 0.018),
              ],
              stops: const [0, 0.32, 0.7, 1],
            ),
          ),
          child: interactiveContent,
        ),
      ),
    );
  }
}

/// Keeps branded compositions visually LTR while allowing each sentence to
/// choose its natural paragraph direction. This prevents Arabic sentences
/// containing English product or agency terms from being split at both ends.
class BidiText extends StatelessWidget {
  const BidiText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
    this.strutStyle,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;
  final StrutStyle? strutStyle;

  @override
  Widget build(BuildContext context) {
    final direction = naturalTextDirection(data);
    final suppliedHeight = style?.height;
    final needsArabicSpacingFix =
        direction == TextDirection.rtl &&
        style != null &&
        ((style!.letterSpacing ?? 0) != 0 ||
            (suppliedHeight != null && suppliedHeight < 1.3));
    final effectiveStyle = needsArabicSpacingFix
        ? style!.copyWith(
            letterSpacing: 0,
            height: suppliedHeight != null && suppliedHeight < 1.3
                ? 1.3
                : suppliedHeight,
          )
        : style;
    return Text(
      data,
      style: effectiveStyle,
      textAlign: textAlign,
      textDirection: direction,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      semanticsLabel: semanticsLabel,
      strutStyle:
          strutStyle ?? const StrutStyle(height: 1.35, forceStrutHeight: false),
    );
  }
}

TextDirection naturalTextDirection(String value) {
  for (final rune in value.runes) {
    final isArabic =
        (rune >= 0x0600 && rune <= 0x06ff) ||
        (rune >= 0x0750 && rune <= 0x077f) ||
        (rune >= 0x08a0 && rune <= 0x08ff) ||
        (rune >= 0xfb50 && rune <= 0xfdff) ||
        (rune >= 0xfe70 && rune <= 0xfeff);
    if (isArabic) return TextDirection.rtl;
    final isLatin =
        (rune >= 0x0041 && rune <= 0x005a) ||
        (rune >= 0x0061 && rune <= 0x007a);
    if (isLatin) return TextDirection.ltr;
  }
  return TextDirection.ltr;
}

class UltraNeonButton extends StatefulWidget {
  const UltraNeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.bolt_rounded,
    this.isLoading = false,
    this.height = 62,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool isLoading;
  final double height;

  @override
  State<UltraNeonButton> createState() => _UltraNeonButtonState();
}

class _UltraNeonButtonState extends State<UltraNeonButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _enabled ? widget.onPressed : null,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: _pressed && !reduceMotion ? 0.975 : 1,
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedOpacity(
            opacity: _enabled || widget.isLoading ? 1 : 0.42,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            child: Container(
              height: widget.height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.height / 2),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [AppColors.magenta, AppColors.blue],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.magenta.withValues(
                      alpha: _pressed ? 0.28 : 0.55,
                    ),
                    blurRadius: _pressed ? 18 : 34,
                    spreadRadius: _pressed ? -4 : -2,
                    offset: const Offset(-8, 12),
                  ),
                  BoxShadow(
                    color: AppColors.blue.withValues(
                      alpha: _pressed ? 0.24 : 0.5,
                    ),
                    blurRadius: _pressed ? 18 : 34,
                    spreadRadius: _pressed ? -4 : -2,
                    offset: const Offset(8, 12),
                  ),
                ],
              ),
              child: widget.isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, color: AppColors.white, size: 22),
                        const SizedBox(width: 10),
                        BidiText(
                          widget.label,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.7,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class FomoBrand extends StatelessWidget {
  const FomoBrand({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: compact ? 150 : 220,
          height: compact ? 48 : 70,
          child: Image.asset(
            'assets/brand/fomo_agency.png',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, _, _) => const Center(
              child: Text(
                'FOMO',
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
        Text(
          'C L U B',
          style: TextStyle(
            color: AppColors.magenta,
            fontSize: compact ? 10 : 12,
            fontWeight: FontWeight.w900,
            letterSpacing: compact ? 7 : 10,
          ),
        ),
      ],
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color = AppColors.blue});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isArabic = naturalTextDirection(text) == TextDirection.rtl;
    return BidiText(
      text.toUpperCase(),
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: isArabic ? 0 : 2.2,
      ),
    );
  }
}

class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role});

  final AppRole role;

  @override
  Widget build(BuildContext context) {
    final color = switch (role) {
      AppRole.employee => AppColors.magenta,
      AppRole.pantry => AppColors.blue,
      AppRole.admin => AppColors.gold,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: BidiText(
        role.label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: naturalTextDirection(role.label) == TextDirection.rtl
              ? 0
              : 1.2,
        ),
      ),
    );
  }
}

class FullPageLoader extends StatelessWidget {
  const FullPageLoader({super.key, this.label = 'LOADING FOMO CLUB'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.magenta),
              const SizedBox(height: 20),
              BidiText(
                label,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: AppColors.muted),
          const SizedBox(height: 16),
          BidiText(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          BidiText(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

bool isFirestorePermissionDenied(Object error) {
  return error is FirebaseException && error.code == 'permission-denied';
}

class FirestoreAccessNotice extends StatelessWidget {
  const FirestoreAccessNotice({
    super.key,
    this.area = 'this live workspace',
    this.roleHint = 'active: true and role: pantry or admin',
  });

  final String area;
  final String roleHint;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accent: AppColors.gold,
      borderRadius: 28,
      blurSigma: 16,
      backgroundOpacity: 0.68,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(19),
            ),
            child: const Icon(
              Icons.wifi_tethering_error_rounded,
              color: AppColors.gold,
              size: 30,
            ),
          ),
          const SizedBox(height: 15),
          const BidiText(
            'الاتصال واخد بريك صغير',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.9),
          ),
          const SizedBox(height: 9),
          const BidiText(
            'الجزء ده مش جاهز دلوقتي. استنى ثواني وجرّب تاني؛ مفيش إعدادات تقنية مطلوب منك تعملها.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

void showActionMessage(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  final safeMessage = _safeVisibleMessage(message, isError: error);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.info_outline_rounded : Icons.auto_awesome_rounded,
              color: error ? AppColors.gold : AppColors.success,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(child: BidiText(safeMessage)),
          ],
        ),
        backgroundColor: AppColors.surfaceRaised,
        showCloseIcon: true,
        closeIconColor: AppColors.muted,
      ),
    );
}

String _safeVisibleMessage(String message, {required bool isError}) {
  final trimmed = message.trim();
  final lower = trimmed.toLowerCase();
  final technical =
      lower.contains('firebase') ||
      lower.contains('firestore') ||
      lower.contains('permission-denied') ||
      lower.contains('platformexception') ||
      lower.contains('exception:') ||
      lower.contains('bad state:') ||
      lower.contains('[cloud_') ||
      lower.contains('stack trace') ||
      lower.contains('users/{uid}');
  if (technical) {
    return 'الحركة دي علّقت لحظة. جرّب تاني كمان شوية والدنيا هتظبط.';
  }
  if (trimmed.isEmpty && isError) {
    return 'حصلت لخبطة صغيرة. جرّب تاني.';
  }
  return trimmed;
}
