import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/app_user.dart';
import '../auth/user_repository.dart';
import 'outside_run_models.dart';

final outsideRunRepositoryProvider = Provider<OutsideRunRepository>((ref) {
  return OutsideRunRepository(ref.watch(firestoreProvider));
});

final outsideRunsProvider = StreamProvider<List<OutsideRun>>((ref) {
  return ref.watch(outsideRunRepositoryProvider).watchRuns();
});

final outsideRunProvider = StreamProvider.autoDispose
    .family<OutsideRun?, String>((ref, runId) {
      return ref.watch(outsideRunRepositoryProvider).watchRun(runId);
    });

final outsideRunParticipantsProvider = StreamProvider.autoDispose
    .family<List<OutsideRunParticipant>, String>((ref, runId) {
      return ref.watch(outsideRunRepositoryProvider).watchParticipants(runId);
    });

class OutsideRunRepository {
  OutsideRunRepository(this._firestore);

  static const int _maximumMoneyMinor = 10000000;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _runs =>
      _firestore.collection('group_runs');

  CollectionReference<Map<String, dynamic>> _participants(String runId) =>
      _runs.doc(runId).collection('participants');

  Stream<List<OutsideRun>> watchRuns() {
    return _runs
        .orderBy('created_at', descending: true)
        .limit(60)
        .snapshots()
        .map((snapshot) {
          final runs = snapshot.docs
              .map(OutsideRun.fromFirestore)
              .toList(growable: false);
          return [...runs]..sort((a, b) {
            if (a.status.isLive != b.status.isLive) {
              return a.status.isLive ? -1 : 1;
            }
            return b.createdAt.compareTo(a.createdAt);
          });
        });
  }

  Stream<OutsideRun?> watchRun(String runId) {
    return _runs
        .doc(runId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.exists ? OutsideRun.fromFirestore(snapshot) : null,
        );
  }

  Stream<List<OutsideRunParticipant>> watchParticipants(String runId) {
    return _participants(runId).orderBy('created_at').snapshots().map((
      snapshot,
    ) {
      final participants = snapshot.docs
          .map(OutsideRunParticipant.fromFirestore)
          .toList(growable: false);
      return [...participants]
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    });
  }

  Future<String> createRun({
    required AppUserProfile profile,
    required OutsideRunCreateDraft draft,
  }) async {
    final restaurant = draft.restaurantName.trim();
    if (restaurant.length < 2 || restaurant.length > 80) {
      throw ArgumentError('Restaurant name must be 2–80 characters.');
    }
    final now = DateTime.now();
    if (!draft.closesAt.isAfter(now.add(const Duration(minutes: 4))) ||
        draft.closesAt.isAfter(now.add(const Duration(hours: 24)))) {
      throw ArgumentError('Closing time must be 5 minutes to 24 hours ahead.');
    }

    final reference = _runs.doc();
    await reference.set({
      'restaurant_name': restaurant,
      'organizer_id': profile.uid,
      'organizer_name': _profileName(profile),
      'organizer_email': profile.email,
      'closes_at': Timestamp.fromDate(draft.closesAt),
      'status': OutsideRunStatus.open.name,
      'participant_ids': <String>[],
      'participant_count': 0,
      'paid_count': 0,
      'delivery_fee_minor': 0,
      'tax_minor': 0,
      'discount_minor': 0,
      'other_fees_minor': 0,
      'settled_subtotal_minor': 0,
      'settled_total_minor': 0,
      'settlement_version': 0,
      'last_payment_user_id': '',
      'last_payment_actor_id': '',
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'locked_at': null,
      'settled_at': null,
      'cancelled_at': null,
    });
    return reference.id;
  }

  Future<void> saveMyOrder({
    required String runId,
    required AppUserProfile profile,
    required OutsideRunOrderDraft draft,
  }) async {
    final summary = draft.orderSummary.trim();
    if (summary.length < 2 || summary.length > 180) {
      throw ArgumentError('Order details must be 2–180 characters.');
    }
    _validateMoney(draft.subtotalMinor, label: 'Subtotal', positive: true);

    final runReference = _runs.doc(runId);
    final participantReference = _participants(runId).doc(profile.uid);
    await _firestore.runTransaction((transaction) async {
      final runSnapshot = await transaction.get(runReference);
      if (!runSnapshot.exists) {
        throw StateError('This Outside Run no longer exists.');
      }
      final run = OutsideRun.fromFirestore(runSnapshot);
      if (!run.isOpenAt(DateTime.now())) {
        throw StateError('The order window is already closed.');
      }
      final participantSnapshot = await transaction.get(participantReference);
      if (!participantSnapshot.exists && run.participantIds.length >= 50) {
        throw StateError('This run already has the maximum 50 participants.');
      }
      final participantData = <String, dynamic>{
        'user_id': profile.uid,
        'user_name': _profileName(profile),
        'order_summary': summary,
        'subtotal_minor': draft.subtotalMinor,
        'payment_method': draft.paymentMethod.wireName,
        'is_paid': false,
        'delivery_share_minor': 0,
        'tax_share_minor': 0,
        'discount_share_minor': 0,
        'other_fees_share_minor': 0,
        'total_minor': draft.subtotalMinor,
        'settlement_version': 0,
        'updated_at': FieldValue.serverTimestamp(),
        'paid_at': null,
      };

      if (participantSnapshot.exists) {
        transaction.update(participantReference, participantData);
        return;
      }

      transaction.set(participantReference, {
        ...participantData,
        'created_at': FieldValue.serverTimestamp(),
      });
      if (!run.participantIds.contains(profile.uid)) {
        transaction.update(runReference, {
          'participant_ids': FieldValue.arrayUnion([profile.uid]),
          'participant_count': run.participantIds.length + 1,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> removeMyOrder({
    required String runId,
    required String userId,
  }) async {
    final runReference = _runs.doc(runId);
    final participantReference = _participants(runId).doc(userId);
    await _firestore.runTransaction((transaction) async {
      final runSnapshot = await transaction.get(runReference);
      if (!runSnapshot.exists) {
        throw StateError('This Outside Run no longer exists.');
      }
      final run = OutsideRun.fromFirestore(runSnapshot);
      if (!run.isOpenAt(DateTime.now())) {
        throw StateError('A locked bill cannot lose participants.');
      }
      final participantSnapshot = await transaction.get(participantReference);
      if (!participantSnapshot.exists) return;

      transaction.delete(participantReference);
      transaction.update(runReference, {
        'participant_ids': FieldValue.arrayRemove([userId]),
        'participant_count': (run.participantIds.length - 1)
            .clamp(0, 999)
            .toInt(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> updateCosts({
    required OutsideRun run,
    required AppUserProfile actor,
    required OutsideRunCostsDraft draft,
  }) async {
    _assertOrganizer(run, actor);
    _validateMoney(draft.deliveryFeeMinor, label: 'Delivery');
    _validateMoney(draft.taxMinor, label: 'Tax');
    _validateMoney(draft.discountMinor, label: 'Discount');
    _validateMoney(draft.otherFeesMinor, label: 'Other fees');

    final reference = _runs.doc(run.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        throw StateError('This Outside Run no longer exists.');
      }
      final liveRun = OutsideRun.fromFirestore(snapshot);
      _assertOrganizer(liveRun, actor);
      if (liveRun.status != OutsideRunStatus.open) {
        throw StateError(
          'Shared costs cannot change after the bill is locked.',
        );
      }
      transaction.update(reference, {
        'delivery_fee_minor': draft.deliveryFeeMinor,
        'tax_minor': draft.taxMinor,
        'discount_minor': draft.discountMinor,
        'other_fees_minor': draft.otherFeesMinor,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> lockRun({
    required OutsideRun run,
    required AppUserProfile actor,
  }) async {
    _assertOrganizer(run, actor);
    final runReference = _runs.doc(run.id);
    await _firestore.runTransaction((transaction) async {
      final runSnapshot = await transaction.get(runReference);
      if (!runSnapshot.exists) {
        throw StateError('This Outside Run no longer exists.');
      }
      final liveRun = OutsideRun.fromFirestore(runSnapshot);
      _assertOrganizer(liveRun, actor);
      if (liveRun.status != OutsideRunStatus.open) {
        throw StateError('This bill has already been locked.');
      }
      if (liveRun.participantIds.isEmpty) {
        throw StateError('Add at least one order before locking the bill.');
      }

      final participantSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final userId in liveRun.participantIds) {
        final snapshot = await transaction.get(
          _participants(liveRun.id).doc(userId),
        );
        if (!snapshot.exists) {
          throw StateError(
            'The participant list changed. Refresh and try again.',
          );
        }
        participantSnapshots.add(snapshot);
      }
      final participants = participantSnapshots
          .map(OutsideRunParticipant.fromFirestore)
          .toList(growable: false);
      final shares = OutsideRunSettlement.calculate(
        participants: [
          for (final participant in participants)
            OutsideRunSettlementInput(
              userId: participant.userId,
              subtotalMinor: participant.subtotalMinor,
            ),
        ],
        deliveryFeeMinor: liveRun.deliveryFeeMinor,
        taxMinor: liveRun.taxMinor,
        discountMinor: liveRun.discountMinor,
        otherFeesMinor: liveRun.otherFeesMinor,
      );
      final shareByUser = {for (final share in shares) share.userId: share};
      final settlementVersion = liveRun.settlementVersion + 1;

      for (final participant in participants) {
        final share = shareByUser[participant.userId]!;
        transaction.update(_participants(liveRun.id).doc(participant.userId), {
          'delivery_share_minor': share.deliveryShareMinor,
          'tax_share_minor': share.taxShareMinor,
          'discount_share_minor': share.discountShareMinor,
          'other_fees_share_minor': share.otherFeesShareMinor,
          'total_minor': share.totalMinor,
          'settlement_version': settlementVersion,
          'is_paid': false,
          'paid_at': null,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      final subtotal = participants.fold<int>(
        0,
        (total, participant) => total + participant.subtotalMinor,
      );
      final total = shares.fold<int>(
        0,
        (runningTotal, share) => runningTotal + share.totalMinor,
      );
      transaction.update(runReference, {
        'status': OutsideRunStatus.locked.name,
        'participant_count': participants.length,
        'paid_count': 0,
        'settled_subtotal_minor': subtotal,
        'settled_total_minor': total,
        'settlement_version': settlementVersion,
        'locked_at': FieldValue.serverTimestamp(),
        'settled_at': null,
        'last_payment_user_id': '',
        'last_payment_actor_id': '',
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> markPaid({
    required OutsideRun run,
    required OutsideRunParticipant participant,
    required AppUserProfile actor,
    required bool isPaid,
  }) async {
    if (actor.uid != participant.userId &&
        actor.uid != run.organizerId &&
        actor.role != AppRole.admin) {
      throw StateError(
        'Only the member, organizer or Admin can update payment.',
      );
    }
    final runReference = _runs.doc(run.id);
    final participantReference = _participants(run.id).doc(participant.userId);
    await _firestore.runTransaction((transaction) async {
      final runSnapshot = await transaction.get(runReference);
      final participantSnapshot = await transaction.get(participantReference);
      if (!runSnapshot.exists || !participantSnapshot.exists) {
        throw StateError('This payment record no longer exists.');
      }
      final liveRun = OutsideRun.fromFirestore(runSnapshot);
      final liveParticipant = OutsideRunParticipant.fromFirestore(
        participantSnapshot,
      );
      if (liveRun.status != OutsideRunStatus.locked &&
          liveRun.status != OutsideRunStatus.settled) {
        throw StateError('Payments open only after the bill is locked.');
      }
      if (actor.uid != liveParticipant.userId &&
          actor.uid != liveRun.organizerId &&
          actor.role != AppRole.admin) {
        throw StateError('You cannot update this payment.');
      }
      if (liveParticipant.isPaid == isPaid) return;

      final delta = isPaid ? 1 : -1;
      final paidCount = (liveRun.paidCount + delta)
          .clamp(0, liveRun.participantCount)
          .toInt();
      final isSettled =
          liveRun.participantCount > 0 && paidCount == liveRun.participantCount;
      transaction.update(participantReference, {
        'is_paid': isPaid,
        'paid_at': isPaid ? FieldValue.serverTimestamp() : null,
        'updated_at': FieldValue.serverTimestamp(),
      });
      transaction.update(runReference, {
        'paid_count': paidCount,
        'status': isSettled
            ? OutsideRunStatus.settled.name
            : OutsideRunStatus.locked.name,
        'settled_at': isSettled ? FieldValue.serverTimestamp() : null,
        'last_payment_user_id': liveParticipant.userId,
        'last_payment_actor_id': actor.uid,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancelRun({
    required OutsideRun run,
    required AppUserProfile actor,
  }) async {
    _assertOrganizer(run, actor);
    final reference = _runs.doc(run.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        throw StateError('This Outside Run no longer exists.');
      }
      final liveRun = OutsideRun.fromFirestore(snapshot);
      _assertOrganizer(liveRun, actor);
      if (liveRun.status != OutsideRunStatus.open) {
        throw StateError('Only an open run can be cancelled.');
      }
      transaction.update(reference, {
        'status': OutsideRunStatus.cancelled.name,
        'cancelled_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  static String buildSummary(
    OutsideRun run,
    List<OutsideRunParticipant> participants,
  ) {
    final buffer = StringBuffer()
      ..writeln('أوردر برّه من FOMO · ${run.restaurantName}')
      ..writeln('إجمالي الفاتورة: ${formatEgp(run.settledTotalMinor)}')
      ..writeln('دفعوا: ${run.paidCount}/${run.participantCount}')
      ..writeln();
    for (final participant in participants) {
      buffer
        ..writeln(
          '${participant.userName} · ${formatEgp(participant.totalMinor)}',
        )
        ..writeln(
          '${participant.orderSummary} · ${participant.paymentMethod.label} · '
          '${participant.isPaid ? 'دفع' : 'لسه مدفعش'}',
        );
    }
    return buffer.toString().trim();
  }

  static String formatEgp(int minor) {
    final sign = minor < 0 ? '-' : '';
    final absolute = minor.abs();
    final pounds = absolute ~/ 100;
    final piasters = absolute.remainder(100);
    if (piasters == 0) return '$sign$pounds جنيه';
    return '$sign$pounds.${piasters.toString().padLeft(2, '0')} جنيه';
  }

  static void _validateMoney(
    int value, {
    required String label,
    bool positive = false,
  }) {
    if (value < (positive ? 1 : 0) || value > _maximumMoneyMinor) {
      throw ArgumentError('$label is outside the allowed range.');
    }
  }

  static String _profileName(AppUserProfile profile) {
    final value = profile.displayName.trim();
    if (value.isNotEmpty) {
      return value.length <= 80 ? value : value.substring(0, 80);
    }
    final email = profile.email.trim();
    final fallback = email.isEmpty ? 'عضو FOMO' : email.split('@').first;
    return fallback.length <= 80 ? fallback : fallback.substring(0, 80);
  }

  static void _assertOrganizer(OutsideRun run, AppUserProfile actor) {
    if (run.organizerId != actor.uid && actor.role != AppRole.admin) {
      throw StateError('Only the organizer or an Admin can do that.');
    }
  }
}
