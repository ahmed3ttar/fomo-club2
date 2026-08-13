import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/club_audio.dart';
import '../../core/release_config.dart';
import '../../core/ui.dart';
import '../auth/app_user.dart';
import '../fuel/fuel_models.dart';
import '../fuel/fuel_repository.dart';
import '../fuel/fuel_widgets.dart';
import '../fuel/item_detail_screen.dart';
import '../orders/order_models.dart';
import '../orders/order_repositories.dart';
import 'culture_lab_models.dart';
import 'culture_lab_repository.dart';

class CultureLabScreen extends ConsumerStatefulWidget {
  const CultureLabScreen({
    super.key,
    required this.profile,
    this.initialTab = 0,
  });

  final AppUserProfile profile;
  final int initialTab;

  @override
  ConsumerState<CultureLabScreen> createState() => _CultureLabScreenState();
}

class _CultureLabScreenState extends ConsumerState<CultureLabScreen> {
  late int _selectedTab;
  late String _dayKey;
  late String _weekKey;
  String? _busyId;
  int _baristaIndex = 0;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab.clamp(0, 3).toInt();
    _dayKey = CultureClock.dayKey(DateTime.now());
    _weekKey = CultureClock.weekKey(DateTime.now());
    _clockTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshClock(),
    );
    Future.microtask(_bootstrap);
  }

  void _play(CultureSound sound) {
    unawaited(ClubAudio.playCulture(sound));
  }

  void _track(String action) {
    unawaited(
      ReleaseConfigController.instance.logEvent(
        'culture_action',
        parameters: <String, Object>{'action': action},
      ),
    );
  }

  void _refreshClock() {
    if (!mounted) return;
    final now = DateTime.now();
    final nextDayKey = CultureClock.dayKey(now);
    final nextWeekKey = CultureClock.weekKey(now);
    if (nextDayKey != _dayKey) {
      _dayKey = nextDayKey;
      ref.invalidate(cultureDailyPollProvider);
    }
    if (nextWeekKey != _weekKey) {
      _weekKey = nextWeekKey;
      ref.invalidate(weeklyCultureRecapProvider);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final repository = ref.read(cultureLabRepositoryProvider);
      await repository.ensureMember(widget.profile);
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'ركن الروقان بيلم نفسه. جرّب تاني بعد لحظة.',
          error: true,
        );
      }
    }
  }

  Future<void> _openBoostComposer({
    CultureProtocol protocol = CultureProtocol.solo,
    CultureBoostPreset preset = CultureBoostPreset.kindness,
    bool secret = false,
  }) async {
    final members = ref.read(cultureMembersProvider).asData?.value;
    final catalog = ref.read(fuelCatalogProvider).asData?.value;
    if (members == null || catalog == null) {
      showActionMessage(context, 'دليل الفريق والمنيو لسه بيحمّلوا.');
      return;
    }
    final recipients = members
        .where((member) => member.id != widget.profile.uid)
        .toList(growable: false);
    if (recipients.isEmpty) {
      showActionMessage(
        context,
        'مفيش حد ظاهر في الفريق دلوقتي. ارجع بعد شوية يمكن الناس تفوق.',
        error: true,
      );
      return;
    }
    final draft = await _BoostComposerSheet.show(
      context,
      members: recipients,
      catalog: catalog,
      initialProtocol: protocol,
      initialPreset: preset,
      initialSecret: secret,
      initialItemId: preset.recommendedItemId,
    );
    if (draft == null || !mounted) return;

    setState(() => _busyId = 'send-boost');
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .sendBoosts(
            sender: widget.profile,
            recipients: draft.recipients,
            item: draft.item,
            preset: draft.preset,
            protocol: draft.protocol,
            message: draft.message,
            isSecret: draft.isSecret,
          );
      if (mounted) {
        _play(
          draft.isSecret ? CultureSound.secretDrop : CultureSound.boostSent,
        );
        showActionMessage(
          context,
          draft.recipients.length == 1
              ? 'الدفعة وصلت. مستوى الزمالة في المكتب ارتفع.'
              : 'اتبعت ${draft.recipients.length} دفعات ضمن ${draft.protocol.label}.',
        );
        _track(draft.isSecret ? 'secret_drop_sent' : 'boost_sent');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الدفعة علّقت في السكة. جرّب تبعتها كمان شوية.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _claimBoost(CultureBoost boost) async {
    if (_busyId != null) return;
    final catalog =
        ref.read(fuelCatalogProvider).asData?.value ??
        const <FuelCatalogItem>[];
    FuelCatalogItem? selected;
    for (final item in catalog) {
      if (item.id == boost.itemId) {
        selected = item;
        break;
      }
    }
    if (selected == null ||
        !selected.isActive ||
        !selected.inventoryAvailable) {
      showActionMessage(
        context,
        'المفاجأة دي مش متاحة حاليًا؛ الدفعة هتفضل مستنياك.',
        error: true,
      );
      return;
    }

    final line = await ItemDetailScreen.show(
      context,
      item: selected,
      heroTag: 'culture-boost-${boost.id}',
      available: true,
    );
    if (line == null || !mounted) return;

    setState(() => _busyId = boost.id);
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .redeemBoost(
            recipient: widget.profile,
            boost: boost,
            customizedLine: line,
          );
      if (mounted) {
        _play(CultureSound.boostSent);
        showActionMessage(context, 'استلمت الدفعة واتحولت لطابور البانتري.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'المفاجأة عملت نفسها مش سامعة. جرّب تستلمها تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _declineBoost(CultureBoost boost) async {
    if (_busyId != null) return;
    setState(() => _busyId = boost.id);
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .declineBoost(boost, widget.profile.uid);
      if (mounted) {
        showActionMessage(context, 'عدّيت الدفعة من غير أي ذنب اجتماعي.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الزر علّق لحظة. جرّب تعدّي الدفعة تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _chooseForMe() async {
    if (_busyId != null) return;
    final catalog =
        ref.read(fuelCatalogProvider).asData?.value ??
        const <FuelCatalogItem>[];
    final available = catalog
        .where((item) => item.isActive && item.inventoryAvailable)
        .toList(growable: false);
    if (available.isEmpty) {
      showActionMessage(
        context,
        'البانتري معندوش مفاجأة متاحة وآمنة دلوقتي.',
        error: true,
      );
      return;
    }
    final random = Random(DateTime.now().microsecondsSinceEpoch);
    final item = available[random.nextInt(available.length)];
    _play(CultureSound.chooseForMe);
    final line = await ItemDetailScreen.show(
      context,
      item: item,
      heroTag: 'choose-for-me-${item.id}',
      available: true,
    );
    if (line == null || !mounted) return;

    setState(() => _busyId = 'choose-for-me');
    try {
      await ref
          .read(orderRepositoryProvider)
          .placeOrder(
            profile: widget.profile,
            items: [line],
            mood: FuelMood.chilling,
          );
      if (mounted) {
        showActionMessage(context, 'الحظ اختار ${item.name} وبعته للطابور.');
        _track('choose_for_me');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الحظ محتاج Refresh بسيط. جرّب «اختارلي» تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _createIdea() async {
    final draft = await _IdeaComposerSheet.show(context);
    if (draft == null || !mounted) return;
    setState(() => _busyId = 'idea');
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .createWishlistIdea(
            creator: widget.profile,
            title: draft.title,
            note: draft.note,
            category: draft.category,
          );
      if (mounted) {
        _play(CultureSound.boostSent);
        showActionMessage(context, 'الفكرة اتضافت من غير ما نحجز Workshop.');
        _track('wishlist_created');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الفكرة علّقت في السكة. جرّب تبعتها تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _toggleIdeaVote(CultureWishlistIdea idea) async {
    if (_busyId != null) return;
    setState(() => _busyId = idea.id);
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .toggleWishlistVote(idea, widget.profile.uid);
      _play(CultureSound.pollVote);
      _track('wishlist_vote');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'صوتك أخد لفة زيادة. دوس تاني وهيوصل.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _archiveIdea(CultureWishlistIdea idea) async {
    if (_busyId != null) return;
    setState(() => _busyId = idea.id);
    try {
      await ref.read(cultureLabRepositoryProvider).archiveWishlistIdea(idea);
      if (mounted) {
        showActionMessage(context, 'الفكرة اتأرشفت من غير مشهد حذف درامي.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الأرشيف عامل تقيل النهارده. جرّب كمان شوية.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _createRoulette() async {
    if (_busyId != null) return;
    setState(() => _busyId = 'roulette');
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .createRoulette(widget.profile);
      if (mounted) showActionMessage(context, 'الروليت فتحت لمدة 10 دقايق.');
      _track('roulette_created');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الروليت لسه بتسخّن. جرّب تفتح جولة تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _toggleRoulette(PantryRouletteRound round) async {
    if (_busyId != null) return;
    setState(() => _busyId = round.id);
    try {
      await ref
          .read(cultureLabRepositoryProvider)
          .toggleRouletteMembership(round, widget.profile);
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الانضمام علّق لحظة. جرّب تاني قبل ما الجولة تقفل.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _spinRoulette(PantryRouletteRound round) async {
    if (_busyId != null) return;
    setState(() => _busyId = round.id);
    try {
      final winner = await ref
          .read(cultureLabRepositoryProvider)
          .spinRoulette(round, widget.profile);
      if (!mounted) return;
      _play(CultureSound.rouletteWin);
      _track('roulette_spun');
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: AppColors.surfaceRaised,
            icon: const Icon(
              Icons.casino_rounded,
              color: AppColors.gold,
              size: 42,
            ),
            title: const BidiText('الروليت قالت كلمتها'),
            content: BidiText(
              winner,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const BidiText('نقبل الفوضى بكل احترام'),
              ),
            ],
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الروليت خدت بريك درامي. لفّها تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _showLatecomerTax() {
    _play(CultureSound.latecomerBell);
    _track('latecomer_easter_egg');
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.ltr,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: PremiumGlassCard(
              accent: AppColors.gold,
              blurSigma: 18,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.alarm_rounded,
                    color: AppColors.gold,
                    size: 46,
                  ),
                  const SizedBox(height: 14),
                  const BidiText(
                    'ضريبة المتأخرين',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  const BidiText(
                    'ادفع مجاملة صادقة لأقرب زميل… أو عدّيها عادي. مفيش فلوس ولا نقاط ولا تتبع ولا عقوبة.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          child: const BidiText('عدّيها · من غير عقوبة'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            showActionMessage(
                              context,
                              'الضريبة اتدفعت بالعملة المعنوية.',
                            );
                          },
                          child: const BidiText('المجاملة اتدفعت'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boostsState = ref.watch(cultureBoostsProvider(widget.profile.uid));
    final membersState = ref.watch(cultureMembersProvider);
    final catalogState = ref.watch(fuelCatalogProvider);
    final wishlistState = ref.watch(cultureWishlistProvider);
    final pollState = ref.watch(cultureDailyPollProvider);
    final rouletteState = ref.watch(pantryRouletteRoundsProvider);
    final ordersState = ref.watch(employeeOrdersProvider(widget.profile.uid));
    final recapState = ref.watch(weeklyCultureRecapProvider);
    final incomingCount =
        boostsState.asData?.value
            .where(
              (boost) =>
                  boost.recipientId == widget.profile.uid &&
                  boost.status == CultureBoostStatus.sent &&
                  !boost.isExpired,
            )
            .length ??
        0;

    final baristaLines = ReleaseConfigController.instance.config.baristaLines;
    final pages = <Widget>[
      _PlayTab(
        profile: widget.profile,
        rouletteState: rouletteState,
        baristaLine: baristaLines[_baristaIndex % baristaLines.length],
        isBusy: _busyId != null,
        onChooseForMe: _chooseForMe,
        onSendBoost: () => _openBoostComposer(),
        onSecretDrop: () => _openBoostComposer(secret: true),
        onProtocol: (protocol) => _openBoostComposer(protocol: protocol),
        onPreset: (preset) {
          _play(CultureSound.baristaRoast);
          _openBoostComposer(preset: preset);
        },
        onCreateRoulette: _createRoulette,
        onToggleRoulette: _toggleRoulette,
        onSpinRoulette: _spinRoulette,
        onRefreshBarista: () {
          _play(CultureSound.baristaRoast);
          setState(() => _baristaIndex++);
        },
        onLatecomerTax: _showLatecomerTax,
      ),
      _BoostsTab(
        profile: widget.profile,
        boostsState: boostsState,
        isBusy: _busyId != null,
        onSendBoost: () => _openBoostComposer(),
        onSecretDrop: () => _openBoostComposer(secret: true),
        onClaim: _claimBoost,
        onDecline: _declineBoost,
      ),
      _IdeasTab(
        profile: widget.profile,
        wishlistState: wishlistState,
        isBusy: _busyId != null,
        onCreate: _createIdea,
        onVote: _toggleIdeaVote,
        onArchive: _archiveIdea,
      ),
      _PulseTab(
        profile: widget.profile,
        pollState: pollState,
        ordersState: ordersState,
        recapState: recapState,
        isBusy: _busyId != null,
      ),
    ];

    return Scaffold(
      body: Directionality(
        textDirection: TextDirection.ltr,
        child: GlowBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _CultureHeader(
                  incomingCount: incomingCount,
                  memberCount: membersState.asData?.value.length ?? 0,
                  catalogReady: catalogState.asData?.value.isNotEmpty == true,
                  onBack: () => Navigator.maybePop(context),
                ),
                _CultureTabs(
                  selectedIndex: _selectedTab,
                  incomingCount: incomingCount,
                  onSelected: (index) => setState(() => _selectedTab = index),
                ),
                Expanded(
                  child: SmoothIndexedStack(
                    index: _selectedTab,
                    children: pages,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CultureHeader extends StatelessWidget {
  const _CultureHeader({
    required this.incomingCount,
    required this.memberCount,
    required this.catalogReady,
    required this.onBack,
  });

  final int incomingCount;
  final int memberCount;
  final bool catalogReady;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: PremiumGlassCard(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        borderRadius: 22,
        blurSigma: 18,
        accent: AppColors.magenta,
        backgroundOpacity: 0.48,
        child: Row(
          children: [
            IconButton(
              tooltip: 'رجوع',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.magenta, AppColors.blue],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.science_rounded, color: Colors.white),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BidiText(
                    'ركن الروقان',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  BidiText(
                    '$memberCount عضو · ${catalogReady ? 'المفاجآت جاهزة' : 'المنيو بتحمّل'}',
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            if (incomingCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.magenta.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: AppColors.magenta.withValues(alpha: 0.36),
                  ),
                ),
                child: BidiText(
                  '$incomingCount جديد',
                  style: const TextStyle(
                    color: AppColors.magenta,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CultureTabs extends StatelessWidget {
  const _CultureTabs({
    required this.selectedIndex,
    required this.incomingCount,
    required this.onSelected,
  });

  final int selectedIndex;
  final int incomingCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.casino_rounded,
      Icons.volunteer_activism_rounded,
      Icons.lightbulb_rounded,
      Icons.monitor_heart_rounded,
    ];
    const labels = ['المرح', 'الدفعات', 'الأفكار', 'النبض'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 9),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            Expanded(
              child: _CultureTabButton(
                icon: icons[index],
                label: labels[index],
                selected: selectedIndex == index,
                badge: index == 1 ? incomingCount : 0,
                onTap: () => onSelected(index),
              ),
            ),
            if (index != labels.length - 1) const SizedBox(width: 7),
          ],
        ],
      ),
    );
  }
}

class _CultureTabButton extends StatelessWidget {
  const _CultureTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.magenta : AppColors.muted;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 230),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.magenta.withValues(alpha: 0.13)
              : Colors.white.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected
                ? AppColors.magenta.withValues(alpha: 0.42)
                : Colors.white.withValues(alpha: 0.07),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              label: BidiText('$badge'),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: BidiText(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayTab extends StatelessWidget {
  const _PlayTab({
    required this.profile,
    required this.rouletteState,
    required this.baristaLine,
    required this.isBusy,
    required this.onChooseForMe,
    required this.onSendBoost,
    required this.onSecretDrop,
    required this.onProtocol,
    required this.onPreset,
    required this.onCreateRoulette,
    required this.onToggleRoulette,
    required this.onSpinRoulette,
    required this.onRefreshBarista,
    required this.onLatecomerTax,
  });

  final AppUserProfile profile;
  final AsyncValue<List<PantryRouletteRound>> rouletteState;
  final String baristaLine;
  final bool isBusy;
  final VoidCallback onChooseForMe;
  final VoidCallback onSendBoost;
  final VoidCallback onSecretDrop;
  final ValueChanged<CultureProtocol> onProtocol;
  final ValueChanged<CultureBoostPreset> onPreset;
  final VoidCallback onCreateRoulette;
  final ValueChanged<PantryRouletteRound> onToggleRoulette;
  final ValueChanged<PantryRouletteRound> onSpinRoulette;
  final VoidCallback onRefreshBarista;
  final VoidCallback onLatecomerTax;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
      children: [
        const _LabHero(),
        const SizedBox(height: 24),
        const SectionLabel('فوضى تحت السيطرة', color: AppColors.magenta),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: wide ? 4 : 2,
          childAspectRatio: wide ? 1.05 : 0.96,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: [
            _CultureActionCard(
              icon: Icons.shuffle_rounded,
              title: 'اختارلي أنت',
              helper: 'إرهاق اتخاذ القرار خرج من الشات.',
              color: AppColors.blue,
              imageAsset: 'assets/images/fuel/purple_rush.webp',
              onTap: isBusy ? null : onChooseForMe,
            ),
            _CultureActionCard(
              icon: Icons.volunteer_activism_rounded,
              title: 'ابعت دفعة',
              helper: 'قهوة أو سناك… من غير خطاب محرج.',
              color: AppColors.magenta,
              imageAsset: 'assets/images/fuel/cappuccino.webp',
              onTap: isBusy ? null : onSendBoost,
            ),
            _CultureActionCard(
              icon: Icons.visibility_off_rounded,
              title: 'مفاجأة سرية',
              helper: 'اسم المرسل يظهر بعد الاستلام.',
              color: AppColors.gold,
              imageAsset: 'assets/images/fuel/snack_duo.webp',
              onTap: isBusy ? null : onSecretDrop,
            ),
            _CultureActionCard(
              icon: Icons.groups_rounded,
              title: 'باقة الفريق',
              helper: 'من 2 إلى 8 بشر… من غير Leaderboard.',
              color: AppColors.blue,
              imageAsset: 'assets/images/fuel/deadline_defender.webp',
              onTap: isBusy
                  ? null
                  : () => onProtocol(CultureProtocol.teamBundle),
            ),
          ],
        ),
        const SizedBox(height: 26),
        const SectionLabel('اختصارات الهزار الجاهزة', color: AppColors.magenta),
        const SizedBox(height: 10),
        SizedBox(
          height: 166,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: CultureBoostPreset.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final preset = CultureBoostPreset.values[index];
              return _FunnyPresetCard(
                preset: preset,
                onTap: isBusy ? null : () => onPreset(preset),
              );
            },
          ),
        ),
        const SizedBox(height: 26),
        const SectionLabel('روليت البانتري', color: AppColors.gold),
        const SizedBox(height: 10),
        rouletteState.when(
          data: (rounds) {
            PantryRouletteRound? active;
            for (final round in rounds) {
              if (round.isOpen) {
                active = round;
                break;
              }
            }
            final displayRound =
                active ?? (rounds.isEmpty ? null : rounds.first);
            return _RouletteCard(
              profile: profile,
              round: displayRound,
              isBusy: isBusy,
              onCreate: onCreateRoulette,
              onToggle: onToggleRoulette,
              onSpin: onSpinRoulette,
            );
          },
          loading: () => const PremiumGlassCard(
            accent: AppColors.gold,
            child: LinearProgressIndicator(color: AppColors.gold),
          ),
          error: (error, _) =>
              _CultureErrorCard(area: 'روليت البانتري', error: error),
        ),
        const SizedBox(height: 26),
        const SectionLabel('بروتوكولات الفريق', color: AppColors.blue),
        const SizedBox(height: 10),
        for (final protocol in const [
          CultureProtocol.social,
          CultureProtocol.midnight,
          CultureProtocol.teamBundle,
        ]) ...[
          _ProtocolCard(
            protocol: protocol,
            onTap: isBusy ? null : () => onProtocol(protocol),
          ),
          const SizedBox(height: 10),
        ],
        if (profile.role == AppRole.employee) ...[
          const SizedBox(height: 16),
          const SectionLabel('للموظفين فقط', color: AppColors.magenta),
          const SizedBox(height: 10),
          _SarcasticBaristaCard(line: baristaLine, onRefresh: onRefreshBarista),
        ],
        const SizedBox(height: 20),
        _LatecomerCard(onTap: onLatecomerTax),
      ],
    );
  }
}

class _LabHero extends StatelessWidget {
  const _LabHero();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 650),
      tween: Tween(begin: 0, end: 1),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.magenta.withValues(alpha: 0.34),
              AppColors.blue.withValues(alpha: 0.20),
              AppColors.surface,
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          boxShadow: [
            BoxShadow(
              color: AppColors.magenta.withValues(alpha: 0.12),
              blurRadius: 40,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: const Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel('بروتوكول FOMO للمزاج', color: AppColors.gold),
                  SizedBox(height: 9),
                  BidiText(
                    'لُطف.\nمع فوضى تحت السيطرة.',
                    style: TextStyle(
                      fontSize: 27,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                  SizedBox(height: 10),
                  BidiText(
                    'مرح اختياري وخصوصي من الأساس. مفيش ترتيب علني ولا مسابقة كافيين.',
                    style: TextStyle(color: AppColors.muted, height: 1.45),
                  ),
                ],
              ),
            ),
            SizedBox(width: 14),
            Icon(
              Icons.bubble_chart_rounded,
              color: AppColors.magenta,
              size: 64,
            ),
          ],
        ),
      ),
    );
  }
}

class _CultureActionCard extends StatelessWidget {
  const _CultureActionCard({
    required this.icon,
    required this.title,
    required this.helper,
    required this.color,
    required this.imageAsset,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String helper;
  final Color color;
  final String imageAsset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.55 : 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    ColoredBox(color: color.withValues(alpha: 0.2)),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.black.withValues(alpha: 0.94),
                    ],
                  ),
                  border: Border.all(color: color.withValues(alpha: 0.42)),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.black.withValues(alpha: 0.64),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 20),
                    ),
                    const Spacer(),
                    BidiText(
                      title.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    BidiText(
                      helper,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FunnyPresetCard extends StatelessWidget {
  const _FunnyPresetCard({required this.preset, required this.onTap});

  final CultureBoostPreset preset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    late IconData icon;
    late Color color;
    switch (preset) {
      case CultureBoostPreset.kindness:
        icon = Icons.favorite_rounded;
        color = AppColors.success;
        break;
      case CultureBoostPreset.makeLogoBigger:
        icon = Icons.zoom_out_map_rounded;
        color = AppColors.magenta;
        break;
      case CultureBoostPreset.meetingCouldBeEmail:
        icon = Icons.mark_email_read_rounded;
        color = AppColors.blue;
        break;
      case CultureBoostPreset.fourFiftyNineBribe:
        icon = Icons.schedule_send_rounded;
        color = AppColors.gold;
        break;
      case CultureBoostPreset.brainstormingBsMode:
        icon = Icons.psychology_alt_rounded;
        color = AppColors.magenta;
        break;
      case CultureBoostPreset.creativeSos:
        icon = Icons.sos_rounded;
        color = AppColors.gold;
        break;
    }
    return SizedBox(
      width: 230,
      child: PressableScale(
        onTap: onTap,
        child: PremiumGlassCard(
          padding: const EdgeInsets.all(15),
          borderRadius: 22,
          accent: color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 24),
                  const Spacer(),
                  Icon(Icons.arrow_back_rounded, color: color, size: 18),
                ],
              ),
              const SizedBox(height: 10),
              BidiText(
                preset.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 5),
              Expanded(
                child: BidiText(
                  preset.helper,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouletteCard extends StatelessWidget {
  const _RouletteCard({
    required this.profile,
    required this.round,
    required this.isBusy,
    required this.onCreate,
    required this.onToggle,
    required this.onSpin,
  });

  final AppUserProfile profile;
  final PantryRouletteRound? round;
  final bool isBusy;
  final VoidCallback onCreate;
  final ValueChanged<PantryRouletteRound> onToggle;
  final ValueChanged<PantryRouletteRound> onSpin;

  @override
  Widget build(BuildContext context) {
    final current = round;
    if (current == null || !current.isOpen) {
      final hasWinner = current?.status == PantryRouletteStatus.spun;
      return PremiumGlassCard(
        accent: AppColors.gold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.casino_rounded,
                  color: AppColors.gold,
                  size: 34,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BidiText(
                        hasWinner
                            ? 'آخر لفة: ${current!.winnerName}'
                            : 'مفيش جولة شغالة',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 3),
                      const BidiText(
                        'الاختيار بيكون من الناس اللي دخلت الجولة بس.',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: isBusy ? null : onCreate,
                  icon: const Icon(Icons.add_rounded),
                  label: const BidiText('جولة جديدة'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final joined = current.includes(profile.uid);
    final isHost = current.hostId == profile.uid;
    final canSpin =
        (isHost || profile.role == AppRole.admin) &&
        current.participantIds.length >= 2;
    final minutes = current.closesAt
        .difference(DateTime.now())
        .inMinutes
        .clamp(0, 10);

    return PremiumGlassCard(
      accent: AppColors.gold,
      blurSigma: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.casino_rounded, color: AppColors.gold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      '${current.participantIds.length} في السحب',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    BidiText(
                      'الجولة مع ${current.hostName} · فاضل تقريبًا $minutes دقيقة',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final participantId in current.participantIds)
                _TinyLabel(
                  label: current.participantNames[participantId] ?? 'عضو',
                  color: participantId == current.hostId
                      ? AppColors.gold
                      : AppColors.blue,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isBusy || isHost ? null : () => onToggle(current),
                  icon: Icon(
                    joined ? Icons.logout_rounded : Icons.person_add_rounded,
                  ),
                  label: BidiText(
                    isHost
                        ? 'أنت صاحب الجولة'
                        : joined
                        ? 'اخرج من السحب'
                        : 'ادخل السحب',
                  ),
                ),
              ),
              if (canSpin) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : () => onSpin(current),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                    ),
                    icon: const Icon(Icons.casino_rounded),
                    label: const BidiText('لف الروليت'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ProtocolCard extends StatelessWidget {
  const _ProtocolCard({required this.protocol, required this.onTap});

  final CultureProtocol protocol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (protocol) {
      CultureProtocol.social => (Icons.celebration_rounded, AppColors.magenta),
      CultureProtocol.midnight => (Icons.nights_stay_rounded, AppColors.blue),
      CultureProtocol.teamBundle => (Icons.groups_2_rounded, AppColors.gold),
      CultureProtocol.solo => (Icons.person_rounded, AppColors.blue),
    };
    return PressableScale(
      onTap: onTap,
      child: PremiumGlassCard(
        padding: const EdgeInsets.all(15),
        borderRadius: 21,
        accent: color,
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BidiText(
                    protocol.label,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 3),
                  BidiText(
                    protocol.helper,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _SarcasticBaristaCard extends StatelessWidget {
  const _SarcasticBaristaCard({required this.line, required this.onRefresh});

  final String line;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accent: AppColors.magenta,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FuelPhoto(
            asset: 'assets/images/fuel/espresso.webp',
            width: 68,
            height: 68,
            borderRadius: 18,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BidiText(
                  'الباريستا الساخر',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  child: BidiText(
                    line,
                    key: ValueKey(line),
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ),
                const SizedBox(height: 7),
                TextButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const BidiText('هات واحدة تانية'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LatecomerCard extends StatelessWidget {
  const _LatecomerCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: PremiumGlassCard(
        accent: AppColors.gold,
        child: const Row(
          children: [
            Icon(Icons.alarm_rounded, color: AppColors.gold, size: 30),
            SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BidiText(
                    'ضريبة المتأخرين · Easter Egg',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 3),
                  BidiText(
                    'تقدر تعدّيها 100٪. مفيش تتبع ولا فلوس ولا عقوبة فعلية.',
                    style: TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _BoostsTab extends StatelessWidget {
  const _BoostsTab({
    required this.profile,
    required this.boostsState,
    required this.isBusy,
    required this.onSendBoost,
    required this.onSecretDrop,
    required this.onClaim,
    required this.onDecline,
  });

  final AppUserProfile profile;
  final AsyncValue<List<CultureBoost>> boostsState;
  final bool isBusy;
  final VoidCallback onSendBoost;
  final VoidCallback onSecretDrop;
  final ValueChanged<CultureBoost> onClaim;
  final ValueChanged<CultureBoost> onDecline;

  @override
  Widget build(BuildContext context) {
    return boostsState.when(
      data: (boosts) {
        final incoming = boosts
            .where((boost) => boost.isIncomingFor(profile.uid))
            .toList(growable: false);
        final outgoing = boosts
            .where((boost) => boost.isOutgoingFor(profile.uid))
            .toList(growable: false);
        return ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionLabel('توصيل المعنويات', color: AppColors.magenta),
                      SizedBox(height: 5),
                      BidiText(
                        'ابعت دفعة',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'مفاجأة سرية',
                  onPressed: isBusy ? null : onSecretDrop,
                  icon: const Icon(Icons.visibility_off_rounded),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: isBusy ? null : onSendBoost,
                  icon: const Icon(Icons.add_rounded),
                  label: const BidiText('دفعة'),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionHeader(
              label: 'اللي جاي لك',
              count: incoming.length,
              color: AppColors.magenta,
            ),
            const SizedBox(height: 10),
            if (incoming.isEmpty)
              const PremiumGlassCard(
                accent: AppColors.blue,
                child: EmptyState(
                  icon: Icons.mark_email_read_outlined,
                  title: 'مفيش دفعات مستنياك',
                  message: 'Inbox هادي. وده مش مقياس شعبية على فكرة.',
                ),
              )
            else
              for (final boost in incoming) ...[
                _BoostCard(
                  boost: boost,
                  viewerId: profile.uid,
                  incoming: true,
                  isBusy: isBusy,
                  onClaim: () => onClaim(boost),
                  onDecline: () => onDecline(boost),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 24),
            _SectionHeader(
              label: 'اللي أنت بعتها',
              count: outgoing.length,
              color: AppColors.blue,
            ),
            const SizedBox(height: 10),
            if (outgoing.isEmpty)
              const PremiumGlassCard(
                accent: AppColors.blue,
                child: EmptyState(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'لسه مبعتش دفعات',
                  message:
                      'ابعت لما تحس إن وقتها مناسب. مفيش Streak للّطف هنا.',
                ),
              )
            else
              for (final boost in outgoing) ...[
                _BoostCard(
                  boost: boost,
                  viewerId: profile.uid,
                  incoming: false,
                  isBusy: isBusy,
                ),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.magenta),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: _CultureErrorCard(area: 'الـBoosts', error: error),
      ),
    );
  }
}

class _BoostCard extends StatelessWidget {
  const _BoostCard({
    required this.boost,
    required this.viewerId,
    required this.incoming,
    required this.isBusy,
    this.onClaim,
    this.onDecline,
  });

  final CultureBoost boost;
  final String viewerId;
  final bool incoming;
  final bool isBusy;
  final VoidCallback? onClaim;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final expired = boost.isExpired;
    final accent = switch (boost.status) {
      CultureBoostStatus.sent => expired ? AppColors.muted : AppColors.magenta,
      CultureBoostStatus.redeemed => AppColors.success,
      CultureBoostStatus.declined => AppColors.muted,
    };
    final statusLabel = expired ? 'انتهت · من غير عقوبة' : boost.status.label;
    return PremiumGlassCard(
      accent: accent,
      borderRadius: 24,
      blurSigma: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'culture-boost-${boost.id}',
                child: FuelPhoto(
                  asset: boost.imageAsset,
                  width: 72,
                  height: 72,
                  borderRadius: 19,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      incoming
                          ? 'من ${boost.senderLabelFor(viewerId)}'
                          : 'إلى ${boost.recipientName}',
                      style: TextStyle(
                        color: accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    BidiText(
                      boost.itemName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    BidiText(
                      boost.preset.label,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              _TinyLabel(label: statusLabel, color: accent),
            ],
          ),
          if (boost.message.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(15),
              ),
              child: BidiText(
                '“${boost.message}”',
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
            ),
          ],
          if (boost.protocol != CultureProtocol.solo) ...[
            const SizedBox(height: 9),
            _TinyLabel(label: boost.protocol.label, color: AppColors.blue),
          ],
          if (incoming &&
              boost.status == CultureBoostStatus.sent &&
              !expired) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isBusy ? null : onDecline,
                    child: const BidiText('عدّيها · من غير ذنب'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : onClaim,
                    icon: const Icon(Icons.redeem_rounded),
                    label: const BidiText('استلمها'),
                  ),
                ),
              ],
            ),
          ],
          if (incoming &&
              boost.isSecret &&
              boost.status == CultureBoostStatus.redeemed) ...[
            const SizedBox(height: 10),
            BidiText(
              'السر اتكشف: ${boost.senderName}',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IdeasTab extends StatelessWidget {
  const _IdeasTab({
    required this.profile,
    required this.wishlistState,
    required this.isBusy,
    required this.onCreate,
    required this.onVote,
    required this.onArchive,
  });

  final AppUserProfile profile;
  final AsyncValue<List<CultureWishlistIdea>> wishlistState;
  final bool isBusy;
  final VoidCallback onCreate;
  final ValueChanged<CultureWishlistIdea> onVote;
  final ValueChanged<CultureWishlistIdea> onArchive;

  @override
  Widget build(BuildContext context) {
    return wishlistState.when(
      data: (ideas) => ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionLabel(
                      'صوّت… من غير Workshop',
                      color: AppColors.blue,
                    ),
                    SizedBox(height: 5),
                    BidiText(
                      'قائمة أمنيات الوكالة',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: isBusy ? null : onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const BidiText('فكرة'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const BidiText(
            'التصويت بيظهر الاهتمام المشترك؛ مش وعد شراء ومش بيكشف مين ما صوّتش.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 20),
          if (ideas.isEmpty)
            const PremiumGlassCard(
              accent: AppColors.blue,
              child: EmptyState(
                icon: Icons.lightbulb_outline_rounded,
                title: 'قائمة الأمنيات فاضية',
                message: 'ضيف فكرة مفيدة أو مبهجة أو ملهاش لازمة بشكل جميل.',
              ),
            )
          else
            for (final idea in ideas) ...[
              _IdeaCard(
                idea: idea,
                userId: profile.uid,
                canArchive:
                    idea.creatorId == profile.uid ||
                    profile.role == AppRole.admin,
                isBusy: isBusy,
                onVote: () => onVote(idea),
                onArchive: () => onArchive(idea),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
      loading: () =>
          const Center(child: CircularProgressIndicator(color: AppColors.blue)),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: _CultureErrorCard(area: 'قائمة أمنيات الفريق', error: error),
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  const _IdeaCard({
    required this.idea,
    required this.userId,
    required this.canArchive,
    required this.isBusy,
    required this.onVote,
    required this.onArchive,
  });

  final CultureWishlistIdea idea;
  final String userId;
  final bool canArchive;
  final bool isBusy;
  final VoidCallback onVote;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final voted = idea.hasVoteFrom(userId);
    return PremiumGlassCard(
      accent: voted ? AppColors.magenta : AppColors.blue,
      borderRadius: 23,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PressableScale(
            onTap: isBusy ? null : onVote,
            child: Container(
              width: 58,
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: (voted ? AppColors.magenta : AppColors.blue).withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: (voted ? AppColors.magenta : AppColors.blue)
                      .withValues(alpha: 0.36),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    voted
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: voted ? AppColors.magenta : AppColors.blue,
                  ),
                  const SizedBox(height: 4),
                  BidiText(
                    '${idea.voteCount}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _TinyLabel(
                      label: idea.category.label,
                      color: AppColors.blue,
                    ),
                    const Spacer(),
                    if (canArchive)
                      IconButton(
                        tooltip: 'أرشف الفكرة',
                        visualDensity: VisualDensity.compact,
                        onPressed: isBusy ? null : onArchive,
                        icon: const Icon(Icons.archive_outlined, size: 19),
                      ),
                  ],
                ),
                BidiText(
                  idea.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (idea.note.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  BidiText(
                    idea.note,
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
                const SizedBox(height: 7),
                BidiText(
                  'بواسطة ${idea.creatorName}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseTab extends ConsumerWidget {
  const _PulseTab({
    required this.profile,
    required this.pollState,
    required this.ordersState,
    required this.recapState,
    required this.isBusy,
  });

  final AppUserProfile profile;
  final AsyncValue<CulturePoll?> pollState;
  final AsyncValue<List<PantryOrder>> ordersState;
  final AsyncValue<WeeklyCultureRecap?> recapState;
  final bool isBusy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
      children: [
        const SectionLabel(
          'الأسماء مخفية في الواجهة',
          color: AppColors.magenta,
        ),
        const SizedBox(height: 5),
        const BidiText(
          'سؤال اليوم',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        pollState.when(
          data: (poll) {
            if (poll == null) {
              return const PremiumGlassCard(
                accent: AppColors.gold,
                child: EmptyState(
                  icon: Icons.poll_outlined,
                  title: 'سؤال اليوم بيتحضّر',
                  message:
                      'السؤال بيتحضّر لوحده. ارجع بعد شوية واختار أقل إجابة فيها مخاطرة.',
                ),
              );
            }
            final votesState = ref.watch(culturePollVotesProvider(poll.id));
            return votesState.when(
              data: (votes) => _DailyPollCard(
                poll: poll,
                votes: votes,
                userId: profile.uid,
                isBusy: isBusy,
                onVote: (optionId) async {
                  try {
                    await ref
                        .read(cultureLabRepositoryProvider)
                        .setPollVote(
                          poll: poll,
                          userId: profile.uid,
                          optionId: optionId,
                        );
                    unawaited(ClubAudio.playCulture(CultureSound.pollVote));
                  } catch (_) {
                    if (context.mounted) {
                      showActionMessage(
                        context,
                        'صوتك أخد لفة زيادة. دوس تاني وهيوصل.',
                        error: true,
                      );
                    }
                  }
                },
                onClear: () async {
                  try {
                    await ref
                        .read(cultureLabRepositoryProvider)
                        .clearPollVote(poll, profile.uid);
                  } catch (_) {
                    if (context.mounted) {
                      showActionMessage(
                        context,
                        'الصوت ماسك في الكرسي. جرّب تشيله تاني.',
                        error: true,
                      );
                    }
                  }
                },
              ),
              loading: () => const PremiumGlassCard(
                accent: AppColors.magenta,
                child: LinearProgressIndicator(color: AppColors.magenta),
              ),
              error: (error, _) =>
                  _CultureErrorCard(area: 'أصوات سؤال اليوم', error: error),
            );
          },
          loading: () => const PremiumGlassCard(
            accent: AppColors.magenta,
            child: LinearProgressIndicator(color: AppColors.magenta),
          ),
          error: (error, _) =>
              _CultureErrorCard(area: 'سؤال اليوم', error: error),
        ),
        const SizedBox(height: 26),
        const SectionLabel('خاص بيك أنت', color: AppColors.blue),
        const SizedBox(height: 10),
        _PersonalAnalyticsCard(ordersState: ordersState),
        const SizedBox(height: 26),
        const SectionLabel('ملخص الوكالة الأسبوعي', color: AppColors.gold),
        const SizedBox(height: 10),
        recapState.when(
          data: (recap) => _WeeklyRecapCard(recap: recap),
          loading: () => const PremiumGlassCard(
            accent: AppColors.gold,
            child: LinearProgressIndicator(color: AppColors.gold),
          ),
          error: (error, _) =>
              _CultureErrorCard(area: 'ملخص الأسبوع', error: error),
        ),
      ],
    );
  }
}

class _DailyPollCard extends StatelessWidget {
  const _DailyPollCard({
    required this.poll,
    required this.votes,
    required this.userId,
    required this.isBusy,
    required this.onVote,
    required this.onClear,
  });

  final CulturePoll poll;
  final List<CulturePollVote> votes;
  final String userId;
  final bool isBusy;
  final ValueChanged<String> onVote;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    String? ownVote;
    for (final vote in votes) {
      if (vote.userId == userId) ownVote = vote.optionId;
    }
    final counts = <String, int>{for (final id in poll.optionIds) id: 0};
    for (final vote in votes) {
      if (counts.containsKey(vote.optionId)) {
        counts[vote.optionId] = counts[vote.optionId]! + 1;
      }
    }
    final total = counts.values.fold<int>(0, (sum, value) => sum + value);

    return PremiumGlassCard(
      accent: AppColors.magenta,
      blurSigma: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.poll_rounded, color: AppColors.magenta),
              const SizedBox(width: 9),
              Expanded(
                child: BidiText(
                  poll.question,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final optionId in poll.optionIds) ...[
            _PollOption(
              label: poll.optionLabel(optionId),
              votes: counts[optionId] ?? 0,
              total: total,
              selected: ownVote == optionId,
              enabled: poll.isOpen && !isBusy,
              onTap: () => onVote(optionId),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              BidiText(
                '$total صوت من غير أسماء',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              if (ownVote != null && poll.isOpen)
                TextButton(
                  onPressed: isBusy ? null : onClear,
                  child: const BidiText('امسح صوتي'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PollOption extends StatelessWidget {
  const _PollOption({
    required this.label,
    required this.votes,
    required this.total,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final int votes;
  final int total;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : votes / total;
    final color = selected ? AppColors.magenta : AppColors.blue;
    return PressableScale(
      onTap: enabled ? onTap : null,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: selected ? 0.48 : 0.16),
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 360),
                  widthFactor: fraction,
                  child: ColoredBox(color: color.withValues(alpha: 0.11)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: color,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: BidiText(
                      label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  BidiText(
                    '${(fraction * 100).round()}%',
                    style: TextStyle(color: color, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalAnalyticsCard extends StatelessWidget {
  const _PersonalAnalyticsCard({required this.ordersState});

  final AsyncValue<List<PantryOrder>> ordersState;

  @override
  Widget build(BuildContext context) {
    return ordersState.when(
      data: (orders) {
        final snapshot = PersonalCultureSnapshot.fromOrders(orders);
        return PremiumGlassCard(
          accent: AppColors.blue,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BidiText(
                'مراجعة الكافيين الشخصية',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 5),
              const BidiText(
                'ظاهرة ليك أنت بس. مفيش مقارنة فريق ولا مكافأة على استهلاك أكتر.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 15),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  _PulseMetric(
                    label: 'لحظات الوقود',
                    value: '${snapshot.fuelMomentsThisWeek}',
                    color: AppColors.blue,
                  ),
                  _PulseMetric(
                    label: 'كافيين اليوم',
                    value: '${snapshot.caffeinatedItemsToday}',
                    color: snapshot.caffeinatedItemsToday >= 5
                        ? AppColors.gold
                        : AppColors.magenta,
                  ),
                  _PulseMetric(
                    label: 'مياه الأسبوع',
                    value: '${snapshot.waterItemsThisWeek}',
                    color: AppColors.blue,
                  ),
                  _PulseMetric(
                    label: 'أيام النشاط',
                    value: '${snapshot.activeDaysThisWeek}',
                    color: AppColors.gold,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: BidiText(
                  snapshot.wellbeingNote,
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const PremiumGlassCard(
        accent: AppColors.blue,
        child: LinearProgressIndicator(color: AppColors.blue),
      ),
      error: (error, _) =>
          _CultureErrorCard(area: 'مراجعتك الشخصية', error: error),
    );
  }
}

class _PulseMetric extends StatelessWidget {
  const _PulseMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BidiText(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          BidiText(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyRecapCard extends StatelessWidget {
  const _WeeklyRecapCard({required this.recap});

  final WeeklyCultureRecap? recap;

  @override
  Widget build(BuildContext context) {
    final value = recap;
    if (value == null) {
      return const PremiumGlassCard(
        accent: AppColors.gold,
        child: EmptyState(
          icon: Icons.auto_graph_rounded,
          title: 'ملخص الأسبوع لسه بيتجمّع',
          message:
              'الأرقام بتتلم لوحدها من غير أسماء ولا ترتيب ولا جو الحصص ده.',
        ),
      );
    }
    return PremiumGlassCard(
      accent: AppColors.gold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_graph_rounded,
                color: AppColors.gold,
                size: 30,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BidiText(
                      'الأسبوع في انتصارات صغيرة',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    BidiText(
                      '${value.participants} مشارك باختياره · مفيش أسماء متخزنة هنا',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              _PulseMetric(
                label: 'دفعات اتبعتت',
                value: '${value.boostsSent}',
                color: AppColors.magenta,
              ),
              _PulseMetric(
                label: 'دفعات اتقبلت',
                value: '${value.boostsRedeemed}',
                color: AppColors.success,
              ),
              _PulseMetric(
                label: 'أفكار',
                value: '${value.wishlistIdeas}',
                color: AppColors.blue,
              ),
              _PulseMetric(
                label: 'أصوات الاستطلاع',
                value: '${value.pollVotes}',
                color: AppColors.gold,
              ),
              _PulseMetric(
                label: 'لفات الروليت',
                value: '${value.rouletteSpins}',
                color: AppColors.magenta,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const BidiText(
            'الأرقام دي بتوصف المشاركة مش الأداء. محدش مترتب أو متسمي أو متشجع يستهلك أكتر.',
            style: TextStyle(color: AppColors.muted, height: 1.4, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: BidiText(
            label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ),
        _TinyLabel(label: '$count', color: color),
      ],
    );
  }
}

class _TinyLabel extends StatelessWidget {
  const _TinyLabel({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: BidiText(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _CultureErrorCard extends StatelessWidget {
  const _CultureErrorCard({required this.area, required this.error});

  final String area;
  final Object error;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accent: AppColors.gold,
      child: EmptyState(
        icon: Icons.hourglass_bottom_rounded,
        title: '$area واخد بريك صغير',
        message: 'جرّب تاني كمان شوية. مفيش تفاصيل تقنية محتاج تشوفها هنا.',
      ),
    );
  }
}

class _BoostComposerDraft {
  const _BoostComposerDraft({
    required this.recipients,
    required this.item,
    required this.preset,
    required this.protocol,
    required this.message,
    required this.isSecret,
  });

  final List<CultureMember> recipients;
  final FuelCatalogItem item;
  final CultureBoostPreset preset;
  final CultureProtocol protocol;
  final String message;
  final bool isSecret;
}

class _BoostComposerSheet extends StatefulWidget {
  const _BoostComposerSheet({
    required this.members,
    required this.catalog,
    required this.initialProtocol,
    required this.initialPreset,
    required this.initialSecret,
    required this.initialItemId,
  });

  final List<CultureMember> members;
  final List<FuelCatalogItem> catalog;
  final CultureProtocol initialProtocol;
  final CultureBoostPreset initialPreset;
  final bool initialSecret;
  final String? initialItemId;

  static Future<_BoostComposerDraft?> show(
    BuildContext context, {
    required List<CultureMember> members,
    required List<FuelCatalogItem> catalog,
    required CultureProtocol initialProtocol,
    required CultureBoostPreset initialPreset,
    required bool initialSecret,
    required String? initialItemId,
  }) {
    return showModalBottomSheet<_BoostComposerDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: TextDirection.ltr,
        child: _BoostComposerSheet(
          members: members,
          catalog: catalog,
          initialProtocol: initialProtocol,
          initialPreset: initialPreset,
          initialSecret: initialSecret,
          initialItemId: initialItemId,
        ),
      ),
    );
  }

  @override
  State<_BoostComposerSheet> createState() => _BoostComposerSheetState();
}

class _BoostComposerSheetState extends State<_BoostComposerSheet> {
  late CultureProtocol _protocol;
  late bool _secret;
  late CultureBoostPreset _preset;
  final _selectedMembers = <String>{};
  String? _selectedItemId;
  final _messageController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _protocol = widget.initialProtocol;
    _preset = widget.initialPreset;
    _secret = widget.initialSecret;
    _selectedItemId = widget.initialItemId;
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  List<FuelCatalogItem> get _treats => widget.catalog
      .where((item) {
        if (!item.isActive || !item.inventoryAvailable) return false;
        return item.category != FuelCategory.water;
      })
      .toList(growable: false);

  void _toggleMember(String memberId) {
    setState(() {
      _error = null;
      if (_selectedMembers.contains(memberId)) {
        _selectedMembers.remove(memberId);
        return;
      }
      if (_protocol == CultureProtocol.solo) _selectedMembers.clear();
      if (_selectedMembers.length < 8) _selectedMembers.add(memberId);
    });
  }

  void _submit() {
    final minimum = _protocol == CultureProtocol.solo ? 1 : 2;
    final maximum = _protocol == CultureProtocol.solo ? 1 : 8;
    if (_selectedMembers.length < minimum ||
        _selectedMembers.length > maximum) {
      setState(
        () => _error = _protocol == CultureProtocol.solo
            ? 'اختار زميل واحد بالضبط.'
            : 'اختار من زميلين لحد 8 زملاء.',
      );
      return;
    }
    FuelCatalogItem? item;
    for (final candidate in _treats) {
      if (candidate.id == _selectedItemId) item = candidate;
    }
    if (item == null) {
      setState(() => _error = 'اختار مفاجأة واحدة متاحة.');
      return;
    }
    final message = _messageController.text.trim();
    if (message.length > 120) {
      setState(() => _error = 'خلي الرسالة أقل من 120 حرف.');
      return;
    }
    final recipients = widget.members
        .where((member) => _selectedMembers.contains(member.id))
        .toList(growable: false);
    Navigator.pop(
      context,
      _BoostComposerDraft(
        recipients: recipients,
        item: item,
        preset: _preset,
        protocol: _protocol,
        message: message,
        isSecret: _secret,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.62,
          maxChildSize: 0.95,
          builder: (context, controller) => Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.muted,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: BidiText(
                        'جهّز دفعة',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<CultureProtocol>(
                  initialValue: _protocol,
                  decoration: const InputDecoration(labelText: 'البروتوكول'),
                  items: [
                    for (final protocol in CultureProtocol.values)
                      DropdownMenuItem(
                        value: protocol,
                        child: BidiText(protocol.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _protocol = value;
                      _selectedMembers.clear();
                      _error = null;
                    });
                  },
                ),
                const SizedBox(height: 18),
                BidiText(
                  _protocol == CultureProtocol.solo
                      ? 'اختار زميل واحد'
                      : 'اختار من 2 إلى 8 زملاء',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final member in widget.members)
                      FilterChip(
                        selected: _selectedMembers.contains(member.id),
                        label: BidiText(member.displayName),
                        avatar: CircleAvatar(
                          child: BidiText(
                            member.displayName.isEmpty
                                ? '?'
                                : member.displayName[0].toUpperCase(),
                          ),
                        ),
                        onSelected: (_) => _toggleMember(member.id),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const BidiText(
                  'اختار المفاجأة',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  height: 168,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _treats.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 9),
                    itemBuilder: (_, index) {
                      final item = _treats[index];
                      final selected = _selectedItemId == item.id;
                      return SizedBox(
                        width: 132,
                        child: PressableScale(
                          onTap: () => setState(() {
                            _selectedItemId = item.id;
                            _error = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.magenta.withValues(alpha: 0.12)
                                  : Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(19),
                              border: Border.all(
                                color: selected
                                    ? AppColors.magenta
                                    : Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Column(
                              children: [
                                FuelPhoto(
                                  asset: item.imageAsset,
                                  width: double.infinity,
                                  height: 102,
                                  borderRadius: 14,
                                ),
                                const SizedBox(height: 7),
                                BidiText(
                                  item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<CultureBoostPreset>(
                  initialValue: _preset,
                  decoration: const InputDecoration(
                    labelText: 'سبب الدفعة المضحك',
                  ),
                  items: [
                    for (final preset in CultureBoostPreset.values)
                      DropdownMenuItem(
                        value: preset,
                        child: BidiText(preset.label),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _preset = value ?? _preset;
                    final recommended = _preset.recommendedItemId;
                    if (recommended != null &&
                        _treats.any((item) => item.id == recommended)) {
                      _selectedItemId = recommended;
                    }
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messageController,
                  maxLength: 120,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'رسالة اختيارية',
                    hintText: _preset.helper,
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _secret,
                  onChanged: (value) => setState(() => _secret = value),
                  title: const BidiText(
                    'مفاجأة سرية',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const BidiText(
                    'التطبيق هيخفي اسمك لحد ما المفاجأة تتقبل.',
                  ),
                ),
                if (_preset == CultureBoostPreset.creativeSos)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const BidiText(
                      'استغاثة كريتيف للهزار بس: بتعمل دفعة عادية ومش بتدخل طابور الطوارئ.',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  BidiText(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.rocket_launch_rounded),
                    label: const BidiText(
                      'ابعت الدفعة',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IdeaDraft {
  const _IdeaDraft({
    required this.title,
    required this.note,
    required this.category,
  });

  final String title;
  final String note;
  final CultureWishCategory category;
}

class _IdeaComposerSheet extends StatefulWidget {
  const _IdeaComposerSheet();

  static Future<_IdeaDraft?> show(BuildContext context) {
    return showModalBottomSheet<_IdeaDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const Directionality(
        textDirection: TextDirection.ltr,
        child: _IdeaComposerSheet(),
      ),
    );
  }

  @override
  State<_IdeaComposerSheet> createState() => _IdeaComposerSheetState();
}

class _IdeaComposerSheetState extends State<_IdeaComposerSheet> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  CultureWishCategory _category = CultureWishCategory.pantry;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    final note = _noteController.text.trim();
    if (title.length < 3 || title.length > 80) {
      setState(() => _error = 'اكتب عنوان من 3 إلى 80 حرف.');
      return;
    }
    if (note.length > 180) {
      setState(() => _error = 'خلي الشرح أقل من 180 حرف.');
      return;
    }
    Navigator.pop(
      context,
      _IdeaDraft(title: title, note: note, category: _category),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.muted,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const BidiText(
                  'ضيف لقائمة الأمنيات',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _titleController,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'عنوان الفكرة'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<CultureWishCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'التصنيف'),
                  items: [
                    for (final category in CultureWishCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: BidiText(category.label),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _category = value ?? _category),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteController,
                  maxLength: 180,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'الفكرة دي هتفيد في إيه؟',
                  ),
                ),
                if (_error != null)
                  BidiText(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.lightbulb_rounded),
                  label: const BidiText('انشر الفكرة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
