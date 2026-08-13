import 'package:cloud_firestore/cloud_firestore.dart';

import '../fuel/fuel_models.dart';

enum OrderStatus {
  pending,
  preparing,
  onTheWay,
  served,
  cancelled;

  static OrderStatus fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'preparing' => OrderStatus.preparing,
      'on_the_way' || 'ontheway' => OrderStatus.onTheWay,
      'served' || 'done' => OrderStatus.served,
      'cancelled' || 'canceled' => OrderStatus.cancelled,
      _ => OrderStatus.pending,
    };
  }

  String get wireName => switch (this) {
    OrderStatus.onTheWay => 'on_the_way',
    _ => name,
  };

  String get label => switch (this) {
    OrderStatus.pending => 'استلمناه',
    OrderStatus.preparing => 'بيتجهز',
    OrderStatus.onTheWay => 'جايلك',
    OrderStatus.served => 'وصل',
    OrderStatus.cancelled => 'اتلغى',
  };

  String? get nextAction => switch (this) {
    OrderStatus.pending => 'ابدأ التحضير',
    OrderStatus.preparing => 'طلّعه في السكة',
    OrderStatus.onTheWay => 'علّم إنه وصل',
    OrderStatus.served || OrderStatus.cancelled => null,
  };

  OrderStatus? get next => switch (this) {
    OrderStatus.pending => OrderStatus.preparing,
    OrderStatus.preparing => OrderStatus.onTheWay,
    OrderStatus.onTheWay => OrderStatus.served,
    OrderStatus.served || OrderStatus.cancelled => null,
  };

  bool get isActive =>
      this != OrderStatus.served && this != OrderStatus.cancelled;
}

enum OrderPriority {
  standard,
  scheduled,
  boosted,
  emergency,
  vip;

  static OrderPriority fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'vip' => OrderPriority.vip,
      'emergency' => OrderPriority.emergency,
      'boosted' || 'coin_boost' => OrderPriority.boosted,
      'scheduled' || 'meeting' => OrderPriority.scheduled,
      _ => OrderPriority.standard,
    };
  }

  int get sortWeight => switch (this) {
    OrderPriority.vip => 0,
    OrderPriority.emergency => 1,
    OrderPriority.scheduled || OrderPriority.boosted => 2,
    OrderPriority.standard => 3,
  };

  /// Live queue order keeps a paid coin boost ahead of reservations while
  /// preserving the non-negotiable VIP and real-emergency lanes.
  int get queueWeight => switch (this) {
    OrderPriority.vip => 0,
    OrderPriority.emergency => 1,
    OrderPriority.boosted => 2,
    OrderPriority.scheduled => 3,
    OrderPriority.standard => 4,
  };

  String get label => switch (this) {
    OrderPriority.vip => 'VIP جولد',
    OrderPriority.emergency => 'مستعجل بجد',
    OrderPriority.boosted => 'رشوة 50 كوين',
    OrderPriority.scheduled => 'على معاد',
    OrderPriority.standard => 'عادي',
  };
}

class PantryOrder {
  const PantryOrder({
    required this.id,
    required this.items,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.status,
    required this.priority,
    required this.createdAt,
    this.updatedAt,
    this.desk,
    this.mood,
    this.scheduledFor,
    this.confirmedPresent = false,
    this.emergencyReason,
    this.handledBy,
    this.source = 'employee_app',
    this.queueLane = 'standard',
    this.guestSessionId,
    this.guestName,
    this.guestLanguage,
    this.guestCount,
    this.allergies,
    this.room,
    this.serviceProtocol,
    this.packageProtocol,
    this.isVip = false,
    this.boardroom = false,
    this.deepFocus = false,
    this.noKnock = false,
    this.leaveQuietly = false,
    this.boostId,
    this.boostSenderId,
    this.boostSenderName,
    this.boostPreset,
    this.songRequest = '',
    this.coinsSpent = 0,
  });

  final String id;
  final List<FuelOrderLine> items;
  final String userId;
  final String userName;
  final String userEmail;
  final String? desk;
  final OrderStatus status;
  final OrderPriority priority;
  final FuelMood? mood;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? scheduledFor;
  final bool confirmedPresent;
  final String? emergencyReason;
  final String? handledBy;
  final String source;
  final String queueLane;
  final String? guestSessionId;
  final String? guestName;
  final String? guestLanguage;
  final int? guestCount;
  final String? allergies;
  final String? room;
  final String? serviceProtocol;
  final String? packageProtocol;
  final bool isVip;
  final bool boardroom;
  final bool deepFocus;
  final bool noKnock;
  final bool leaveQuietly;
  final String? boostId;
  final String? boostSenderId;
  final String? boostSenderName;
  final String? boostPreset;
  final String songRequest;
  final int coinsSpent;

  bool get isHospitality => source == 'hospitality_app' || source == 'guest_qr';
  bool get isCultureBoost => source == 'culture_boost';
  bool get isCelebration => queueLane == 'celebration';

  int get totalQuantity =>
      items.fold(0, (total, item) => total + item.quantity);

  String get itemName {
    if (items.isEmpty) return 'صنف مش معروف';
    if (items.length == 1) return items.first.itemName;
    return '${items.first.itemName} +${items.length - 1}';
  }

  String get shortSummary =>
      items.map((line) => '${line.quantity}× ${line.itemName}').join(' · ');

  factory PantryOrder.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final rawItems = data['items'];
    final email = data['user_email'] as String? ?? '';
    final items = <FuelOrderLine>[];

    if (rawItems is Iterable) {
      for (final rawItem in rawItems) {
        if (rawItem is Map) {
          items.add(FuelOrderLine.fromMap(Map<String, dynamic>.from(rawItem)));
        }
      }
    }

    if (items.isEmpty && data['item_name'] != null) {
      items.add(
        FuelOrderLine(
          itemId: data['item_id'] as String? ?? 'legacy_item',
          itemName: data['item_name'] as String? ?? 'صنف مش معروف',
          imageAsset: '',
        ),
      );
    }

    return PantryOrder(
      id: snapshot.id,
      items: List.unmodifiable(items),
      userId: data['user_id'] as String? ?? '',
      userName:
          data['user_name'] as String? ??
          (email.isEmpty ? 'عضو FOMO' : email.split('@').first),
      userEmail: email,
      desk: (data['desk'] as String?)?.trim(),
      status: OrderStatus.fromWire(data['status']),
      priority: OrderPriority.fromWire(data['priority']),
      mood: FuelMood.fromWire(data['mood']),
      createdAt:
          _dateFrom(data['created_at'] ?? data['timestamp']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _dateFrom(data['updated_at']),
      scheduledFor: _dateFrom(data['scheduled_for']),
      confirmedPresent: data['confirmed_present'] == true,
      emergencyReason: data['emergency_reason'] as String?,
      handledBy: data['handled_by'] as String?,
      source: data['source'] as String? ?? 'employee_app',
      queueLane: data['queue_lane'] as String? ?? 'standard',
      guestSessionId: data['guest_session_id'] as String?,
      guestName: data['guest_name'] as String?,
      guestLanguage: data['guest_language'] as String?,
      guestCount: (data['guest_count'] as num?)?.toInt(),
      allergies: data['allergies'] as String?,
      room: data['room'] as String?,
      serviceProtocol: data['service_protocol'] as String?,
      packageProtocol: data['package_protocol'] as String?,
      isVip: data['vip'] == true,
      boardroom: data['boardroom'] == true,
      deepFocus: data['deep_focus'] == true,
      noKnock: data['no_knock'] == true,
      leaveQuietly: data['leave_quietly'] == true,
      boostId: data['boost_id'] as String?,
      boostSenderId: data['boost_sender_id'] as String?,
      boostSenderName: data['boost_sender_name'] as String?,
      boostPreset: data['boost_preset'] as String?,
      songRequest: (data['song_request'] as String? ?? '').trim(),
      coinsSpent: (data['coins_spent'] as num?)?.toInt() ?? 0,
    );
  }
}

DateTime? _dateFrom(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
