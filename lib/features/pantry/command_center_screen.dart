import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/club_audio.dart';
import '../../core/release_config.dart';
import '../../core/ui.dart';
import '../auth/app_user.dart';
import '../auth/user_repository.dart';
import '../culture_lab/culture_lab_screen.dart';
import '../fuel/fuel_models.dart';
import '../fuel/fuel_repository.dart';
import '../fuel/fuel_widgets.dart';
import '../fuel/catalog_admin_sheet.dart';
import '../fuel/inventory_admin_sheet.dart';
import '../hospitality/hospitality_ops_view.dart';
import '../hospitality/hospitality_repository.dart';
import '../notifications/notification_service.dart';
import '../orders/order_models.dart';
import '../orders/order_repositories.dart';
import '../outside_run/outside_run_screen.dart';

class CommandCenterScreen extends ConsumerStatefulWidget {
  const CommandCenterScreen({
    super.key,
    required this.profile,
    this.canManageUsers = false,
    this.initialIndex = 0,
  });

  final AppUserProfile profile;
  final bool canManageUsers;
  final int initialIndex;

  @override
  ConsumerState<CommandCenterScreen> createState() =>
      _CommandCenterScreenState();
}

class _CommandCenterScreenState extends ConsumerState<CommandCenterScreen> {
  late int _selectedIndex;

  @override
  void didUpdateWidget(covariant CommandCenterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.canManageUsers && _selectedIndex > 3) {
      _selectedIndex = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex
        .clamp(0, widget.canManageUsers ? 4 : 3)
        .toInt();
    if (widget.canManageUsers) {
      Future.microtask(() async {
        try {
          await ref.read(fuelRepositoryProvider).seedIfEmpty();
        } catch (_) {
          // The Catalog tab provides a visible retry if Firebase is not ready.
        }
        try {
          await ref.read(hospitalityRepositoryProvider).seedRoomsIfEmpty();
        } catch (_) {
          // Hospitality keeps its local room fallback until Firebase is ready.
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stockAttention =
        ref
            .watch(ingredientStockProvider)
            .asData
            ?.value
            .where((item) => item.needsAttention)
            .length ??
        0;
    final pages = <Widget>[
      _QueueView(profile: widget.profile),
      HospitalityOpsView(profile: widget.profile),
      _InventoryView(canCreate: widget.canManageUsers),
      _CatalogView(canEdit: widget.canManageUsers),
      if (widget.canManageUsers) _TeamView(currentUserId: widget.profile.uid),
    ];

    final destinations = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        selectedIcon: Icon(Icons.receipt_long_rounded),
        label: 'الأوردرات',
      ),
      const NavigationDestination(
        icon: Icon(Icons.workspace_premium_outlined),
        selectedIcon: Icon(Icons.workspace_premium_rounded),
        label: 'الضيوف',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: stockAttention > 0,
          label: BidiText('$stockAttention'),
          child: const Icon(Icons.inventory_2_outlined),
        ),
        selectedIcon: Badge(
          isLabelVisible: stockAttention > 0,
          label: BidiText('$stockAttention'),
          child: const Icon(Icons.inventory_2_rounded),
        ),
        label: 'المخزون',
      ),
      const NavigationDestination(
        icon: Icon(Icons.menu_book_outlined),
        selectedIcon: Icon(Icons.menu_book_rounded),
        label: 'المنيو',
      ),
      if (widget.canManageUsers)
        const NavigationDestination(
          icon: Icon(Icons.group_outlined),
          selectedIcon: Icon(Icons.group_rounded),
          label: 'الفريق',
        ),
    ];

    return Scaffold(
      body: GlowBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 8, 10),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.blue, AppColors.magenta],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.radar_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionLabel('لوحة التحكم', color: AppColors.blue),
                          BidiText(
                            'FOMO COMMAND',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'أدوات FOMO',
                      icon: const Icon(Icons.apps_rounded),
                      onSelected: (value) {
                        if (value == 'culture') {
                          if (!ReleaseConfigController
                              .instance
                              .config
                              .cultureLabEnabled) {
                            showActionMessage(
                              context,
                              'ركن الروقان واخد بريك صغير.',
                            );
                            return;
                          }
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CultureLabScreen(profile: widget.profile),
                            ),
                          );
                        }
                        if (value == 'outside') {
                          if (!ReleaseConfigController
                              .instance
                              .config
                              .outsideRunEnabled) {
                            showActionMessage(
                              context,
                              'أوردر برّه مش متاح دلوقتي.',
                            );
                            return;
                          }
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  OutsideRunScreen(profile: widget.profile),
                            ),
                          );
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'culture',
                          child: ListTile(
                            leading: Icon(Icons.science_rounded),
                            title: BidiText('ركن الروقان'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        PopupMenuItem(
                          value: 'outside',
                          child: ListTile(
                            leading: Icon(Icons.delivery_dining_rounded),
                            title: BidiText('أوردر برّه'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    RoleBadge(role: widget.profile.role),
                    IconButton(
                      tooltip: 'خروج',
                      onPressed: () async {
                        await ClubAudio.playExit();
                        await NotificationService.instance.unbindProfile(
                          widget.profile.uid,
                        );
                        await FirebaseAuth.instance.signOut();
                      },
                      icon: const Icon(Icons.logout_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SmoothIndexedStack(
                  index: _selectedIndex,
                  children: pages,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: NavigationBar(
          height: 72,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: destinations,
        ),
      ),
    );
  }
}

class _QueueView extends ConsumerWidget {
  const _QueueView({required this.profile});

  final AppUserProfile profile;

  Future<void> _advance(
    BuildContext context,
    WidgetRef ref,
    PantryOrder order,
  ) async {
    try {
      await ref.read(orderRepositoryProvider).advanceOrder(order, profile.uid);
    } catch (_) {
      if (context.mounted) {
        showActionMessage(
          context,
          'الـQueue علّقت لحظة. جرّب تحرّك الطلب تاني.',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(activeOrdersProvider);
    return _CommandFrame(
      child: state.when(
        data: (orders) {
          final vip = orders
              .where((order) => order.priority == OrderPriority.vip)
              .length;
          final emergency = orders
              .where((order) => order.priority == OrderPriority.emergency)
              .length;
          final boosted = orders
              .where((order) => order.priority == OrderPriority.boosted)
              .length;
          final scheduled = orders
              .where((order) => order.priority == OrderPriority.scheduled)
              .length;
          return RefreshIndicator(
            color: AppColors.blue,
            onRefresh: () async => ref.invalidate(activeOrdersProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: BidiText(
                        'شغل البانتري Live',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    _CountPill(
                      label: '${orders.length} شغّال',
                      color: AppColors.blue,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const BidiText(
                  'VIP ← نجدة ← كوين/محجوز ← عادي',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _QueueStat(
                        label: 'VIP',
                        value: '$vip',
                        color: AppColors.gold,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QueueStat(
                        label: 'نجدة',
                        value: '$emergency',
                        color: AppColors.danger,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QueueStat(
                        label: 'كوين/محجوز',
                        value: '${boosted + scheduled}',
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (orders.isEmpty)
                  const EmptyState(
                    icon: Icons.done_all_rounded,
                    title: 'الـQueue فاضية',
                    message: 'استمتع بالهدوء… هو مش بيطوّل أصلًا.',
                  )
                else
                  for (final order in orders) ...[
                    _OrderQueueCard(
                      order: order,
                      onAdvance: () => _advance(context, ref, order),
                    ),
                    const SizedBox(height: 13),
                  ],
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (_, _) => const EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'الـQUEUE واخدة بريك',
          message:
              'استنى ثواني واعمل Refresh؛ تفاصيل التشغيل مش محتاج تظهر هنا.',
        ),
      ),
    );
  }
}

class _OrderQueueCard extends StatelessWidget {
  const _OrderQueueCard({required this.order, required this.onAdvance});

  final PantryOrder order;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final accent = switch (order.priority) {
      OrderPriority.vip => AppColors.gold,
      OrderPriority.emergency => AppColors.danger,
      OrderPriority.boosted => AppColors.gold,
      OrderPriority.scheduled => AppColors.blue,
      OrderPriority.standard => AppColors.magenta,
    };

    return GlassCard(
      borderColor: accent.withValues(alpha: 0.52),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CountPill(
                label: order.priority.label.toUpperCase(),
                color: accent,
              ),
              if (order.mood != null) ...[
                const SizedBox(width: 8),
                Icon(order.mood!.icon, size: 17, color: order.mood!.color),
                const SizedBox(width: 4),
                BidiText(
                  order.mood!.shortLabel.toUpperCase(),
                  style: TextStyle(
                    color: order.mood!.color,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
              if (order.isCultureBoost) ...[
                const SizedBox(width: 8),
                const _CountPill(
                  label: 'دفعة معنوية',
                  color: AppColors.magenta,
                ),
              ],
              const Spacer(),
              BidiText(
                _timeLabel(order, context),
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.15),
                foregroundColor: accent,
                child: BidiText(
                  order.userName.isEmpty
                      ? '?'
                      : order.userName[0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      order.userName,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    BidiText(
                      [
                        if (order.desk?.isNotEmpty == true) order.desk!,
                        order.status.label.toUpperCase(),
                      ].join(' · '),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              BidiText(
                '${order.totalQuantity} حاجة',
                style: TextStyle(
                  color: accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (order.isHospitality) ...[
            const SizedBox(height: 11),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _CountPill(
                  label: (order.serviceProtocol ?? 'hospitality')
                      .replaceAll('_', ' ')
                      .toUpperCase(),
                  color: AppColors.gold,
                ),
                if (order.guestLanguage?.isNotEmpty == true)
                  _CountPill(
                    label: order.guestLanguage!.toUpperCase(),
                    color: AppColors.blue,
                  ),
                if (order.boardroom)
                  const _CountPill(label: 'Boardroom', color: AppColors.gold),
                if (order.noKnock)
                  const _CountPill(label: 'من غير خبط', color: AppColors.blue),
                if (order.leaveQuietly)
                  const _CountPill(
                    label: 'سيبه وامشي بهدوء',
                    color: AppColors.magenta,
                  ),
              ],
            ),
            if (order.allergies?.isNotEmpty == true) ...[
              const SizedBox(height: 9),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.30),
                  ),
                ),
                child: BidiText(
                  'حساسية / أكل مخصوص: ${order.allergies}',
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          for (final line in order.items) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                children: [
                  FuelPhoto(
                    asset: line.imageAsset,
                    width: 54,
                    height: 54,
                    borderRadius: 14,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BidiText(
                          '${line.quantity}× ${line.itemName}',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        BidiText(
                          line.optionsSummary,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            height: 1.42,
                          ),
                        ),
                        if (line.note.isNotEmpty)
                          BidiText(
                            'ملحوظة: ${line.note}',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (order.emergencyReason?.isNotEmpty == true) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: BidiText(
                'طلب نجدة: ${order.emergencyReason}',
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (order.songRequest.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.blue.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.blue.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.music_note_rounded, color: AppColors.blue),
                  const SizedBox(width: 9),
                  Expanded(
                    child: BidiText(
                      'شغّل: ${order.songRequest}',
                      style: const TextStyle(
                        color: AppColors.blue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (order.coinsSpent > 0) ...[
            const BidiText(
              'رشوة قانونية بـ50 كوين · مشّي الأوردر قبل الطلبات العادية.',
              style: TextStyle(
                color: AppColors.gold,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 51,
            child: FilledButton.icon(
              onPressed: onAdvance,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: BidiText(
                order.status.nextAction ?? 'خلصنا',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _timeLabel(PantryOrder order, BuildContext context) {
    if (order.scheduledFor != null) {
      final time = TimeOfDay.fromDateTime(order.scheduledFor!);
      return 'ميعاده ${time.format(context)}';
    }
    if (order.createdAt.millisecondsSinceEpoch == 0) return 'حالًا';
    final difference = DateTime.now().difference(order.createdAt);
    if (difference.inMinutes < 1) return 'حالًا';
    if (difference.inMinutes < 60) return 'من ${difference.inMinutes} د';
    if (difference.inHours < 24) return 'من ${difference.inHours} س';
    return 'من ${difference.inDays} يوم';
  }
}

class _InventoryView extends ConsumerStatefulWidget {
  const _InventoryView({required this.canCreate});

  final bool canCreate;

  @override
  ConsumerState<_InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends ConsumerState<_InventoryView> {
  String _search = '';
  String? _category;
  bool _alertsOnly = false;
  String? _busyId;

  double _stepFor(IngredientStock stock) {
    final unit = stock.unit.toLowerCase();
    return unit == 'kg' || unit.contains('كيلو') ? 0.5 : 1;
  }

  Future<void> _setQuantity(
    IngredientStock stock,
    double quantity, {
    double? reorderLevel,
  }) async {
    if (_busyId != null) return;
    setState(() => _busyId = stock.id);
    try {
      await ref
          .read(fuelRepositoryProvider)
          .setIngredientStock(
            stock,
            quantity: quantity,
            reorderLevel: reorderLevel,
          );
      if (!mounted) return;
      final status = quantity <= 0
          ? 'خلص من المخزون'
          : quantity <= (reorderLevel ?? stock.reorderLevel)
          ? 'قرب يخلص'
          : 'مخزونه اتحدّث';
      showActionMessage(
        context,
        '${stock.name}: $status. الموظفين بيشوفوا متاح ولا لأ بس.',
      );
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'المخزون ما اتحدّثش المرة دي. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _editStock(IngredientStock stock) async {
    if (widget.canCreate) {
      final edited = await InventoryAdminSheet.show(context, initial: stock);
      if (edited == null || !mounted) return;
      setState(() => _busyId = stock.id);
      try {
        await ref.read(fuelRepositoryProvider).upsertIngredient(edited);
        if (mounted) {
          showActionMessage(context, '${edited.name} اتحدّث في المخزون.');
        }
      } catch (_) {
        if (mounted) {
          showActionMessage(
            context,
            'التعديل ما اتحفظش. جرّب تاني.',
            error: true,
          );
        }
      } finally {
        if (mounted) setState(() => _busyId = null);
      }
      return;
    }
    final quantityController = TextEditingController(text: '${stock.quantity}');
    final reorderController = TextEditingController(
      text: '${stock.reorderLevel}',
    );
    final result = await showDialog<List<double>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: BidiText(stock.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: quantityController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'الكمية الحالية (${stock.unit})',
                prefixIcon: const Icon(Icons.inventory_2_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reorderController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'نبّهني عند (${stock.unit})',
                prefixIcon: const Icon(Icons.notifications_active_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const BidiText('سيبها'),
          ),
          FilledButton(
            onPressed: () {
              final quantity = double.tryParse(quantityController.text.trim());
              final reorder = double.tryParse(reorderController.text.trim());
              if (quantity == null ||
                  reorder == null ||
                  quantity < 0 ||
                  reorder < 0) {
                return;
              }
              Navigator.pop(dialogContext, [quantity, reorder]);
            },
            child: const BidiText('احفظ المخزون'),
          ),
        ],
      ),
    );
    quantityController.dispose();
    reorderController.dispose();
    if (result == null || !mounted) return;
    await _setQuantity(stock, result[0], reorderLevel: result[1]);
  }

  Future<void> _createStock() async {
    final created = await InventoryAdminSheet.show(context);
    if (created == null || !mounted) return;
    setState(() => _busyId = created.id);
    try {
      await ref.read(fuelRepositoryProvider).upsertIngredient(created);
      if (mounted) {
        showActionMessage(context, '${created.name} اتضاف للمخزون. تمام كده.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'المكوّن ما اتضافش. راجع الكود والبيانات وجرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ingredientStockProvider);
    return _CommandFrame(
      child: state.when(
        data: (stock) {
          final categories = stock.map((item) => item.category).toSet().toList()
            ..sort();
          final filtered = stock
              .where((item) {
                if (_alertsOnly && !item.needsAttention) return false;
                if (_category != null && item.category != _category) {
                  return false;
                }
                if (_search.isNotEmpty &&
                    !'${item.name} ${item.category}'.toLowerCase().contains(
                      _search,
                    )) {
                  return false;
                }
                return true;
              })
              .toList(growable: false);
          final low = stock.where((item) => item.isLow).length;
          final out = stock.where((item) => item.isOut).length;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: BidiText(
                      'المخزون',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (widget.canCreate)
                    FilledButton.icon(
                      onPressed: _busyId == null ? _createStock : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const BidiText('مكوّن جديد'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              const BidiText(
                'الأرقام دي لفريق البانتري والأدمن بس. الموظف بيشوف الصنف متاح ولا لأ من غير تفاصيل المخزون.',
                style: TextStyle(color: AppColors.muted, height: 1.45),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _QueueStat(
                      label: 'تمام',
                      value: '${stock.length - low - out}',
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QueueStat(
                      label: 'قرب يخلص',
                      value: '$low',
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QueueStat(
                      label: 'خلص',
                      value: '$out',
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
              if (low + out > 0) ...[
                const SizedBox(height: 12),
                PremiumGlassCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 20,
                  blurSigma: 14,
                  accent: out > 0 ? AppColors.danger : AppColors.gold,
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: out > 0 ? AppColors.danger : AppColors.gold,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: BidiText(
                          out > 0
                              ? '$out خلصوا · $low قربوا يخلصوا'
                              : '$low وصلوا لحد إعادة الطلب',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _alertsOnly = true),
                        child: const BidiText('شوفهم'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                onChanged: (value) =>
                    setState(() => _search = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'دوّر على بن، لبن، أكواب…',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 11),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    FilterChip(
                      label: const BidiText('كله'),
                      selected: _category == null && !_alertsOnly,
                      onSelected: (_) => setState(() {
                        _category = null;
                        _alertsOnly = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      avatar: const Icon(Icons.warning_amber_rounded, size: 17),
                      label: const BidiText('تنبيهات'),
                      selected: _alertsOnly,
                      onSelected: (value) =>
                          setState(() => _alertsOnly = value),
                    ),
                    for (final category in categories) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        label: BidiText(category.toUpperCase()),
                        selected: _category == category && !_alertsOnly,
                        onSelected: (_) => setState(() {
                          _category = category;
                          _alertsOnly = false;
                        }),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (stock.isEmpty)
                const EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'المخزون فاضي',
                  message: 'الأدمن يضيف أول مكوّن أو يرجّع الأصناف الأساسية.',
                )
              else if (filtered.isEmpty)
                const EmptyState(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'مفيش حاجة على الفلتر ده',
                  message: 'مفيش تنبيهات مطابقة، وده الهدوء الحلو.',
                )
              else
                for (var index = 0; index < filtered.length; index++) ...[
                  _StockCard(
                    stock: filtered[index],
                    busy: _busyId == filtered[index].id,
                    onDecrease: () => _setQuantity(
                      filtered[index],
                      filtered[index].quantity - _stepFor(filtered[index]),
                    ),
                    onIncrease: () => _setQuantity(
                      filtered[index],
                      filtered[index].quantity + _stepFor(filtered[index]),
                    ),
                    onMarkOut: () => _setQuantity(filtered[index], 0),
                    onEdit: () => _editStock(filtered[index]),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.blue),
        ),
        error: (error, _) => isFirestorePermissionDenied(error)
            ? const Padding(
                padding: EdgeInsets.all(20),
                child: FirestoreAccessNotice(area: 'المخزون الخاص'),
              )
            : const EmptyState(
                icon: Icons.lock_outline_rounded,
                title: 'المخزون مش متاح دلوقتي',
                message: 'الستوك مش جاهز دلوقتي. جرّب Refresh بعد لحظة.',
              ),
      ),
    );
  }
}

class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.stock,
    required this.busy,
    required this.onDecrease,
    required this.onIncrease,
    required this.onMarkOut,
    required this.onEdit,
  });

  final IngredientStock stock;
  final bool busy;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onMarkOut;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final color = stock.isOut
        ? AppColors.danger
        : stock.isLow
        ? AppColors.gold
        : AppColors.success;
    final status = stock.isOut
        ? 'خلصان'
        : stock.isLow
        ? 'قرب يخلص · اطلب عند ${stock.reorderLevel} ${stock.unit}'
        : 'المخزون تمام';

    final leading = Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(15),
      ),
      child: busy
          ? Padding(
              padding: const EdgeInsets.all(13),
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
          : Icon(
              stock.isOut
                  ? Icons.remove_shopping_cart_rounded
                  : stock.isLow
                  ? Icons.warning_amber_rounded
                  : Icons.check_rounded,
              color: color,
            ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BidiText(
          stock.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 3),
        BidiText(
          '${stock.category.toUpperCase()} · $status',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 8.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
    final menu = PopupMenuButton<String>(
      enabled: !busy,
      onSelected: (value) {
        if (value == 'edit') onEdit();
        if (value == 'out') onMarkOut();
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: BidiText('الكمية والتنبيه بالظبط')),
        PopupMenuItem(value: 'out', child: BidiText('علّمه خلصان')),
      ],
    );
    final quantityControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'قلّل المخزون',
          onPressed: busy || stock.quantity <= 0 ? null : onDecrease,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 66,
          child: BidiText(
            stock.quantityLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        IconButton(
          tooltip: 'زوّد المخزون',
          onPressed: busy ? null : onIncrease,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: PremiumGlassCard(
        padding: const EdgeInsets.fromLTRB(13, 11, 9, 11),
        borderRadius: 22,
        blurSigma: 14,
        accent: color,
        backgroundOpacity: 0.54,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 520;
            if (compact) {
              return Column(
                children: [
                  Row(
                    children: [
                      leading,
                      const SizedBox(width: 12),
                      Expanded(child: details),
                      menu,
                    ],
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: quantityControls,
                  ),
                ],
              );
            }
            return Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(child: details),
                quantityControls,
                menu,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CatalogView extends ConsumerWidget {
  const _CatalogView({required this.canEdit});

  final bool canEdit;

  Future<void> _seed(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(fuelRepositoryProvider).seedFuelStation();
      if (context.mounted) {
        showActionMessage(context, 'الأصناف الأساسية والمخزون رجعوا.');
      }
    } catch (_) {
      if (context.mounted) {
        showActionMessage(
          context,
          'المنيو ما اتجهزتش المرة دي. جرّب RESTORE تاني.',
          error: true,
        );
      }
    }
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    FuelCatalogItem item,
    bool active,
  ) async {
    try {
      await ref.read(fuelRepositoryProvider).setCatalogActive(item, active);
    } catch (_) {
      if (context.mounted) {
        showActionMessage(
          context,
          'تعديل المنيو علّق لحظة. جرّب تاني.',
          error: true,
        );
      }
    }
  }

  Future<void> _editItem(
    BuildContext context,
    WidgetRef ref, {
    FuelCatalogItem? item,
    required List<IngredientStock> ingredients,
  }) async {
    final edited = await CatalogAdminSheet.show(
      context,
      ingredients: ingredients,
      initial: item,
    );
    if (edited == null || !context.mounted) return;
    try {
      await ref.read(fuelRepositoryProvider).upsertCatalogItem(edited);
      if (context.mounted) {
        showActionMessage(
          context,
          item == null
              ? '${edited.name} نزل على المنيو. عاش.'
              : '${edited.name} اتعدّل على المنيو.',
        );
      }
    } catch (_) {
      if (context.mounted) {
        showActionMessage(
          context,
          'الصنف ما اتحفظش. راجع المكوّنات والصورة وجرّب تاني.',
          error: true,
        );
      }
    }
  }

  Future<void> _deleteItem(
    BuildContext context,
    WidgetRef ref,
    FuelCatalogItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: BidiText('نمّسح ${item.name}؟'),
        content: const BidiText(
          'الحذف نهائي من المنيو. لو ناوي ترجّعه بعدين، اقفله بالسويتش أحسن.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const BidiText('سيبه'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const BidiText('امسحه'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(fuelRepositoryProvider).deleteCatalogItem(item);
      if (context.mounted) {
        showActionMessage(context, '${item.name} اتمسح من المنيو.');
      }
    } catch (_) {
      if (context.mounted) {
        showActionMessage(context, 'الحذف ما تمّش. جرّب تاني.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(fuelCatalogProvider);
    final ingredients =
        ref.watch(ingredientStockProvider).asData?.value ??
        const <IngredientStock>[];
    return _CommandFrame(
      child: state.when(
        data: (catalog) => ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          children: [
            Row(
              children: [
                const Expanded(
                  child: BidiText(
                    'المنيو',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
                  ),
                ),
                if (canEdit) ...[
                  IconButton(
                    tooltip: 'رجّع الأصناف الأساسية',
                    onPressed: () => _seed(context, ref),
                    icon: const Icon(Icons.settings_backup_restore_rounded),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: ingredients.isEmpty
                        ? null
                        : () =>
                              _editItem(context, ref, ingredients: ingredients),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const BidiText('صنف جديد'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            BidiText(
              canEdit
                  ? 'ضيف وعدّل ووقف أي صنف من هنا؛ من غير كود ولا لف على Firebase.'
                  : 'عرض مباشر للمنيو. التعديل والإضافة من حساب الأدمن.',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            if (catalog.isEmpty)
              EmptyState(
                icon: Icons.menu_book_rounded,
                title: 'المنيو فاضية',
                message: canEdit
                    ? 'دوس رجوع الأصناف الأساسية أو ضيف أول صنف.'
                    : 'الأدمن لسه بيجهز المنيو.',
              )
            else
              for (final item in catalog) ...[
                GlassCard(
                  padding: const EdgeInsets.all(11),
                  child: Row(
                    children: [
                      FuelPhoto(
                        asset: item.imageAsset,
                        width: 68,
                        height: 68,
                        borderRadius: 16,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BidiText(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            BidiText(
                              '${item.category.label} · ${item.ingredientIds.length} مكوّن',
                              style: TextStyle(
                                color: item.accent,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            BidiText(
                              item.description,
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
                      if (canEdit)
                        PopupMenuButton<String>(
                          tooltip: 'إعدادات الصنف',
                          onSelected: (value) {
                            if (value == 'edit') {
                              _editItem(
                                context,
                                ref,
                                item: item,
                                ingredients: ingredients,
                              );
                            }
                            if (value == 'delete') {
                              _deleteItem(context, ref, item);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: BidiText('عدّل الصنف'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: BidiText('امسح نهائي'),
                            ),
                          ],
                        ),
                      Switch.adaptive(
                        value: item.isActive,
                        activeTrackColor: AppColors.success,
                        onChanged: canEdit
                            ? (value) => _toggle(context, ref, item, value)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.magenta),
        ),
        error: (_, _) => const EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'المنيو مش متاحة دلوقتي',
          message: 'المنيو مش جاهزة دلوقتي. جرّب Refresh بعد لحظة.',
        ),
      ),
    );
  }
}

class _TeamView extends ConsumerWidget {
  const _TeamView({required this.currentUserId});

  final String currentUserId;

  Future<void> _setRole(
    BuildContext context,
    WidgetRef ref,
    AppUserProfile user,
    AppRole role,
  ) async {
    try {
      await ref.read(userRepositoryProvider).updateRole(user.uid, role);
      if (context.mounted) {
        showActionMessage(context, '${user.displayName} بقى ${role.label}.');
      }
    } catch (_) {
      if (context.mounted) {
        showActionMessage(
          context,
          'الصلاحية ما اتغيرتش. جرّب تاني.',
          error: true,
        );
      }
    }
  }

  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    AppUserProfile user,
    bool active,
  ) async {
    try {
      await ref.read(userRepositoryProvider).updateActive(user.uid, active);
    } catch (_) {
      if (context.mounted) {
        showActionMessage(
          context,
          'الحساب ما اتحدّثش. جرّب تاني.',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(allUsersProvider);
    return _CommandFrame(
      child: state.when(
        data: (users) => ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          children: [
            const BidiText(
              'صلاحيات الفريق',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const BidiText(
              'فعّل الحساب وحدد له موظف أو بانتري أو أدمن.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            for (final user in users) ...[
              _UserAccessCard(
                user: user,
                isCurrentAdmin: user.uid == currentUserId,
                onRoleChanged: (role) => _setRole(context, ref, user, role),
                onActiveChanged: (active) =>
                    _setActive(context, ref, user, active),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (_, _) => const EmptyState(
          icon: Icons.group_off_outlined,
          title: 'قائمة الفريق مش متاحة',
          message: 'قائمة الفريق علّقت لحظة. جرّب Refresh من غير تفاصيل تقنية.',
        ),
      ),
    );
  }
}

class _UserAccessCard extends StatelessWidget {
  const _UserAccessCard({
    required this.user,
    required this.isCurrentAdmin,
    required this.onRoleChanged,
    required this.onActiveChanged,
  });

  final AppUserProfile user;
  final bool isCurrentAdmin;
  final ValueChanged<AppRole> onRoleChanged;
  final ValueChanged<bool> onActiveChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.gold.withValues(alpha: 0.14),
                foregroundColor: AppColors.gold,
                child: BidiText(
                  user.displayName.isEmpty
                      ? '?'
                      : user.displayName[0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      user.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    BidiText(
                      user.email,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: user.isActive,
                activeTrackColor: AppColors.success,
                onChanged: isCurrentAdmin ? null : onActiveChanged,
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AppRole>(
            key: ValueKey('${user.uid}-${user.role.name}'),
            initialValue: user.role,
            decoration: const InputDecoration(
              labelText: 'الصلاحية',
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
            items: [
              for (final role in AppRole.values)
                DropdownMenuItem(value: role, child: BidiText(role.label)),
            ],
            onChanged: isCurrentAdmin
                ? null
                : (role) {
                    if (role != null && role != user.role) onRoleChanged(role);
                  },
          ),
          if (isCurrentAdmin)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BidiText(
                  'صلاحية الأدمن بتاعتك محمية.',
                  style: TextStyle(color: AppColors.muted, fontSize: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommandFrame extends StatelessWidget {
  const _CommandFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: child,
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: BidiText(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _QueueStat extends StatelessWidget {
  const _QueueStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderColor: color.withValues(alpha: 0.24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BidiText(
            value,
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          BidiText(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
