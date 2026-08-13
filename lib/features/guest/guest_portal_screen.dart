import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../fuel/fuel_models.dart';
import '../fuel/fuel_repository.dart';
import '../fuel/fuel_widgets.dart';
import '../fuel/item_detail_screen.dart';
import '../orders/order_models.dart';
import '../orders/order_tracking_timeline.dart';

class GuestPassLink {
  const GuestPassLink({
    required this.sessionId,
    required this.code,
    this.isOfficeEntry = false,
  });

  const GuestPassLink.officeEntry()
    : sessionId = '',
      code = '',
      isOfficeEntry = true;

  final String sessionId;
  final String code;
  final bool isOfficeEntry;

  static GuestPassLink? fromUri(Uri uri) {
    Uri candidate = uri;
    final fragment = uri.fragment.trim();
    if (fragment.isNotEmpty) {
      final parsed = Uri.tryParse(
        fragment.startsWith('/') ? fragment : '/$fragment',
      );
      if (parsed != null && parsed.pathSegments.contains('guest')) {
        candidate = parsed;
      }
    }
    if (!candidate.pathSegments.contains('guest')) return null;
    final session = (candidate.queryParameters['session'] ?? '').trim();
    final code = (candidate.queryParameters['code'] ?? '').trim().toUpperCase();
    if (session.isEmpty && code.isEmpty) {
      return const GuestPassLink.officeEntry();
    }
    if (!RegExp(r'^[A-Za-z0-9]{10,80}$').hasMatch(session) ||
        !RegExp(r'^[A-Z0-9]{8}$').hasMatch(code)) {
      return null;
    }
    return GuestPassLink(sessionId: session, code: code);
  }
}

class GuestPortalScreen extends ConsumerStatefulWidget {
  const GuestPortalScreen({super.key, required this.link});

  final GuestPassLink link;

  @override
  ConsumerState<GuestPortalScreen> createState() => _GuestPortalScreenState();
}

class _GuestPortalScreenState extends ConsumerState<GuestPortalScreen> {
  Future<_GuestPassView>? _passFuture;
  final List<FuelOrderLine> _cart = <FuelOrderLine>[];
  String? _orderId;
  bool _submitting = false;

  FirebaseFunctions get _functions =>
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  @override
  void initState() {
    super.initState();
    if (!widget.link.isOfficeEntry) {
      _passFuture = _redeemPass();
    }
  }

  Future<User> _ensureGuestAuth() async {
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      final credential = await FirebaseAuth.instance.signInAnonymously();
      user = credential.user;
    }
    if (user == null) throw StateError('guest-auth');
    return user;
  }

  Future<_GuestPassView> _redeemPass() async {
    await _ensureGuestAuth();
    final result = await _functions.httpsCallable('redeemGuestPass').call({
      'session_id': widget.link.sessionId,
      'code': widget.link.code,
    });
    if (result.data is! Map) throw StateError('guest-pass');
    ref.invalidate(fuelCatalogProvider);
    return _GuestPassView.fromMap(
      Map<String, dynamic>.from(result.data as Map),
    );
  }

  Future<_GuestPassView> _startOfficeSession({
    required String guestName,
    required String allergies,
  }) async {
    await _ensureGuestAuth();
    final result = await _functions
        .httpsCallable('startOfficeGuestSession')
        .call({'guest_name': guestName, 'allergies': allergies});
    if (result.data is! Map) throw StateError('office-guest-pass');
    ref.invalidate(fuelCatalogProvider);
    return _GuestPassView.fromMap(
      Map<String, dynamic>.from(result.data as Map),
    );
  }

  void _beginOfficeSession(String guestName, String allergies) {
    setState(() {
      _passFuture = _startOfficeSession(
        guestName: guestName,
        allergies: allergies,
      );
    });
  }

  void _retry() {
    setState(() {
      _passFuture = widget.link.isOfficeEntry ? null : _redeemPass();
    });
  }

  Future<void> _openItem(FuelCatalogItem item) async {
    final line = await ItemDetailScreen.show(
      context,
      item: item,
      heroTag: 'guest-${item.id}',
      available: item.isActive && item.inventoryAvailable,
    );
    if (line == null || !mounted) return;
    final index = _cart.indexWhere(
      (existing) => existing.fingerprint == line.fingerprint,
    );
    setState(() {
      if (index == -1) {
        if (_cart.length < 20) _cart.add(line);
      } else {
        _cart[index] = _cart[index].copyWith(
          quantity: (_cart[index].quantity + line.quantity)
              .clamp(1, 10)
              .toInt(),
        );
      }
    });
    showActionMessage(context, '${line.itemName} اتحط في الأوردر.');
  }

  int get _cartQuantity =>
      _cart.fold<int>(0, (total, line) => total + line.quantity);

  Future<void> _reviewAndSend(_GuestPassView pass) async {
    if (_cart.isEmpty || _submitting) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _GuestCartSheet(
        lines: _cart,
        onRemove: (index) {
          setState(() => _cart.removeAt(index));
          Navigator.pop(sheetContext, false);
        },
      ),
    );
    if (confirmed != true || !mounted || _cart.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final result = await _functions.httpsCallable('placeGuestOrder').call({
        'session_id': pass.sessionId,
        'items': _cart.map((line) => line.toMap()).toList(growable: false),
      });
      final data = result.data is Map
          ? Map<String, dynamic>.from(result.data as Map)
          : const <String, dynamic>{};
      final id = (data['order_id'] ?? '').toString();
      if (id.isEmpty) throw StateError('order-id');
      if (!mounted) return;
      setState(() {
        _orderId = id;
        _cart.clear();
      });
      showActionMessage(context, 'أوردرِك وصل البانتري. تابع الرحلة من هنا.');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الأوردر ما اتحركش. اعمل Refresh للمنيو وجرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_passFuture == null) {
      return _OfficeGuestEntry(onStart: _beginOfficeSession);
    }
    return FutureBuilder<_GuestPassView>(
      future: _passFuture!,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const FullPageLoader(label: 'بنجهزلك منيو FOMO');
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _GuestError(
            onRetry: _retry,
            officeEntry: widget.link.isOfficeEntry,
          );
        }
        final pass = snapshot.data!;
        return Scaffold(
          extendBody: true,
          body: GlowBackdrop(
            child: SafeArea(
              bottom: false,
              child: _orderId == null
                  ? _GuestMenu(
                      pass: pass,
                      catalogState: ref.watch(fuelCatalogProvider),
                      onOpenItem: _openItem,
                    )
                  : _GuestOrderTracking(
                      pass: pass,
                      orderId: _orderId!,
                      onOrderAgain: () => setState(() => _orderId = null),
                    ),
            ),
          ),
          bottomNavigationBar: _orderId == null && _cart.isNotEmpty
              ? SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  child: PremiumGlassCard(
                    padding: const EdgeInsets.fromLTRB(12, 9, 9, 9),
                    borderRadius: 24,
                    accent: AppColors.gold,
                    blurSigma: 22,
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: AppColors.gold.withValues(alpha: 0.16),
                          ),
                          alignment: Alignment.center,
                          child: BidiText(
                            '$_cartQuantity',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BidiText(
                                'أوردرِك جاهز للمراجعة',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                              BidiText(
                                'بص عليه مرة أخيرة وابعت',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: _submitting
                              ? null
                              : () => _reviewAndSend(pass),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.black,
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const BidiText(
                                  'راجع وابعت',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _GuestMenu extends StatelessWidget {
  const _GuestMenu({
    required this.pass,
    required this.catalogState,
    required this.onOpenItem,
  });

  final _GuestPassView pass;
  final AsyncValue<List<FuelCatalogItem>> catalogState;
  final ValueChanged<FuelCatalogItem> onOpenItem;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: catalogState.when(
          data: (catalog) {
            final available = catalog
                .where((item) => item.isActive && item.inventoryAvailable)
                .toList(growable: false);
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  sliver: SliverToBoxAdapter(child: _GuestWelcome(pass: pass)),
                ),
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(18, 8, 18, 12),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: BidiText(
                            'اختار اللي على مزاجك',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        BidiText(
                          'منيو VIP',
                          style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (available.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.local_cafe_outlined,
                      title: 'المنيو بتتظبط',
                      message:
                          'استنى لحظة واعمل Refresh. الضيافة جاية في السكة.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 140),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final item = available[index];
                        return _GuestFuelCard(
                          item: item,
                          onTap: () => onOpenItem(item),
                        );
                      }, childCount: available.length),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 245,
                            mainAxisExtent: 292,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                          ),
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          ),
          error: (_, _) => const EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'المنيو أخدت بريك',
            message: 'اعمل Refresh بعد ثواني والدنيا هترجع.',
          ),
        ),
      ),
    );
  }
}

class _GuestWelcome extends StatelessWidget {
  const _GuestWelcome({required this.pass});

  final _GuestPassView pass;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accent: AppColors.gold,
      blurSigma: 24,
      backgroundOpacity: 0.62,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.gold, AppColors.magenta],
                  ),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.black,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.45),
                  ),
                ),
                child: BidiText(
                  pass.vip ? 'ضيف VIP' : 'ضيف FOMO',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          BidiText(
            'نورت FOMO يا ${pass.guestName}',
            style: const TextStyle(
              fontSize: 27,
              height: 1.35,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          BidiText(
            '${pass.room} · اطلب براحتك وإحنا هنجيبها لحد عندك.',
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
          if (pass.allergies.isNotEmpty) ...[
            const SizedBox(height: 12),
            BidiText(
              'ملاحظة الحساسية متسجلة: ${pass.allergies}',
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestFuelCard extends StatelessWidget {
  const _GuestFuelCard({required this.item, required this.onTap});

  final FuelCatalogItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      padding: const EdgeInsets.all(10),
      borderRadius: 23,
      blurSigma: 16,
      accent: item.isSignature ? AppColors.gold : item.accent,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'guest-${item.id}',
            child: FuelPhoto(
              asset: item.imageAsset,
              width: double.infinity,
              height: 145,
              borderRadius: 17,
            ),
          ),
          const SizedBox(height: 10),
          BidiText(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Expanded(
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
          Row(
            children: [
              Icon(item.category.icon, color: item.accent, size: 15),
              const SizedBox(width: 5),
              Expanded(
                child: BidiText(
                  item.category.label,
                  style: TextStyle(
                    color: item.accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(
                Icons.add_circle_rounded,
                color: AppColors.white,
                size: 21,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GuestOrderTracking extends StatelessWidget {
  const _GuestOrderTracking({
    required this.pass,
    required this.orderId,
    required this.onOrderAgain,
  });

  final _GuestPassView pass;
  final String orderId;
  final VoidCallback onOrderAgain;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('orders')
              .doc(orderId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(22),
                child: EmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'وقت الـPass خلص',
                  message:
                      'الأوردر عند البانتري تمام، بس لينك التتبع المؤقت قفل.',
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              );
            }
            final document = snapshot.data!;
            if (!document.exists) {
              return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'الأوردر لسه بيتسجل',
                message: 'ثواني وهتظهر الرحلة كاملة هنا.',
              );
            }
            final order = PantryOrder.fromFirestore(document);
            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 40),
              children: [
                const FomoBrand(compact: true),
                const SizedBox(height: 24),
                BidiText(
                  'تمام يا ${pass.guestName}، سيبها علينا',
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                BidiText(
                  '${pass.room} · التتبع Live وهيتحرك لوحده.',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 20),
                PremiumGlassCard(
                  accent: order.priority == OrderPriority.vip
                      ? AppColors.gold
                      : AppColors.blue,
                  blurSigma: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BidiText(
                        order.shortSummary,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 18),
                      OrderTrackingTimeline(order: order),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (order.status == OrderStatus.served ||
                    order.status == OrderStatus.cancelled)
                  OutlinedButton.icon(
                    onPressed: onOrderAgain,
                    icon: const Icon(Icons.replay_rounded),
                    label: const BidiText('اطلب حاجة تانية'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GuestCartSheet extends StatelessWidget {
  const _GuestCartSheet({required this.lines, required this.onRemove});

  final List<FuelOrderLine> lines;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 680),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: SizedBox(width: 44, child: Divider(thickness: 4)),
            ),
            const SizedBox(height: 18),
            const BidiText(
              'راجع أوردرِك',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            const BidiText(
              'لو كله تمام ابعته، والباقي علينا.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            for (var index = 0; index < lines.length; index++) ...[
              GlassCard(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    FuelPhoto(
                      asset: lines[index].imageAsset,
                      width: 62,
                      height: 62,
                      borderRadius: 15,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BidiText(
                            '${lines[index].quantity}× ${lines[index].itemName}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 3),
                          BidiText(
                            lines[index].optionsSummary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'شيل من الأوردر',
                      onPressed: () => onRemove(index),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.black,
                ),
                icon: const Icon(Icons.send_rounded),
                label: const BidiText(
                  'ابعت للبانتري',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfficeGuestEntry extends StatefulWidget {
  const _OfficeGuestEntry({required this.onStart});

  final void Function(String guestName, String allergies) onStart;

  @override
  State<_OfficeGuestEntry> createState() => _OfficeGuestEntryState();
}

class _OfficeGuestEntryState extends State<_OfficeGuestEntry> {
  final _nameController = TextEditingController();
  final _allergiesController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  void _continue() {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      showActionMessage(context, 'اكتب اسم من حرفين على الأقل.', error: true);
      return;
    }
    widget.onStart(name, _allergiesController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: PremiumGlassCard(
                  accent: AppColors.gold,
                  blurSigma: 0,
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: AppColors.gold,
                        size: 58,
                      ),
                      const SizedBox(height: 16),
                      const BidiText(
                        'أهلاً بيك في FOMO Club',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const BidiText(
                        'عرّفنا اسمك، وبعدها هتدخل على المنيو مباشرة. الـQR ده ثابت ومش محتاج Pass جديد.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, height: 1.55),
                      ),
                      const SizedBox(height: 22),
                      TextField(
                        controller: _nameController,
                        maxLength: 80,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'اسم الضيف · Guest name',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _allergiesController,
                        maxLength: 160,
                        minLines: 2,
                        maxLines: 3,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _continue(),
                        decoration: const InputDecoration(
                          labelText: 'حساسية أو ملاحظة · اختياري',
                          prefixIcon: Icon(Icons.health_and_safety_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: _continue,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: AppColors.black,
                          ),
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const BidiText(
                            'افتح المنيو',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const BidiText(
                        'الجلسة مؤقتة لحماية طلبات الضيوف، إنما رابط المكتب نفسه ثابت.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestError extends StatelessWidget {
  const _GuestError({required this.onRetry, required this.officeEntry});

  final VoidCallback onRetry;
  final bool officeEntry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlowBackdrop(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: PremiumGlassCard(
                accent: AppColors.gold,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.qr_code_2_rounded,
                      color: AppColors.gold,
                      size: 54,
                    ),
                    const SizedBox(height: 17),
                    BidiText(
                      officeEntry
                          ? 'الدخول محتاج محاولة كمان'
                          : 'الـQR ده مش شغال دلوقتي',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    BidiText(
                      officeEntry
                          ? 'راجع اتصال الإنترنت وجرّب تاني. رابط المكتب ثابت ومش بينتهي.'
                          : 'ممكن يكون انتهى أو لسه بيتفعّل. خلي الـHost يطلع Pass جديد وجرب تاني.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const BidiText('جرّب تاني'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestPassView {
  const _GuestPassView({
    required this.sessionId,
    required this.guestName,
    required this.room,
    required this.guestCount,
    required this.vip,
    required this.allergies,
    required this.expiresAt,
  });

  final String sessionId;
  final String guestName;
  final String room;
  final int guestCount;
  final bool vip;
  final String allergies;
  final DateTime expiresAt;

  factory _GuestPassView.fromMap(Map<String, dynamic> data) {
    return _GuestPassView(
      sessionId: (data['session_id'] ?? '').toString(),
      guestName: (data['guest_name'] ?? 'ضيف FOMO').toString(),
      room: (data['room'] ?? 'أوضة الاجتماع').toString(),
      guestCount: ((data['guest_count'] as num?)?.toInt() ?? 1)
          .clamp(1, 10)
          .toInt(),
      vip: data['vip'] == true,
      allergies: (data['allergies'] ?? '').toString(),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(
        (data['expires_at_ms'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}
