import 'package:cloud_firestore/cloud_firestore.dart';

enum OutsideRunStatus {
  open,
  locked,
  settled,
  cancelled;

  static OutsideRunStatus fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'locked' || 'closed' => OutsideRunStatus.locked,
      'settled' || 'completed' => OutsideRunStatus.settled,
      'cancelled' || 'canceled' => OutsideRunStatus.cancelled,
      _ => OutsideRunStatus.open,
    };
  }

  String get label => switch (this) {
    OutsideRunStatus.open => 'لسه بنطلب',
    OutsideRunStatus.locked => 'الفاتورة اتقفلت',
    OutsideRunStatus.settled => 'الكل دفع',
    OutsideRunStatus.cancelled => 'اتلغت',
  };

  bool get isLive =>
      this == OutsideRunStatus.open || this == OutsideRunStatus.locked;
}

enum OutsideRunPaymentMethod {
  cash,
  instaPay;

  static OutsideRunPaymentMethod fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'instapay' || 'insta_pay' => OutsideRunPaymentMethod.instaPay,
      _ => OutsideRunPaymentMethod.cash,
    };
  }

  String get wireName => switch (this) {
    OutsideRunPaymentMethod.cash => 'cash',
    OutsideRunPaymentMethod.instaPay => 'instapay',
  };

  String get label => switch (this) {
    OutsideRunPaymentMethod.cash => 'كاش',
    OutsideRunPaymentMethod.instaPay => 'InstaPay',
  };
}

class OutsideRun {
  const OutsideRun({
    required this.id,
    required this.restaurantName,
    required this.organizerId,
    required this.organizerName,
    required this.organizerEmail,
    required this.closesAt,
    required this.status,
    required this.participantIds,
    required this.participantCount,
    required this.paidCount,
    required this.deliveryFeeMinor,
    required this.taxMinor,
    required this.discountMinor,
    required this.otherFeesMinor,
    required this.settledSubtotalMinor,
    required this.settledTotalMinor,
    required this.settlementVersion,
    required this.createdAt,
    this.updatedAt,
    this.lockedAt,
    this.settledAt,
    this.cancelledAt,
    this.lastPaymentUserId = '',
    this.lastPaymentActorId = '',
  });

  final String id;
  final String restaurantName;
  final String organizerId;
  final String organizerName;
  final String organizerEmail;
  final DateTime closesAt;
  final OutsideRunStatus status;
  final List<String> participantIds;
  final int participantCount;
  final int paidCount;
  final int deliveryFeeMinor;
  final int taxMinor;
  final int discountMinor;
  final int otherFeesMinor;
  final int settledSubtotalMinor;
  final int settledTotalMinor;
  final int settlementVersion;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lockedAt;
  final DateTime? settledAt;
  final DateTime? cancelledAt;
  final String lastPaymentUserId;
  final String lastPaymentActorId;

  bool isOrganizer(String uid) => organizerId == uid;

  bool isOpenAt(DateTime moment) {
    return status == OutsideRunStatus.open && closesAt.isAfter(moment);
  }

  bool hasJoined(String uid) => participantIds.contains(uid);

  int get sharedAdjustmentsMinor =>
      deliveryFeeMinor + taxMinor + otherFeesMinor - discountMinor;

  factory OutsideRun.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final participantIds = _stringList(data['participant_ids']);
    return OutsideRun(
      id: snapshot.id,
      restaurantName: data['restaurant_name'] as String? ?? 'أوردر برّه',
      organizerId: data['organizer_id'] as String? ?? '',
      organizerName: data['organizer_name'] as String? ?? 'عضو FOMO',
      organizerEmail: data['organizer_email'] as String? ?? '',
      closesAt: _dateFrom(data['closes_at']) ?? DateTime.now(),
      status: OutsideRunStatus.fromWire(data['status']),
      participantIds: List.unmodifiable(participantIds),
      participantCount:
          (data['participant_count'] as num?)?.toInt() ?? participantIds.length,
      paidCount: (data['paid_count'] as num?)?.toInt() ?? 0,
      deliveryFeeMinor: (data['delivery_fee_minor'] as num?)?.toInt() ?? 0,
      taxMinor: (data['tax_minor'] as num?)?.toInt() ?? 0,
      discountMinor: (data['discount_minor'] as num?)?.toInt() ?? 0,
      otherFeesMinor: (data['other_fees_minor'] as num?)?.toInt() ?? 0,
      settledSubtotalMinor:
          (data['settled_subtotal_minor'] as num?)?.toInt() ?? 0,
      settledTotalMinor: (data['settled_total_minor'] as num?)?.toInt() ?? 0,
      settlementVersion: (data['settlement_version'] as num?)?.toInt() ?? 0,
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _dateFrom(data['updated_at']),
      lockedAt: _dateFrom(data['locked_at']),
      settledAt: _dateFrom(data['settled_at']),
      cancelledAt: _dateFrom(data['cancelled_at']),
      lastPaymentUserId: data['last_payment_user_id'] as String? ?? '',
      lastPaymentActorId: data['last_payment_actor_id'] as String? ?? '',
    );
  }
}

class OutsideRunParticipant {
  const OutsideRunParticipant({
    required this.id,
    required this.userId,
    required this.userName,
    required this.orderSummary,
    required this.subtotalMinor,
    required this.paymentMethod,
    required this.isPaid,
    required this.deliveryShareMinor,
    required this.taxShareMinor,
    required this.discountShareMinor,
    required this.otherFeesShareMinor,
    required this.totalMinor,
    required this.settlementVersion,
    required this.createdAt,
    this.updatedAt,
    this.paidAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String orderSummary;
  final int subtotalMinor;
  final OutsideRunPaymentMethod paymentMethod;
  final bool isPaid;
  final int deliveryShareMinor;
  final int taxShareMinor;
  final int discountShareMinor;
  final int otherFeesShareMinor;
  final int totalMinor;
  final int settlementVersion;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? paidAt;

  factory OutsideRunParticipant.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final subtotal = (data['subtotal_minor'] as num?)?.toInt() ?? 0;
    return OutsideRunParticipant(
      id: snapshot.id,
      userId: data['user_id'] as String? ?? snapshot.id,
      userName: data['user_name'] as String? ?? 'FOMO Member',
      orderSummary: data['order_summary'] as String? ?? '',
      subtotalMinor: subtotal,
      paymentMethod: OutsideRunPaymentMethod.fromWire(data['payment_method']),
      isPaid: data['is_paid'] == true,
      deliveryShareMinor: (data['delivery_share_minor'] as num?)?.toInt() ?? 0,
      taxShareMinor: (data['tax_share_minor'] as num?)?.toInt() ?? 0,
      discountShareMinor: (data['discount_share_minor'] as num?)?.toInt() ?? 0,
      otherFeesShareMinor:
          (data['other_fees_share_minor'] as num?)?.toInt() ?? 0,
      totalMinor: (data['total_minor'] as num?)?.toInt() ?? subtotal,
      settlementVersion: (data['settlement_version'] as num?)?.toInt() ?? 0,
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _dateFrom(data['updated_at']),
      paidAt: _dateFrom(data['paid_at']),
    );
  }
}

class OutsideRunCreateDraft {
  const OutsideRunCreateDraft({
    required this.restaurantName,
    required this.closesAt,
  });

  final String restaurantName;
  final DateTime closesAt;
}

class OutsideRunOrderDraft {
  const OutsideRunOrderDraft({
    required this.orderSummary,
    required this.subtotalMinor,
    required this.paymentMethod,
  });

  final String orderSummary;
  final int subtotalMinor;
  final OutsideRunPaymentMethod paymentMethod;
}

class OutsideRunCostsDraft {
  const OutsideRunCostsDraft({
    required this.deliveryFeeMinor,
    required this.taxMinor,
    required this.discountMinor,
    required this.otherFeesMinor,
  });

  final int deliveryFeeMinor;
  final int taxMinor;
  final int discountMinor;
  final int otherFeesMinor;
}

abstract final class OutsideRunMoney {
  /// Parses an EGP text field directly into integer piasters. The parser never
  /// passes through a binary floating-point value, and it rejects fractions
  /// smaller than one piaster rather than silently rounding them.
  static int? parseMinor(String input) {
    var value = input.trim().replaceAll(' ', '');
    if (value.isEmpty) return 0;

    if (value.contains(',') && value.contains('.')) {
      value = value.replaceAll(',', '');
    } else if (value.contains(',')) {
      final pieces = value.split(',');
      final looksDecimal =
          pieces.length == 2 &&
          pieces.last.isNotEmpty &&
          pieces.last.length <= 2;
      value = looksDecimal ? pieces.join('.') : pieces.join();
    }
    if (value.startsWith('.')) value = '0$value';

    final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(value);
    if (match == null) return null;
    final pounds = int.tryParse(match.group(1)!);
    if (pounds == null) return null;
    final fraction = (match.group(2) ?? '').padRight(2, '0');
    final piasters = fraction.isEmpty ? 0 : int.parse(fraction);
    return (pounds * 100) + piasters;
  }
}

class OutsideRunSettlementInput {
  const OutsideRunSettlementInput({
    required this.userId,
    required this.subtotalMinor,
  });

  final String userId;
  final int subtotalMinor;
}

class OutsideRunSettlementShare {
  const OutsideRunSettlementShare({
    required this.userId,
    required this.subtotalMinor,
    required this.deliveryShareMinor,
    required this.taxShareMinor,
    required this.discountShareMinor,
    required this.otherFeesShareMinor,
    required this.totalMinor,
  });

  final String userId;
  final int subtotalMinor;
  final int deliveryShareMinor;
  final int taxShareMinor;
  final int discountShareMinor;
  final int otherFeesShareMinor;
  final int totalMinor;
}

/// Splits every shared amount proportionally while keeping the invoice exact
/// down to the final piaster. Remainder piasters are assigned deterministically
/// by mathematical remainder, then user ID, so every client reaches the same
/// result.
abstract final class OutsideRunSettlement {
  static List<OutsideRunSettlementShare> calculate({
    required List<OutsideRunSettlementInput> participants,
    required int deliveryFeeMinor,
    required int taxMinor,
    required int discountMinor,
    required int otherFeesMinor,
  }) {
    if (participants.isEmpty) {
      throw ArgumentError('At least one participant is required.');
    }
    final ids = participants.map((participant) => participant.userId).toSet();
    if (ids.length != participants.length || ids.any((id) => id.isEmpty)) {
      throw ArgumentError('Participant IDs must be unique and non-empty.');
    }
    if (participants.any((participant) => participant.subtotalMinor <= 0)) {
      throw ArgumentError('Every participant needs a positive subtotal.');
    }
    final money = [deliveryFeeMinor, taxMinor, discountMinor, otherFeesMinor];
    if (money.any((amount) => amount < 0)) {
      throw ArgumentError('Shared amounts cannot be negative.');
    }

    final weights = participants
        .map((participant) => participant.subtotalMinor)
        .toList(growable: false);
    final keys = participants
        .map((participant) => participant.userId)
        .toList(growable: false);
    final delivery = _allocate(deliveryFeeMinor, weights, keys);
    final tax = _allocate(taxMinor, weights, keys);
    final otherFees = _allocate(otherFeesMinor, weights, keys);
    final gross = <int>[
      for (var index = 0; index < participants.length; index++)
        participants[index].subtotalMinor +
            delivery[index] +
            tax[index] +
            otherFees[index],
    ];
    final grossTotal = gross.fold<int>(0, (total, value) => total + value);
    if (discountMinor > grossTotal) {
      throw ArgumentError('Discount cannot exceed the complete invoice.');
    }
    final discount = _allocate(discountMinor, gross, keys);

    final result = <OutsideRunSettlementShare>[
      for (var index = 0; index < participants.length; index++)
        OutsideRunSettlementShare(
          userId: participants[index].userId,
          subtotalMinor: participants[index].subtotalMinor,
          deliveryShareMinor: delivery[index],
          taxShareMinor: tax[index],
          discountShareMinor: discount[index],
          otherFeesShareMinor: otherFees[index],
          totalMinor: gross[index] - discount[index],
        ),
    ];

    final expected = grossTotal - discountMinor;
    final actual = result.fold<int>(
      0,
      (total, share) => total + share.totalMinor,
    );
    if (actual != expected) {
      throw StateError('Settlement did not reconcile to the invoice total.');
    }
    return List.unmodifiable(result);
  }

  static List<int> _allocate(
    int amount,
    List<int> weights,
    List<String> stableKeys,
  ) {
    if (amount == 0) return List<int>.filled(weights.length, 0);
    final totalWeight = weights.fold<int>(0, (total, value) => total + value);
    if (totalWeight <= 0) {
      throw ArgumentError('Allocation weights must be positive.');
    }

    final allocated = <int>[];
    final remainders = <int>[];
    var allocatedTotal = 0;
    for (final weight in weights) {
      final product = amount * weight;
      final base = product ~/ totalWeight;
      allocated.add(base);
      remainders.add(product.remainder(totalWeight));
      allocatedTotal += base;
    }

    final ranked = List<int>.generate(weights.length, (index) => index)
      ..sort((a, b) {
        final remainderOrder = remainders[b].compareTo(remainders[a]);
        if (remainderOrder != 0) return remainderOrder;
        return stableKeys[a].compareTo(stableKeys[b]);
      });
    final remaining = amount - allocatedTotal;
    for (var index = 0; index < remaining; index++) {
      allocated[ranked[index]] += 1;
    }
    return allocated;
  }
}

DateTime? _dateFrom(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

List<String> _stringList(Object? value) {
  if (value is! Iterable) return const <String>[];
  return value.map((item) => item.toString()).toList(growable: false);
}
