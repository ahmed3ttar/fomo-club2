import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

enum FuelCategory {
  hot,
  cold,
  energy,
  water,
  snacks,
  biscuits,
  specials;

  static FuelCategory fromWire(Object? value) {
    return FuelCategory.values.firstWhere(
      (category) => category.name == value?.toString().toLowerCase(),
      orElse: () => FuelCategory.hot,
    );
  }

  String get label => switch (this) {
    FuelCategory.hot => 'سخن',
    FuelCategory.cold => 'ساقع',
    FuelCategory.energy => 'طاقة',
    FuelCategory.water => 'مياه',
    FuelCategory.snacks => 'سناكس',
    FuelCategory.biscuits => 'بسكوت',
    FuelCategory.specials => 'خلطات FOMO',
  };

  IconData get icon => switch (this) {
    FuelCategory.hot => Icons.local_cafe_rounded,
    FuelCategory.cold => Icons.ac_unit_rounded,
    FuelCategory.energy => Icons.bolt_rounded,
    FuelCategory.water => Icons.water_drop_rounded,
    FuelCategory.snacks => Icons.fastfood_rounded,
    FuelCategory.biscuits => Icons.cookie_rounded,
    FuelCategory.specials => Icons.auto_awesome_rounded,
  };
}

enum FuelMood {
  focus,
  exhausted,
  chilling;

  static FuelMood? fromWire(Object? value) {
    for (final mood in FuelMood.values) {
      if (mood.name == value?.toString().toLowerCase()) return mood;
    }
    return null;
  }

  String get label => switch (this) {
    FuelMood.focus => 'عايز أفوق',
    FuelMood.exhausted => 'البطارية خلصت',
    FuelMood.chilling => 'رايق',
  };

  String get shortLabel => switch (this) {
    FuelMood.focus => 'فوقني',
    FuelMood.exhausted => 'الحقني',
    FuelMood.chilling => 'رايق',
  };

  String get helper => switch (this) {
    FuelMood.focus => 'الـDeck مش هيخلّص نفسه يا نجم.',
    FuelMood.exhausted => 'شحن سريع قبل ما نفصل رسمي.',
    FuelMood.chilling => 'مفيش زن. اختار حاجة على مزاجك.',
  };

  IconData get icon => switch (this) {
    FuelMood.focus => Icons.center_focus_strong_rounded,
    FuelMood.exhausted => Icons.battery_1_bar_rounded,
    FuelMood.chilling => Icons.self_improvement_rounded,
  };

  Color get color => switch (this) {
    FuelMood.focus => AppColors.blue,
    FuelMood.exhausted => AppColors.magenta,
    FuelMood.chilling => AppColors.blue,
  };
}

/// Built-in menu items use tiny code-rendered artwork instead of repeated
/// bitmap files. Custom/admin-created items can still use local or HTTPS images.
abstract final class BuiltInFuelVisuals {
  static const scheme = 'fomo-art://';

  static const ids = <String>{
    'espresso',
    'americano',
    'turkish_coffee',
    'cappuccino',
    'latte',
    'french_coffee',
    'nescafe_black',
    'black_tea',
    'green_tea',
    'mint_tea',
    'hot_chocolate',
    'anise',
    'chamomile',
    'iced_latte',
    'iced_coffee',
    'lemon_mint',
    'fresh_juice',
    'energy_drink',
    'cola',
    'still_water',
    'sparkling_water',
    'chocolate_biscuits',
    'mixed_nuts',
    'protein_bar',
    'popcorn',
    'croissant',
    'crunch_break',
    'purple_rush',
    'golden_hour',
    'deadline_defender',
    'feedback_cooler',
    'render_shot',
    'heavy_timeline_snack',
    'roi_boost',
    'budget_depleted',
    'aesthetic_matcha',
    'brainstorming_juice',
  };

  static String forId(String id) => '$scheme$id';

  static String resolve(String id, String configuredAsset) {
    return ids.contains(id) ? forId(id) : configuredAsset;
  }
}

class FuelCatalogItem {
  const FuelCatalogItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.imageAsset,
    required this.sortOrder,
    required this.ingredientIds,
    this.sizes = const <String>[],
    this.variants = const <String>[],
    this.sugars = const <String>[],
    this.milks = const <String>[],
    this.temperatures = const <String>[],
    this.moods = const <FuelMood>[],
    this.isActive = true,
    this.inventoryAvailable = true,
    this.isSignature = false,
  });

  final String id;
  final String name;
  final String description;
  final FuelCategory category;
  final String imageAsset;
  final int sortOrder;
  final List<String> ingredientIds;
  final List<String> sizes;
  final List<String> variants;
  final List<String> sugars;
  final List<String> milks;
  final List<String> temperatures;
  final List<FuelMood> moods;
  final bool isActive;
  final bool inventoryAvailable;
  final bool isSignature;

  factory FuelCatalogItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final configuredAsset = data['image_asset'] as String? ?? '';
    return FuelCatalogItem(
      id: snapshot.id,
      name: data['name'] as String? ?? 'صنف مش معروف',
      description: data['description'] as String? ?? '',
      category: FuelCategory.fromWire(data['category']),
      imageAsset: BuiltInFuelVisuals.resolve(snapshot.id, configuredAsset),
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 999,
      ingredientIds: _stringList(data['ingredient_ids']),
      sizes: _stringList(data['sizes']),
      variants: _stringList(data['variants']),
      sugars: _stringList(data['sugars']),
      milks: _stringList(data['milks']),
      temperatures: _stringList(data['temperatures']),
      moods: _stringList(
        data['moods'],
      ).map(FuelMood.fromWire).whereType<FuelMood>().toList(growable: false),
      isActive: data['is_active'] != false,
      inventoryAvailable: data['inventory_available'] != false,
      isSignature: data['is_signature'] == true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'category': category.name,
      'image_asset': imageAsset,
      'sort_order': sortOrder,
      'ingredient_ids': ingredientIds,
      'sizes': sizes,
      'variants': variants,
      'sugars': sugars,
      'milks': milks,
      'temperatures': temperatures,
      'moods': moods.map((mood) => mood.name).toList(growable: false),
      'is_active': isActive,
      'inventory_available': inventoryAvailable,
      'is_signature': isSignature,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  FuelCatalogItem copyWith({
    String? id,
    String? name,
    String? description,
    FuelCategory? category,
    String? imageAsset,
    int? sortOrder,
    List<String>? ingredientIds,
    List<String>? sizes,
    List<String>? variants,
    List<String>? sugars,
    List<String>? milks,
    List<String>? temperatures,
    List<FuelMood>? moods,
    bool? isActive,
    bool? inventoryAvailable,
    bool? isSignature,
  }) {
    return FuelCatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      imageAsset: imageAsset ?? this.imageAsset,
      sortOrder: sortOrder ?? this.sortOrder,
      ingredientIds: ingredientIds ?? this.ingredientIds,
      sizes: sizes ?? this.sizes,
      variants: variants ?? this.variants,
      sugars: sugars ?? this.sugars,
      milks: milks ?? this.milks,
      temperatures: temperatures ?? this.temperatures,
      moods: moods ?? this.moods,
      isActive: isActive ?? this.isActive,
      inventoryAvailable: inventoryAvailable ?? this.inventoryAvailable,
      isSignature: isSignature ?? this.isSignature,
    );
  }

  bool isAvailable([Map<String, bool> ingredients = const <String, bool>{}]) {
    return isActive &&
        inventoryAvailable &&
        ingredientIds.every((id) => ingredients[id] ?? true);
  }

  String get defaultSize => sizes.isEmpty ? '' : sizes.first;
  String get defaultVariant => variants.isEmpty ? '' : variants.first;
  String get defaultSugar => sugars.isEmpty ? '' : sugars.first;
  String get defaultMilk => milks.isEmpty ? '' : milks.first;
  String get defaultTemperature =>
      temperatures.isEmpty ? '' : temperatures.first;

  int get fuelLevel => switch (id) {
    'deadline_defender' => 100,
    'espresso' || 'turkish_coffee' || 'americano' => 96,
    'purple_rush' => 92,
    'golden_hour' => 88,
    'iced_coffee' || 'black_tea' => 84,
    'cappuccino' || 'latte' || 'iced_latte' => 78,
    'lemon_mint' => 72,
    'crunch_break' || 'chocolate_biscuits' => 68,
    _ => 54,
  };

  String get fuelLevelLabel => switch (fuelLevel) {
    >= 96 => 'فصلان ممنوع',
    >= 84 => 'جاهز للـPitch',
    >= 72 => 'الـBrainstorm أمان',
    _ => 'مود بني آدم',
  };

  Color get accent => switch (category) {
    FuelCategory.hot => AppColors.magenta,
    FuelCategory.cold => AppColors.blue,
    FuelCategory.energy => AppColors.gold,
    FuelCategory.water => AppColors.blue,
    FuelCategory.snacks => AppColors.magenta,
    FuelCategory.biscuits => AppColors.blue,
    FuelCategory.specials => AppColors.magenta,
  };
}

class FuelOrderLine {
  const FuelOrderLine({
    required this.itemId,
    required this.itemName,
    required this.imageAsset,
    this.quantity = 1,
    this.size = '',
    this.variant = '',
    this.sugar = '',
    this.milk = '',
    this.temperature = '',
    this.note = '',
  });

  final String itemId;
  final String itemName;
  final String imageAsset;
  final int quantity;
  final String size;
  final String variant;
  final String sugar;
  final String milk;
  final String temperature;
  final String note;

  factory FuelOrderLine.fromMap(Map<String, dynamic> data) {
    return FuelOrderLine(
      itemId: data['item_id'] as String? ?? 'legacy_item',
      itemName: data['item_name'] as String? ?? 'صنف مش معروف',
      imageAsset: data['image_asset'] as String? ?? '',
      quantity: ((data['quantity'] as num?)?.toInt() ?? 1).clamp(1, 10).toInt(),
      size: data['size'] as String? ?? '',
      variant: data['variant'] as String? ?? '',
      sugar: data['sugar'] as String? ?? '',
      milk: data['milk'] as String? ?? '',
      temperature: data['temperature'] as String? ?? '',
      note: data['note'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'item_id': itemId,
      'item_name': itemName,
      'image_asset': imageAsset,
      'quantity': quantity,
      'size': size,
      'variant': variant,
      'sugar': sugar,
      'milk': milk,
      'temperature': temperature,
      'note': note.trim(),
    };
  }

  FuelOrderLine copyWith({int? quantity}) {
    return FuelOrderLine(
      itemId: itemId,
      itemName: itemName,
      imageAsset: imageAsset,
      quantity: quantity ?? this.quantity,
      size: size,
      variant: variant,
      sugar: sugar,
      milk: milk,
      temperature: temperature,
      note: note,
    );
  }

  String get fingerprint =>
      [itemId, size, variant, sugar, milk, temperature, note.trim()].join('|');

  String get optionsSummary {
    final parts = <String>[
      if (size.isNotEmpty) size,
      if (variant.isNotEmpty) variant,
      if (sugar.isNotEmpty) sugar,
      if (milk.isNotEmpty) milk,
      if (temperature.isNotEmpty) temperature,
    ];
    return parts.isEmpty ? 'من غير تعديلات' : parts.join(' · ');
  }
}

class IngredientStock {
  const IngredientStock({
    required this.id,
    required this.name,
    required this.isAvailable,
    required this.sortOrder,
    required this.quantity,
    required this.unit,
    required this.reorderLevel,
    required this.category,
  });

  final String id;
  final String name;
  final bool isAvailable;
  final int sortOrder;
  final double quantity;
  final String unit;
  final double reorderLevel;
  final String category;

  bool get isOut => !isAvailable || quantity <= 0;
  bool get isLow => !isOut && quantity <= reorderLevel;
  bool get needsAttention => isOut || isLow;

  String get quantityLabel {
    final value = quantity == quantity.roundToDouble()
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1);
    return '$value $unit';
  }

  factory IngredientStock.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return IngredientStock(
      id: snapshot.id,
      name: data['name'] as String? ?? snapshot.id,
      isAvailable: data['is_available'] != false,
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 999,
      quantity:
          (data['quantity'] as num?)?.toDouble() ??
          (data['is_available'] == false ? 0 : 1),
      unit: data['unit'] as String? ?? 'unit',
      reorderLevel: (data['reorder_level'] as num?)?.toDouble() ?? 1,
      category: data['category'] as String? ?? 'Other',
    );
  }

  Map<String, dynamic> toSeedFirestore() {
    return {
      'name': name,
      'is_available': isAvailable,
      'sort_order': sortOrder,
      'quantity': quantity,
      'unit': unit,
      'reorder_level': reorderLevel,
      'category': category,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}

List<String> _stringList(Object? value) {
  if (value is! Iterable) return const <String>[];
  return value.map((item) => item.toString()).toList(growable: false);
}
