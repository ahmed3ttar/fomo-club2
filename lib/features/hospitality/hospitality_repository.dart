import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/app_user.dart';
import '../auth/user_repository.dart';
import '../fuel/fuel_models.dart';
import '../orders/order_models.dart';
import 'hospitality_models.dart';

final hospitalityRepositoryProvider = Provider<HospitalityRepository>((ref) {
  return HospitalityRepository(ref.watch(firestoreProvider));
});

final hostedGuestSessionsProvider = StreamProvider.autoDispose
    .family<List<GuestSession>, String>((ref, hostUid) {
      return ref.watch(hospitalityRepositoryProvider).watchForHost(hostUid);
    });

final activeGuestSessionsProvider = StreamProvider<List<GuestSession>>((ref) {
  return ref.watch(hospitalityRepositoryProvider).watchActiveSessions();
});

final hospitalityOrdersProvider = StreamProvider<List<PantryOrder>>((ref) {
  return ref.watch(hospitalityRepositoryProvider).watchHospitalityOrders();
});

final hospitalityRoomsProvider = StreamProvider<List<HospitalityRoom>>((ref) {
  return ref.watch(hospitalityRepositoryProvider).watchRooms();
});

class HospitalityRepository {
  HospitalityRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _firestore.collection('guest_sessions');

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('rooms');

  Stream<List<HospitalityRoom>> watchRooms() {
    return _rooms.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) return HospitalityRooms.defaults;
      final rooms = snapshot.docs
          .map(HospitalityRoom.fromFirestore)
          .where((room) => room.isActive)
          .toList(growable: false);
      final uniqueByName = <String, HospitalityRoom>{
        for (final room in rooms) room.name: room,
      };
      return [...uniqueByName.values]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    });
  }

  Future<void> seedRoomsIfEmpty() async {
    final marker = await _rooms.limit(1).get();
    if (marker.docs.isNotEmpty) return;
    final batch = _firestore.batch();
    for (final room in HospitalityRooms.defaults) {
      batch.set(_rooms.doc(room.id), room.toFirestore());
    }
    await batch.commit();
  }

  Stream<List<GuestSession>> watchForHost(String hostUid) {
    return _sessions.where('host_uid', isEqualTo: hostUid).snapshots().map((
      snapshot,
    ) {
      final sessions = snapshot.docs
          .map(GuestSession.fromFirestore)
          .toList(growable: false);
      return _sortSessions(sessions);
    });
  }

  Stream<List<GuestSession>> watchActiveSessions() {
    return _sessions
        .where('status', whereIn: const ['scheduled', 'checked_in'])
        .snapshots()
        .map((snapshot) {
          final sessions = snapshot.docs
              .map(GuestSession.fromFirestore)
              .where((session) => session.isActive)
              .toList(growable: false);
          return _sortSessions(sessions);
        });
  }

  Stream<List<PantryOrder>> watchHospitalityOrders() {
    return _orders
        .where('source', whereIn: const ['hospitality_app', 'guest_qr'])
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map(PantryOrder.fromFirestore)
              .toList(growable: false);
          return [...orders]..sort((a, b) {
            if (a.status.isActive != b.status.isActive) {
              return a.status.isActive ? -1 : 1;
            }
            return b.createdAt.compareTo(a.createdAt);
          });
        });
  }

  Future<GuestSession> createSession({
    required AppUserProfile profile,
    required HospitalityDraft draft,
    required List<FuelCatalogItem> catalog,
  }) async {
    final guestName = draft.guestName.trim();
    final room = draft.room.trim();
    final allergies = draft.allergies.trim();
    if (guestName.length < 2 || guestName.length > 80) {
      throw ArgumentError('Guest name must be 2–80 characters.');
    }
    if (room.isEmpty || room.length > 80) {
      throw ArgumentError('Choose a valid room.');
    }
    if (draft.guestCount < 1 || draft.guestCount > 10) {
      throw ArgumentError('Guest count must be between 1 and 10.');
    }
    if (allergies.length > 160) {
      throw ArgumentError('Allergy notes cannot exceed 160 characters.');
    }
    if (draft.scheduledFor != null &&
        !draft.scheduledFor!.isAfter(
          DateTime.now().add(const Duration(minutes: 10)),
        )) {
      throw ArgumentError('Pre-arrival sessions need at least 10 minutes.');
    }

    final items = HospitalityPackages.buildItems(
      protocol: draft.protocol,
      catalog: catalog,
      guestCount: draft.guestCount,
    );
    if (items.length !=
        HospitalityPackages.requiredItemIds(draft.protocol).length) {
      throw StateError('The selected hospitality package is incomplete.');
    }

    final now = DateTime.now();
    final sessionRef = _sessions.doc();
    final orderRef = _orders.doc();
    final accessCode = _temporaryCode();
    final status = draft.scheduledFor == null
        ? GuestSessionStatus.checkedIn
        : GuestSessionStatus.scheduled;
    final expiresAt = (draft.scheduledFor ?? now).add(const Duration(hours: 6));
    final boardroom =
        draft.boardroom || draft.protocol == HospitalityProtocol.boardroom;
    final deepFocus =
        draft.deepFocus || draft.protocol == HospitalityProtocol.deepFocus;

    final sessionData = <String, dynamic>{
      'host_uid': profile.uid,
      'host_name': profile.displayName,
      'host_email': profile.email,
      'guest_name': guestName,
      'guest_language': draft.language.name,
      'room': room,
      'guest_count': draft.guestCount,
      'allergies': allergies,
      'service_protocol': draft.protocol.wireName,
      'status': status.wireName,
      'access_code': accessCode,
      'expires_at': Timestamp.fromDate(expiresAt),
      'scheduled_for': draft.scheduledFor == null
          ? null
          : Timestamp.fromDate(draft.scheduledFor!),
      'vip': draft.isVip,
      'boardroom': boardroom,
      'deep_focus': deepFocus,
      'no_knock': deepFocus || draft.noKnock,
      'leave_quietly': deepFocus || draft.leaveQuietly,
      'initial_order_id': orderRef.id,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };

    final orderData = _orderData(
      sessionId: sessionRef.id,
      profile: profile,
      guestName: guestName,
      language: draft.language,
      room: room,
      guestCount: draft.guestCount,
      allergies: allergies,
      protocol: draft.protocol,
      items: items,
      isVip: draft.isVip,
      boardroom: boardroom,
      deepFocus: deepFocus,
      noKnock: deepFocus || draft.noKnock,
      leaveQuietly: deepFocus || draft.leaveQuietly,
      scheduledFor: draft.scheduledFor,
      queueLane: draft.isVip ? 'vip' : 'standard',
    );

    final batch = _firestore.batch();
    batch.set(sessionRef, sessionData);
    batch.set(orderRef, orderData);
    await batch.commit();

    return GuestSession(
      id: sessionRef.id,
      hostUid: profile.uid,
      hostName: profile.displayName,
      hostEmail: profile.email,
      guestName: guestName,
      language: draft.language,
      room: room,
      guestCount: draft.guestCount,
      protocol: draft.protocol,
      status: status,
      accessCode: accessCode,
      expiresAt: expiresAt,
      createdAt: now,
      scheduledFor: draft.scheduledFor,
      updatedAt: now,
      isVip: draft.isVip,
      boardroom: boardroom,
      deepFocus: deepFocus,
      noKnock: deepFocus || draft.noKnock,
      leaveQuietly: deepFocus || draft.leaveQuietly,
      allergies: allergies,
      initialOrderId: orderRef.id,
    );
  }

  Future<void> requestRefill({
    required AppUserProfile profile,
    required GuestSession session,
    required List<FuelCatalogItem> catalog,
  }) async {
    if (!session.isActive) {
      throw StateError('This guest session is no longer active.');
    }
    final items = HospitalityPackages.buildItems(
      protocol: session.protocol,
      catalog: catalog,
      guestCount: session.guestCount,
      refill: true,
    );
    if (items.isEmpty) throw StateError('Refill package is unavailable.');

    await _orders.add(
      _orderData(
        sessionId: session.id,
        profile: profile,
        guestName: session.guestName,
        language: session.language,
        room: session.room,
        guestCount: session.guestCount,
        allergies: session.allergies,
        protocol: HospitalityProtocol.refill,
        packageProtocol: session.protocol,
        items: items,
        isVip: session.isVip,
        boardroom: session.boardroom,
        deepFocus: session.deepFocus,
        noKnock: session.noKnock,
        leaveQuietly: session.leaveQuietly,
        queueLane: session.isVip ? 'vip' : 'standard',
      ),
    );
  }

  Future<void> requestCelebration({
    required AppUserProfile profile,
    required GuestSession session,
    required List<FuelCatalogItem> catalog,
  }) async {
    if (!session.isActive) {
      throw StateError('This guest session is no longer active.');
    }
    final items = HospitalityPackages.buildItems(
      protocol: HospitalityProtocol.celebration,
      catalog: catalog,
      guestCount: session.guestCount,
    );
    if (items.isEmpty) throw StateError('Celebration package is unavailable.');

    await _orders.add(
      _orderData(
        sessionId: session.id,
        profile: profile,
        guestName: session.guestName,
        language: session.language,
        room: session.room,
        guestCount: session.guestCount,
        allergies: session.allergies,
        protocol: HospitalityProtocol.celebration,
        items: items,
        isVip: session.isVip,
        boardroom: session.boardroom,
        deepFocus: false,
        noKnock: session.noKnock,
        leaveQuietly: session.leaveQuietly,
        queueLane: 'celebration',
      ),
    );
  }

  Future<void> updateStatus({
    required GuestSession session,
    required GuestSessionStatus status,
    required String actorUid,
  }) async {
    final allowed = switch (session.status) {
      GuestSessionStatus.scheduled =>
        status == GuestSessionStatus.checkedIn ||
            status == GuestSessionStatus.cancelled,
      GuestSessionStatus.checkedIn =>
        status == GuestSessionStatus.completed ||
            status == GuestSessionStatus.cancelled,
      GuestSessionStatus.completed || GuestSessionStatus.cancelled => false,
    };
    if (!allowed) throw StateError('Invalid guest-session transition.');

    final sessionUpdate = <String, dynamic>{
      'status': status.wireName,
      'handled_by': actorUid,
      'updated_at': FieldValue.serverTimestamp(),
    };

    if (status == GuestSessionStatus.cancelled &&
        actorUid == session.hostUid &&
        session.initialOrderId.isNotEmpty) {
      final orderRef = _orders.doc(session.initialOrderId);
      await _firestore.runTransaction((transaction) async {
        final orderSnapshot = await transaction.get(orderRef);
        final orderStatus = orderSnapshot.exists
            ? OrderStatus.fromWire(orderSnapshot.data()?['status'])
            : null;
        if (orderStatus != null && orderStatus != OrderStatus.pending) {
          throw StateError(
            'The pantry already started this welcome. Complete the session instead.',
          );
        }
        transaction.update(_sessions.doc(session.id), sessionUpdate);
        if (orderStatus == OrderStatus.pending) {
          transaction.update(orderRef, {
            'status': OrderStatus.cancelled.wireName,
            'updated_at': FieldValue.serverTimestamp(),
          });
        }
      });
      return;
    }

    await _sessions.doc(session.id).update(sessionUpdate);
  }

  Map<String, dynamic> _orderData({
    required String sessionId,
    required AppUserProfile profile,
    required String guestName,
    required GuestLanguage language,
    required String room,
    required int guestCount,
    required String allergies,
    required HospitalityProtocol protocol,
    required List<FuelOrderLine> items,
    required bool isVip,
    required bool boardroom,
    required bool deepFocus,
    required bool noKnock,
    required bool leaveQuietly,
    required String queueLane,
    HospitalityProtocol? packageProtocol,
    DateTime? scheduledFor,
  }) {
    final itemCount = items.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );
    if (items.isEmpty || items.length > 20 || itemCount > 50) {
      throw ArgumentError('Hospitality order exceeds production limits.');
    }

    final priority = isVip
        ? OrderPriority.vip
        : scheduledFor != null
        ? OrderPriority.scheduled
        : OrderPriority.standard;

    return {
      'items': items.map((item) => item.toMap()).toList(growable: false),
      'item_count': itemCount,
      'user_id': profile.uid,
      'user_name': guestName,
      'user_email': profile.email,
      'host_name': profile.displayName,
      'desk': room,
      'status': OrderStatus.pending.wireName,
      'priority': priority.name,
      'priority_rank': priority.sortWeight,
      'source': 'hospitality_app',
      'guest_session_id': sessionId,
      'guest_name': guestName,
      'guest_language': language.name,
      'guest_count': guestCount,
      'allergies': allergies,
      'room': room,
      'service_protocol': protocol.wireName,
      'package_protocol': (packageProtocol ?? protocol).wireName,
      'queue_lane': queueLane,
      'vip': isVip,
      'boardroom': boardroom,
      'deep_focus': deepFocus,
      'no_knock': noKnock,
      'leave_quietly': leaveQuietly,
      'scheduled_for': scheduledFor == null
          ? null
          : Timestamp.fromDate(scheduledFor),
      'confirmed_present': scheduledFor == null,
      'emergency_reason': '',
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  static List<GuestSession> _sortSessions(List<GuestSession> sessions) {
    return [...sessions]..sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      final aTime = a.scheduledFor ?? a.createdAt;
      final bTime = b.scheduledFor ?? b.createdAt;
      return bTime.compareTo(aTime);
    });
  }

  static String _temporaryCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(
      8,
      (_) => alphabet[random.nextInt(alphabet.length)],
      growable: false,
    ).join();
  }
}
