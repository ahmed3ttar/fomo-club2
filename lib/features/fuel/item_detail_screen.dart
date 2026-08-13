import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import 'fuel_models.dart';
import 'fuel_widgets.dart';

class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({
    super.key,
    required this.item,
    required this.heroTag,
    required this.available,
  });

  final FuelCatalogItem item;
  final Object heroTag;
  final bool available;

  static Future<FuelOrderLine?> show(
    BuildContext context, {
    required FuelCatalogItem item,
    required Object heroTag,
    required bool available,
  }) {
    return Navigator.of(context).push<FuelOrderLine>(
      PageRouteBuilder<FuelOrderLine>(
        transitionDuration: const Duration(milliseconds: 560),
        reverseTransitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, animation, _) => ItemDetailScreen(
          item: item,
          heroTag: heroTag,
          available: available,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: fade, child: child);
        },
      ),
    );
  }

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late String _size;
  late String _variant;
  late String _sugar;
  late String _milk;
  late String _temperature;
  int _quantity = 1;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _size = widget.item.defaultSize;
    _variant = widget.item.defaultVariant;
    _sugar = widget.item.defaultSugar;
    _milk = widget.item.defaultMilk;
    _temperature = widget.item.defaultTemperature;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _initiateOrder() {
    if (!widget.available) return;
    Navigator.of(context).pop(
      FuelOrderLine(
        itemId: widget.item.id,
        itemName: widget.item.name,
        imageAsset: widget.item.imageAsset,
        quantity: _quantity,
        size: _size,
        variant: _variant,
        sugar: _sugar,
        milk: _milk,
        temperature: _temperature,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final viewport = media.size;
    final sheetTop = (viewport.height * 0.39).clamp(300.0, 390.0).toDouble();
    final imageSize = math.min(viewport.width * 0.82, 360.0);
    final horizontalInset = math.max(20.0, (viewport.width - 720) / 2);

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlowBackdrop(child: SizedBox.expand()),
          Positioned(
            top: 60,
            left: (viewport.width - imageSize) / 2,
            width: imageSize,
            height: imageSize,
            child: Hero(
              tag: widget.heroTag,
              child: _DetailHeroImage(item: widget.item),
            ),
          ),
          Positioned.fill(
            top: sheetTop,
            child: PremiumGlassCard(
              padding: EdgeInsets.zero,
              borderRadius: 42,
              blurSigma: 30,
              accent: AppColors.magenta,
              backgroundOpacity: 0.78,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalInset,
                  42,
                  horizontalInset,
                  148 + media.padding.bottom + media.viewInsets.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _AgencyTag(
                          label: widget.item.isSignature
                              ? 'خلطة FOMO'
                              : widget.item.category.label,
                          color: AppColors.magenta,
                        ),
                        const Spacer(),
                        _AgencyTag(
                          label: widget.available ? 'متاح' : 'خلصان دلوقتي',
                          color: widget.available
                              ? AppColors.blue
                              : AppColors.magenta,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    BidiText(
                      widget.item.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 31,
                        height: 1.28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 11),
                    BidiText(
                      widget.item.description,
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.62),
                        fontSize: 14,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _FuelMeter(item: widget.item),
                    if (widget.item.sizes.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      _DetailOptionGroup(
                        label: 'الحجم',
                        options: widget.item.sizes,
                        selected: _size,
                        onSelected: (value) => setState(() => _size = value),
                      ),
                    ],
                    if (widget.item.variants.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _DetailOptionGroup(
                        label: 'اختار النوع',
                        options: widget.item.variants,
                        selected: _variant,
                        onSelected: (value) => setState(() => _variant = value),
                      ),
                    ],
                    if (widget.item.sugars.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _DetailOptionGroup(
                        label: 'السكر عامل إزاي؟',
                        options: widget.item.sugars,
                        selected: _sugar,
                        onSelected: (value) => setState(() => _sugar = value),
                      ),
                    ],
                    if (widget.item.milks.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _DetailOptionGroup(
                        label: 'نوع اللبن',
                        options: widget.item.milks,
                        selected: _milk,
                        onSelected: (value) => setState(() => _milk = value),
                      ),
                    ],
                    if (widget.item.temperatures.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _DetailOptionGroup(
                        label: 'سخن ولا ساقع؟',
                        options: widget.item.temperatures,
                        selected: _temperature,
                        onSelected: (value) =>
                            setState(() => _temperature = value),
                      ),
                    ],
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SectionLabel('العدد', color: AppColors.blue),
                              SizedBox(height: 4),
                              BidiText(
                                'واحد بيكفّي… غالبًا.',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _QuantityControl(
                          value: _quantity,
                          onDecrease: _quantity > 1
                              ? () => setState(() => _quantity -= 1)
                              : null,
                          onIncrease: _quantity < 10
                              ? () => setState(() => _quantity += 1)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const SectionLabel(
                      'ملحوظة للبانتري',
                      color: AppColors.magenta,
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      controller: _noteController,
                      minLines: 2,
                      maxLines: 3,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'رغوة أقل، تلج خفيف، من غير أحكام…',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: media.padding.top + 10,
            left: 18,
            child: _CircleGlassButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'ارجع للمنيو',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Positioned(
            left: horizontalInset,
            right: horizontalInset,
            bottom: math
                .max(16.0, media.padding.bottom + media.viewInsets.bottom + 10)
                .toDouble(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black.withValues(alpha: 0.9),
                    blurRadius: 28,
                    spreadRadius: 18,
                  ),
                ],
              ),
              child: UltraNeonButton(
                label: widget.available ? 'حطه في الأوردر' : 'خلصان دلوقتي',
                icon: widget.available
                    ? Icons.bolt_rounded
                    : Icons.power_off_rounded,
                onPressed: widget.available ? _initiateOrder : null,
                height: 66,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailHeroImage extends StatelessWidget {
  const _DetailHeroImage({required this.item});

  final FuelCatalogItem item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(52),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.34),
            blurRadius: 48,
            offset: const Offset(-18, 16),
          ),
          BoxShadow(
            color: AppColors.blue.withValues(alpha: 0.32),
            blurRadius: 52,
            offset: const Offset(18, 20),
          ),
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.8),
            blurRadius: 30,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(52),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: AppColors.black,
              child: FuelPhoto(
                asset: item.imageAsset,
                width: double.infinity,
                height: double.infinity,
                borderRadius: 0,
                fit: BoxFit.cover,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.black.withValues(alpha: 0.2),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FuelMeter extends StatelessWidget {
  const _FuelMeter({required this.item});

  final FuelCatalogItem item;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      padding: const EdgeInsets.all(15),
      borderRadius: 21,
      blurSigma: 14,
      accent: AppColors.blue,
      backgroundOpacity: 0.48,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BidiText(
                'مستوى الإفاقة',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const Spacer(),
              BidiText(
                '${item.fuelLevel}% · ${item.fuelLevelLabel}',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: Colors.white.withValues(alpha: 0.07)),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: item.fuelLevel / 100,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.magenta, AppColors.blue],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailOptionGroup extends StatelessWidget {
  const _DetailOptionGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(label, color: AppColors.blue),
        const SizedBox(height: 10),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final option in options)
              _DetailPill(
                label: option,
                selected: option == selected,
                onTap: () => onSelected(option),
              ),
          ],
        ),
      ],
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected
                ? AppColors.magenta.withValues(alpha: 0.22)
                : Colors.white.withValues(alpha: 0.045),
            border: Border.all(
              color: selected
                  ? AppColors.magenta
                  : Colors.white.withValues(alpha: 0.12),
              width: selected ? 1.4 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.magenta.withValues(alpha: 0.3),
                      blurRadius: 18,
                    ),
                  ]
                : const [],
          ),
          child: BidiText(
            label,
            style: TextStyle(
              color: selected
                  ? AppColors.white
                  : AppColors.white.withValues(alpha: 0.62),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      borderRadius: 999,
      blurSigma: 12,
      accent: AppColors.blue,
      backgroundOpacity: 0.5,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'قلّل واحد',
            onPressed: onDecrease,
            icon: const Icon(Icons.remove_rounded, size: 19),
          ),
          SizedBox(
            width: 30,
            child: BidiText(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ),
          IconButton(
            tooltip: 'زوّد واحد',
            onPressed: onIncrease,
            icon: const Icon(Icons.add_rounded, size: 19),
          ),
        ],
      ),
    );
  }
}

class _AgencyTag extends StatelessWidget {
  const _AgencyTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: color.withValues(alpha: 0.13),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: BidiText(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _CircleGlassButton extends StatelessWidget {
  const _CircleGlassButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PremiumGlassCard(
        padding: EdgeInsets.zero,
        borderRadius: 999,
        blurSigma: 20,
        accent: AppColors.blue,
        onTap: onTap,
        backgroundOpacity: 0.58,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: AppColors.white),
        ),
      ),
    );
  }
}
