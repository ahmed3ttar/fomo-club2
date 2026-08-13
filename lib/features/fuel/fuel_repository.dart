import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/user_repository.dart';
import 'fuel_models.dart';
import 'fuel_seed.dart';

final fuelRepositoryProvider = Provider<FuelRepository>((ref) {
  return FuelRepository(ref.watch(firestoreProvider));
});

final fuelCatalogProvider = StreamProvider<List<FuelCatalogItem>>((ref) {
  return ref.watch(fuelRepositoryProvider).watchCatalog();
});

/// Private operational stock. Firestore rules expose this stream only to
/// Pantry and Admin accounts.
final ingredientStockProvider = StreamProvider<List<IngredientStock>>((ref) {
  return ref.watch(fuelRepositoryProvider).watchIngredients();
});

/// Compatibility adapter for the employee and hospitality UIs. Availability
/// now arrives as the safe `inventory_available` flag on public catalog docs;
/// live counts, units and reorder thresholds never leave staff views.
final ingredientAvailabilityProvider = Provider<AsyncValue<Map<String, bool>>>((
  ref,
) {
  return ref.watch(fuelCatalogProvider).whenData((_) => const <String, bool>{});
});

class FuelRepository {
  FuelRepository(this._firestore);

  static const _seedVersion = 5;
  static const _legacyIngredientIds = <String>{
    'coffee_beans',
    'milk',
    'tea',
    'still_water',
    'biscuits',
  };

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _catalog =>
      _firestore.collection('catalog');
  CollectionReference<Map<String, dynamic>> get _ingredients =>
      _firestore.collection('ingredients');

  Stream<List<FuelCatalogItem>> watchCatalog() {
    return _catalog.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) return FuelSeed.catalog;
      final remote = <String, FuelCatalogItem>{
        for (final doc in snapshot.docs)
          doc.id: FuelCatalogItem.fromFirestore(doc),
      };
      final items = <FuelCatalogItem>[
        for (final seed in FuelSeed.catalog) remote.remove(seed.id) ?? seed,
        ...remote.values,
      ];
      return [...items]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    });
  }

  Stream<List<IngredientStock>> watchIngredients() {
    return _ingredients.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) return FuelSeed.inventory;
      final remote = <String, IngredientStock>{
        for (final doc in snapshot.docs)
          doc.id: IngredientStock.fromFirestore(doc),
      };
      final items = <IngredientStock>[
        for (final seed in FuelSeed.inventory) remote.remove(seed.id) ?? seed,
        ...remote.values.where(
          (item) => !_legacyIngredientIds.contains(item.id),
        ),
      ];
      return [...items]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    });
  }

  Future<void> seedIfEmpty() async {
    final marker = await _catalog.doc('espresso').get();
    if (marker.exists && marker.data()?['seed_version'] == _seedVersion) {
      return;
    }
    await seedFuelStation();
  }

  Future<void> seedFuelStation() async {
    final existingCatalog = await _catalog.get();
    final existingCatalogData = <String, Map<String, dynamic>>{
      for (final doc in existingCatalog.docs) doc.id: doc.data(),
    };
    final existingIngredients = await _ingredients.get();
    final existingIngredientData = <String, Map<String, dynamic>>{
      for (final doc in existingIngredients.docs) doc.id: doc.data(),
    };
    final batch = _firestore.batch();

    for (final item in FuelSeed.catalog) {
      final data = item.toFirestore()..['seed_version'] = _seedVersion;
      final current = existingCatalogData[item.id];
      if (current?['is_active'] is bool) data.remove('is_active');
      if (current?['inventory_available'] is bool) {
        data.remove('inventory_available');
      }
      batch.set(_catalog.doc(item.id), data, SetOptions(merge: true));
    }

    for (final seed in FuelSeed.inventory) {
      final data = seed.toSeedFirestore();
      final current = existingIngredientData[seed.id];
      if (current?['quantity'] is num) data.remove('quantity');
      if (current?['reorder_level'] is num) data.remove('reorder_level');
      if (current?['is_available'] is bool) data.remove('is_available');
      batch.set(_ingredients.doc(seed.id), data, SetOptions(merge: true));
    }

    await batch.commit();
    await _syncCatalogAvailability();
  }

  Future<void> setIngredientStock(
    IngredientStock stock, {
    required double quantity,
    double? reorderLevel,
  }) async {
    final safeQuantity = quantity < 0 ? 0.0 : quantity;
    final safeReorder = (reorderLevel ?? stock.reorderLevel) < 0
        ? 0.0
        : (reorderLevel ?? stock.reorderLevel);

    final catalogSnapshot = await _catalog.get();
    final ingredientSnapshot = await _ingredients.get();
    final availableById = <String, bool>{
      for (final doc in ingredientSnapshot.docs)
        doc.id:
            ((doc.data()['quantity'] as num?)?.toDouble() ?? 1) > 0 &&
            doc.data()['is_available'] != false,
      stock.id: safeQuantity > 0,
    };

    final batch = _firestore.batch();
    batch.set(_ingredients.doc(stock.id), {
      'name': stock.name,
      'is_available': safeQuantity > 0,
      'sort_order': stock.sortOrder,
      'quantity': safeQuantity,
      'unit': stock.unit,
      'reorder_level': safeReorder,
      'category': stock.category,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    for (final doc in catalogSnapshot.docs) {
      final item = FuelCatalogItem.fromFirestore(doc);
      final available = item.ingredientIds.every(
        (id) => availableById[id] ?? true,
      );
      if (doc.data()['inventory_available'] != available) {
        batch.update(doc.reference, {
          'inventory_available': available,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
  }

  Future<void> upsertIngredient(IngredientStock stock) async {
    if (!RegExp(r'^[a-z0-9_]{2,48}$').hasMatch(stock.id)) {
      throw ArgumentError('Invalid ingredient id.');
    }
    if (stock.name.trim().length < 2 ||
        stock.name.trim().length > 100 ||
        stock.unit.trim().isEmpty ||
        stock.unit.trim().length > 24 ||
        stock.category.trim().isEmpty ||
        stock.category.trim().length > 40 ||
        stock.quantity < 0 ||
        stock.reorderLevel < 0) {
      throw ArgumentError('Invalid ingredient data.');
    }
    await setIngredientStock(
      stock,
      quantity: stock.quantity,
      reorderLevel: stock.reorderLevel,
    );
  }

  Future<void> deleteIngredient(IngredientStock stock) async {
    final catalog = await _catalog.get();
    final usedBy = catalog.docs
        .map(FuelCatalogItem.fromFirestore)
        .where((item) => item.ingredientIds.contains(stock.id))
        .map((item) => item.name)
        .take(3)
        .toList(growable: false);
    if (usedBy.isNotEmpty) {
      throw StateError('Ingredient is used by ${usedBy.join(', ')}.');
    }
    await _ingredients.doc(stock.id).delete();
  }

  Future<void> setIngredientAvailability(
    IngredientStock stock,
    bool isAvailable,
  ) {
    final restoredQuantity = stock.quantity > 0
        ? stock.quantity
        : (stock.reorderLevel <= 0 ? 1.0 : stock.reorderLevel + 1);
    return setIngredientStock(
      stock,
      quantity: isAvailable ? restoredQuantity : 0,
    );
  }

  Future<void> _syncCatalogAvailability() async {
    final catalogSnapshot = await _catalog.get();
    final ingredientSnapshot = await _ingredients.get();
    final availableById = <String, bool>{
      for (final doc in ingredientSnapshot.docs)
        doc.id:
            ((doc.data()['quantity'] as num?)?.toDouble() ?? 1) > 0 &&
            doc.data()['is_available'] != false,
    };
    final batch = _firestore.batch();
    var changed = false;

    for (final doc in catalogSnapshot.docs) {
      final item = FuelCatalogItem.fromFirestore(doc);
      final available = item.ingredientIds.every(
        (id) => availableById[id] ?? true,
      );
      if (doc.data()['inventory_available'] != available) {
        changed = true;
        batch.update(doc.reference, {
          'inventory_available': available,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    }

    if (changed) await batch.commit();
  }

  Future<void> setCatalogActive(FuelCatalogItem item, bool isActive) {
    return _catalog.doc(item.id).update({
      'is_active': isActive,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> upsertCatalogItem(FuelCatalogItem item) async {
    if (!RegExp(r'^[a-z0-9_]{2,48}$').hasMatch(item.id)) {
      throw ArgumentError('Invalid catalog id.');
    }
    if (item.name.trim().length < 2 ||
        item.name.trim().length > 100 ||
        item.description.trim().isEmpty ||
        item.description.trim().length > 240 ||
        item.imageAsset.trim().isEmpty ||
        item.imageAsset.trim().length > 500 ||
        item.ingredientIds.isEmpty ||
        item.ingredientIds.length > 20) {
      throw ArgumentError('Invalid catalog item.');
    }

    final ingredientSnapshot = await _ingredients.get();
    final availableById = <String, bool>{
      for (final doc in ingredientSnapshot.docs)
        doc.id:
            ((doc.data()['quantity'] as num?)?.toDouble() ?? 1) > 0 &&
            doc.data()['is_available'] != false,
    };
    final missing = item.ingredientIds
        .where((id) => !availableById.containsKey(id))
        .toList(growable: false);
    if (missing.isNotEmpty) {
      throw StateError('Missing stock ingredients: ${missing.join(', ')}');
    }
    final available = item.ingredientIds.every(
      (id) => availableById[id] == true,
    );
    final data = item.copyWith(inventoryAvailable: available).toFirestore();
    await _catalog.doc(item.id).set(data, SetOptions(merge: true));
  }

  Future<void> deleteCatalogItem(FuelCatalogItem item) {
    return _catalog.doc(item.id).delete();
  }
}
