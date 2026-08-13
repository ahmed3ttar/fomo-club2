import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import 'order_models.dart';

class OrderTrackingTimeline extends StatelessWidget {
  const OrderTrackingTimeline({
    super.key,
    required this.order,
    this.showMeta = true,
  });

  final PantryOrder order;
  final bool showMeta;

  static const _stages = <OrderStatus>[
    OrderStatus.pending,
    OrderStatus.preparing,
    OrderStatus.onTheWay,
    OrderStatus.served,
  ];

  @override
  Widget build(BuildContext context) {
    final cancelled = order.status == OrderStatus.cancelled;
    final activeIndex = cancelled ? -1 : _stages.indexOf(order.status);
    final accent = cancelled ? AppColors.muted : _colorFor(order.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showMeta) ...[
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: BidiText(
                  order.status.label,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Spacer(),
              BidiText(
                '#${order.id.length > 6 ? order.id.substring(order.id.length - 6).toUpperCase() : order.id.toUpperCase()}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          BidiText(
            _liveMessage(order.status),
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
          if (order.updatedAt != null) ...[
            const SizedBox(height: 3),
            BidiText(
              'آخر حركة ${_timeLabel(order.updatedAt!)}',
              style: const TextStyle(color: AppColors.muted, fontSize: 9.5),
            ),
          ],
          const SizedBox(height: 16),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 360;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < _stages.length; index++) ...[
                  Expanded(
                    child: _TrackingStage(
                      status: _stages[index],
                      reached: !cancelled && index <= activeIndex,
                      current: !cancelled && index == activeIndex,
                      compact: compact,
                      accent: accent,
                    ),
                  ),
                  if (index != _stages.length - 1)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 15),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          height: 3,
                          decoration: BoxDecoration(
                            color: !cancelled && index < activeIndex
                                ? accent
                                : Colors.white.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
        if (cancelled) ...[
          const SizedBox(height: 12),
          const BidiText(
            'الأوردر اتلغى قبل ما يبدأ. ولا يهمك، اطلب غيره لما تحب.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }

  static Color _colorFor(OrderStatus status) => switch (status) {
    OrderStatus.pending => AppColors.blue,
    OrderStatus.preparing => AppColors.magenta,
    OrderStatus.onTheWay => AppColors.gold,
    OrderStatus.served => AppColors.success,
    OrderStatus.cancelled => AppColors.muted,
  };

  static String _liveMessage(OrderStatus status) => switch (status) {
    OrderStatus.pending =>
      'أوردرِك اتسجل ومستني دوره. أول ما يبدأ هتلاقي الحالة اتحركت.',
    OrderStatus.preparing => 'الطلب تحت التنفيذ دلوقتي. البانتري ماسك الموضوع.',
    OrderStatus.onTheWay => 'طلع من البانتري وجايلك. خليك قريب يا نجم.',
    OrderStatus.served => 'وصلت المهمة بنجاح. بالهنا والشفا.',
    OrderStatus.cancelled => 'الأوردر ده اتلغى.',
  };

  static String _timeLabel(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${local.hour >= 12 ? 'م' : 'ص'}';
  }
}

class _TrackingStage extends StatelessWidget {
  const _TrackingStage({
    required this.status,
    required this.reached,
    required this.current,
    required this.compact,
    required this.accent,
  });

  final OrderStatus status;
  final bool reached;
  final bool current;
  final bool compact;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final color = reached ? accent : AppColors.muted;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          width: current ? 34 : 30,
          height: current ? 34 : 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: reached
                ? color.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.05),
            border: Border.all(
              color: reached ? color : Colors.white.withValues(alpha: 0.12),
              width: current ? 2 : 1,
            ),
            boxShadow: current
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ]
                : null,
          ),
          child: Icon(_iconFor(status), color: color, size: current ? 18 : 15),
        ),
        const SizedBox(height: 7),
        BidiText(
          _shortLabel(status),
          maxLines: compact ? 2 : 1,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: reached ? AppColors.white : AppColors.muted,
            fontSize: compact ? 7.5 : 8.5,
            fontWeight: current ? FontWeight.w900 : FontWeight.w700,
            height: 1.25,
          ),
        ),
      ],
    );
  }

  static IconData _iconFor(OrderStatus status) => switch (status) {
    OrderStatus.pending => Icons.receipt_long_rounded,
    OrderStatus.preparing => Icons.local_cafe_rounded,
    OrderStatus.onTheWay => Icons.delivery_dining_rounded,
    OrderStatus.served => Icons.check_rounded,
    OrderStatus.cancelled => Icons.close_rounded,
  };

  static String _shortLabel(OrderStatus status) => switch (status) {
    OrderStatus.pending => 'اتسجل',
    OrderStatus.preparing => 'بيتجهز',
    OrderStatus.onTheWay => 'في السكة',
    OrderStatus.served => 'وصل',
    OrderStatus.cancelled => 'اتلغى',
  };
}
