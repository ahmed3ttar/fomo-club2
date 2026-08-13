import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../orders/order_models.dart';
import 'fuel_models.dart';
import 'fuel_widgets.dart';

class FuelCartSubmission {
  const FuelCartSubmission({
    required this.items,
    required this.priority,
    this.scheduledFor,
    this.confirmedPresent = false,
    this.emergencyReason,
    this.songRequest = '',
    this.usePriorityBribe = false,
  });

  final List<FuelOrderLine> items;
  final OrderPriority priority;
  final DateTime? scheduledFor;
  final bool confirmedPresent;
  final String? emergencyReason;
  final String songRequest;
  final bool usePriorityBribe;
}

class FuelCartSheet extends StatefulWidget {
  const FuelCartSheet({
    super.key,
    required this.items,
    required this.canUseEmergency,
    required this.onCartChanged,
    required this.coinBalance,
  });

  final List<FuelOrderLine> items;
  final bool canUseEmergency;
  final ValueChanged<List<FuelOrderLine>> onCartChanged;
  final int coinBalance;

  static Future<FuelCartSubmission?> show(
    BuildContext context, {
    required List<FuelOrderLine> items,
    required bool canUseEmergency,
    required ValueChanged<List<FuelOrderLine>> onCartChanged,
    required int coinBalance,
  }) {
    return showModalBottomSheet<FuelCartSubmission>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FuelCartSheet(
        items: items,
        canUseEmergency: canUseEmergency,
        onCartChanged: onCartChanged,
        coinBalance: coinBalance,
      ),
    );
  }

  @override
  State<FuelCartSheet> createState() => _FuelCartSheetState();
}

class _FuelCartSheetState extends State<FuelCartSheet> {
  late List<FuelOrderLine> _items;
  late final TextEditingController _songController;
  bool _usePriorityBribe = false;

  @override
  void initState() {
    super.initState();
    _items = [...widget.items];
    _songController = TextEditingController();
  }

  @override
  void dispose() {
    _songController.dispose();
    super.dispose();
  }

  void _emit() => widget.onCartChanged(List.unmodifiable(_items));

  void _changeQuantity(int index, int quantity) {
    final nextQuantity = quantity.clamp(0, 10).toInt();
    final currentTotal = _items.fold<int>(
      0,
      (total, line) => total + line.quantity,
    );
    final nextTotal = currentTotal - _items[index].quantity + nextQuantity;
    if (nextTotal > 50) {
      showActionMessage(
        context,
        'آخرنا 50 حاجة في الأوردر الواحد يا نجم.',
        error: true,
      );
      return;
    }
    if (nextQuantity <= 0) {
      _items.removeAt(index);
    } else {
      _items[index] = _items[index].copyWith(quantity: nextQuantity);
    }
    setState(() {});
    _emit();
    if (_items.isEmpty) Navigator.of(context).pop();
  }

  void _submitStandard() {
    Navigator.of(context).pop(
      FuelCartSubmission(
        items: List.unmodifiable(_items),
        priority: OrderPriority.standard,
        songRequest: _songController.text.trim(),
        usePriorityBribe: _usePriorityBribe,
      ),
    );
  }

  Future<void> _submitScheduled() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 30),
    );
    if (time == null || !mounted) return;

    final scheduledFor = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduledFor.isAfter(now.add(const Duration(minutes: 10)))) {
      showActionMessage(
        context,
        'اختار معاد بعد 10 دقايق على الأقل.',
        error: true,
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const BidiText('هتكون موجود فعلًا؟'),
        content: const BidiText(
          'الأوردر هيدخل قائمة الطلبات المحجوزة. أكّد إنك غالبًا هتكون في المكتب وقتها.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const BidiText('لسه مش متأكد'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const BidiText('هكون موجود'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    Navigator.of(context).pop(
      FuelCartSubmission(
        items: List.unmodifiable(_items),
        priority: OrderPriority.scheduled,
        scheduledFor: scheduledFor,
        confirmedPresent: true,
        songRequest: _songController.text.trim(),
      ),
    );
  }

  Future<void> _submitEmergency() async {
    if (!widget.canUseEmergency) {
      showActionMessage(
        context,
        'طلب النجدة لسه في فترة تهدئة. حتى الطوارئ ليها حدود يا نجم.',
        error: true,
      );
      return;
    }

    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.priority_high_rounded, color: AppColors.danger),
        title: const BidiText('طلب نجدة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BidiText(
              'ده هيسبق الطلبات العادية. استخدمه لو الشغل مستعجل بجد، مش عشان اللوجو لسه صغير.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'قول السبب في كلمتين',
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              final value = controller.text.trim();
              if (value.length >= 5) Navigator.pop(dialogContext, value);
            },
            child: const BidiText('فعّل النجدة'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !mounted) return;

    Navigator.of(context).pop(
      FuelCartSubmission(
        items: List.unmodifiable(_items),
        priority: OrderPriority.emergency,
        emergencyReason: reason,
        songRequest: _songController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quantity = _items.fold<int>(
      0,
      (total, line) => total + line.quantity,
    );

    return Container(
      constraints: const BoxConstraints(maxWidth: 720),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.58,
        maxChildSize: 0.94,
        builder: (context, controller) => ListView(
          controller: controller,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
          children: [
            Center(
              child: Container(
                width: 46,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionLabel('شنطة الأوردر', color: AppColors.magenta),
                      SizedBox(height: 4),
                      BidiText(
                        'جاهز يتبعت',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.magenta.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: BidiText(
                    '$quantity حاجة',
                    style: const TextStyle(
                      color: AppColors.magenta,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            for (var index = 0; index < _items.length; index++) ...[
              _CartLineCard(
                line: _items[index],
                onDecrease: () =>
                    _changeQuantity(index, _items[index].quantity - 1),
                onIncrease: () =>
                    _changeQuantity(index, _items[index].quantity + 1),
                onRemove: () => _changeQuantity(index, 0),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            PremiumGlassCard(
              blurSigma: 0,
              accent: AppColors.blue,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BidiText(
                    'Pantry Jukebox · اختار أغنية',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 5),
                  const BidiText(
                    'اسم الأغنية هيوصل للأوفيس بوي مع الأوردر؛ التشغيل نفسه من سماعات المكتب.',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: _songController,
                    maxLength: 80,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'اسم الأغنية · اختياري',
                      prefixIcon: Icon(Icons.music_note_rounded),
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            PremiumGlassCard(
              blurSigma: 0,
              accent: AppColors.gold,
              padding: EdgeInsets.zero,
              child: SwitchListTile.adaptive(
                value: _usePriorityBribe,
                onChanged: widget.coinBalance >= 50
                    ? (value) => setState(() => _usePriorityBribe = value)
                    : null,
                secondary: const Icon(
                  Icons.toll_rounded,
                  color: AppColors.gold,
                ),
                title: const BidiText(
                  'الرشوة القانونية · Priority Bribe',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                subtitle: BidiText(
                  widget.coinBalance >= 50
                      ? 'ادفع 50 كوين عشان الأوردر يطلع فوق العادي · رصيدك ${widget.coinBalance}'
                      : 'محتاج 50 كوين · رصيدك ${widget.coinBalance}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 58,
              child: FilledButton.icon(
                onPressed: _submitStandard,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.rocket_launch_rounded),
                label: const BidiText(
                  'ابعت للبانتري',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _submitScheduled,
              icon: const Icon(Icons.schedule_send_rounded),
              label: const BidiText('حدّد معاد للأوردر'),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onLongPress: _submitEmergency,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: widget.canUseEmergency ? 1 : 0.45,
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.42),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.touch_app_rounded, color: AppColors.danger),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BidiText(
                              'دوس مطوّل لطلب نجدة',
                              style: TextStyle(
                                color: AppColors.danger,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                            SizedBox(height: 3),
                            BidiText(
                              'فاصل 30 دقيقة · السبب مطلوب',
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({
    required this.line,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final FuelOrderLine line;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          FuelPhoto(
            asset: line.imageAsset,
            width: 78,
            height: 78,
            borderRadius: 17,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BidiText(
                  line.itemName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                BidiText(
                  line.optionsSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
                if (line.note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  BidiText(
                    '“${line.note}”',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.gold, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TinyButton(icon: Icons.remove_rounded, onTap: onDecrease),
                  SizedBox(
                    width: 30,
                    child: BidiText(
                      '${line.quantity}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  _TinyButton(icon: Icons.add_rounded, onTap: onIncrease),
                ],
              ),
              TextButton(onPressed: onRemove, child: const BidiText('شيل')),
            ],
          ),
        ],
      ),
    );
  }
}

class _TinyButton extends StatelessWidget {
  const _TinyButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      padding: EdgeInsets.zero,
      onPressed: onTap,
      icon: Icon(icon, size: 16),
    );
  }
}
