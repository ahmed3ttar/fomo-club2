import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/app_user.dart';
import '../auth/user_repository.dart';
import '../fuel/fuel_models.dart';
import '../orders/order_models.dart';
import 'culture_lab_models.dart';

final cultureLabRepositoryProvider = Provider<CultureLabRepository>((ref) {
  return CultureLabRepository(ref.watch(firestoreProvider));
});

final cultureMembersProvider = StreamProvider<List<CultureMember>>((ref) {
  return ref.watch(cultureLabRepositoryProvider).watchMembers();
});

final cultureBoostsProvider = StreamProvider.autoDispose
    .family<List<CultureBoost>, String>((ref, uid) {
      return ref.watch(cultureLabRepositoryProvider).watchBoosts(uid);
    });

final cultureWishlistProvider = StreamProvider<List<CultureWishlistIdea>>((
  ref,
) {
  return ref.watch(cultureLabRepositoryProvider).watchWishlist();
});

final cultureDailyPollProvider = StreamProvider.autoDispose<CulturePoll?>((
  ref,
) {
  final dayKey = CultureClock.dayKey(DateTime.now());
  return ref.watch(cultureLabRepositoryProvider).watchPoll(dayKey);
});

final culturePollVotesProvider = StreamProvider.autoDispose
    .family<List<CulturePollVote>, String>((ref, pollId) {
      return ref.watch(cultureLabRepositoryProvider).watchPollVotes(pollId);
    });

final pantryRouletteRoundsProvider = StreamProvider<List<PantryRouletteRound>>((
  ref,
) {
  return ref.watch(cultureLabRepositoryProvider).watchRouletteRounds();
});

final weeklyCultureRecapProvider =
    StreamProvider.autoDispose<WeeklyCultureRecap?>((ref) {
      final weekKey = CultureClock.weekKey(DateTime.now());
      return ref.watch(cultureLabRepositoryProvider).watchRecap(weekKey);
    });

class CultureLabRepository {
  CultureLabRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _members =>
      _firestore.collection('culture_members');
  CollectionReference<Map<String, dynamic>> get _boosts =>
      _firestore.collection('boosts');
  CollectionReference<Map<String, dynamic>> get _wishlist =>
      _firestore.collection('wishlist');
  CollectionReference<Map<String, dynamic>> get _polls =>
      _firestore.collection('polls');
  CollectionReference<Map<String, dynamic>> get _roulette =>
      _firestore.collection('roulette_rounds');
  CollectionReference<Map<String, dynamic>> get _recaps =>
      _firestore.collection('culture_recaps');
  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection('orders');

  Stream<List<CultureMember>> watchMembers() {
    return _members.snapshots().map((snapshot) {
      final members = snapshot.docs
          .map(CultureMember.fromFirestore)
          .toList(growable: false);
      return [...members]..sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
    });
  }

  Stream<List<CultureBoost>> watchBoosts(String uid) {
    return _boosts.where('member_ids', arrayContains: uid).snapshots().map((
      snapshot,
    ) {
      final boosts = snapshot.docs
          .map(CultureBoost.fromFirestore)
          .toList(growable: false);
      return [...boosts]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Stream<List<CultureWishlistIdea>> watchWishlist() {
    return _wishlist.snapshots().map((snapshot) {
      final ideas = snapshot.docs
          .map(CultureWishlistIdea.fromFirestore)
          .where((idea) => idea.status == CultureWishlistStatus.open)
          .toList(growable: false);
      return [...ideas]..sort((a, b) {
        final votes = b.voteCount.compareTo(a.voteCount);
        if (votes != 0) return votes;
        return b.createdAt.compareTo(a.createdAt);
      });
    });
  }

  Stream<CulturePoll?> watchPoll(String pollId) {
    return _polls.doc(pollId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return CulturePoll.fromFirestore(snapshot);
    });
  }

  Stream<List<CulturePollVote>> watchPollVotes(String pollId) {
    return _polls.doc(pollId).collection('votes').snapshots().map((snapshot) {
      return snapshot.docs
          .map(CulturePollVote.fromFirestore)
          .toList(growable: false);
    });
  }

  Stream<List<PantryRouletteRound>> watchRouletteRounds() {
    return _roulette.snapshots().map((snapshot) {
      final rounds = snapshot.docs
          .map(PantryRouletteRound.fromFirestore)
          .toList(growable: false);
      return [...rounds]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Stream<WeeklyCultureRecap?> watchRecap(String weekKey) {
    return _recaps.doc(weekKey).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return WeeklyCultureRecap.fromFirestore(snapshot);
    });
  }

  Future<void> ensureMember(AppUserProfile profile) {
    if (!profile.isActive) {
      throw StateError('الحسابات النشطة بس هي اللي تقدر تدخل ركن الروقان.');
    }
    return _members.doc(profile.uid).set({
      'user_id': profile.uid,
      'display_name': profile.displayName.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendBoosts({
    required AppUserProfile sender,
    required Iterable<CultureMember> recipients,
    required FuelCatalogItem item,
    required CultureBoostPreset preset,
    CultureProtocol protocol = CultureProtocol.solo,
    String message = '',
    bool isSecret = false,
  }) async {
    final uniqueRecipients = <String, CultureMember>{
      for (final recipient in recipients) recipient.id: recipient,
    }.values.toList(growable: false);
    if (uniqueRecipients.isEmpty || uniqueRecipients.length > 8) {
      throw ArgumentError('اختار من زميل واحد لحد 8 زملاء.');
    }
    if (uniqueRecipients.any((recipient) => recipient.id == sender.uid)) {
      throw ArgumentError('الدفعة لازم تروح لزميل تاني، مش لنفسك.');
    }
    if (protocol == CultureProtocol.solo && uniqueRecipients.length != 1) {
      throw ArgumentError('الدفعة الفردية محتاجة زميل واحد بالضبط.');
    }
    if (protocol != CultureProtocol.solo && uniqueRecipients.length < 2) {
      throw ArgumentError('بروتوكول الفريق محتاج زميلين على الأقل.');
    }
    if (!item.isActive || !item.inventoryAvailable) {
      throw StateError('المفاجأة دي مش متاحة حاليًا.');
    }
    final safeMessage = message.trim().isEmpty ? preset.helper : message.trim();
    if (safeMessage.length > 120) {
      throw ArgumentError('رسالة الدفعة مينفعش تزيد عن 120 حرف.');
    }

    final batch = _firestore.batch();
    final bundleId = protocol == CultureProtocol.solo ? '' : _boosts.doc().id;
    final expiresAt = Timestamp.fromDate(
      DateTime.now().add(const Duration(hours: 24)),
    );

    for (final recipient in uniqueRecipients) {
      final reference = _boosts.doc();
      batch.set(reference, {
        'sender_id': sender.uid,
        'sender_name': sender.displayName.trim(),
        'recipient_id': recipient.id,
        'recipient_name': recipient.displayName.trim(),
        'member_ids': [sender.uid, recipient.id],
        'item_id': item.id,
        'item_name': item.name,
        'image_asset': item.imageAsset,
        'message': safeMessage,
        'preset': preset.wireName,
        'protocol': protocol.wireName,
        'status': CultureBoostStatus.sent.name,
        'is_secret': isSecret,
        'bundle_id': bundleId,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'expires_at': expiresAt,
        'redeemed_at': null,
        'declined_at': null,
        'order_id': '',
      });
    }
    await batch.commit();
  }

  Future<void> redeemBoost({
    required AppUserProfile recipient,
    required CultureBoost boost,
    required FuelOrderLine customizedLine,
  }) async {
    if (boost.recipientId != recipient.uid) {
      throw StateError('صاحب الدفعة بس هو اللي يقدر يستلمها.');
    }
    if (customizedLine.note.trim().length > 120) {
      throw ArgumentError('ملاحظات البانتري مينفعش تزيد عن 120 حرف.');
    }

    final boostReference = _boosts.doc(boost.id);
    final catalogReference = _firestore.collection('catalog').doc(boost.itemId);
    final orderReference = _orders.doc();

    await _firestore.runTransaction((transaction) async {
      final boostSnapshot = await transaction.get(boostReference);
      final catalogSnapshot = await transaction.get(catalogReference);
      if (!boostSnapshot.exists) throw StateError('الدفعة دي مبقتش موجودة.');
      if (!catalogSnapshot.exists) {
        throw StateError('المفاجأة المختارة مبقتش موجودة في المنيو.');
      }

      final liveBoost = CultureBoost.fromFirestore(boostSnapshot);
      final liveItem = FuelCatalogItem.fromFirestore(catalogSnapshot);
      if (liveBoost.recipientId != recipient.uid ||
          liveBoost.status != CultureBoostStatus.sent) {
        throw StateError('الدفعة دي اتعاملنا معاها قبل كده.');
      }
      if (DateTime.now().isAfter(liveBoost.expiresAt)) {
        throw StateError('وقت الدفعة دي انتهى.');
      }
      if (!liveItem.isActive || !liveItem.inventoryAvailable) {
        throw StateError('المفاجأة دي خلصت من المخزون حاليًا.');
      }

      final giftLine = FuelOrderLine(
        itemId: liveBoost.itemId,
        itemName: liveBoost.itemName,
        imageAsset: liveBoost.imageAsset,
        size: customizedLine.size,
        variant: customizedLine.variant,
        sugar: customizedLine.sugar,
        milk: customizedLine.milk,
        temperature: customizedLine.temperature,
        note: customizedLine.note.trim(),
      );

      transaction.set(orderReference, {
        'items': [giftLine.toMap()],
        'item_count': 1,
        'user_id': recipient.uid,
        'user_name': recipient.displayName,
        'user_email': recipient.email,
        'desk': recipient.desk ?? '',
        'status': OrderStatus.pending.wireName,
        'priority': OrderPriority.standard.name,
        'priority_rank': OrderPriority.standard.sortWeight,
        'source': 'culture_boost',
        'mood': 'chilling',
        'scheduled_for': null,
        'confirmed_present': false,
        'emergency_reason': '',
        'boost_id': liveBoost.id,
        'boost_sender_id': liveBoost.senderId,
        'boost_sender_name': liveBoost.senderName,
        'boost_preset': liveBoost.preset.wireName,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      transaction.update(boostReference, {
        'status': CultureBoostStatus.redeemed.name,
        'order_id': orderReference.id,
        'redeemed_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> declineBoost(CultureBoost boost, String recipientId) {
    if (boost.recipientId != recipientId) {
      throw StateError('صاحب الدفعة بس هو اللي يقدر يعدّيها.');
    }
    return _boosts.doc(boost.id).update({
      'status': CultureBoostStatus.declined.name,
      'declined_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> createWishlistIdea({
    required AppUserProfile creator,
    required String title,
    required String note,
    required CultureWishCategory category,
  }) async {
    final safeTitle = title.trim();
    final safeNote = note.trim();
    if (safeTitle.length < 3 || safeTitle.length > 80) {
      throw ArgumentError('عنوان الفكرة لازم يكون من 3 إلى 80 حرف.');
    }
    if (safeNote.length > 180) {
      throw ArgumentError('شرح الفكرة مينفعش يزيد عن 180 حرف.');
    }
    await _wishlist.add({
      'title': safeTitle,
      'note': safeNote,
      'category': category.name,
      'creator_id': creator.uid,
      'creator_name': creator.displayName,
      'status': CultureWishlistStatus.open.name,
      'voter_ids': <String>[],
      'vote_count': 0,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'archived_at': null,
    });
  }

  Future<void> toggleWishlistVote(
    CultureWishlistIdea idea,
    String userId,
  ) async {
    final reference = _wishlist.doc(idea.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('الفكرة دي مبقتش موجودة.');
      final liveIdea = CultureWishlistIdea.fromFirestore(snapshot);
      if (liveIdea.status != CultureWishlistStatus.open) {
        throw StateError('التصويت على الفكرة دي اتقفل.');
      }
      final voters = [...liveIdea.voterIds];
      if (voters.contains(userId)) {
        voters.remove(userId);
      } else {
        if (voters.length >= 200) {
          throw StateError('الفكرة وصلت للحد الآمن من الأصوات.');
        }
        voters.add(userId);
      }
      voters.sort();
      transaction.update(reference, {
        'voter_ids': voters,
        'vote_count': voters.length,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> archiveWishlistIdea(CultureWishlistIdea idea) {
    return _wishlist.doc(idea.id).update({
      'status': CultureWishlistStatus.archived.name,
      'archived_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setPollVote({
    required CulturePoll poll,
    required String userId,
    required String optionId,
  }) async {
    if (!poll.isOpen || !poll.optionIds.contains(optionId)) {
      throw StateError('سؤال اليوم مبقاش بيقبل الاختيار ده.');
    }
    final voteReference = _polls.doc(poll.id).collection('votes').doc(userId);
    await _firestore.runTransaction((transaction) async {
      final voteSnapshot = await transaction.get(voteReference);
      if (voteSnapshot.exists) {
        transaction.update(voteReference, {
          'option_id': optionId,
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(voteReference, {
          'user_id': userId,
          'option_id': optionId,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> clearPollVote(CulturePoll poll, String userId) {
    if (!poll.isOpen) throw StateError('سؤال اليوم اتقفل.');
    return _polls.doc(poll.id).collection('votes').doc(userId).delete();
  }

  Future<void> createRoulette(AppUserProfile host) async {
    final now = DateTime.now();
    await _roulette.add({
      'host_id': host.uid,
      'host_name': host.displayName,
      'status': PantryRouletteStatus.open.name,
      'participant_ids': [host.uid],
      'participant_names': {host.uid: host.displayName},
      'winner_id': '',
      'winner_name': '',
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'closes_at': Timestamp.fromDate(now.add(const Duration(minutes: 10))),
      'spun_at': null,
    });
  }

  Future<void> toggleRouletteMembership(
    PantryRouletteRound round,
    AppUserProfile member,
  ) async {
    final reference = _roulette.doc(round.id);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('جولة الروليت دي مبقتش موجودة.');
      final liveRound = PantryRouletteRound.fromFirestore(snapshot);
      if (!liveRound.isOpen) throw StateError('جولة الروليت دي اتقفلت.');

      final ids = [...liveRound.participantIds];
      final names = {...liveRound.participantNames};
      if (ids.contains(member.uid)) {
        if (liveRound.hostId == member.uid) {
          throw StateError('صاحب الجولة مينفعش يخرج من جولته.');
        }
        ids.remove(member.uid);
        names.remove(member.uid);
      } else {
        if (ids.length >= 20) throw StateError('الجولة اكتملت.');
        ids.add(member.uid);
        names[member.uid] = member.displayName;
      }
      ids.sort();
      transaction.update(reference, {
        'participant_ids': ids,
        'participant_names': names,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> spinRoulette(
    PantryRouletteRound round,
    AppUserProfile actor,
  ) async {
    final reference = _roulette.doc(round.id);
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) throw StateError('جولة الروليت دي مبقتش موجودة.');
      final liveRound = PantryRouletteRound.fromFirestore(snapshot);
      if (liveRound.status != PantryRouletteStatus.open) {
        throw StateError('الروليت اتلفّت قبل كده.');
      }
      if (actor.uid != liveRound.hostId && actor.role != AppRole.admin) {
        throw StateError('صاحب الجولة بس هو اللي يقدر يلف الروليت.');
      }
      final winnerId = PantryRoulettePicker.pickWinnerId(
        roundId: liveRound.id,
        participantIds: liveRound.participantIds,
        salt: DateTime.now().microsecondsSinceEpoch,
      );
      final winnerName = liveRound.participantNames[winnerId] ?? 'عضو FOMO';
      transaction.update(reference, {
        'status': PantryRouletteStatus.spun.name,
        'winner_id': winnerId,
        'winner_name': winnerName,
        'spun_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      return winnerName;
    });
  }
}
