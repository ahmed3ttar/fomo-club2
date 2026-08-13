import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/club_audio.dart';
import '../../core/release_config.dart';
import '../../core/ui.dart';
import '../agency_fun/agency_fun_repository.dart';
import '../agency_fun/agency_playground_screen.dart';
import '../agency_fun/department_signatures_screen.dart';
import '../auth/app_user.dart';
import '../culture_lab/culture_lab_screen.dart';
import '../fuel/fuel_cart_sheet.dart';
import '../fuel/fuel_models.dart';
import '../fuel/fuel_repository.dart';
import '../fuel/fuel_widgets.dart';
import '../fuel/item_detail_screen.dart';
import '../hospitality/hospitality_screen.dart';
import '../notifications/notification_service.dart';
import '../orders/order_models.dart';
import '../orders/order_repositories.dart';
import '../orders/order_tracking_timeline.dart';
import '../outside_run/outside_run_screen.dart';

class EmployeeHomeScreen extends ConsumerStatefulWidget {
  const EmployeeHomeScreen({
    super.key,
    required this.profile,
    this.initialIndex = 0,
  });

  final AppUserProfile profile;
  final int initialIndex;

  @override
  ConsumerState<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends ConsumerState<EmployeeHomeScreen> {
  late int _selectedIndex;
  FuelMood _mood = FuelMood.focus;
  FuelCategory? _category;
  String _search = '';
  bool _moodOnly = false;
  bool _submitting = false;
  List<FuelOrderLine> _cart = <FuelOrderLine>[];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex.clamp(0, 4).toInt();
    unawaited(
      ref
          .read(orderRepositoryProvider)
          .ensureWallet(widget.profile.uid)
          .catchError((Object _) {}),
    );
  }

  int get _cartQuantity =>
      _cart.fold(0, (total, line) => total + line.quantity);

  ({List<FuelOrderLine> ready, List<String> blocked})?
  _checkCurrentAvailability(Iterable<FuelOrderLine> lines) {
    final catalog = ref.read(fuelCatalogProvider).asData?.value;
    final stock = ref.read(ingredientAvailabilityProvider).asData?.value;
    if (catalog == null || stock == null) return null;

    final catalogById = {for (final item in catalog) item.id: item};
    final ready = <FuelOrderLine>[];
    final blocked = <String>[];
    for (final line in lines) {
      final item = catalogById[line.itemId];
      if (item != null && item.isAvailable(stock)) {
        ready.add(line);
      } else {
        blocked.add(line.itemName);
      }
    }
    return (ready: ready, blocked: blocked.toSet().toList(growable: false));
  }

  Future<void> _openItem(FuelCatalogItem item, Object heroTag) async {
    final stock =
        ref.read(ingredientAvailabilityProvider).asData?.value ??
        const <String, bool>{};
    final available = item.isAvailable(stock);
    final line = await ItemDetailScreen.show(
      context,
      item: item,
      heroTag: heroTag,
      available: available,
    );
    if (line == null || !mounted) return;

    final index = _cart.indexWhere(
      (existing) => existing.fingerprint == line.fingerprint,
    );
    if (index == -1 && _cart.length >= 20) {
      showActionMessage(
        context,
        'شنطة الأوردر اتملت. 20 صنف مختلف كفاية مغامرات.',
        error: true,
      );
      return;
    }
    if (_cartQuantity + line.quantity > 50) {
      showActionMessage(
        context,
        'آخرنا 50 حاجة في الأوردر الواحد يا نجم.',
        error: true,
      );
      return;
    }
    setState(() {
      if (index == -1) {
        _cart = [..._cart, line];
      } else {
        final merged = _cart[index].copyWith(
          quantity: (_cart[index].quantity + line.quantity)
              .clamp(1, 10)
              .toInt(),
        );
        _cart = [..._cart]..[index] = merged;
      }
    });
    showActionMessage(context, '${line.itemName} اتحط في الأوردر.');
  }

  Future<void> _openCart(List<PantryOrder> orders) async {
    if (_cart.isEmpty || _submitting) return;
    final now = DateTime.now();
    final latestEmergency = orders
        .where((order) => order.priority == OrderPriority.emergency)
        .map((order) => order.createdAt)
        .fold<DateTime?>(
          null,
          (latest, date) =>
              latest == null || date.isAfter(latest) ? date : latest,
        );
    final canUseEmergency =
        latestEmergency == null ||
        now.difference(latestEmergency).inMinutes >= 30;

    int coinBalance = 0;
    try {
      coinBalance = await ref
          .read(orderRepositoryProvider)
          .walletBalance(widget.profile.uid);
    } catch (_) {
      // Ordering still works when the playful wallet is temporarily offline.
    }
    if (!mounted) return;
    final submission = await FuelCartSheet.show(
      context,
      items: _cart,
      canUseEmergency: canUseEmergency,
      coinBalance: coinBalance,
      onCartChanged: (items) {
        if (mounted) setState(() => _cart = [...items]);
      },
    );
    if (submission == null || !mounted) return;
    await _submitOrder(submission);
  }

  Future<void> _submitOrder(FuelCartSubmission submission) async {
    if (_submitting) return;
    final availability = _checkCurrentAvailability(submission.items);
    if (availability == null) {
      showActionMessage(
        context,
        'المخزون لسه بيصحصح. ادّيه لحظة وجرّب تبعت الأوردر تاني.',
        error: true,
      );
      return;
    }
    if (availability.blocked.isNotEmpty) {
      showActionMessage(
        context,
        'دول خلصوا قبل ما نلحقهم: ${availability.blocked.take(3).join(', ')}.',
        error: true,
      );
      return;
    }
    final total = submission.items.fold<int>(
      0,
      (sum, line) => sum + line.quantity,
    );
    if (submission.items.length > 20 || total > 50) {
      showActionMessage(
        context,
        'الأوردر عامل حفلة زيادة: آخرنا 20 صنف و50 حاجة.',
        error: true,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(orderRepositoryProvider)
          .placeOrder(
            profile: widget.profile,
            items: submission.items,
            mood: _mood,
            priority: submission.priority,
            scheduledFor: submission.scheduledFor,
            confirmedPresent: submission.confirmedPresent,
            emergencyReason: submission.emergencyReason,
            songRequest: submission.songRequest,
            usePriorityBribe: submission.usePriorityBribe,
          );
      if (!mounted) return;
      setState(() => _cart = <FuelOrderLine>[]);
      unawaited(ClubAudio.playCulture(CultureSound.boostSent));
      unawaited(
        ReleaseConfigController.instance.logEvent(
          'order_sent',
          parameters: <String, Object>{'priority': submission.priority.name},
        ),
      );
      await _showLaunchFeedback(
        submission.usePriorityBribe
            ? OrderPriority.boosted
            : submission.priority,
      );
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الطلب وقف ياخد نفسه في السكة. جرّبه تاني بعد لحظة.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showLaunchFeedback(OrderPriority priority) {
    final (title, message, color) = switch (priority) {
      OrderPriority.emergency => (
        'الخط الأحمر اشتغل',
        'طلبك دخل الأولوية القصوى. استخدم القوة دي في الخير.',
        AppColors.danger,
      ),
      OrderPriority.scheduled => (
        'بُكرة اتظبطت',
        'أنت المستقبلي الأوردر اتبعتله رسمي.',
        AppColors.blue,
      ),
      OrderPriority.boosted => (
        'الرشوة القانونية اشتغلت',
        'اتخصم 50 كوين والأوردر طلع فوق الطلبات العادية.',
        AppColors.gold,
      ),
      _ => (
        'الأوردر طار',
        'البانتري استلمت. مفيش Feedback من نوع «خلّيه يفرقع» مطلوب.',
        AppColors.magenta,
      ),
    };

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'الأوردر اتبعت',
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => Material(
        color: Colors.transparent,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GlassCard(
              borderColor: color.withValues(alpha: 0.65),
              blurSigma: 16,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.15),
                      ),
                      child: Icon(
                        Icons.rocket_launch_rounded,
                        color: color,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 18),
                    BidiText(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    BidiText(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const BidiText('تمام يا معلم'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(animation),
          child: child,
        ),
      ),
    );
  }

  void _reorder(Iterable<FuelOrderLine> lines) {
    final availability = _checkCurrentAvailability(lines);
    if (availability == null) {
      showActionMessage(
        context,
        'المخزون لسه بيحمّل. ادّيه ثانية وجرّب تاني.',
        error: true,
      );
      return;
    }
    if (availability.ready.isEmpty) {
      showActionMessage(
        context,
        'المعتاد بتاعك ناقصه حاجة من المخزون دلوقتي.',
        error: true,
      );
      return;
    }

    final updated = [..._cart];
    for (final line in availability.ready) {
      final index = updated.indexWhere(
        (existing) => existing.fingerprint == line.fingerprint,
      );
      if (index == -1) {
        updated.add(line);
      } else {
        updated[index] = updated[index].copyWith(
          quantity: (updated[index].quantity + line.quantity)
              .clamp(1, 10)
              .toInt(),
        );
      }
    }
    if (updated.length > 20 ||
        updated.fold<int>(0, (sum, line) => sum + line.quantity) > 50) {
      showActionMessage(
        context,
        'المعتاد بتاعك أكبر من شنطة الأوردر. قلّل حاجة بسيطة.',
        error: true,
      );
      return;
    }
    setState(() {
      _cart = updated;
      _selectedIndex = 1;
    });
    if (availability.blocked.isEmpty) {
      showActionMessage(context, 'المعتاد رجع للأوردر زي ما بتحبه.');
    } else {
      showActionMessage(
        context,
        'ضيفنا المتاح، والناقص دلوقتي: ${availability.blocked.take(3).join(', ')}.',
      );
    }
  }

  Future<void> _cancel(PantryOrder order) async {
    try {
      await ref.read(orderRepositoryProvider).cancelOrder(order);
      if (mounted) {
        showActionMessage(context, 'الأوردر اتلغى. البانتري مسامحاك المرة دي.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الأوردر مرضيش يتلغي. جرّب تاني.',
          error: true,
        );
      }
    }
  }

  Future<void> _openOutsideRun() {
    if (!ReleaseConfigController.instance.config.outsideRunEnabled) {
      showActionMessage(context, 'أوردر برّه واخد بريك النهارده. جرّب بعدين.');
      return Future<void>.value();
    }
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OutsideRunScreen(profile: widget.profile),
      ),
    );
  }

  Future<void> _openCultureLab([int initialTab = 0]) {
    if (!ReleaseConfigController.instance.config.cultureLabEnabled) {
      showActionMessage(
        context,
        'ركن الروقان واخد بريك صغير. محدش انفجر، اطمن.',
      );
      return Future<void>.value();
    }
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            CultureLabScreen(profile: widget.profile, initialTab: initialTab),
      ),
    );
  }

  Future<void> _openPlayground() {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AgencyPlaygroundScreen()),
    );
  }

  Future<void> _openDepartments(
    List<FuelCatalogItem> catalog,
    Map<String, bool> stock,
  ) async {
    final item = await Navigator.of(context).push<FuelCatalogItem>(
      MaterialPageRoute<FuelCatalogItem>(
        builder: (_) => DepartmentSignaturesScreen(
          catalog: catalog,
          stock: stock,
          onSurpriseClient: _sendSurpriseClientOrder,
        ),
      ),
    );
    if (item == null || !mounted) return;
    await _openItem(item, 'department-${item.id}');
  }

  Future<void> _sendSurpriseClientOrder() {
    return ref
        .read(orderRepositoryProvider)
        .placeOrder(
          profile: widget.profile,
          items: const <FuelOrderLine>[
            FuelOrderLine(
              itemId: 'cappuccino',
              itemName: 'قهوة ضيافة ممتازة',
              imageAsset: 'fomo-art://cappuccino',
              quantity: 2,
              size: 'كبير',
              sugar: 'السكر على الجنب',
              temperature: 'سخن',
              note: 'عميل وصل فجأة · استخدم أفضل كوبايات الضيوف.',
            ),
          ],
          mood: FuelMood.focus,
          priority: OrderPriority.emergency,
          emergencyReason: 'عميل وصل فجأة — ضيافة عاجلة',
        );
  }

  @override
  Widget build(BuildContext context) {
    final catalogState = ref.watch(fuelCatalogProvider);
    final stockState = ref.watch(ingredientAvailabilityProvider);
    final ordersState = ref.watch(employeeOrdersProvider(widget.profile.uid));
    final agencyMoodState = ref.watch(agencyMoodProvider);
    final walletState = ref.watch(fomoWalletProvider(widget.profile.uid));
    final catalog = catalogState.asData?.value ?? const <FuelCatalogItem>[];
    final stock = stockState.asData?.value ?? const <String, bool>{};
    final orders = ordersState.asData?.value ?? const <PantryOrder>[];

    final currentPage = switch (_selectedIndex) {
      0 => _HomeView(
        catalog: catalog,
        stock: stock,
        ordersState: ordersState,
        agencyMoodState: agencyMoodState,
        walletState: walletState,
        mood: _mood,
        category: _category,
        search: _search,
        onMoodChanged: (mood) => setState(() => _mood = mood),
        onCategoryChanged: (category) => setState(() => _category = category),
        onSearchChanged: (value) =>
            setState(() => _search = value.trim().toLowerCase()),
        onOpenMenu: () => setState(() => _selectedIndex = 1),
        onOpenUsual: () => setState(() => _selectedIndex = 2),
        onOpenHospitality: () {
          if (ReleaseConfigController.instance.config.hospitalityEnabled) {
            setState(() => _selectedIndex = 4);
          } else {
            showActionMessage(context, 'بوابة الضيوف واخدة بريك صغير.');
          }
        },
        onOpenOutsideRun: _openOutsideRun,
        onOpenCultureLab: _openCultureLab,
        onOpenPlayground: _openPlayground,
        onOpenDepartments: () => _openDepartments(catalog, stock),
        onOpenItem: _openItem,
        onCancel: _cancel,
      ),
      1 => _MenuView(
        catalogState: catalogState,
        stockState: stockState,
        category: _category,
        mood: _mood,
        moodOnly: _moodOnly,
        search: _search,
        onCategoryChanged: (category) => setState(() => _category = category),
        onMoodOnlyChanged: (value) => setState(() => _moodOnly = value),
        onSearchChanged: (value) =>
            setState(() => _search = value.trim().toLowerCase()),
        onOpenItem: _openItem,
      ),
      2 => _UsualView(
        ordersState: ordersState,
        onReorder: (line) => _reorder([line]),
      ),
      3 => _HistoryView(
        ordersState: ordersState,
        onReorder: (order) => _reorder(order.items),
        onCancel: _cancel,
      ),
      _ => HospitalityHubScreen(profile: widget.profile),
    };

    return Scaffold(
      extendBody: true,
      body: GlowBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _ClubHeader(profile: widget.profile),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey<int>(_selectedIndex),
                    child: currentPage,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_cart.isNotEmpty) ...[
              _MissionBagDock(
                quantity: _cartQuantity,
                isSubmitting: _submitting,
                onTap: _submitting ? null : () => _openCart(orders),
              ),
              const SizedBox(height: 10),
            ],
            _CyberBottomNav(
              selectedIndex: _selectedIndex,
              onSelected: (index) => setState(() => _selectedIndex = index),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClubHeader extends StatelessWidget {
  const _ClubHeader({required this.profile});

  final AppUserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: PremiumGlassCard(
            padding: const EdgeInsets.fromLTRB(11, 9, 9, 9),
            borderRadius: 23,
            blurSigma: 18,
            accent: AppColors.blue,
            backgroundOpacity: 0.42,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.magenta, AppColors.blue],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.magenta.withValues(alpha: 0.35),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.bolt_rounded, color: AppColors.white),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BidiText(
                        'أهلاً يا ${profile.greetingName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const BidiText(
                        'FOMO CLUB · الدنيا شغّالة',
                        style: TextStyle(
                          color: AppColors.blue,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                _HeaderAction(
                  tooltip: 'خروج',
                  icon: Icons.logout_rounded,
                  onTap: () async {
                    await ClubAudio.playExit();
                    await NotificationService.instance.unbindProfile(
                      profile.uid,
                    );
                    await FirebaseAuth.instance.signOut();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Kept for one release as a rollback reference while 2.1 is validated in production.
// ignore: unused_element
class _LegacyHomeView extends StatelessWidget {
  const _LegacyHomeView({
    required this.catalog,
    required this.stock,
    required this.ordersState,
    required this.mood,
    required this.onMoodChanged,
    required this.onOpenMenu,
    required this.onOpenUsual,
    required this.onOpenOutsideRun,
    required this.onOpenCultureLab,
    required this.onAddItem,
    required this.onCancel,
  });

  final List<FuelCatalogItem> catalog;
  final Map<String, bool> stock;
  final AsyncValue<List<PantryOrder>> ordersState;
  final FuelMood mood;
  final ValueChanged<FuelMood> onMoodChanged;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenUsual;
  final VoidCallback onOpenOutsideRun;
  final ValueChanged<int> onOpenCultureLab;
  final ValueChanged<FuelCatalogItem> onAddItem;
  final ValueChanged<PantryOrder> onCancel;

  @override
  Widget build(BuildContext context) {
    final active =
        ordersState.asData?.value
            .where((order) => order.status.isActive)
            .toList() ??
        const <PantryOrder>[];
    final signatures = catalog
        .where((item) => item.isSignature)
        .toList(growable: false);

    return _PageFrame(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.magenta.withValues(alpha: 0.34),
                  AppColors.blue.withValues(alpha: 0.24),
                  AppColors.surface,
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('الحالة دلوقتي', color: AppColors.gold),
                const SizedBox(height: 8),
                BidiText(
                  active.isEmpty
                      ? 'واضح إن الكافيين خذلك.'
                      : '${active.length} أوردر شغّال.',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    height: 1.28,
                  ),
                ),
                const SizedBox(height: 10),
                BidiText(
                  active.isEmpty
                      ? 'اختار مودك وإحنا هنفهم البانتري الباقي.'
                      : 'التتبع Live وبيتحرك لوحده؛ سيب زرار الـRefresh في حاله.',
                  style: const TextStyle(color: AppColors.muted, height: 1.45),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onOpenMenu,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                  ),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const BidiText(
                    'هات حاجة تفوق',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const SectionLabel('عاملين نفسنا حاسين بإيه؟', color: AppColors.blue),
          const SizedBox(height: 11),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (final option in FuelMood.values) ...[
                  _MoodCard(
                    mood: option,
                    selected: option == mood,
                    onTap: () => onMoodChanged(option),
                  ),
                  if (option != FuelMood.values.last) const SizedBox(width: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Row(
            children: [
              Expanded(
                child: BidiText(
                  'اختصارات النادي',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
              ),
              BidiText(
                'دوسة واحدة وعواقب كتير.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.sizeOf(context).width >= 700 ? 4 : 2,
            childAspectRatio: 1.35,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            children: [
              _ActionCard(
                icon: Icons.local_cafe_rounded,
                label: 'أوردر',
                helper: 'ركّب اللي يفوقك',
                color: AppColors.magenta,
                onTap: onOpenMenu,
              ),
              _ActionCard(
                icon: Icons.replay_rounded,
                label: 'المعتاد',
                helper: 'من غير قرارات',
                color: AppColors.blue,
                onTap: onOpenUsual,
              ),
              _ActionCard(
                icon: Icons.volunteer_activism_rounded,
                label: 'ابعت Boost',
                helper: 'ركن الروقان · شغال',
                color: AppColors.gold,
                onTap: () => onOpenCultureLab(1),
              ),
              _ActionCard(
                icon: Icons.delivery_dining_rounded,
                label: 'أوردر برّه',
                helper: 'طلب جماعي · Live',
                color: AppColors.success,
                onTap: onOpenOutsideRun,
              ),
            ],
          ),
          const SizedBox(height: 28),
          const SectionLabel('أوردرات شغّالة', color: AppColors.gold),
          const SizedBox(height: 11),
          ordersState.when(
            data: (_) => active.isEmpty
                ? const GlassCard(
                    child: Row(
                      children: [
                        Icon(Icons.radar_rounded, color: AppColors.muted),
                        SizedBox(width: 13),
                        Expanded(
                          child: BidiText(
                            'الـQueue هادية… هدوء مريب.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final order in active.take(2)) ...[
                        _ActiveOrderCard(
                          order: order,
                          onCancel: order.status == OrderStatus.pending
                              ? () => onCancel(order)
                              : null,
                        ),
                        if (order != active.take(2).last)
                          const SizedBox(height: 10),
                      ],
                    ],
                  ),
            loading: () => const GlassCard(
              child: LinearProgressIndicator(color: AppColors.blue),
            ),
            error: (_, _) => const GlassCard(
              child: BidiText(
                'التتبع نازل يجيب قهوة. جرّب Refresh بعد شوية.',
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          ),
          if (signatures.isNotEmpty) ...[
            const SizedBox(height: 30),
            Row(
              children: [
                const Expanded(
                  child: BidiText(
                    'خلطات FOMO',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton(
                  onPressed: onOpenMenu,
                  child: const BidiText('شوف كله'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 248,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: signatures.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) {
                  final item = signatures[index];
                  return _SignatureCard(
                    item: item,
                    available: item.isAvailable(stock),
                    onTap: item.isAvailable(stock)
                        ? () => onAddItem(item)
                        : null,
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView({
    required this.catalog,
    required this.stock,
    required this.ordersState,
    required this.agencyMoodState,
    required this.walletState,
    required this.mood,
    required this.category,
    required this.search,
    required this.onMoodChanged,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onOpenMenu,
    required this.onOpenUsual,
    required this.onOpenHospitality,
    required this.onOpenOutsideRun,
    required this.onOpenCultureLab,
    required this.onOpenPlayground,
    required this.onOpenDepartments,
    required this.onOpenItem,
    required this.onCancel,
  });

  final List<FuelCatalogItem> catalog;
  final Map<String, bool> stock;
  final AsyncValue<List<PantryOrder>> ordersState;
  final AsyncValue<AgencyMoodSnapshot> agencyMoodState;
  final AsyncValue<FomoWallet> walletState;
  final FuelMood mood;
  final FuelCategory? category;
  final String search;
  final ValueChanged<FuelMood> onMoodChanged;
  final ValueChanged<FuelCategory?> onCategoryChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenUsual;
  final VoidCallback onOpenHospitality;
  final VoidCallback onOpenOutsideRun;
  final ValueChanged<int> onOpenCultureLab;
  final VoidCallback onOpenPlayground;
  final VoidCallback onOpenDepartments;
  final void Function(FuelCatalogItem item, Object heroTag) onOpenItem;
  final ValueChanged<PantryOrder> onCancel;

  @override
  Widget build(BuildContext context) {
    final active =
        ordersState.asData?.value
            .where((order) => order.status.isActive)
            .toList() ??
        const <PantryOrder>[];
    final featured =
        catalog.where((item) {
          if (!item.isActive) return false;
          if (category != null && item.category != category) return false;
          if (search.isNotEmpty &&
              !'${item.name} ${item.description}'.toLowerCase().contains(
                search,
              )) {
            return false;
          }
          return true;
        }).toList()..sort((a, b) {
          if (a.isSignature != b.isSignature) return a.isSignature ? -1 : 1;
          return a.sortOrder.compareTo(b.sortOrder);
        });
    const homeCategories = <FuelCategory?>[
      null,
      FuelCategory.hot,
      FuelCategory.cold,
      FuelCategory.specials,
    ];

    return _PageFrame(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 170),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionLabel(
                      'روتين إنقاذ الوكالة',
                      color: AppColors.magenta,
                    ),
                    SizedBox(height: 7),
                    BidiText(
                      'أفكار كبيرة.\nالبطارية بتودّع.',
                      style: TextStyle(
                        fontSize: 30,
                        height: 1.32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
              ),
              _LivePulse(count: active.length),
            ],
          ),
          const SizedBox(height: 20),
          _AgencySearchBar(onChanged: onSearchChanged),
          const SizedBox(height: 14),
          _AgencyMoodMeter(
            moodState: agencyMoodState,
            walletState: walletState,
          ),
          const SizedBox(height: 13),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (final option in homeCategories) ...[
                  _CategoryPill(
                    label: option == null ? 'كله' : option.label,
                    icon: option?.icon ?? Icons.grid_view_rounded,
                    selected: category == option,
                    onTap: () => onCategoryChanged(option),
                  ),
                  if (option != homeCategories.last) const SizedBox(width: 9),
                ],
              ],
            ),
          ),
          const SizedBox(height: 23),
          Row(
            children: [
              const Expanded(
                child: BidiText(
                  'اختار الضرر المناسب',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenMenu,
                child: const BidiText('شوف المنيو كلها'),
              ),
            ],
          ),
          const SizedBox(height: 2),
          if (featured.isEmpty)
            const PremiumGlassCard(
              accent: AppColors.blue,
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'مفيش حاجة بالمواصفات دي',
                message:
                    'جرّب قسم تاني أو غيّر البحث. القهوة مش واخدة الموضوع شخصي.',
              ),
            )
          else
            SizedBox(
              height: 390,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                itemCount: featured.length,
                itemBuilder: (_, index) {
                  final item = featured[index];
                  final heroTag = 'home-fuel-${item.id}';
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == featured.length - 1 ? 0 : 14,
                    ),
                    child: _OverlappingFuelCard(
                      item: item,
                      available: item.isAvailable(stock),
                      heroTag: heroTag,
                      onTap: () => onOpenItem(item, heroTag),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 30),
          const SectionLabel('عامل إيه بجد؟', color: AppColors.blue),
          const SizedBox(height: 10),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (final option in FuelMood.values)
                _MoodSelectorPill(
                  mood: option,
                  selected: option == mood,
                  onTap: () => onMoodChanged(option),
                ),
            ],
          ),
          const SizedBox(height: 28),
          const SectionLabel('أوردرات شغّالة', color: AppColors.magenta),
          const SizedBox(height: 11),
          ordersState.when(
            data: (_) => active.isEmpty
                ? const PremiumGlassCard(
                    accent: AppColors.blue,
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.radar_rounded, color: AppColors.blue),
                        SizedBox(width: 13),
                        Expanded(
                          child: BidiText(
                            'الـQueue هادية زيادة عن اللزوم… مريبة.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final order in active.take(2)) ...[
                        _ActiveOrderCard(
                          order: order,
                          onCancel: order.status == OrderStatus.pending
                              ? () => onCancel(order)
                              : null,
                        ),
                        if (order != active.take(2).last)
                          const SizedBox(height: 10),
                      ],
                    ],
                  ),
            loading: () => const PremiumGlassCard(
              accent: AppColors.blue,
              child: LinearProgressIndicator(color: AppColors.blue),
            ),
            error: (_, _) => const PremiumGlassCard(
              accent: AppColors.magenta,
              child: BidiText(
                'التتبع واخد بريك قهوة. اعمل Refresh كمان شوية.',
                style: TextStyle(color: AppColors.magenta),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Row(
            children: [
              Expanded(
                child: BidiText(
                  'اللقطات السريعة',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              BidiText(
                'دوسة واحدة والدنيا تتحرك.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.sizeOf(context).width >= 700 ? 4 : 2,
            childAspectRatio: 1.3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            children: [
              _ActionCard(
                icon: Icons.local_cafe_rounded,
                label: 'المنيو كلها',
                helper: 'ركّب أوردرِك',
                color: AppColors.magenta,
                imageAsset: 'assets/images/experience/shortcut_full_menu.webp',
                onTap: onOpenMenu,
              ),
              _ActionCard(
                icon: Icons.replay_rounded,
                label: 'المعتاد',
                helper: 'من غير وجع قرارات',
                color: AppColors.blue,
                imageAsset: 'assets/images/experience/shortcut_my_usual.webp',
                onTap: onOpenUsual,
              ),
              _ActionCard(
                icon: Icons.workspace_premium_rounded,
                label: 'ضيف عندنا',
                helper: 'ضيافة · Live',
                color: AppColors.gold,
                imageAsset: 'assets/images/experience/shortcut_host_guest.webp',
                onTap: onOpenHospitality,
              ),
              _ActionCard(
                icon: Icons.delivery_dining_rounded,
                label: 'أوردر برّه',
                helper: 'أوردر جماعي · Live',
                color: AppColors.blue,
                imageAsset:
                    'assets/images/experience/shortcut_outside_run.webp',
                onTap: onOpenOutsideRun,
              ),
              _ActionCard(
                icon: Icons.volunteer_activism_rounded,
                label: 'ابعت دفعة',
                helper: 'ركن الروقان · شغال',
                color: AppColors.magenta,
                imageAsset: 'assets/images/fuel/cappuccino.webp',
                onTap: () => onOpenCultureLab(1),
              ),
              _ActionCard(
                icon: Icons.science_rounded,
                label: 'ركن الروقان',
                helper: 'مرح · أفكار · نبض',
                color: AppColors.gold,
                imageAsset: 'assets/images/fuel/purple_rush.webp',
                onTap: () => onOpenCultureLab(0),
              ),
              _ActionCard(
                icon: Icons.apartment_rounded,
                label: 'مشروبات الأقسام',
                helper: 'توقيع كل تيم',
                color: AppColors.blue,
                onTap: onOpenDepartments,
              ),
              _ActionCard(
                icon: Icons.sports_esports_rounded,
                label: 'فاصل دماغك',
                helper: '3 ألعاب · من غير نت',
                color: AppColors.gold,
                onTap: onOpenPlayground,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuView extends StatelessWidget {
  const _MenuView({
    required this.catalogState,
    required this.stockState,
    required this.category,
    required this.mood,
    required this.moodOnly,
    required this.search,
    required this.onCategoryChanged,
    required this.onMoodOnlyChanged,
    required this.onSearchChanged,
    required this.onOpenItem,
  });

  final AsyncValue<List<FuelCatalogItem>> catalogState;
  final AsyncValue<Map<String, bool>> stockState;
  final FuelCategory? category;
  final FuelMood mood;
  final bool moodOnly;
  final String search;
  final ValueChanged<FuelCategory?> onCategoryChanged;
  final ValueChanged<bool> onMoodOnlyChanged;
  final ValueChanged<String> onSearchChanged;
  final void Function(FuelCatalogItem item, Object heroTag) onOpenItem;

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
      child: catalogState.when(
        data: (catalog) {
          final stock = stockState.asData?.value ?? const <String, bool>{};
          final filtered = catalog
              .where((item) {
                if (!item.isActive) return false;
                if (category != null && item.category != category) return false;
                if (moodOnly && !item.moods.contains(mood)) return false;
                if (search.isNotEmpty &&
                    !'${item.name} ${item.description}'.toLowerCase().contains(
                      search,
                    )) {
                  return false;
                }
                return true;
              })
              .toList(growable: false);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                sliver: SliverList.list(
                  children: [
                    const BidiText(
                      'المنيو اللي بتفوق الوكالة',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const BidiText(
                      'اختار وعدّل براحتك، والباقي على البانتري.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 18),
                    _AgencySearchBar(onChanged: onSearchChanged),
                    const SizedBox(height: 13),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'كله',
                            selected: category == null,
                            onTap: () => onCategoryChanged(null),
                          ),
                          for (final option in FuelCategory.values) ...[
                            const SizedBox(width: 8),
                            _FilterChip(
                              label: option.label,
                              selected: category == option,
                              onTap: () => onCategoryChanged(option),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    _MoodOnlyToggle(
                      value: moodOnly,
                      mood: mood,
                      onChanged: onMoodOnlyChanged,
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
              if (filtered.isEmpty)
                const SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.no_food_rounded,
                    title: 'ولا اختيار راكب على البحث ده',
                    message: 'غيّر القسم أو المود أو كلمة البحث.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 170),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      final columns = width >= 1000
                          ? 4
                          : width >= 660
                          ? 3
                          : 2;
                      return SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: width < 420 ? 0.60 : 0.66,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final item = filtered[index];
                          final available = item.isAvailable(stock);
                          final heroTag = 'menu-fuel-${item.id}';
                          return _FuelItemCard(
                            item: item,
                            available: available,
                            heroTag: heroTag,
                            onTap: () => onOpenItem(item, heroTag),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.magenta),
        ),
        error: (_, _) => const EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'المنيو واخدة بريك',
          message: 'استنى ثواني واعمل Refresh. مفيش إعدادات تقنية مطلوبة منك.',
        ),
      ),
    );
  }
}

class _UsualView extends StatelessWidget {
  const _UsualView({required this.ordersState, required this.onReorder});

  final AsyncValue<List<PantryOrder>> ordersState;
  final ValueChanged<FuelOrderLine> onReorder;

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
      child: ordersState.when(
        data: (orders) {
          final entries = <String, _UsualEntry>{};
          for (final order in orders.where(
            (order) => order.status != OrderStatus.cancelled,
          )) {
            for (final line in order.items) {
              final current = entries[line.fingerprint];
              entries[line.fingerprint] = _UsualEntry(
                line: line,
                count: (current?.count ?? 0) + 1,
                lastOrdered: order.createdAt,
              );
            }
          }
          final usuals = entries.values.toList()
            ..sort((a, b) {
              final count = b.count.compareTo(a.count);
              return count != 0
                  ? count
                  : b.lastOrdered.compareTo(a.lastOrdered);
            });

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 170),
            children: [
              const BidiText(
                'المعتاد بتاعي',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const BidiText(
                'القرار الوحيد اللي مش محتاج Meeting.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              if (usuals.isEmpty)
                const EmptyState(
                  icon: Icons.replay_rounded,
                  title: 'لسه معندكش معتاد',
                  message: 'اطلب أول مرة وإحنا هنفتكر كل التفاصيل.',
                )
              else
                for (final entry in usuals.take(8)) ...[
                  PremiumGlassCard(
                    padding: const EdgeInsets.all(12),
                    borderRadius: 24,
                    blurSigma: 16,
                    accent: AppColors.blue,
                    backgroundOpacity: 0.52,
                    child: Row(
                      children: [
                        FuelPhoto(
                          asset: entry.line.imageAsset,
                          width: 82,
                          height: 82,
                          borderRadius: 18,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BidiText(
                                entry.line.itemName,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              BidiText(
                                entry.line.optionsSummary,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 5),
                              BidiText(
                                '${entry.count} أوردر',
                                style: const TextStyle(
                                  color: AppColors.blue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          onPressed: () => onReorder(entry.line),
                          icon: const Icon(Icons.replay_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 11),
                ],
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (_, _) => const EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'المعتاد مستخبي شوية',
          message: 'طلباتك محفوظة؛ جرّب Refresh بعد لحظة والدنيا هتظهر.',
        ),
      ),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({
    required this.ordersState,
    required this.onReorder,
    required this.onCancel,
  });

  final AsyncValue<List<PantryOrder>> ordersState;
  final ValueChanged<PantryOrder> onReorder;
  final ValueChanged<PantryOrder> onCancel;

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
      child: ordersState.when(
        data: (orders) => ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 170),
          children: [
            const BidiText(
              'كل طلباتي',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const BidiText(
              'الأرشيف اللي بيفكّرك إنت بتفوق بإيه.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            if (orders.isEmpty)
              const EmptyState(
                icon: Icons.history_rounded,
                title: 'الهيستوري لسه على نضافة',
                message: 'أول أوردر هيظهر هنا بالتتبع وإعادة الطلب.',
              )
            else
              for (final order in orders) ...[
                _HistoryCard(
                  order: order,
                  onReorder: () => onReorder(order),
                  onCancel: order.status == OrderStatus.pending
                      ? () => onCancel(order)
                      : null,
                ),
                const SizedBox(height: 11),
              ],
          ],
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (_, _) => const EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'الهيستوري بيحمّل على مهله',
          message: 'جرّب Refresh بعد لحظة. تفاصيل التشغيل مش هتظهر هنا.',
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.045),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
            ),
            child: Icon(
              icon,
              color: AppColors.white.withValues(alpha: 0.72),
              size: 19,
            ),
          ),
        ),
      ),
    );
  }
}

class _AgencySearchBar extends StatelessWidget {
  const _AgencySearchBar({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 22,
      blurSigma: 18,
      accent: AppColors.blue,
      backgroundOpacity: 0.46,
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'دوّر على مشروب أو سناك…',
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.blue),
          suffixIcon: Padding(
            padding: const EdgeInsets.all(9),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [AppColors.magenta, AppColors.blue],
                ),
              ),
              child: const Icon(
                Icons.tune_rounded,
                size: 18,
                color: AppColors.white,
              ),
            ),
          ),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected
                ? AppColors.magenta.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.045),
            border: Border.all(
              color: selected
                  ? AppColors.magenta
                  : Colors.white.withValues(alpha: 0.1),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.magenta.withValues(alpha: 0.25),
                      blurRadius: 18,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.magenta : AppColors.muted,
              ),
              const SizedBox(width: 7),
              BidiText(
                label,
                style: TextStyle(
                  color: selected ? AppColors.white : AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoodOnlyToggle extends StatelessWidget {
  const _MoodOnlyToggle({
    required this.value,
    required this.mood,
    required this.onChanged,
  });

  final bool value;
  final FuelMood mood;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = mood == FuelMood.exhausted
        ? AppColors.magenta
        : AppColors.blue;
    return PremiumGlassCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      borderRadius: 20,
      blurSigma: 14,
      accent: accent,
      backgroundOpacity: 0.42,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              color: accent.withValues(alpha: 0.14),
            ),
            child: Icon(mood.icon, color: accent, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BidiText(
                  'ورّيني اختيارات «${mood.shortLabel}» بس',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 3),
                BidiText(
                  mood.helper,
                  style: const TextStyle(color: AppColors.muted, fontSize: 9.5),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AgencyMoodMeter extends StatelessWidget {
  const _AgencyMoodMeter({required this.moodState, required this.walletState});

  final AsyncValue<AgencyMoodSnapshot> moodState;
  final AsyncValue<FomoWallet> walletState;

  @override
  Widget build(BuildContext context) {
    final snapshot =
        moodState.asData?.value ??
        const AgencyMoodSnapshot(
          stressOrders: 0,
          chillOrders: 0,
          totalOrders: 0,
        );
    final level = snapshot.level;
    final color = switch (level) {
      AgencyMoodLevel.highStress => AppColors.danger,
      AgencyMoodLevel.balanced => AppColors.gold,
      AgencyMoodLevel.chill => AppColors.blue,
    };
    final coins = walletState.asData?.value.balance;
    return PremiumGlassCard(
      blurSigma: 0,
      accent: color,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: color.withValues(alpha: 0.14),
                ),
                child: Icon(Icons.device_thermostat_rounded, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      level.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    BidiText(
                      moodState.hasError
                          ? 'المؤشر بياخد نفسه؛ هيظهر تلقائي لما الداتا توصل.'
                          : level.subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (coins != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: BidiText(
                    '$coins كوين',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: snapshot.totalOrders == 0 ? 0.5 : snapshot.stressRatio,
              minHeight: 8,
              backgroundColor: AppColors.blue.withValues(alpha: 0.24),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const BidiText(
                'رايق',
                style: TextStyle(color: AppColors.blue, fontSize: 8),
              ),
              const Spacer(),
              BidiText(
                snapshot.totalOrders == 0
                    ? 'مستني أول أوردر'
                    : '${snapshot.totalOrders} أوردر النهارده',
                style: const TextStyle(color: AppColors.muted, fontSize: 8),
              ),
              const Spacer(),
              const BidiText(
                'بيغلي',
                style: TextStyle(color: AppColors.danger, fontSize: 8),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LivePulse extends StatelessWidget {
  const _LivePulse({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final color = count == 0 ? AppColors.blue : AppColors.magenta;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.48)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.18), blurRadius: 20),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [BoxShadow(color: color, blurRadius: 9)],
                ),
              ),
              const SizedBox(width: 7),
              BidiText(
                '$count شغّال',
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const BidiText(
            'أوردرات',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlappingFuelCard extends StatelessWidget {
  const _OverlappingFuelCard({
    required this.item,
    required this.available,
    required this.heroTag,
    required this.onTap,
  });

  final FuelCatalogItem item;
  final bool available;
  final Object heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = item.isSignature ? AppColors.magenta : AppColors.blue;
    return Semantics(
      button: true,
      label: 'افتح ${item.name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 276,
          height: 382,
          child: Opacity(
            opacity: available ? 1 : 0.52,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 86,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: PremiumGlassCard(
                    padding: const EdgeInsets.fromLTRB(18, 116, 18, 17),
                    borderRadius: 34,
                    blurSigma: 24,
                    accent: accent,
                    backgroundOpacity: 0.62,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _TinyTag(
                              label: item.isSignature
                                  ? 'خلطة FOMO'
                                  : item.category.label,
                              color: accent,
                            ),
                            const Spacer(),
                            Icon(
                              available
                                  ? Icons.bolt_rounded
                                  : Icons.power_off_rounded,
                              color: accent,
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        BidiText(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 21,
                            height: 1.34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 7),
                        BidiText(
                          available
                              ? item.description
                              : 'خلص مؤقتًا. واضح إن البن أعلن إضراب.',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            height: 1.48,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const BidiText(
                                    'مستوى الإفاقة',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  BidiText(
                                    '${item.fuelLevel}% · ${item.fuelLevelLabel}',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [AppColors.magenta, AppColors.blue],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: accent.withValues(alpha: 0.34),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.arrow_outward_rounded,
                                color: AppColors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 33,
                  right: 33,
                  height: 202,
                  child: Hero(
                    tag: heroTag,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(46),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.magenta.withValues(alpha: 0.28),
                            blurRadius: 34,
                            offset: const Offset(-10, 14),
                          ),
                          BoxShadow(
                            color: AppColors.blue.withValues(alpha: 0.3),
                            blurRadius: 38,
                            offset: const Offset(12, 14),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(46),
                        child: ColoredBox(
                          color: AppColors.black,
                          child: FuelPhoto(
                            asset: item.imageAsset,
                            width: double.infinity,
                            height: double.infinity,
                            borderRadius: 0,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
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

class _TinyTag extends StatelessWidget {
  const _TinyTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: BidiText(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 7.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _MoodSelectorPill extends StatelessWidget {
  const _MoodSelectorPill({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final FuelMood mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = mood == FuelMood.exhausted
        ? AppColors.magenta
        : AppColors.blue;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: selected
                ? accent.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.04),
            border: Border.all(
              color: selected ? accent : Colors.white.withValues(alpha: 0.1),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.24),
                      blurRadius: 16,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                mood.icon,
                size: 16,
                color: selected ? accent : AppColors.muted,
              ),
              const SizedBox(width: 7),
              BidiText(
                mood.shortLabel,
                style: TextStyle(
                  color: selected ? AppColors.white : AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissionBagDock extends StatelessWidget {
  const _MissionBagDock({
    required this.quantity,
    required this.isSubmitting,
    required this.onTap,
  });

  final int quantity;
  final bool isSubmitting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: PremiumGlassCard(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
          borderRadius: 24,
          blurSigma: 24,
          accent: AppColors.magenta,
          onTap: onTap,
          backgroundOpacity: 0.82,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: const LinearGradient(
                    colors: [AppColors.magenta, AppColors.blue],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.magenta.withValues(alpha: 0.35),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: isSubmitting
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Icon(
                        Icons.shopping_bag_rounded,
                        color: AppColors.white,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      '$quantity حاجة في الأوردر',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const BidiText(
                      'راجع، حدّد معاد، أو فعّل طلب النجدة',
                      style: TextStyle(color: AppColors.muted, fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.magenta),
            ],
          ),
        ),
      ),
    );
  }
}

class _CyberBottomNav extends StatelessWidget {
  const _CyberBottomNav({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = <_NavItemData>[
    _NavItemData(icon: Icons.home_rounded, label: 'الرئيسية'),
    _NavItemData(icon: Icons.local_cafe_rounded, label: 'المنيو'),
    _NavItemData(icon: Icons.replay_rounded, label: 'المعتاد'),
    _NavItemData(icon: Icons.history_rounded, label: 'طلباتي'),
    _NavItemData(icon: Icons.workspace_premium_rounded, label: 'الضيوف'),
  ];

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: PremiumGlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
          borderRadius: 28,
          blurSigma: 24,
          accent: AppColors.blue,
          backgroundOpacity: 0.88,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (var index = 0; index < _items.length; index++)
                  Expanded(
                    child: _NavSlot(
                      item: _items[index],
                      selected: selectedIndex == index,
                      onTap: () => onSelected(index),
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

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0x44D90077), Color(0x33005CFF)],
                  )
                : null,
            border: Border.all(
              color: selected
                  ? AppColors.magenta.withValues(alpha: 0.55)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item.icon,
                color: selected ? AppColors.white : AppColors.muted,
                size: selected ? 22 : 20,
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: BidiText(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? AppColors.magenta : AppColors.muted,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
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

class _NavItemData {
  const _NavItemData({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: child,
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final FuelMood mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 166,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? mood.color.withValues(alpha: 0.17)
              : AppColors.surface.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? mood.color.withValues(alpha: 0.8)
                : Colors.white.withValues(alpha: 0.09),
          ),
        ),
        child: Row(
          children: [
            Icon(mood.icon, color: selected ? mood.color : AppColors.muted),
            const SizedBox(width: 9),
            Expanded(
              child: BidiText(
                mood.shortLabel,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: selected ? AppColors.white : AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.helper,
    required this.color,
    required this.onTap,
    this.imageAsset,
  });

  final IconData icon;
  final String label;
  final String helper;
  final Color color;
  final VoidCallback onTap;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    final card = PremiumGlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 22,
      blurSigma: 14,
      accent: color,
      backgroundOpacity: 0.48,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageAsset != null)
            Image.asset(
              imageAsset!,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.black.withValues(alpha: 0.08),
                  AppColors.black.withValues(alpha: 0.48),
                  AppColors.black.withValues(alpha: 0.96),
                ],
                stops: const [0, 0.46, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.black.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: color.withValues(alpha: 0.42)),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                BidiText(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: AppColors.black, blurRadius: 12)],
                  ),
                ),
                const SizedBox(height: 3),
                BidiText(
                  helper,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: 0.68),
                    fontSize: 10,
                    shadows: const [
                      Shadow(color: AppColors.black, blurRadius: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
      child: PressableScale(onTap: onTap, child: card),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class _SignatureCard extends StatelessWidget {
  const _SignatureCard({
    required this.item,
    required this.available,
    required this.onTap,
  });

  final FuelCatalogItem item;
  final bool available;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 205,
      child: Opacity(
        opacity: available ? 1 : 0.48,
        child: GlassCard(
          padding: const EdgeInsets.all(10),
          borderColor: AppColors.magenta.withValues(alpha: 0.35),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FuelPhoto(
                asset: item.imageAsset,
                width: double.infinity,
                height: 148,
                borderRadius: 18,
              ),
              const SizedBox(height: 10),
              BidiText(
                item.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              BidiText(
                available ? item.description : 'خلصان دلوقتي',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: available ? AppColors.muted : AppColors.danger,
                  fontSize: 10,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _CategoryPill(
      label: label,
      icon: Icons.bolt_rounded,
      selected: selected,
      onTap: onTap,
    );
  }
}

class _FuelItemCard extends StatelessWidget {
  const _FuelItemCard({
    required this.item,
    required this.available,
    required this.heroTag,
    required this.onTap,
  });

  final FuelCatalogItem item;
  final bool available;
  final Object heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Opacity(
        opacity: available ? 1 : 0.52,
        child: PremiumGlassCard(
          padding: const EdgeInsets.all(9),
          borderRadius: 25,
          blurSigma: 18,
          accent: item.isSignature ? AppColors.magenta : AppColors.blue,
          backgroundOpacity: 0.58,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: heroTag,
                      child: FuelPhoto(
                        asset: item.imageAsset,
                        width: double.infinity,
                        borderRadius: 18,
                      ),
                    ),
                    if (item.isSignature)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const BidiText(
                            'خلطة FOMO',
                            style: TextStyle(
                              color: AppColors.magenta,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ),
                    if (!available)
                      const Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.black,
                            borderRadius: BorderRadius.all(Radius.circular(99)),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            child: BidiText(
                              'خلصان',
                              style: TextStyle(
                                color: AppColors.danger,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              BidiText(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                flex: 2,
                child: BidiText(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    height: 1.48,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Icon(item.category.icon, size: 15, color: item.accent),
                  const SizedBox(width: 5),
                  Expanded(
                    child: BidiText(
                      item.category.label.toUpperCase(),
                      style: TextStyle(
                        color: item.accent,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.add_circle_rounded,
                    size: 21,
                    color: AppColors.white,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({required this.order, this.onCancel});

  final PantryOrder order;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final color = switch (order.status) {
      OrderStatus.pending => AppColors.blue,
      OrderStatus.preparing => AppColors.magenta,
      OrderStatus.onTheWay => AppColors.blue,
      OrderStatus.served => AppColors.magenta,
      OrderStatus.cancelled => AppColors.muted,
    };

    return PremiumGlassCard(
      accent: color,
      borderRadius: 24,
      blurSigma: 18,
      backgroundOpacity: 0.56,
      child: Column(
        children: [
          Row(
            children: [
              FuelPhoto(
                asset: order.items.isEmpty ? '' : order.items.first.imageAsset,
                width: 58,
                height: 58,
                borderRadius: 16,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      order.shortSummary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    BidiText(
                      order.status.label.toUpperCase(),
                      style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (onCancel != null)
                TextButton(onPressed: onCancel, child: const BidiText('إلغاء')),
            ],
          ),
          const SizedBox(height: 16),
          OrderTrackingTimeline(order: order),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.order,
    required this.onReorder,
    this.onCancel,
  });

  final PantryOrder order;
  final VoidCallback onReorder;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final color = switch (order.priority) {
      OrderPriority.vip => AppColors.magenta,
      OrderPriority.emergency => AppColors.magenta,
      OrderPriority.boosted => AppColors.gold,
      OrderPriority.scheduled => AppColors.blue,
      OrderPriority.standard => AppColors.magenta,
    };
    return PremiumGlassCard(
      accent: color,
      borderRadius: 24,
      blurSigma: 18,
      backgroundOpacity: 0.54,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: BidiText(
                  order.priority.label.toUpperCase(),
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Spacer(),
              BidiText(
                _dateLabel(order.createdAt),
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 13),
          BidiText(
            order.shortSummary,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          BidiText(
            order.items.map((line) => line.optionsSummary).toSet().join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              BidiText(
                order.status.label.toUpperCase(),
                style: TextStyle(
                  color: order.status == OrderStatus.cancelled
                      ? AppColors.magenta
                      : AppColors.blue,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              if (onCancel != null)
                TextButton(onPressed: onCancel, child: const BidiText('إلغاء')),
              TextButton.icon(
                onPressed: onReorder,
                icon: const Icon(Icons.replay_rounded, size: 17),
                label: const BidiText('اطلبه تاني'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _dateLabel(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) return 'حالًا';
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inMinutes < 60) {
      return 'من ${difference.inMinutes.clamp(0, 59)} د';
    }
    if (difference.inHours < 24) return 'من ${difference.inHours} س';
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _UsualEntry {
  const _UsualEntry({
    required this.line,
    required this.count,
    required this.lastOrdered,
  });

  final FuelOrderLine line;
  final int count;
  final DateTime lastOrdered;
}
