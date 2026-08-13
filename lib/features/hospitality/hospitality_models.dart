import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../fuel/fuel_models.dart';

enum GuestLanguage {
  english,
  arabic,
  french;

  static GuestLanguage fromWire(Object? value) {
    return GuestLanguage.values.firstWhere(
      (language) => language.name == value?.toString().toLowerCase(),
      orElse: () => GuestLanguage.english,
    );
  }

  String get label => switch (this) {
    GuestLanguage.english => 'إنجليزي',
    GuestLanguage.arabic => 'عربي',
    GuestLanguage.french => 'فرنساوي',
  };

  String get shortLabel => switch (this) {
    GuestLanguage.english => 'EN',
    GuestLanguage.arabic => 'AR',
    GuestLanguage.french => 'FR',
  };
}

enum GuestSessionStatus {
  scheduled,
  checkedIn,
  completed,
  cancelled;

  static GuestSessionStatus fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'checked_in' || 'checkedin' => GuestSessionStatus.checkedIn,
      'completed' || 'closed' => GuestSessionStatus.completed,
      'cancelled' || 'canceled' => GuestSessionStatus.cancelled,
      _ => GuestSessionStatus.scheduled,
    };
  }

  String get wireName => switch (this) {
    GuestSessionStatus.checkedIn => 'checked_in',
    _ => name,
  };

  String get label => switch (this) {
    GuestSessionStatus.scheduled => 'جاي في معاده',
    GuestSessionStatus.checkedIn => 'وصل عندنا',
    GuestSessionStatus.completed => 'الزيارة خلصت',
    GuestSessionStatus.cancelled => 'اتلغت',
  };

  bool get isActive =>
      this == GuestSessionStatus.scheduled ||
      this == GuestSessionStatus.checkedIn;
}

enum HospitalityProtocol {
  welcome,
  boardroom,
  onboarding,
  pitchWin,
  deepFocus,
  refill,
  celebration;

  static HospitalityProtocol fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'boardroom' => HospitalityProtocol.boardroom,
      'onboarding' => HospitalityProtocol.onboarding,
      'pitch_win' || 'pitchwin' => HospitalityProtocol.pitchWin,
      'deep_focus' || 'deepfocus' => HospitalityProtocol.deepFocus,
      'refill' => HospitalityProtocol.refill,
      'celebration' => HospitalityProtocol.celebration,
      _ => HospitalityProtocol.welcome,
    };
  }

  String get wireName => switch (this) {
    HospitalityProtocol.pitchWin => 'pitch_win',
    HospitalityProtocol.deepFocus => 'deep_focus',
    _ => name,
  };

  String get label => switch (this) {
    HospitalityProtocol.welcome => 'ترحيب على أصوله',
    HospitalityProtocol.boardroom => 'Boardroom بريميوم',
    HospitalityProtocol.onboarding => 'أول يوم منوّر',
    HospitalityProtocol.pitchWin => 'الـPitch كسب',
    HospitalityProtocol.deepFocus => 'تركيز عميق',
    HospitalityProtocol.refill => 'زوّد تاني',
    HospitalityProtocol.celebration => 'احتفال رسمي',
  };

  String get helper => switch (this) {
    HospitalityProtocol.welcome => 'مياه ساقعة وترحيب يفتح النفس من أول دقيقة.',
    HospitalityProtocol.boardroom =>
      'قهوة ومياه وسناك هادي للأوضة من غير دوشة.',
    HospitalityProtocol.onboarding =>
      'ترحيب دافي لأول يوم للكلاينت أو الزميل الجديد.',
    HospitalityProtocol.pitchWin =>
      'الأوضة عدّت الـPitch؛ خلّي المكسب يبقى رسمي.',
    HospitalityProtocol.deepFocus =>
      'من غير خبط ولا مقاطعة؛ سيب كل حاجة وامشي بهدوء.',
    HospitalityProtocol.refill =>
      'كرّر نفس باكدج الأوضة من غير ما تبدأ الزيارة من أول وجديد.',
    HospitalityProtocol.celebration =>
      'سكة احتفال لوحدها عشان الطلبات اليومية ما تتعطلش.',
  };

  IconData get icon => switch (this) {
    HospitalityProtocol.welcome => Icons.waving_hand_rounded,
    HospitalityProtocol.boardroom => Icons.meeting_room_rounded,
    HospitalityProtocol.onboarding => Icons.badge_rounded,
    HospitalityProtocol.pitchWin => Icons.emoji_events_rounded,
    HospitalityProtocol.deepFocus => Icons.do_not_disturb_on_rounded,
    HospitalityProtocol.refill => Icons.autorenew_rounded,
    HospitalityProtocol.celebration => Icons.celebration_rounded,
  };

  Color get accent => switch (this) {
    HospitalityProtocol.welcome => AppColors.blue,
    HospitalityProtocol.boardroom => AppColors.gold,
    HospitalityProtocol.onboarding => AppColors.magenta,
    HospitalityProtocol.pitchWin => AppColors.gold,
    HospitalityProtocol.deepFocus => AppColors.blue,
    HospitalityProtocol.refill => AppColors.magenta,
    HospitalityProtocol.celebration => AppColors.gold,
  };

  String get imageAsset => switch (this) {
    HospitalityProtocol.welcome =>
      'assets/images/experience/shortcut_host_guest.webp',
    HospitalityProtocol.boardroom =>
      'assets/images/experience/protocol_boardroom.webp',
    HospitalityProtocol.onboarding =>
      'assets/images/experience/protocol_onboarding.webp',
    HospitalityProtocol.pitchWin || HospitalityProtocol.celebration =>
      'assets/images/experience/protocol_pitch_win.webp',
    HospitalityProtocol.deepFocus =>
      'assets/images/experience/protocol_deep_focus.webp',
    HospitalityProtocol.refill =>
      'assets/images/experience/shortcut_full_menu.webp',
  };

  bool get isSelectable =>
      this != HospitalityProtocol.refill &&
      this != HospitalityProtocol.celebration;
}

class HospitalityDraft {
  const HospitalityDraft({
    required this.guestName,
    required this.language,
    required this.room,
    required this.guestCount,
    required this.protocol,
    required this.isVip,
    required this.boardroom,
    required this.deepFocus,
    required this.noKnock,
    required this.leaveQuietly,
    this.allergies = '',
    this.scheduledFor,
  });

  final String guestName;
  final GuestLanguage language;
  final String room;
  final int guestCount;
  final HospitalityProtocol protocol;
  final bool isVip;
  final bool boardroom;
  final bool deepFocus;
  final bool noKnock;
  final bool leaveQuietly;
  final String allergies;
  final DateTime? scheduledFor;
}

class HospitalityRoom {
  const HospitalityRoom({
    required this.id,
    required this.name,
    required this.sortOrder,
    this.isBoardroom = false,
    this.isActive = true,
  });

  final String id;
  final String name;
  final int sortOrder;
  final bool isBoardroom;
  final bool isActive;

  factory HospitalityRoom.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return HospitalityRoom(
      id: snapshot.id,
      name: data['name'] as String? ?? snapshot.id,
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 999,
      isBoardroom: data['is_boardroom'] == true,
      isActive: data['is_active'] != false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'sort_order': sortOrder,
      'is_boardroom': isBoardroom,
      'is_active': isActive,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}

abstract final class HospitalityRooms {
  static const defaults = <HospitalityRoom>[
    HospitalityRoom(
      id: 'reception_lounge',
      name: 'Reception Lounge',
      sortOrder: 10,
    ),
    HospitalityRoom(
      id: 'main_boardroom',
      name: 'Main Boardroom',
      sortOrder: 20,
      isBoardroom: true,
    ),
    HospitalityRoom(id: 'strategy_room', name: 'Strategy Room', sortOrder: 30),
    HospitalityRoom(id: 'studio_a', name: 'Studio A', sortOrder: 40),
    HospitalityRoom(id: 'studio_b', name: 'Studio B', sortOrder: 50),
    HospitalityRoom(id: 'ceo_office', name: 'CEO Office', sortOrder: 60),
  ];
}

class GuestSession {
  const GuestSession({
    required this.id,
    required this.hostUid,
    required this.hostName,
    required this.hostEmail,
    required this.guestName,
    required this.language,
    required this.room,
    required this.guestCount,
    required this.protocol,
    required this.status,
    required this.accessCode,
    required this.expiresAt,
    required this.createdAt,
    required this.isVip,
    required this.boardroom,
    required this.deepFocus,
    required this.noKnock,
    required this.leaveQuietly,
    this.allergies = '',
    this.initialOrderId = '',
    this.scheduledFor,
    this.updatedAt,
    this.handledBy,
  });

  final String id;
  final String hostUid;
  final String hostName;
  final String hostEmail;
  final String guestName;
  final GuestLanguage language;
  final String room;
  final int guestCount;
  final HospitalityProtocol protocol;
  final GuestSessionStatus status;
  final String accessCode;
  final DateTime expiresAt;
  final DateTime createdAt;
  final DateTime? scheduledFor;
  final DateTime? updatedAt;
  final bool isVip;
  final bool boardroom;
  final bool deepFocus;
  final bool noKnock;
  final bool leaveQuietly;
  final String allergies;
  final String initialOrderId;
  final String? handledBy;

  bool get isActive => status.isActive && expiresAt.isAfter(DateTime.now());

  factory GuestSession.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return GuestSession(
      id: snapshot.id,
      hostUid: data['host_uid'] as String? ?? '',
      hostName: data['host_name'] as String? ?? 'FOMO Host',
      hostEmail: data['host_email'] as String? ?? '',
      guestName: data['guest_name'] as String? ?? 'Guest',
      language: GuestLanguage.fromWire(data['guest_language']),
      room: data['room'] as String? ?? 'Reception',
      guestCount: ((data['guest_count'] as num?)?.toInt() ?? 1)
          .clamp(1, 10)
          .toInt(),
      protocol: HospitalityProtocol.fromWire(data['service_protocol']),
      status: GuestSessionStatus.fromWire(data['status']),
      accessCode: data['access_code'] as String? ?? '',
      expiresAt: _dateFrom(data['expires_at']) ?? DateTime.now(),
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      scheduledFor: _dateFrom(data['scheduled_for']),
      updatedAt: _dateFrom(data['updated_at']),
      isVip: data['vip'] == true,
      boardroom: data['boardroom'] == true,
      deepFocus: data['deep_focus'] == true,
      noKnock: data['no_knock'] == true,
      leaveQuietly: data['leave_quietly'] == true,
      allergies: data['allergies'] as String? ?? '',
      initialOrderId: data['initial_order_id'] as String? ?? '',
      handledBy: data['handled_by'] as String?,
    );
  }

  GuestSession copyWith({GuestSessionStatus? status, String? handledBy}) {
    return GuestSession(
      id: id,
      hostUid: hostUid,
      hostName: hostName,
      hostEmail: hostEmail,
      guestName: guestName,
      language: language,
      room: room,
      guestCount: guestCount,
      protocol: protocol,
      status: status ?? this.status,
      accessCode: accessCode,
      expiresAt: expiresAt,
      createdAt: createdAt,
      scheduledFor: scheduledFor,
      updatedAt: updatedAt,
      isVip: isVip,
      boardroom: boardroom,
      deepFocus: deepFocus,
      noKnock: noKnock,
      leaveQuietly: leaveQuietly,
      allergies: allergies,
      initialOrderId: initialOrderId,
      handledBy: handledBy ?? this.handledBy,
    );
  }
}

abstract final class HospitalityPackages {
  static List<String> requiredItemIds(HospitalityProtocol protocol) {
    return switch (protocol) {
      HospitalityProtocol.welcome => const ['still_water'],
      HospitalityProtocol.boardroom => const [
        'sparkling_water',
        'cappuccino',
        'chocolate_biscuits',
      ],
      HospitalityProtocol.onboarding => const [
        'latte',
        'still_water',
        'chocolate_biscuits',
      ],
      HospitalityProtocol.pitchWin || HospitalityProtocol.celebration => const [
        'golden_hour',
        'sparkling_water',
        'chocolate_biscuits',
      ],
      HospitalityProtocol.deepFocus => const ['black_tea', 'still_water'],
      HospitalityProtocol.refill => const ['still_water'],
    };
  }

  static List<FuelOrderLine> buildItems({
    required HospitalityProtocol protocol,
    required List<FuelCatalogItem> catalog,
    required int guestCount,
    bool refill = false,
  }) {
    final byId = {for (final item in catalog) item.id: item};
    final quantity = guestCount.clamp(1, 10).toInt();
    final note = refill
        ? 'Guest refill · ${protocol.label}'
        : 'Hospitality · ${protocol.label}';

    final lines = <FuelOrderLine>[];
    for (final id in requiredItemIds(protocol)) {
      final item = byId[id];
      if (item == null) continue;
      lines.add(
        FuelOrderLine(
          itemId: item.id,
          itemName: item.name,
          imageAsset: item.imageAsset,
          quantity: quantity,
          size: item.defaultSize,
          variant: item.defaultVariant,
          sugar: item.defaultSugar,
          milk: item.defaultMilk,
          temperature: item.defaultTemperature,
          note: note,
        ),
      );
    }
    return lines;
  }

  static bool isAvailable({
    required HospitalityProtocol protocol,
    required List<FuelCatalogItem> catalog,
    required Map<String, bool> stock,
  }) {
    final byId = {for (final item in catalog) item.id: item};
    return requiredItemIds(
      protocol,
    ).every((id) => byId[id]?.isAvailable(stock) == true);
  }
}

DateTime? _dateFrom(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
