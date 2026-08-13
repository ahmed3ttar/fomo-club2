import 'package:cloud_firestore/cloud_firestore.dart';

import '../orders/order_models.dart';

enum CultureBoostPreset {
  kindness,
  makeLogoBigger,
  meetingCouldBeEmail,
  fourFiftyNineBribe,
  brainstormingBsMode,
  creativeSos;

  static CultureBoostPreset fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'make_the_logo_bigger' => CultureBoostPreset.makeLogoBigger,
      'meeting_could_be_an_email' => CultureBoostPreset.meetingCouldBeEmail,
      '4_59_pm_bribe' => CultureBoostPreset.fourFiftyNineBribe,
      'brainstorming_bs_mode' => CultureBoostPreset.brainstormingBsMode,
      'creative_sos' => CultureBoostPreset.creativeSos,
      _ => CultureBoostPreset.kindness,
    };
  }

  String get wireName => switch (this) {
    CultureBoostPreset.kindness => 'kindness',
    CultureBoostPreset.makeLogoBigger => 'make_the_logo_bigger',
    CultureBoostPreset.meetingCouldBeEmail => 'meeting_could_be_an_email',
    CultureBoostPreset.fourFiftyNineBribe => '4_59_pm_bribe',
    CultureBoostPreset.brainstormingBsMode => 'brainstorming_bs_mode',
    CultureBoostPreset.creativeSos => 'creative_sos',
  };

  String get label => switch (this) {
    CultureBoostPreset.kindness => 'من غير مناسبة',
    CultureBoostPreset.makeLogoBigger => 'كبّر اللوجو شوية كمان',
    CultureBoostPreset.meetingCouldBeEmail => 'الاجتماع اللي كان ينفع إيميل',
    CultureBoostPreset.fourFiftyNineBribe => 'رشوة الساعة 4:59',
    CultureBoostPreset.brainstormingBsMode => 'مود العصف الذهني جدًا جدًا',
    CultureBoostPreset.creativeSos => 'استغاثة كريتيف',
  };

  String get helper => switch (this) {
    CultureBoostPreset.kindness =>
      'كده لله وللوِرك فلو… عشان اليوم يعدّي ألطف.',
    CultureBoostPreset.makeLogoBigger =>
      'نجاة جماعية بعد فيدباك قرر يتخانق مع قوانين الهندسة.',
    CultureBoostPreset.meetingCouldBeEmail =>
      'تعويض بسيط عن ساعة ضاعت وكان ممكن تبقى سطرين.',
    CultureBoostPreset.fourFiftyNineBribe =>
      'عربون سلام بعد «تعديل صغير» جه قبل ما نقفل بدقيقة.',
    CultureBoostPreset.brainstormingBsMode =>
      'عصير للأفكار اللي كانت جامدة أوي على السبورة وبس.',
    CultureBoostPreset.creativeSos =>
      'استغاثة كريتيف للهزار—لا صفارة إنذار ولا نطّ للدور.',
  };

  String? get recommendedItemId => switch (this) {
    CultureBoostPreset.kindness => null,
    CultureBoostPreset.makeLogoBigger => 'deadline_defender',
    CultureBoostPreset.meetingCouldBeEmail => 'mint_tea',
    CultureBoostPreset.fourFiftyNineBribe => 'golden_hour',
    CultureBoostPreset.brainstormingBsMode => 'purple_rush',
    CultureBoostPreset.creativeSos => 'hot_chocolate',
  };
}

enum CultureProtocol {
  solo,
  social,
  midnight,
  teamBundle;

  static CultureProtocol fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'social' => CultureProtocol.social,
      'midnight' => CultureProtocol.midnight,
      'team_bundle' => CultureProtocol.teamBundle,
      _ => CultureProtocol.solo,
    };
  }

  String get wireName => switch (this) {
    CultureProtocol.solo => 'solo',
    CultureProtocol.social => 'social',
    CultureProtocol.midnight => 'midnight',
    CultureProtocol.teamBundle => 'team_bundle',
  };

  String get label => switch (this) {
    CultureProtocol.solo => 'دفعة لزميل واحد',
    CultureProtocol.social => 'بريك جماعي',
    CultureProtocol.midnight => 'لسه سهرانين؟',
    CultureProtocol.teamBundle => 'باكدج التيم',
  };

  String get helper => switch (this) {
    CultureProtocol.solo => 'حاجة لطيفة لشخص واحد، من غير Speech ولا تصفيق.',
    CultureProtocol.social => 'من شخصين لحد 8… والباقي يشم الريحة عادي.',
    CultureProtocol.midnight =>
      'للناس اللي لسه فاتحة اللابتوب؛ تقدير مش تشجيع للأوفر تايم.',
    CultureProtocol.teamBundle =>
      'حاجة صغيرة للتيم من غير ما نحول اللُطف لـKPI جديد.',
  };
}

enum CultureBoostStatus {
  sent,
  redeemed,
  declined;

  static CultureBoostStatus fromWire(Object? value) {
    return switch (value?.toString().toLowerCase()) {
      'redeemed' => CultureBoostStatus.redeemed,
      'declined' => CultureBoostStatus.declined,
      _ => CultureBoostStatus.sent,
    };
  }

  String get label => switch (this) {
    CultureBoostStatus.sent => 'مستنيك',
    CultureBoostStatus.redeemed => 'اتقبل',
    CultureBoostStatus.declined => 'اتعدّى بلطف',
  };
}

class CultureMember {
  const CultureMember({required this.id, required this.displayName});

  final String id;
  final String displayName;

  factory CultureMember.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return CultureMember(
      id: snapshot.id,
      displayName: (data['display_name'] as String? ?? 'عضو FOMO').trim(),
    );
  }
}

class CultureBoost {
  const CultureBoost({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.recipientId,
    required this.recipientName,
    required this.itemId,
    required this.itemName,
    required this.imageAsset,
    required this.message,
    required this.preset,
    required this.protocol,
    required this.status,
    required this.isSecret,
    required this.bundleId,
    required this.createdAt,
    required this.expiresAt,
    this.updatedAt,
    this.redeemedAt,
    this.declinedAt,
    this.orderId = '',
  });

  final String id;
  final String senderId;
  final String senderName;
  final String recipientId;
  final String recipientName;
  final String itemId;
  final String itemName;
  final String imageAsset;
  final String message;
  final CultureBoostPreset preset;
  final CultureProtocol protocol;
  final CultureBoostStatus status;
  final bool isSecret;
  final String bundleId;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? updatedAt;
  final DateTime? redeemedAt;
  final DateTime? declinedAt;
  final String orderId;

  factory CultureBoost.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return CultureBoost(
      id: snapshot.id,
      senderId: data['sender_id'] as String? ?? '',
      senderName: data['sender_name'] as String? ?? 'عضو FOMO',
      recipientId: data['recipient_id'] as String? ?? '',
      recipientName: data['recipient_name'] as String? ?? 'عضو FOMO',
      itemId: data['item_id'] as String? ?? '',
      itemName: data['item_name'] as String? ?? 'مفاجأة',
      imageAsset: data['image_asset'] as String? ?? '',
      message: data['message'] as String? ?? '',
      preset: CultureBoostPreset.fromWire(data['preset']),
      protocol: CultureProtocol.fromWire(data['protocol']),
      status: CultureBoostStatus.fromWire(data['status']),
      isSecret: data['is_secret'] == true,
      bundleId: data['bundle_id'] as String? ?? '',
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      expiresAt:
          _dateFrom(data['expires_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _dateFrom(data['updated_at']),
      redeemedAt: _dateFrom(data['redeemed_at']),
      declinedAt: _dateFrom(data['declined_at']),
      orderId: data['order_id'] as String? ?? '',
    );
  }

  bool get isExpired =>
      status == CultureBoostStatus.sent && DateTime.now().isAfter(expiresAt);

  bool isIncomingFor(String userId) => recipientId == userId;

  bool isOutgoingFor(String userId) => senderId == userId;

  String senderLabelFor(String viewerId) {
    if (isSecret &&
        viewerId == recipientId &&
        status == CultureBoostStatus.sent) {
      return 'زميل سري';
    }
    return senderName.toUpperCase();
  }
}

enum CultureWishCategory {
  pantry,
  culture,
  comfort,
  wildcard;

  static CultureWishCategory fromWire(Object? value) {
    return CultureWishCategory.values.firstWhere(
      (category) => category.name == value?.toString().toLowerCase(),
      orElse: () => CultureWishCategory.wildcard,
    );
  }

  String get label => switch (this) {
    CultureWishCategory.pantry => 'البانتري',
    CultureWishCategory.culture => 'الثقافة',
    CultureWishCategory.comfort => 'راحة المكتب',
    CultureWishCategory.wildcard => 'فكرة مجنونة',
  };
}

enum CultureWishlistStatus {
  open,
  archived;

  static CultureWishlistStatus fromWire(Object? value) {
    return value?.toString().toLowerCase() == 'archived'
        ? CultureWishlistStatus.archived
        : CultureWishlistStatus.open;
  }
}

class CultureWishlistIdea {
  const CultureWishlistIdea({
    required this.id,
    required this.title,
    required this.note,
    required this.category,
    required this.creatorId,
    required this.creatorName,
    required this.status,
    required this.voterIds,
    required this.createdAt,
    this.updatedAt,
    this.archivedAt,
  });

  final String id;
  final String title;
  final String note;
  final CultureWishCategory category;
  final String creatorId;
  final String creatorName;
  final CultureWishlistStatus status;
  final List<String> voterIds;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? archivedAt;

  int get voteCount => voterIds.length;

  bool hasVoteFrom(String userId) => voterIds.contains(userId);

  factory CultureWishlistIdea.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return CultureWishlistIdea(
      id: snapshot.id,
      title: data['title'] as String? ?? 'فكرة من غير عنوان',
      note: data['note'] as String? ?? '',
      category: CultureWishCategory.fromWire(data['category']),
      creatorId: data['creator_id'] as String? ?? '',
      creatorName: data['creator_name'] as String? ?? 'عضو FOMO',
      status: CultureWishlistStatus.fromWire(data['status']),
      voterIds: _stringList(data['voter_ids']),
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _dateFrom(data['updated_at']),
      archivedAt: _dateFrom(data['archived_at']),
    );
  }
}

class CulturePoll {
  const CulturePoll({
    required this.id,
    required this.dayKey,
    required this.question,
    required this.optionIds,
    required this.optionLabels,
    required this.status,
    required this.createdBy,
    required this.closesAt,
    required this.createdAt,
  });

  final String id;
  final String dayKey;
  final String question;
  final List<String> optionIds;
  final Map<String, String> optionLabels;
  final String status;
  final String createdBy;
  final DateTime closesAt;
  final DateTime createdAt;

  bool get isOpen => status == 'open' && DateTime.now().isBefore(closesAt);

  String optionLabel(String optionId) =>
      optionLabels[optionId] ?? 'اختيار غير معروف';

  factory CulturePoll.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final rawLabels = data['option_labels'];
    return CulturePoll(
      id: snapshot.id,
      dayKey: data['day_key'] as String? ?? snapshot.id,
      question: data['question'] as String? ?? 'اختار أقل اختيار فيه فوضى.',
      optionIds: _stringList(data['option_ids']),
      optionLabels: rawLabels is Map
          ? rawLabels.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            )
          : const <String, String>{},
      status: data['status'] as String? ?? 'open',
      createdBy: data['created_by'] as String? ?? '',
      closesAt:
          _dateFrom(data['closes_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class CulturePollVote {
  const CulturePollVote({
    required this.userId,
    required this.optionId,
    required this.updatedAt,
  });

  final String userId;
  final String optionId;
  final DateTime updatedAt;

  factory CulturePollVote.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return CulturePollVote(
      userId: data['user_id'] as String? ?? snapshot.id,
      optionId: data['option_id'] as String? ?? '',
      updatedAt:
          _dateFrom(data['updated_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class DailyPollTemplate {
  const DailyPollTemplate({required this.question, required this.options});

  final String question;
  final List<String> options;

  static const presets = <DailyPollTemplate>[
    DailyPollTemplate(
      question: 'إيه اللي ينقذ مود الوكالة النهارده؟',
      options: ['قهوة في هدوء', 'سناك مفاجأة', 'خمس دقايق من غير اجتماع'],
    ),
    DailyPollTemplate(
      question: 'أنهي معجزة صغيرة حصلت وتستاهل نحتفل؟',
      options: [
        'أول درافت اتوافق عليه',
        'الـInbox وصل صفر',
        'الطابعة مشت من غير خناقة',
      ],
    ),
    DailyPollTemplate(
      question: 'إيه الـCreative Direction غير الرسمي للنهارده؟',
      options: ['أقل… بس أكتر', 'خلّيها Pop يا فنان', 'ثق في الفكرة الغريبة'],
    ),
    DailyPollTemplate(
      question: 'استراحة الفريق الجاية محتاجة إيه؟',
      options: ['عصير فريش', 'كوكيز', 'من غير أجندة نهائيًا'],
    ),
    DailyPollTemplate(
      question: 'أنهي جملة عملت أضرار كفاية الأسبوع ده؟',
      options: ['مكالمة سريعة؟', 'تعديل بسيط', 'آخر نسخة وخلاص'],
    ),
    DailyPollTemplate(
      question: 'المكتب محتاج Playlist بمود إيه؟',
      options: ['تركيز يا جماعة', 'دراما يوم الـPitch', 'أوهام آخر الأسبوع'],
    ),
    DailyPollTemplate(
      question: 'إيه أصدق Status Update؟',
      options: ['قربنا… تقريبًا', 'محتاج قهوة', 'مستني الفيدباك'],
    ),
  ];

  static DailyPollTemplate forDate(DateTime date) {
    final dayNumber = DateTime(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime(2024)).inDays;
    return presets[dayNumber.abs() % presets.length];
  }
}

abstract final class CultureClock {
  static String dayKey(DateTime value) {
    final date = value.toLocal();
    return 'daily_${date.year}${_two(date.month)}${_two(date.day)}';
  }

  static DateTime startOfWeek(DateTime value) {
    final local = value.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  static String weekKey(DateTime value) {
    final monday = startOfWeek(value);
    return 'week_${monday.year}${_two(monday.month)}${_two(monday.day)}';
  }

  static DateTime nextDay(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day + 1);
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}

enum PantryRouletteStatus {
  open,
  spun;

  static PantryRouletteStatus fromWire(Object? value) {
    return value?.toString().toLowerCase() == 'spun'
        ? PantryRouletteStatus.spun
        : PantryRouletteStatus.open;
  }
}

class PantryRouletteRound {
  const PantryRouletteRound({
    required this.id,
    required this.hostId,
    required this.hostName,
    required this.status,
    required this.participantIds,
    required this.participantNames,
    required this.winnerId,
    required this.winnerName,
    required this.createdAt,
    required this.closesAt,
    this.updatedAt,
    this.spunAt,
  });

  final String id;
  final String hostId;
  final String hostName;
  final PantryRouletteStatus status;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String winnerId;
  final String winnerName;
  final DateTime createdAt;
  final DateTime closesAt;
  final DateTime? updatedAt;
  final DateTime? spunAt;

  bool get isOpen =>
      status == PantryRouletteStatus.open && DateTime.now().isBefore(closesAt);

  bool includes(String userId) => participantIds.contains(userId);

  factory PantryRouletteRound.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final rawNames = data['participant_names'];
    return PantryRouletteRound(
      id: snapshot.id,
      hostId: data['host_id'] as String? ?? '',
      hostName: data['host_name'] as String? ?? 'عضو FOMO',
      status: PantryRouletteStatus.fromWire(data['status']),
      participantIds: _stringList(data['participant_ids']),
      participantNames: rawNames is Map
          ? rawNames.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            )
          : const <String, String>{},
      winnerId: data['winner_id'] as String? ?? '',
      winnerName: data['winner_name'] as String? ?? '',
      createdAt:
          _dateFrom(data['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      closesAt:
          _dateFrom(data['closes_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _dateFrom(data['updated_at']),
      spunAt: _dateFrom(data['spun_at']),
    );
  }
}

abstract final class PantryRoulettePicker {
  static String pickWinnerId({
    required String roundId,
    required Iterable<String> participantIds,
    required int salt,
  }) {
    final participants = participantIds.toSet().toList()..sort();
    if (participants.length < 2) {
      throw ArgumentError('الروليت محتاجة مشاركين مختلفين على الأقل.');
    }

    var hash = 0x811c9dc5;
    final input = '$roundId|$salt|${participants.join('|')}';
    for (final unit in input.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return participants[hash % participants.length];
  }
}

class WeeklyCultureRecap {
  const WeeklyCultureRecap({
    required this.weekKey,
    required this.boostsSent,
    required this.boostsRedeemed,
    required this.wishlistIdeas,
    required this.wishlistVotes,
    required this.polls,
    required this.pollVotes,
    required this.rouletteSpins,
    required this.participants,
    required this.updatedAt,
  });

  final String weekKey;
  final int boostsSent;
  final int boostsRedeemed;
  final int wishlistIdeas;
  final int wishlistVotes;
  final int polls;
  final int pollVotes;
  final int rouletteSpins;
  final int participants;
  final DateTime updatedAt;

  int get cultureMoments =>
      boostsSent + wishlistIdeas + pollVotes + rouletteSpins;

  factory WeeklyCultureRecap.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return WeeklyCultureRecap(
      weekKey: data['week_key'] as String? ?? snapshot.id,
      boostsSent: (data['boosts_sent'] as num?)?.toInt() ?? 0,
      boostsRedeemed: (data['boosts_redeemed'] as num?)?.toInt() ?? 0,
      wishlistIdeas: (data['wishlist_ideas'] as num?)?.toInt() ?? 0,
      wishlistVotes: (data['wishlist_votes'] as num?)?.toInt() ?? 0,
      polls: (data['polls'] as num?)?.toInt() ?? 0,
      pollVotes: (data['poll_votes'] as num?)?.toInt() ?? 0,
      rouletteSpins: (data['roulette_spins'] as num?)?.toInt() ?? 0,
      participants: (data['participants'] as num?)?.toInt() ?? 0,
      updatedAt:
          _dateFrom(data['updated_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class PersonalCultureSnapshot {
  const PersonalCultureSnapshot({
    required this.fuelMomentsThisWeek,
    required this.caffeinatedItemsToday,
    required this.waterItemsThisWeek,
    required this.snackItemsThisWeek,
    required this.activeDaysThisWeek,
  });

  final int fuelMomentsThisWeek;
  final int caffeinatedItemsToday;
  final int waterItemsThisWeek;
  final int snackItemsThisWeek;
  final int activeDaysThisWeek;

  String get wellbeingNote {
    if (caffeinatedItemsToday >= 5) {
      return 'الكافيين تقيل النهارده؛ شوية مياه أو بريك حقيقي هيبقوا ألطف خطوة جاية.';
    }
    if (caffeinatedItemsToday == 0) {
      return 'مفيش كافيين متسجل النهارده. دي ملاحظة شخصية، مش هدف ولا تحدّي.';
    }
    return 'مراجعة خفيفة ليك أنت بس؛ مفيش ترتيب ولا Streak ولا أهداف كافيين.';
  }

  factory PersonalCultureSnapshot.fromOrders(
    Iterable<PantryOrder> orders, {
    DateTime? now,
  }) {
    final clock = (now ?? DateTime.now()).toLocal();
    final today = DateTime(clock.year, clock.month, clock.day);
    final weekStart = CultureClock.startOfWeek(clock);
    final activeDays = <String>{};
    var fuelMoments = 0;
    var caffeinatedToday = 0;
    var water = 0;
    var snacks = 0;

    for (final order in orders) {
      if (order.status == OrderStatus.cancelled ||
          order.createdAt.isBefore(weekStart)) {
        continue;
      }
      fuelMoments++;
      final created = order.createdAt.toLocal();
      activeDays.add('${created.year}-${created.month}-${created.day}');
      final isToday =
          !created.isBefore(today) &&
          created.isBefore(today.add(const Duration(days: 1)));

      for (final line in order.items) {
        if (isToday && _caffeinatedIds.contains(line.itemId)) {
          caffeinatedToday += line.quantity;
        }
        if (_waterIds.contains(line.itemId)) water += line.quantity;
        if (_snackIds.contains(line.itemId)) snacks += line.quantity;
      }
    }

    return PersonalCultureSnapshot(
      fuelMomentsThisWeek: fuelMoments,
      caffeinatedItemsToday: caffeinatedToday,
      waterItemsThisWeek: water,
      snackItemsThisWeek: snacks,
      activeDaysThisWeek: activeDays.length,
    );
  }

  static const _caffeinatedIds = <String>{
    'espresso',
    'americano',
    'turkish_coffee',
    'cappuccino',
    'latte',
    'french_coffee',
    'nescafe_black',
    'black_tea',
    'green_tea',
    'iced_latte',
    'iced_coffee',
    'energy_drink',
    'purple_rush',
    'golden_hour',
    'deadline_defender',
  };

  static const _waterIds = <String>{'still_water', 'sparkling_water'};

  static const _snackIds = <String>{
    'chocolate_biscuits',
    'mixed_nuts',
    'protein_bar',
    'popcorn',
    'croissant',
    'crunch_break',
  };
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
