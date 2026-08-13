import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/app_user.dart';
import '../auth/user_repository.dart';
import '../fuel/fuel_models.dart';
import 'order_models.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(ref.watch(firestoreProvider));
});

final employeeOrdersProvider = StreamProvider.autoDispose
    .family<List<PantryOrder>, String>((ref, uid) {
      return ref.watch(orderRepositoryProvider).watchForUser(uid);
    });

final activeOrdersProvider = StreamProvider<List<PantryOrder>>((ref) {
  return ref.watch(orderRepositoryProvider).watchActiveQueue();
});

class OrderRepository {
  OrderRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');
  CollectionReference<Map<String, dynamic>> get _wallets =>
      _firestore.collection('fomo_wallets');

  Future<void> ensureWallet(String userId) async {
    final reference = _wallets.doc(userId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (snapshot.exists) return;
      transaction.set(reference, {
        'user_id': userId,
        'balance': 100,
        'lifetime_earned': 100,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<int> walletBalance(String userId) async {
    await ensureWallet(userId);
    final snapshot = await _wallets.doc(userId).get();
    return ((snapshot.data()?['balance'] as num?)?.toInt() ?? 0)
        .clamp(0, 1000000)
        .toInt();
  }

  Future<void> placeOrder({
    required AppUserProfile profile,
    required List<FuelOrderLine> items,
    required FuelMood mood,
    OrderPriority priority = OrderPriority.standard,
    DateTime? scheduledFor,
    bool confirmedPresent = false,
    String? emergencyReason,
    String songRequest = '',
    bool usePriorityBribe = false,
  }) async {
    if (items.isEmpty) throw ArgumentError('An order needs at least one item.');
    if (items.length > 20) {
      throw ArgumentError('An order cannot exceed 20 lines.');
    }
    final itemCount = items.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );
    if (itemCount > 50 ||
        items.any((item) => item.quantity < 1 || item.quantity > 10)) {
      throw ArgumentError('Order quantities are outside the allowed limits.');
    }
    if (items.any((item) => item.note.trim().length > 120)) {
      throw ArgumentError('Pantry notes cannot exceed 120 characters.');
    }
    if (priority == OrderPriority.vip) {
      throw ArgumentError(
        'VIP orders can only be created by the Hospitality flow.',
      );
    }
    final safeSong = songRequest.trim();
    if (safeSong.length > 80) {
      throw ArgumentError('Song requests cannot exceed 80 characters.');
    }
    if (usePriorityBribe && priority != OrderPriority.standard) {
      throw ArgumentError(
        'Coin priority can only be applied to a standard order.',
      );
    }
    if (priority == OrderPriority.scheduled &&
        (scheduledFor == null || !confirmedPresent)) {
      throw ArgumentError(
        'Scheduled orders require a time and presence confirmation.',
      );
    }
    if (priority == OrderPriority.scheduled &&
        !scheduledFor!.isAfter(
          DateTime.now().add(const Duration(minutes: 10)),
        )) {
      throw ArgumentError(
        'Scheduled orders must be at least 10 minutes ahead.',
      );
    }
    final reason = emergencyReason?.trim() ?? '';
    if (priority == OrderPriority.emergency &&
        (reason.length < 5 || reason.length > 80)) {
      throw ArgumentError('Emergency orders require a 5–80 character reason.');
    }
    if (priority != OrderPriority.scheduled &&
        (scheduledFor != null || confirmedPresent)) {
      throw ArgumentError(
        'Only scheduled orders can carry schedule confirmation.',
      );
    }
    if (priority != OrderPriority.emergency && reason.isNotEmpty) {
      throw ArgumentError(
        'Only emergency orders can carry an override reason.',
      );
    }

    final effectivePriority = usePriorityBribe
        ? OrderPriority.boosted
        : priority;
    final orderReference = _orders.doc();
    final orderData = <String, dynamic>{
      'items': items.map((item) => item.toMap()).toList(growable: false),
      'item_count': itemCount,
      'user_id': profile.uid,
      'user_name': profile.displayName,
      'user_email': profile.email,
      'desk': profile.desk ?? '',
      'status': OrderStatus.pending.wireName,
      'priority': effectivePriority.name,
      'priority_rank': effectivePriority.sortWeight,
      'source': 'employee_app',
      'mood': mood.name,
      'scheduled_for': scheduledFor == null
          ? null
          : Timestamp.fromDate(scheduledFor),
      'confirmed_present': confirmedPresent,
      'emergency_reason': reason,
      'song_request': safeSong,
      'coins_spent': usePriorityBribe ? 50 : 0,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };

    if (!usePriorityBribe) {
      await orderReference.set(orderData);
      return;
    }

    await ensureWallet(profile.uid);
    final walletReference = _wallets.doc(profile.uid);
    await _firestore.runTransaction((transaction) async {
      final walletSnapshot = await transaction.get(walletReference);
      final walletData = walletSnapshot.data() ?? const <String, dynamic>{};
      final balance = (walletData['balance'] as num?)?.toInt() ?? 0;
      if (balance < 50) {
        throw StateError('رصيد FOMO Coins مش كفاية للأولوية.');
      }
      transaction.update(walletReference, {
        'balance': balance - 50,
        'updated_at': FieldValue.serverTimestamp(),
      });
      transaction.set(orderReference, orderData);
    });
  }

  Stream<List<PantryOrder>> watchForUser(String uid) {
    return _orders.where('user_id', isEqualTo: uid).snapshots().map((snapshot) {
      final orders = snapshot.docs
          .map(PantryOrder.fromFirestore)
          .where((order) => !order.isHospitality)
          .toList(growable: false);
      return [...orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Stream<List<PantryOrder>> watchActiveQueue() {
    return _orders.snapshots().map((snapshot) {
      final orders = snapshot.docs
          .map(PantryOrder.fromFirestore)
          .where((order) => order.status.isActive && !order.isCelebration)
          .toList(growable: false);

      return [...orders]..sort((a, b) {
        final priority = a.priority.queueWeight.compareTo(
          b.priority.queueWeight,
        );
        if (priority != 0) return priority;

        final aTime = a.scheduledFor ?? a.createdAt;
        final bTime = b.scheduledFor ?? b.createdAt;
        return aTime.compareTo(bTime);
      });
    });
  }

  Future<void> advanceOrder(PantryOrder order, String staffUid) async {
    final nextStatus = order.status.next;
    if (nextStatus == null) return;

    await _orders.doc(order.id).update({
      'status': nextStatus.wireName,
      'handled_by': staffUid,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelOrder(PantryOrder order) {
    if (order.status != OrderStatus.pending) return Future.value();
    return _orders.doc(order.id).update({
      'status': OrderStatus.cancelled.wireName,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
}
