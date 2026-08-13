import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import 'fuel_models.dart';

class FuelPhoto extends StatelessWidget {
  const FuelPhoto({
    super.key,
    required this.asset,
    this.height,
    this.width,
    this.borderRadius = 22,
    this.fit = BoxFit.cover,
  });

  final String asset;
  final double? height;
  final double? width;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final isMenuArt = asset.startsWith(BuiltInFuelVisuals.scheme);
    final isRemote =
        asset.startsWith('https://') || asset.startsWith('http://');
    final pixelRatio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    final cacheWidth = width == null || !width!.isFinite
        ? null
        : (width! * pixelRatio).round().clamp(64, 1400).toInt();
    final fallback = SizedBox(
      height: height,
      width: width,
      child: const Icon(
        Icons.local_cafe_rounded,
        color: AppColors.muted,
        size: 36,
      ),
    );
    final media = asset.isEmpty
        ? fallback
        : isMenuArt
        ? _FuelMenuArt(
            visualKey: asset.substring(BuiltInFuelVisuals.scheme.length),
            height: height,
            width: width,
          )
        : isRemote
        ? Image.network(
            asset,
            height: height,
            width: width,
            fit: fit,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, _, _) => fallback,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : SizedBox(
                    height: height,
                    width: width,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
          )
        : Image.asset(
            asset,
            height: height,
            width: width,
            fit: fit,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, _, _) => fallback,
          );
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: ColoredBox(color: AppColors.surfaceRaised, child: media),
      ),
    );
  }
}

class _FuelMenuArt extends StatelessWidget {
  const _FuelMenuArt({required this.visualKey, this.height, this.width});

  final String visualKey;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final spec = _FuelArtSpec.forKey(visualKey);
    return SizedBox(
      height: height,
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              spec.background,
              AppColors.black,
              spec.accent.withValues(alpha: 0.68),
            ],
            stops: const [0, 0.58, 1],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: -38,
              right: -30,
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: spec.accent.withValues(alpha: 0.22),
                ),
              ),
            ),
            Positioned(
              bottom: -44,
              left: -34,
              child: Container(
                width: 122,
                height: 122,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: spec.secondary.withValues(alpha: 0.2),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 94,
                height: 94,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.2),
                      spec.accent.withValues(alpha: 0.2),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: spec.accent.withValues(alpha: 0.35),
                      blurRadius: 32,
                    ),
                  ],
                ),
                child: Icon(spec.icon, size: 50, color: AppColors.white),
              ),
            ),
            Positioned(
              right: 14,
              bottom: 12,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.black.withValues(alpha: 0.78),
                  border: Border.all(
                    color: spec.secondary.withValues(alpha: 0.72),
                  ),
                ),
                child: Icon(spec.detailIcon, color: spec.secondary, size: 18),
              ),
            ),
            const Positioned(
              left: 13,
              top: 11,
              child: Icon(
                Icons.bolt_rounded,
                color: Color(0x88FFFFFF),
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FuelArtSpec {
  const _FuelArtSpec(
    this.icon,
    this.detailIcon,
    this.accent,
    this.secondary,
    this.background,
  );

  final IconData icon;
  final IconData detailIcon;
  final Color accent;
  final Color secondary;
  final Color background;

  static _FuelArtSpec forKey(String key) => switch (key) {
    'espresso' => const _FuelArtSpec(
      Icons.coffee_rounded,
      Icons.bolt_rounded,
      Color(0xFFE0507E),
      Color(0xFFFFB36B),
      Color(0xFF32101E),
    ),
    'americano' => const _FuelArtSpec(
      Icons.local_cafe_rounded,
      Icons.waves_rounded,
      Color(0xFFB87745),
      Color(0xFFF2D0A7),
      Color(0xFF271711),
    ),
    'turkish_coffee' => const _FuelArtSpec(
      Icons.coffee_rounded,
      Icons.auto_awesome_rounded,
      Color(0xFFD8A441),
      Color(0xFFEBD39B),
      Color(0xFF2B2110),
    ),
    'cappuccino' => const _FuelArtSpec(
      Icons.local_cafe_rounded,
      Icons.cloud_rounded,
      Color(0xFFD99368),
      Color(0xFFFFFFFF),
      Color(0xFF2B1914),
    ),
    'latte' => const _FuelArtSpec(
      Icons.coffee_rounded,
      Icons.favorite_rounded,
      Color(0xFFC98768),
      Color(0xFFFFE1C8),
      Color(0xFF2C1818),
    ),
    'french_coffee' => const _FuelArtSpec(
      Icons.local_cafe_rounded,
      Icons.workspace_premium_rounded,
      Color(0xFFC8A86E),
      Color(0xFFF5E4B7),
      Color(0xFF282014),
    ),
    'nescafe_black' => const _FuelArtSpec(
      Icons.coffee_rounded,
      Icons.dark_mode_rounded,
      Color(0xFF795548),
      Color(0xFFFF7043),
      Color(0xFF181110),
    ),
    'black_tea' => const _FuelArtSpec(
      Icons.emoji_food_beverage_rounded,
      Icons.schedule_rounded,
      Color(0xFFC27A41),
      Color(0xFFFFC46B),
      Color(0xFF28170E),
    ),
    'green_tea' => const _FuelArtSpec(
      Icons.emoji_food_beverage_rounded,
      Icons.eco_rounded,
      Color(0xFF5E9B52),
      Color(0xFFA9E48F),
      Color(0xFF142614),
    ),
    'mint_tea' => const _FuelArtSpec(
      Icons.emoji_food_beverage_rounded,
      Icons.spa_rounded,
      Color(0xFF24A37A),
      Color(0xFF77E5BD),
      Color(0xFF10271F),
    ),
    'hot_chocolate' => const _FuelArtSpec(
      Icons.local_cafe_rounded,
      Icons.cookie_rounded,
      Color(0xFF8D5B4C),
      Color(0xFFFF8A80),
      Color(0xFF241311),
    ),
    'anise' => const _FuelArtSpec(
      Icons.emoji_food_beverage_rounded,
      Icons.filter_vintage_rounded,
      Color(0xFFD1A641),
      Color(0xFFFFE082),
      Color(0xFF29220F),
    ),
    'chamomile' => const _FuelArtSpec(
      Icons.emoji_food_beverage_rounded,
      Icons.local_florist_rounded,
      Color(0xFFE1B843),
      Color(0xFFFFF3B0),
      Color(0xFF2B240F),
    ),
    'iced_latte' => const _FuelArtSpec(
      Icons.local_drink_rounded,
      Icons.ac_unit_rounded,
      Color(0xFF7C9CC9),
      Color(0xFFE0C2A2),
      Color(0xFF111C2C),
    ),
    'iced_coffee' => const _FuelArtSpec(
      Icons.local_drink_rounded,
      Icons.bolt_rounded,
      Color(0xFF4E729B),
      Color(0xFFB8835A),
      Color(0xFF101B28),
    ),
    'lemon_mint' => const _FuelArtSpec(
      Icons.local_drink_rounded,
      Icons.eco_rounded,
      Color(0xFF76C94C),
      Color(0xFFFFFF72),
      Color(0xFF152817),
    ),
    'fresh_juice' => const _FuelArtSpec(
      Icons.local_drink_rounded,
      Icons.wb_sunny_rounded,
      Color(0xFFFF8F3D),
      Color(0xFFFFD35A),
      Color(0xFF301A0C),
    ),
    'energy_drink' => const _FuelArtSpec(
      Icons.battery_charging_full_rounded,
      Icons.bolt_rounded,
      Color(0xFF005CFF),
      Color(0xFF65F6FF),
      Color(0xFF071B3A),
    ),
    'cola' => const _FuelArtSpec(
      Icons.local_drink_rounded,
      Icons.bubble_chart_rounded,
      Color(0xFFE53935),
      Color(0xFFFFFFFF),
      Color(0xFF300B0B),
    ),
    'still_water' => const _FuelArtSpec(
      Icons.water_drop_rounded,
      Icons.opacity_rounded,
      Color(0xFF2196F3),
      Color(0xFF9DE7FF),
      Color(0xFF071E33),
    ),
    'sparkling_water' => const _FuelArtSpec(
      Icons.water_drop_rounded,
      Icons.bubble_chart_rounded,
      Color(0xFF26C6DA),
      Color(0xFFFFFFFF),
      Color(0xFF08262A),
    ),
    'chocolate_biscuits' => const _FuelArtSpec(
      Icons.cookie_rounded,
      Icons.favorite_rounded,
      Color(0xFF8D6E63),
      Color(0xFFFFB74D),
      Color(0xFF251612),
    ),
    'mixed_nuts' => const _FuelArtSpec(
      Icons.grain_rounded,
      Icons.psychology_rounded,
      Color(0xFFB08C54),
      Color(0xFFDFB66D),
      Color(0xFF271D10),
    ),
    'protein_bar' => const _FuelArtSpec(
      Icons.fitness_center_rounded,
      Icons.bolt_rounded,
      Color(0xFF8E5CE6),
      Color(0xFFFFD54F),
      Color(0xFF211239),
    ),
    'popcorn' => const _FuelArtSpec(
      Icons.movie_filter_rounded,
      Icons.star_rounded,
      Color(0xFFFFC145),
      Color(0xFFFF5D73),
      Color(0xFF30230B),
    ),
    'croissant' => const _FuelArtSpec(
      Icons.breakfast_dining_rounded,
      Icons.wb_sunny_rounded,
      Color(0xFFD99042),
      Color(0xFFFFD08A),
      Color(0xFF2D1A0C),
    ),
    'crunch_break' => const _FuelArtSpec(
      Icons.fastfood_rounded,
      Icons.groups_rounded,
      Color(0xFFFF7043),
      Color(0xFFFFCA28),
      Color(0xFF30120A),
    ),
    'purple_rush' => const _FuelArtSpec(
      Icons.auto_awesome_rounded,
      Icons.bolt_rounded,
      Color(0xFF9C4DFF),
      Color(0xFFE040FB),
      Color(0xFF24083C),
    ),
    'golden_hour' => const _FuelArtSpec(
      Icons.coffee_rounded,
      Icons.schedule_rounded,
      Color(0xFFD8A441),
      Color(0xFFFFE082),
      Color(0xFF2B210B),
    ),
    'deadline_defender' => const _FuelArtSpec(
      Icons.shield_rounded,
      Icons.bolt_rounded,
      Color(0xFFD90077),
      Color(0xFF005CFF),
      Color(0xFF32001D),
    ),
    'feedback_cooler' => const _FuelArtSpec(
      Icons.ac_unit_rounded,
      Icons.forum_rounded,
      Color(0xFF34C59A),
      Color(0xFFFFFF67),
      Color(0xFF0D2A22),
    ),
    'render_shot' => const _FuelArtSpec(
      Icons.movie_filter_rounded,
      Icons.battery_charging_full_rounded,
      Color(0xFF005CFF),
      Color(0xFFFF5263),
      Color(0xFF071C3B),
    ),
    'heavy_timeline_snack' => const _FuelArtSpec(
      Icons.cake_rounded,
      Icons.videocam_rounded,
      Color(0xFFE95A9F),
      Color(0xFFFFC857),
      Color(0xFF321020),
    ),
    'roi_boost' => const _FuelArtSpec(
      Icons.insights_rounded,
      Icons.coffee_rounded,
      Color(0xFF2DD4A8),
      Color(0xFF66A6FF),
      Color(0xFF092A25),
    ),
    'budget_depleted' => const _FuelArtSpec(
      Icons.donut_large_rounded,
      Icons.account_balance_wallet_rounded,
      Color(0xFFFF7043),
      Color(0xFFD8A441),
      Color(0xFF32130B),
    ),
    'aesthetic_matcha' => const _FuelArtSpec(
      Icons.spa_rounded,
      Icons.photo_camera_rounded,
      Color(0xFF76B852),
      Color(0xFFFF8FC7),
      Color(0xFF142A12),
    ),
    'brainstorming_juice' => const _FuelArtSpec(
      Icons.lightbulb_rounded,
      Icons.local_drink_rounded,
      Color(0xFFFF8A3D),
      Color(0xFFD90077),
      Color(0xFF301707),
    ),
    _ => const _FuelArtSpec(
      Icons.local_cafe_rounded,
      Icons.bolt_rounded,
      AppColors.magenta,
      AppColors.blue,
      AppColors.surface,
    ),
  };
}

class FuelCustomizerSheet extends StatefulWidget {
  const FuelCustomizerSheet({super.key, required this.item});

  final FuelCatalogItem item;

  static Future<FuelOrderLine?> show(
    BuildContext context,
    FuelCatalogItem item,
  ) {
    return showModalBottomSheet<FuelOrderLine>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FuelCustomizerSheet(item: item),
    );
  }

  @override
  State<FuelCustomizerSheet> createState() => _FuelCustomizerSheetState();
}

class _FuelCustomizerSheetState extends State<FuelCustomizerSheet> {
  late String _size;
  late String _variant;
  late String _sugar;
  late String _milk;
  late String _temperature;
  int _quantity = 1;
  final _noteController = TextEditingController();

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

  void _add() {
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
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 700),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 46,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Stack(
                children: [
                  FuelPhoto(
                    asset: widget.item.imageAsset,
                    width: double.infinity,
                    height: 230,
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.black.withValues(alpha: 0.76),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: widget.item.accent.withValues(alpha: 0.6),
                        ),
                      ),
                      child: BidiText(
                        widget.item.category.label.toUpperCase(),
                        style: TextStyle(
                          color: widget.item.accent,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              BidiText(
                widget.item.name,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              BidiText(
                widget.item.description,
                style: const TextStyle(color: AppColors.muted, height: 1.45),
              ),
              if (widget.item.sizes.isNotEmpty) ...[
                const SizedBox(height: 24),
                _OptionGroup(
                  label: 'الحجم',
                  options: widget.item.sizes,
                  selected: _size,
                  onSelected: (value) => setState(() => _size = value),
                ),
              ],
              if (widget.item.variants.isNotEmpty) ...[
                const SizedBox(height: 20),
                _OptionGroup(
                  label: 'النوع',
                  options: widget.item.variants,
                  selected: _variant,
                  onSelected: (value) => setState(() => _variant = value),
                ),
              ],
              if (widget.item.sugars.isNotEmpty) ...[
                const SizedBox(height: 20),
                _OptionGroup(
                  label: 'السكر',
                  options: widget.item.sugars,
                  selected: _sugar,
                  onSelected: (value) => setState(() => _sugar = value),
                ),
              ],
              if (widget.item.milks.isNotEmpty) ...[
                const SizedBox(height: 20),
                _OptionGroup(
                  label: 'اللبن',
                  options: widget.item.milks,
                  selected: _milk,
                  onSelected: (value) => setState(() => _milk = value),
                ),
              ],
              if (widget.item.temperatures.isNotEmpty) ...[
                const SizedBox(height: 20),
                _OptionGroup(
                  label: 'الحرارة',
                  options: widget.item.temperatures,
                  selected: _temperature,
                  onSelected: (value) => setState(() => _temperature = value),
                ),
              ],
              const SizedBox(height: 22),
              const SectionLabel('Pantry note', color: AppColors.magenta),
              const SizedBox(height: 9),
              TextField(
                controller: _noteController,
                maxLength: 120,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText:
                      'Optional: less foam, meeting room, do not judge me…',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Remove one',
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity -= 1)
                              : null,
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        SizedBox(
                          width: 32,
                          child: BidiText(
                            '$_quantity',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Add one',
                          onPressed: _quantity < 10
                              ? () => setState(() => _quantity += 1)
                              : null,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 58,
                      child: FilledButton.icon(
                        onPressed: _add,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: const BidiText(
                          'حطه في الأوردر',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionGroup extends StatelessWidget {
  const _OptionGroup({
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
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              ChoiceChip(
                label: BidiText(option),
                selected: option == selected,
                showCheckmark: false,
                selectedColor: AppColors.blue.withValues(alpha: 0.24),
                side: BorderSide(
                  color: option == selected
                      ? AppColors.blue.withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.1),
                ),
                labelStyle: TextStyle(
                  color: option == selected ? AppColors.white : AppColors.muted,
                  fontWeight: option == selected
                      ? FontWeight.w800
                      : FontWeight.w500,
                ),
                onSelected: (_) => onSelected(option),
              ),
          ],
        ),
      ],
    );
  }
}
