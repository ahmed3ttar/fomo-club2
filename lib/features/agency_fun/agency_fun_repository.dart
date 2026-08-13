import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/user_repository.dart';

final agencyMoodProvider = StreamProvider.autoDispose<AgencyMoodSnapshot>((
  ref,
) {
  final firestore = ref.watch(firestoreProvider);
  final key = AgencyMoodSnapshot.dayKey(DateTime.now());
  return firestore
      .collection('agency_mood_daily')
      .doc(key)
      .snapshots()
      .map(AgencyMoodSnapshot.fromFirestore);
});

final fomoWalletProvider = StreamProvider.autoDispose
    .family<FomoWallet, String>((ref, uid) {
      final firestore = ref.watch(firestoreProvider);
      return firestore
          .collection('fomo_wallets')
          .doc(uid)
          .snapshots()
          .map((snapshot) => FomoWallet.fromFirestore(uid, snapshot));
    });

class AgencyMoodSnapshot {
  const AgencyMoodSnapshot({
    required this.stressOrders,
    required this.chillOrders,
    required this.totalOrders,
  });

  final int stressOrders;
  final int chillOrders;
  final int totalOrders;

  factory AgencyMoodSnapshot.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return AgencyMoodSnapshot(
      stressOrders: (data['stress_orders'] as num?)?.toInt() ?? 0,
      chillOrders: (data['chill_orders'] as num?)?.toInt() ?? 0,
      totalOrders: (data['total_orders'] as num?)?.toInt() ?? 0,
    );
  }

  static String dayKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  double get stressRatio {
    final measured = stressOrders + chillOrders;
    if (measured <= 0) return 0.5;
    return (stressOrders / measured).clamp(0.0, 1.0).toDouble();
  }

  AgencyMoodLevel get level {
    if (totalOrders < 3) return AgencyMoodLevel.balanced;
    if (stressRatio >= 0.64) return AgencyMoodLevel.highStress;
    if (stressRatio <= 0.36) return AgencyMoodLevel.chill;
    return AgencyMoodLevel.balanced;
  }
}

enum AgencyMoodLevel {
  highStress,
  balanced,
  chill;

  String get title => switch (this) {
    AgencyMoodLevel.highStress => 'الوكالة بتغلي النهارده',
    AgencyMoodLevel.balanced => 'الدنيا متوازنة بالعافية',
    AgencyMoodLevel.chill => 'الوكالة رايقة',
  };

  String get subtitle => switch (this) {
    AgencyMoodLevel.highStress => 'High Stress · دبل إسبريسو وطاقة في الصدارة',
    AgencyMoodLevel.balanced => 'Mixed Mode · نصنا مركز ونصنا بيمثل',
    AgencyMoodLevel.chill => 'Chill Mode · شاي وعصاير والدنيا لطيفة',
  };
}

class FomoWallet {
  const FomoWallet({
    required this.userId,
    required this.balance,
    required this.lifetimeEarned,
  });

  final String userId;
  final int balance;
  final int lifetimeEarned;

  factory FomoWallet.fromFirestore(
    String uid,
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return FomoWallet(
      userId: uid,
      balance: (data['balance'] as num?)?.toInt() ?? 0,
      lifetimeEarned: (data['lifetime_earned'] as num?)?.toInt() ?? 0,
    );
  }
}
