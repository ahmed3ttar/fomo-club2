import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../auth/app_user.dart';
import '../fuel/fuel_widgets.dart';
import '../orders/order_models.dart';
import '../orders/order_repositories.dart';
import 'hospitality_models.dart';
import 'hospitality_repository.dart';

class HospitalityOpsView extends ConsumerStatefulWidget {
  const HospitalityOpsView({super.key, required this.profile});

  final AppUserProfile profile;

  @override
  ConsumerState<HospitalityOpsView> createState() => _HospitalityOpsViewState();
}

class _HospitalityOpsViewState extends ConsumerState<HospitalityOpsView> {
  String? _busyId;

  Future<void> _updateSession(
    GuestSession session,
    GuestSessionStatus status,
  ) async {
    if (_busyId != null) return;
    setState(() => _busyId = session.id);
    try {
      await ref
          .read(hospitalityRepositoryProvider)
          .updateStatus(
            session: session,
            status: status,
            actorUid: widget.profile.uid,
          );
      if (mounted) showActionMessage(context, 'تفاصيل الضيف اتحدّثت.');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'تحديث الضيف علّق لحظة. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _advanceOrder(PantryOrder order) async {
    if (_busyId != null) return;
    setState(() => _busyId = order.id);
    try {
      await ref
          .read(orderRepositoryProvider)
          .advanceOrder(order, widget.profile.uid);
      if (mounted) showActionMessage(context, 'أوردر الاحتفال اتحرك خطوة.');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الـCelebration Lane علّق لحظة. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsState = ref.watch(activeGuestSessionsProvider);
    final ordersState = ref.watch(hospitalityOrdersProvider);
    final sessions = sessionsState.asData?.value ?? const <GuestSession>[];
    final celebrationOrders =
        ordersState.asData?.value
            .where((order) => order.isCelebration && order.status.isActive)
            .toList() ??
        const <PantryOrder>[];
    final vipCount = sessions.where((session) => session.isVip).length;
    final deepFocusCount = sessions
        .where((session) => session.deepFocus)
        .length;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: RefreshIndicator(
          color: AppColors.gold,
          onRefresh: () async {
            ref.invalidate(activeGuestSessionsProvider);
            ref.invalidate(hospitalityOrdersProvider);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionLabel('تشغيل الضيافة', color: AppColors.gold),
                        SizedBox(height: 5),
                        BidiText(
                          'أوض الضيوف',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _OpsPill(
                    label: '${sessions.length} شغّال',
                    color: AppColors.gold,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _OpsStat(
                      label: 'VIP جولد',
                      value: '$vipCount',
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _OpsStat(
                      label: 'تركيز عميق',
                      value: '$deepFocusCount',
                      color: AppColors.blue,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _OpsStat(
                      label: 'احتفال',
                      value: '${celebrationOrders.length}',
                      color: AppColors.magenta,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Expanded(
                    child: BidiText(
                      'طلبات الأوض',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  BidiText(
                    'لغة · حساسية · طريقة التقديم',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 7.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              sessionsState.when(
                data: (_) => sessions.isEmpty
                    ? const PremiumGlassCard(
                        accent: AppColors.blue,
                        child: EmptyState(
                          icon: Icons.meeting_room_outlined,
                          title: 'مفيش أوض ضيوف شغّالة',
                          message: 'الدور هادي والدنيا تمام.',
                        ),
                      )
                    : Column(
                        children: [
                          for (final session in sessions) ...[
                            _OpsSessionCard(
                              session: session,
                              busy: _busyId == session.id,
                              onCheckIn:
                                  session.status == GuestSessionStatus.scheduled
                                  ? () => _updateSession(
                                      session,
                                      GuestSessionStatus.checkedIn,
                                    )
                                  : null,
                              onComplete:
                                  session.status == GuestSessionStatus.checkedIn
                                  ? () => _updateSession(
                                      session,
                                      GuestSessionStatus.completed,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                loading: () => const PremiumGlassCard(
                  accent: AppColors.gold,
                  child: LinearProgressIndicator(color: AppColors.gold),
                ),
                error: (error, _) => isFirestorePermissionDenied(error)
                    ? const FirestoreAccessNotice(area: 'مكتب ضيوف البانتري')
                    : const PremiumGlassCard(
                        accent: AppColors.magenta,
                        child: EmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'طلبات الضيوف مش متاحة',
                          message:
                              'الـGuest Briefs مش جاهزة دلوقتي. جرّب Refresh بعد لحظة.',
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: BidiText(
                      'سكة الاحتفالات',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _OpsPill(
                    label: '${celebrationOrders.length} شغّال',
                    color: AppColors.magenta,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              const BidiText(
                'بعيد عن الطلبات اليومية عشان فرحة الـPitch ما تعطّلش الـQueue.',
                style: TextStyle(color: AppColors.muted, fontSize: 10.5),
              ),
              const SizedBox(height: 11),
              if (celebrationOrders.isEmpty)
                const PremiumGlassCard(
                  accent: AppColors.magenta,
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.celebration_outlined,
                        color: AppColors.magenta,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: BidiText(
                          'مفيش لفة نصر مستنية… لسه.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final order in celebrationOrders) ...[
                  _CelebrationOrderCard(
                    order: order,
                    busy: _busyId == order.id,
                    onAdvance: () => _advanceOrder(order),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OpsSessionCard extends StatelessWidget {
  const _OpsSessionCard({
    required this.session,
    required this.busy,
    required this.onCheckIn,
    required this.onComplete,
  });

  final GuestSession session;
  final bool busy;
  final VoidCallback? onCheckIn;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) {
    final accent = session.isVip ? AppColors.gold : session.protocol.accent;
    return PremiumGlassCard(
      accent: accent,
      blurSigma: 16,
      backgroundOpacity: 0.74,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _OpsPill(
                label: session.isVip ? 'VIP جولد' : 'ضيف',
                color: accent,
              ),
              const SizedBox(width: 7),
              _OpsPill(
                label: session.language.shortLabel,
                color: AppColors.blue,
              ),
              const Spacer(),
              BidiText(
                session.status.label.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          BidiText(
            session.guestName.toUpperCase(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          BidiText(
            '${session.room} · ${session.guestCount} ضيف · الـHost: ${session.hostName}',
            style: const TextStyle(color: AppColors.muted, fontSize: 10.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _OpsPill(
                label: session.protocol.label.toUpperCase(),
                color: session.protocol.accent,
              ),
              if (session.boardroom)
                const _OpsPill(label: 'Boardroom', color: AppColors.gold),
              if (session.noKnock)
                const _OpsPill(label: 'من غير خبط', color: AppColors.blue),
              if (session.leaveQuietly)
                const _OpsPill(
                  label: 'سيبه وامشي بهدوء',
                  color: AppColors.magenta,
                ),
            ],
          ),
          if (session.allergies.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.28),
                ),
              ),
              child: BidiText(
                'حساسية / أكل مخصوص: ${session.allergies}',
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: session.accessCode),
                    );
                    if (context.mounted) {
                      showActionMessage(context, 'كود الضيف اتنسخ.');
                    }
                  },
                  icon: const Icon(Icons.key_rounded, size: 18),
                  label: BidiText(
                    session.accessCode,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
              if (onCheckIn != null || onComplete != null) ...[
                const SizedBox(width: 9),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy ? null : onCheckIn ?? onComplete,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                    ),
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            onCheckIn != null
                                ? Icons.login_rounded
                                : Icons.done_all_rounded,
                          ),
                    label: BidiText(
                      onCheckIn != null ? 'وصل' : 'اقفل الزيارة',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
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

class _CelebrationOrderCard extends StatelessWidget {
  const _CelebrationOrderCard({
    required this.order,
    required this.busy,
    required this.onAdvance,
  });

  final PantryOrder order;
  final bool busy;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accent: AppColors.magenta,
      blurSigma: 16,
      backgroundOpacity: 0.74,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _OpsPill(label: 'الـPitch كسب', color: AppColors.magenta),
              const SizedBox(width: 7),
              _OpsPill(
                label: order.status.label.toUpperCase(),
                color: AppColors.gold,
              ),
              const Spacer(),
              BidiText(
                order.room ?? order.desk ?? 'أوضة الضيف',
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 13),
          BidiText(
            (order.guestName ?? order.userName).toUpperCase(),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          for (final line in order.items) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  FuelPhoto(
                    asset: line.imageAsset,
                    width: 48,
                    height: 48,
                    borderRadius: 13,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BidiText(
                      '${line.quantity}× ${line.itemName}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: busy ? null : onAdvance,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: Colors.white,
              ),
              icon: busy
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.celebration_rounded),
              label: BidiText(
                order.status.nextAction ?? 'خلصنا',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpsStat extends StatelessWidget {
  const _OpsStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      padding: const EdgeInsets.all(13),
      borderRadius: 20,
      blurSigma: 12,
      backgroundOpacity: 0.70,
      accent: color,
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

class _OpsPill extends StatelessWidget {
  const _OpsPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: BidiText(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
