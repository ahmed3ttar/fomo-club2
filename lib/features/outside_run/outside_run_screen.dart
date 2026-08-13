import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../auth/app_user.dart';
import 'outside_run_models.dart';
import 'outside_run_repository.dart';

class OutsideRunScreen extends ConsumerStatefulWidget {
  const OutsideRunScreen({super.key, required this.profile});

  final AppUserProfile profile;

  @override
  ConsumerState<OutsideRunScreen> createState() => _OutsideRunScreenState();
}

class _OutsideRunScreenState extends ConsumerState<OutsideRunScreen> {
  bool _showHistory = false;
  bool _creating = false;

  Future<void> _createRun() async {
    if (_creating) return;
    final draft = await _CreateRunSheet.show(context);
    if (draft == null || !mounted) return;
    setState(() => _creating = true);
    try {
      final runId = await ref
          .read(outsideRunRepositoryProvider)
          .createRun(profile: widget.profile, draft: draft);
      if (!mounted) return;
      showActionMessage(
        context,
        'أوردر برّه اتفتح. الجروب بقى عنده نظام أخيرًا.',
      );
      await _openRun(runId);
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'أوردر برّه علّق عند الباب. جرّب تفتحه تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _openRun(String runId) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 360),
        pageBuilder: (_, animation, _) =>
            OutsideRunDetailScreen(profile: widget.profile, runId: runId),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0.05),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final runsState = ref.watch(outsideRunsProvider);
    return Scaffold(
      body: GlowBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              _OutsideRunHeader(
                title: 'أوردر برّه',
                profile: widget.profile,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1050),
                    child: RefreshIndicator(
                      color: AppColors.blue,
                      onRefresh: () async =>
                          ref.invalidate(outsideRunsProvider),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 38),
                        children: [
                          const _OutsideRunHero(),
                          const SizedBox(height: 18),
                          UltraNeonButton(
                            label: 'افتح أوردر جماعي',
                            icon: Icons.delivery_dining_rounded,
                            isLoading: _creating,
                            onPressed: _creating ? null : _createRun,
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Expanded(
                                child: BidiText(
                                  'طلبات الأكل بتاعة الوكالة',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              _FilterPill(
                                label: 'شغّال',
                                selected: !_showHistory,
                                color: AppColors.success,
                                onTap: () =>
                                    setState(() => _showHistory = false),
                              ),
                              const SizedBox(width: 8),
                              _FilterPill(
                                label: 'القديم',
                                selected: _showHistory,
                                color: AppColors.blue,
                                onTap: () =>
                                    setState(() => _showHistory = true),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          runsState.when(
                            data: (runs) {
                              final visible = runs
                                  .where((run) {
                                    final history =
                                        run.status ==
                                            OutsideRunStatus.settled ||
                                        run.status ==
                                            OutsideRunStatus.cancelled;
                                    return _showHistory ? history : !history;
                                  })
                                  .toList(growable: false);
                              if (visible.isEmpty) {
                                return PremiumGlassCard(
                                  accent: _showHistory
                                      ? AppColors.blue
                                      : AppColors.success,
                                  child: EmptyState(
                                    icon: _showHistory
                                        ? Icons.receipt_long_outlined
                                        : Icons.delivery_dining_outlined,
                                    title: _showHistory
                                        ? 'لسه مفيش جولات خلصت'
                                        : 'مفيش أوردر جماعي شغّال',
                                    message: _showHistory
                                        ? 'الفواتير اللي خلصت هتفضل هنا عشان ترجعولها.'
                                        : 'افتح جولة مطعم وسيب كل واحد يكتب أوردره بنفسه.',
                                  ),
                                );
                              }
                              return Column(
                                children: [
                                  for (
                                    var index = 0;
                                    index < visible.length;
                                    index++
                                  ) ...[
                                    _RunCard(
                                      run: visible[index],
                                      profile: widget.profile,
                                      index: index,
                                      onTap: () => _openRun(visible[index].id),
                                    ),
                                    if (index != visible.length - 1)
                                      const SizedBox(height: 11),
                                  ],
                                ],
                              );
                            },
                            loading: () => const PremiumGlassCard(
                              accent: AppColors.blue,
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 30),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.blue,
                                  ),
                                ),
                              ),
                            ),
                            error: (error, _) =>
                                isFirestorePermissionDenied(error)
                                ? const FirestoreAccessNotice(
                                    area: 'فواتير أوردر برّه',
                                    roleHint:
                                        'الحساب لازم يكون متفعّل وصلاحيته موظف أو بانتري أو أدمن',
                                  )
                                : PremiumGlassCard(
                                    accent: AppColors.danger,
                                    child: const EmptyState(
                                      icon: Icons.cloud_off_rounded,
                                      title: 'أوردرات برّه واخدة بريك',
                                      message:
                                          'الطلبات الجماعية مش جاهزة دلوقتي. جرّب Refresh بعد لحظة.',
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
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

class OutsideRunDetailScreen extends ConsumerStatefulWidget {
  const OutsideRunDetailScreen({
    super.key,
    required this.profile,
    required this.runId,
  });

  final AppUserProfile profile;
  final String runId;

  @override
  ConsumerState<OutsideRunDetailScreen> createState() =>
      _OutsideRunDetailScreenState();
}

class _OutsideRunDetailScreenState
    extends ConsumerState<OutsideRunDetailScreen> {
  String? _busyAction;
  Timer? _deadlineClock;

  @override
  void initState() {
    super.initState();
    _deadlineClock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _deadlineClock?.cancel();
    super.dispose();
  }

  Future<void> _saveOrder(
    OutsideRun run,
    OutsideRunParticipant? current,
  ) async {
    if (_busyAction != null) return;
    final draft = await _OrderSheet.show(context, participant: current);
    if (draft == null || !mounted) return;
    setState(() => _busyAction = 'order');
    try {
      await ref
          .read(outsideRunRepositoryProvider)
          .saveMyOrder(runId: run.id, profile: widget.profile, draft: draft);
      if (mounted) {
        showActionMessage(
          context,
          current == null ? 'دخلت الجولة يا نجم.' : 'أوردرِك اتحدّث.',
        );
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'أوردر المطعم علّق لحظة. جرّب تحفظه تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _removeOrder(OutsideRun run) async {
    final confirmed = await _confirm(
      title: 'هتسيب الجولة؟',
      message: 'أوردر المطعم بتاعك هيتشال قبل ما الفاتورة تتقفل.',
      action: 'شيل أوردرِي',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyAction = 'remove');
    try {
      await ref
          .read(outsideRunRepositoryProvider)
          .removeMyOrder(runId: run.id, userId: widget.profile.uid);
      if (mounted) showActionMessage(context, 'أوردرِك خرج من الجولة.');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الأوردر ماسك في الجولة. جرّب تشيله تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _editCosts(OutsideRun run) async {
    final draft = await _CostsSheet.show(context, run: run);
    if (draft == null || !mounted) return;
    setState(() => _busyAction = 'costs');
    try {
      await ref
          .read(outsideRunRepositoryProvider)
          .updateCosts(run: run, actor: widget.profile, draft: draft);
      if (mounted) showActionMessage(context, 'مصاريف الفاتورة اتحدّثت.');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الحسبة وقفت عند قرش عنيد. جرّب تحفظها تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _lockRun(OutsideRun run) async {
    final confirmed = await _confirm(
      title: 'نقفل الفاتورة؟',
      message:
          'بعدها محدش هيعدّل أوردره. التوصيل والضريبة والمصاريف والخصم هيتقسموا لآخر قرش.',
      action: 'اقفل واقسم',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyAction = 'lock');
    try {
      await ref
          .read(outsideRunRepositoryProvider)
          .lockRun(run: run, actor: widget.profile);
      if (mounted) {
        showActionMessage(context, 'الفاتورة اتقفلت. كل قرش لقى صاحبه.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الفاتورة لسه رافضة تتقفل. راجع الأرقام وجرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _cancelRun(OutsideRun run) async {
    final confirmed = await _confirm(
      title: 'نلغي الجولة؟',
      message: 'هتروح للقديم ومحدش هيقدر يضيف أوردر جديد.',
      action: 'الغي الجولة',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busyAction = 'cancel');
    try {
      await ref
          .read(outsideRunRepositoryProvider)
          .cancelRun(run: run, actor: widget.profile);
      if (mounted) showActionMessage(context, 'جولة الأكل اتلغت.');
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الجولة ما اتلغتش المرة دي. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _togglePaid(
    OutsideRun run,
    OutsideRunParticipant participant,
  ) async {
    if (_busyAction != null) return;
    setState(() => _busyAction = 'pay-${participant.userId}');
    try {
      await ref
          .read(outsideRunRepositoryProvider)
          .markPaid(
            run: run,
            participant: participant,
            actor: widget.profile,
            isPaid: !participant.isPaid,
          );
      if (mounted) {
        showActionMessage(
          context,
          participant.isPaid ? 'اتعلّمت إنه لسه مدفعش.' : 'اتعلّمت إنه دفع.',
        );
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'حالة الدفع علّقت لحظة. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _copySummary(
    OutsideRun run,
    List<OutsideRunParticipant> participants,
  ) async {
    final summary = OutsideRunRepository.buildSummary(run, participants);
    await Clipboard.setData(ClipboardData(text: summary));
    if (mounted) showActionMessage(context, 'ملخص الفاتورة اتنسخ بالقرش.');
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    bool danger = false,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppColors.surfaceRaised,
            title: BidiText(title),
            content: BidiText(
              message,
              style: const TextStyle(color: AppColors.muted),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const BidiText('لسه'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: FilledButton.styleFrom(
                  backgroundColor: danger ? AppColors.danger : AppColors.blue,
                ),
                child: BidiText(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final runState = ref.watch(outsideRunProvider(widget.runId));
    final participantsState = ref.watch(
      outsideRunParticipantsProvider(widget.runId),
    );
    return Scaffold(
      body: GlowBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              _OutsideRunHeader(
                title: 'أوضة الحساب',
                profile: widget.profile,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: runState.when(
                      data: (run) {
                        if (run == null) {
                          return const EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'الجولة مش موجودة',
                            message: 'غالبًا الفاتورة دي اتمسحت أو اتقفلت.',
                          );
                        }
                        return participantsState.when(
                          data: (participants) => _buildRun(run, participants),
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.blue,
                            ),
                          ),
                          error: (error, _) =>
                              isFirestorePermissionDenied(error)
                              ? const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: FirestoreAccessNotice(
                                    area: 'مشاركين أوردر برّه',
                                    roleHint:
                                        'الحساب لازم يكون متفعّل وصلاحيته موظف أو بانتري أو أدمن',
                                  ),
                                )
                              : const EmptyState(
                                  icon: Icons.group_off_outlined,
                                  title: 'المشاركين مش ظاهرين',
                                  message:
                                      'المشاركين مش ظاهرين دلوقتي. جرّب Refresh بعد لحظة.',
                                ),
                        );
                      },
                      loading: () => const Center(
                        child: CircularProgressIndicator(color: AppColors.blue),
                      ),
                      error: (error, _) => isFirestorePermissionDenied(error)
                          ? const Padding(
                              padding: EdgeInsets.all(18),
                              child: FirestoreAccessNotice(
                                area: 'فاتورة أوردر برّه دي',
                                roleHint:
                                    'الحساب لازم يكون متفعّل وصلاحيته موظف أو بانتري أو أدمن',
                              ),
                            )
                          : const EmptyState(
                              icon: Icons.cloud_off_rounded,
                              title: 'الفاتورة مش متاحة',
                              message:
                                  'الفاتورة مش جاهزة دلوقتي. جرّب Refresh بعد لحظة.',
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRun(OutsideRun run, List<OutsideRunParticipant> participants) {
    final now = DateTime.now();
    OutsideRunParticipant? current;
    for (final participant in participants) {
      if (participant.userId == widget.profile.uid) {
        current = participant;
        break;
      }
    }
    final canOrganize =
        run.organizerId == widget.profile.uid ||
        widget.profile.role == AppRole.admin;
    final canOrder = run.isOpenAt(now);
    final subtotal = participants.fold<int>(
      0,
      (total, participant) => total + participant.subtotalMinor,
    );
    final estimate = subtotal + run.sharedAdjustmentsMinor;

    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: () async {
        ref.invalidate(outsideRunProvider(widget.runId));
        ref.invalidate(outsideRunParticipantsProvider(widget.runId));
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 38),
        children: [
          _RunDetailHero(run: run),
          const SizedBox(height: 14),
          _BillOverview(
            run: run,
            subtotalMinor: run.status == OutsideRunStatus.open
                ? subtotal
                : run.settledSubtotalMinor,
            totalMinor: run.status == OutsideRunStatus.open
                ? estimate
                : run.settledTotalMinor,
          ),
          if (run.status == OutsideRunStatus.open) ...[
            const SizedBox(height: 14),
            if (canOrder)
              PremiumGlassCard(
                accent: current == null ? AppColors.success : AppColors.blue,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionLabel(
                      current == null ? 'مكانك مستنيك' : 'أوردرِك الحالي',
                      color: current == null
                          ? AppColors.success
                          : AppColors.blue,
                    ),
                    const SizedBox(height: 8),
                    BidiText(
                      current?.orderSummary ??
                          'اكتب طلباتك من المطعم والمجموع قبل الوقت ما يخلص.',
                      style: TextStyle(
                        color: current == null
                            ? AppColors.muted
                            : AppColors.white,
                        fontWeight: current == null
                            ? FontWeight.w500
                            : FontWeight.w900,
                        height: 1.4,
                      ),
                    ),
                    if (current != null) ...[
                      const SizedBox(height: 7),
                      BidiText(
                        '${OutsideRunRepository.formatEgp(current.subtotalMinor)} · ${current.paymentMethod.label}',
                        style: const TextStyle(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _busyAction == null
                                ? () => _saveOrder(run, current)
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: current == null
                                  ? AppColors.success
                                  : AppColors.blue,
                            ),
                            icon: Icon(
                              current == null
                                  ? Icons.add_shopping_cart_rounded
                                  : Icons.edit_rounded,
                            ),
                            label: BidiText(
                              current == null ? 'ضيف أوردرِي' : 'عدّل أوردرِي',
                            ),
                          ),
                        ),
                        if (current != null) ...[
                          const SizedBox(width: 9),
                          IconButton.filledTonal(
                            tooltip: 'شيل أوردرِي',
                            onPressed: _busyAction == null
                                ? () => _removeOrder(run)
                                : null,
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              )
            else
              const PremiumGlassCard(
                accent: AppColors.gold,
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.timer_off_outlined, color: AppColors.gold),
                    SizedBox(width: 12),
                    Expanded(
                      child: BidiText(
                        'وقت الطلب خلص. صاحب الجولة يقدر يقفل الفاتورة ويقسمها.',
                        style: TextStyle(color: AppColors.muted, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            if (canOrganize) ...[
              const SizedBox(height: 14),
              _OrganizerPanel(
                run: run,
                busy: _busyAction != null,
                canLock: participants.isNotEmpty,
                onEditCosts: () => _editCosts(run),
                onLock: () => _lockRun(run),
                onCancel: () => _cancelRun(run),
              ),
            ],
          ],
          if (run.status == OutsideRunStatus.locked ||
              run.status == OutsideRunStatus.settled) ...[
            const SizedBox(height: 14),
            PremiumGlassCard(
              accent: run.status == OutsideRunStatus.settled
                  ? AppColors.success
                  : AppColors.gold,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    run.status == OutsideRunStatus.settled
                        ? Icons.verified_rounded
                        : Icons.lock_rounded,
                    color: run.status == OutsideRunStatus.settled
                        ? AppColors.success
                        : AppColors.gold,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BidiText(
                          run.status == OutsideRunStatus.settled
                              ? 'الجروب صفّى الحسابات ونام مرتاح'
                              : '${run.paidCount}/${run.participantCount} دفعوا',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        const BidiText(
                          'نصيب كل واحد تحت متحسب على الفاتورة لآخر قرش.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'انسخ ملخص الفاتورة',
                    onPressed: () => _copySummary(run, participants),
                    icon: const Icon(Icons.copy_all_rounded),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: BidiText(
                  'مين طلب إيه',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                ),
              ),
              _TinyPill(
                label: '${participants.length} شخص',
                color: AppColors.blue,
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (participants.isEmpty)
            const PremiumGlassCard(
              accent: AppColors.blue,
              child: EmptyState(
                icon: Icons.group_add_outlined,
                title: 'الترابيزة لسه فاضية',
                message: 'أول أوردر هينور هنا.',
              ),
            )
          else
            for (var index = 0; index < participants.length; index++) ...[
              _ParticipantCard(
                participant: participants[index],
                run: run,
                isCurrentUser: participants[index].userId == widget.profile.uid,
                canTogglePaid:
                    run.status != OutsideRunStatus.open &&
                    run.status != OutsideRunStatus.cancelled &&
                    (participants[index].userId == widget.profile.uid ||
                        canOrganize),
                busy: _busyAction == 'pay-${participants[index].userId}',
                index: index,
                onTogglePaid: () => _togglePaid(run, participants[index]),
              ),
              if (index != participants.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _OutsideRunHeader extends StatelessWidget {
  const _OutsideRunHeader({
    required this.title,
    required this.profile,
    required this.onBack,
  });

  final String title;
  final AppUserProfile profile;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'رجوع',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                colors: [AppColors.success, AppColors.blue],
              ),
            ),
            child: const Icon(Icons.delivery_dining_rounded),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('تنظيم أكل FOMO', color: AppColors.success),
                BidiText(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          RoleBadge(role: profile.role),
        ],
      ),
    );
  }
}

class _OutsideRunHero extends StatelessWidget {
  const _OutsideRunHero();

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 32,
      blurSigma: 14,
      accent: AppColors.success,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).width >= 700 ? 280 : 235,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/experience/shortcut_outside_run.webp',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: AppColors.surfaceRaised),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6000000)],
                ),
              ),
            ),
            const Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(
                    'مطعم واحد · فاتورة مظبوطة',
                    color: AppColors.success,
                  ),
                  SizedBox(height: 7),
                  BidiText(
                    'مفيش تاني «مين عليه كام؟»',
                    style: TextStyle(
                      fontSize: 23,
                      height: 1.28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 7),
                  BidiText(
                    'كل واحد يكتب أوردره، وFOMO يقسم كل قرش مشترك.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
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

class _RunCard extends StatelessWidget {
  const _RunCard({
    required this.run,
    required this.profile,
    required this.index,
    required this.onTap,
  });

  final OutsideRun run;
  final AppUserProfile profile;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(run.status);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: 300 + (index.clamp(0, 5).toInt() * 55)),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - value)),
          child: child,
        ),
      ),
      child: PressableScale(
        onTap: onTap,
        child: PremiumGlassCard(
          accent: color,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _TinyPill(
                    label: run.status.label.toUpperCase(),
                    color: color,
                  ),
                  if (run.isOrganizer(profile.uid)) ...[
                    const SizedBox(width: 7),
                    const _TinyPill(
                      label: 'أنت صاحب الجولة',
                      color: AppColors.gold,
                    ),
                  ] else if (run.hasJoined(profile.uid)) ...[
                    const SizedBox(width: 7),
                    const _TinyPill(label: 'أنت داخل', color: AppColors.blue),
                  ],
                  const Spacer(),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 13),
              BidiText(
                run.restaurantName.toUpperCase(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              BidiText(
                'فاتحها ${run.organizerName}',
                style: const TextStyle(color: AppColors.muted, fontSize: 10.5),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: _RunMetric(
                      icon: Icons.group_rounded,
                      label: '${run.participantCount} داخلين',
                    ),
                  ),
                  Expanded(
                    child: run.status == OutsideRunStatus.open
                        ? _DeadlineLabel(closesAt: run.closesAt)
                        : _RunMetric(
                            icon: Icons.payments_outlined,
                            label: run.status == OutsideRunStatus.cancelled
                                ? 'مفيش حساب'
                                : '${run.paidCount}/${run.participantCount} دفعوا',
                          ),
                  ),
                  if (run.status == OutsideRunStatus.locked ||
                      run.status == OutsideRunStatus.settled)
                    Expanded(
                      child: _RunMetric(
                        icon: Icons.receipt_long_rounded,
                        label: OutsideRunRepository.formatEgp(
                          run.settledTotalMinor,
                        ),
                      ),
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

class _RunDetailHero extends StatelessWidget {
  const _RunDetailHero({required this.run});

  final OutsideRun run;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(run.status);
    return PremiumGlassCard(
      accent: color,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _TinyPill(label: run.status.label.toUpperCase(), color: color),
              const Spacer(),
              if (run.status == OutsideRunStatus.open)
                _DeadlineLabel(closesAt: run.closesAt),
            ],
          ),
          const SizedBox(height: 17),
          BidiText(
            run.restaurantName.toUpperCase(),
            style: const TextStyle(
              fontSize: 26,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          BidiText(
            'صاحب الجولة: ${run.organizerName} · ${_dateLabel(run.closesAt)}',
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _BillOverview extends StatelessWidget {
  const _BillOverview({
    required this.run,
    required this.subtotalMinor,
    required this.totalMinor,
  });

  final OutsideRun run;
  final int subtotalMinor;
  final int totalMinor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 700 ? 4 : 2;
        final width = (constraints.maxWidth - ((columns - 1) * 9)) / columns;
        final metrics = <({String label, int value, Color color})>[
          (label: 'مجموع الأكل', value: subtotalMinor, color: AppColors.blue),
          (
            label: 'توصيل + ضريبة',
            value: run.deliveryFeeMinor + run.taxMinor,
            color: AppColors.gold,
          ),
          (
            label: 'مصاريف − خصم',
            value: run.otherFeesMinor - run.discountMinor,
            color: run.otherFeesMinor >= run.discountMinor
                ? AppColors.magenta
                : AppColors.success,
          ),
          (
            label: run.status == OutsideRunStatus.open
                ? 'تقدير دلوقتي'
                : 'الإجمالي النهائي',
            value: totalMinor,
            color: AppColors.success,
          ),
        ];
        return Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                child: PremiumGlassCard(
                  accent: metric.color,
                  borderRadius: 20,
                  blurSigma: 12,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BidiText(
                        OutsideRunRepository.formatEgp(metric.value),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: metric.color,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      BidiText(
                        metric.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OrganizerPanel extends StatelessWidget {
  const _OrganizerPanel({
    required this.run,
    required this.busy,
    required this.canLock,
    required this.onEditCosts,
    required this.onLock,
    required this.onCancel,
  });

  final OutsideRun run;
  final bool busy;
  final bool canLock;
  final VoidCallback onEditCosts;
  final VoidCallback onLock;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      accent: AppColors.gold,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.key_rounded, color: AppColors.gold),
              SizedBox(width: 9),
              Expanded(
                child: BidiText(
                  'تحكّم صاحب الجولة',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          const BidiText(
            'اكتب مصاريف الفاتورة المشتركة واقفلها بعد ما الكل يدخل.',
            style: TextStyle(color: AppColors.muted, height: 1.4, fontSize: 11),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : onEditCosts,
                  icon: const Icon(Icons.calculate_outlined),
                  label: const BidiText('المصاريف المشتركة'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy || !canLock ? null : onLock,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.gold,
                  ),
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.lock_rounded),
                  label: const BidiText('اقفل الفاتورة'),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: busy ? null : onCancel,
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const BidiText('الغي الجولة'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantCard extends StatelessWidget {
  const _ParticipantCard({
    required this.participant,
    required this.run,
    required this.isCurrentUser,
    required this.canTogglePaid,
    required this.busy,
    required this.index,
    required this.onTogglePaid,
  });

  final OutsideRunParticipant participant;
  final OutsideRun run;
  final bool isCurrentUser;
  final bool canTogglePaid;
  final bool busy;
  final int index;
  final VoidCallback onTogglePaid;

  @override
  Widget build(BuildContext context) {
    final isLocked =
        run.status == OutsideRunStatus.locked ||
        run.status == OutsideRunStatus.settled;
    final color = participant.isPaid
        ? AppColors.success
        : isCurrentUser
        ? AppColors.blue
        : AppColors.magenta;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: 280 + (index.clamp(0, 6).toInt() * 45)),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: PremiumGlassCard(
        accent: color,
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.14),
                  foregroundColor: color,
                  child: BidiText(
                    participant.userName.isEmpty
                        ? '?'
                        : participant.userName[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BidiText(
                        participant.userName.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 3),
                      BidiText(
                        participant.orderSummary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    BidiText(
                      OutsideRunRepository.formatEgp(
                        isLocked
                            ? participant.totalMinor
                            : participant.subtotalMinor,
                      ),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    BidiText(
                      participant.paymentMethod.label.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (isLocked) ...[
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.035),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _Breakdown(
                      label: 'الأكل',
                      value: participant.subtotalMinor,
                    ),
                    _Breakdown(
                      label: 'التوصيل',
                      value: participant.deliveryShareMinor,
                    ),
                    _Breakdown(
                      label: 'الضريبة',
                      value: participant.taxShareMinor,
                    ),
                    _Breakdown(
                      label: 'مصاريف تانية',
                      value: participant.otherFeesShareMinor,
                    ),
                    _Breakdown(
                      label: 'الخصم',
                      value: -participant.discountShareMinor,
                      color: AppColors.success,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  _TinyPill(
                    label: participant.isPaid ? 'دفع' : 'لسه مدفعش',
                    color: participant.isPaid
                        ? AppColors.success
                        : AppColors.danger,
                  ),
                  if (isCurrentUser) ...[
                    const SizedBox(width: 7),
                    const _TinyPill(label: 'أنت', color: AppColors.blue),
                  ],
                  const Spacer(),
                  if (canTogglePaid)
                    TextButton.icon(
                      onPressed: busy ? null : onTogglePaid,
                      icon: busy
                          ? const SizedBox.square(
                              dimension: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              participant.isPaid
                                  ? Icons.undo_rounded
                                  : Icons.done_all_rounded,
                              size: 18,
                            ),
                      label: BidiText(
                        participant.isPaid ? 'رجّعه لسه مدفعش' : 'علّم إنه دفع',
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({
    required this.label,
    required this.value,
    this.color = AppColors.white,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 92,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BidiText(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          BidiText(
            OutsideRunRepository.formatEgp(value),
            style: TextStyle(color: color, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _RunMetric extends StatelessWidget {
  const _RunMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.muted, size: 15),
        const SizedBox(width: 6),
        Flexible(
          child: BidiText(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeadlineLabel extends StatefulWidget {
  const _DeadlineLabel({required this.closesAt});

  final DateTime closesAt;

  @override
  State<_DeadlineLabel> createState() => _DeadlineLabelState();
}

class _DeadlineLabelState extends State<_DeadlineLabel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _RunMetric(
      icon: widget.closesAt.isAfter(DateTime.now())
          ? Icons.timer_outlined
          : Icons.timer_off_outlined,
      label: _deadlineLabel(widget.closesAt),
    );
  }
}

class _TinyPill extends StatelessWidget {
  const _TinyPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: BidiText(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.55,
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.58)
                : Colors.white.withValues(alpha: 0.09),
          ),
        ),
        child: BidiText(
          label,
          style: TextStyle(
            color: selected ? color : AppColors.muted,
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _CreateRunSheet extends StatefulWidget {
  const _CreateRunSheet();

  static Future<OutsideRunCreateDraft?> show(BuildContext context) {
    return showModalBottomSheet<OutsideRunCreateDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateRunSheet(),
    );
  }

  @override
  State<_CreateRunSheet> createState() => _CreateRunSheetState();
}

class _CreateRunSheetState extends State<_CreateRunSheet> {
  final _formKey = GlobalKey<FormState>();
  final _restaurantController = TextEditingController();
  int _minutes = 30;

  @override
  void dispose() {
    _restaurantController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      OutsideRunCreateDraft(
        restaurantName: _restaurantController.text.trim(),
        closesAt: DateTime.now().add(Duration(minutes: _minutes)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'افتح أوردر برّه',
      subtitle: 'اختار المطعم وحط وقت حقيقي نقفل عنده الطلبات.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _restaurantController,
              autofocus: true,
              maxLength: 80,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'اسم المطعم أو المكان',
                prefixIcon: Icon(Icons.restaurant_rounded),
                hintText: 'مثال: بافلو برجر',
              ),
              validator: (value) {
                final length = value?.trim().length ?? 0;
                if (length < 2) return 'اكتب اسم المطعم يا نجم.';
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            const SectionLabel('وقت استقبال الطلبات', color: AppColors.success),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in const [15, 30, 45, 60])
                  ChoiceChip(
                    label: BidiText('$minutes دقيقة'),
                    selected: _minutes == minutes,
                    onSelected: (_) => setState(() => _minutes = minutes),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            UltraNeonButton(
              label: 'افتح الجولة',
              icon: Icons.rocket_launch_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderSheet extends StatefulWidget {
  const _OrderSheet({this.participant});

  final OutsideRunParticipant? participant;

  static Future<OutsideRunOrderDraft?> show(
    BuildContext context, {
    OutsideRunParticipant? participant,
  }) {
    return showModalBottomSheet<OutsideRunOrderDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderSheet(participant: participant),
    );
  }

  @override
  State<_OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<_OrderSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _summaryController;
  late final TextEditingController _subtotalController;
  late OutsideRunPaymentMethod _paymentMethod;

  @override
  void initState() {
    super.initState();
    _summaryController = TextEditingController(
      text: widget.participant?.orderSummary ?? '',
    );
    _subtotalController = TextEditingController(
      text: widget.participant == null
          ? ''
          : _moneyInput(widget.participant!.subtotalMinor),
    );
    _paymentMethod =
        widget.participant?.paymentMethod ?? OutsideRunPaymentMethod.instaPay;
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _subtotalController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final subtotal = _parseMoneyMinor(_subtotalController.text);
    if (subtotal == null) return;
    Navigator.of(context).pop(
      OutsideRunOrderDraft(
        orderSummary: _summaryController.text.trim(),
        subtotalMinor: subtotal,
        paymentMethod: _paymentMethod,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: widget.participant == null ? 'ضيف أوردرِي' : 'عدّل أوردرِي',
      subtitle: 'اكتب طلباتك من المطعم بوضوح، وبعدها حط مجموع أكلك بس.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _summaryController,
              autofocus: widget.participant == null,
              maxLength: 180,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'أوردرِي من المطعم',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.fastfood_rounded),
                hintText: 'دابل برجر، فرايز، من غير بصل',
              ),
              validator: (value) {
                if ((value?.trim().length ?? 0) < 2) {
                  return 'اكتب تفاصيل أوردرِك.';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _subtotalController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'مجموع أكلي · جنيه',
                prefixIcon: Icon(Icons.payments_outlined),
                hintText: '250.00',
              ),
              validator: (value) {
                final amount = _parseMoneyMinor(value ?? '');
                if (amount == null || amount <= 0) {
                  return 'اكتب مبلغ صحيح أكبر من صفر.';
                }
                if (amount > 10000000) return 'المبلغ ده كبير زيادة عن اللزوم.';
                return null;
              },
            ),
            const SizedBox(height: 16),
            const SectionLabel('هدفع إزاي؟', color: AppColors.blue),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final method in OutsideRunPaymentMethod.values) ...[
                  Expanded(
                    child: ChoiceChip(
                      avatar: Icon(
                        method == OutsideRunPaymentMethod.cash
                            ? Icons.payments_rounded
                            : Icons.phone_android_rounded,
                        size: 17,
                      ),
                      label: BidiText(method.label.toUpperCase()),
                      selected: _paymentMethod == method,
                      onSelected: (_) =>
                          setState(() => _paymentMethod = method),
                    ),
                  ),
                  if (method != OutsideRunPaymentMethod.values.last)
                    const SizedBox(width: 9),
                ],
              ],
            ),
            const SizedBox(height: 20),
            UltraNeonButton(
              label: widget.participant == null
                  ? 'ادخل الجولة'
                  : 'احفظ أوردرِي',
              icon: Icons.done_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _CostsSheet extends StatefulWidget {
  const _CostsSheet({required this.run});

  final OutsideRun run;

  static Future<OutsideRunCostsDraft?> show(
    BuildContext context, {
    required OutsideRun run,
  }) {
    return showModalBottomSheet<OutsideRunCostsDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CostsSheet(run: run),
    );
  }

  @override
  State<_CostsSheet> createState() => _CostsSheetState();
}

class _CostsSheetState extends State<_CostsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _deliveryController;
  late final TextEditingController _taxController;
  late final TextEditingController _discountController;
  late final TextEditingController _feesController;

  @override
  void initState() {
    super.initState();
    _deliveryController = TextEditingController(
      text: _moneyInput(widget.run.deliveryFeeMinor),
    );
    _taxController = TextEditingController(
      text: _moneyInput(widget.run.taxMinor),
    );
    _discountController = TextEditingController(
      text: _moneyInput(widget.run.discountMinor),
    );
    _feesController = TextEditingController(
      text: _moneyInput(widget.run.otherFeesMinor),
    );
  }

  @override
  void dispose() {
    _deliveryController.dispose();
    _taxController.dispose();
    _discountController.dispose();
    _feesController.dispose();
    super.dispose();
  }

  String? _validateAmount(String? value) {
    final amount = _parseMoneyMinor(value ?? '');
    if (amount == null || amount < 0) return 'اكتب صفر أو مبلغ صحيح.';
    if (amount > 10000000) return 'المبلغ ده كبير زيادة عن اللزوم.';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      OutsideRunCostsDraft(
        deliveryFeeMinor: _parseMoneyMinor(_deliveryController.text)!,
        taxMinor: _parseMoneyMinor(_taxController.text)!,
        discountMinor: _parseMoneyMinor(_discountController.text)!,
        otherFeesMinor: _parseMoneyMinor(_feesController.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      title: 'مصاريف الفاتورة المشتركة',
      subtitle:
          'اكتب أرقام الإيصال زي ما هي. التقسيمة هتتحسب لما تقفل الفاتورة.',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _MoneyField(
              controller: _deliveryController,
              label: 'التوصيل · جنيه',
              icon: Icons.delivery_dining_rounded,
              validator: _validateAmount,
            ),
            const SizedBox(height: 10),
            _MoneyField(
              controller: _taxController,
              label: 'الضريبة · جنيه',
              icon: Icons.account_balance_outlined,
              validator: _validateAmount,
            ),
            const SizedBox(height: 10),
            _MoneyField(
              controller: _feesController,
              label: 'مصاريف تانية · جنيه',
              icon: Icons.add_card_rounded,
              validator: _validateAmount,
            ),
            const SizedBox(height: 10),
            _MoneyField(
              controller: _discountController,
              label: 'الخصم · جنيه',
              icon: Icons.percent_rounded,
              validator: _validateAmount,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.24),
                ),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.gold,
                    size: 19,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: BidiText(
                      'الخصم مينفعش يعدّي قيمة الأكل والمصاريف. لو الأرقام مش راكبة، الفاتورة مش هتقفل.',
                      style: TextStyle(
                        color: AppColors.muted,
                        height: 1.4,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            UltraNeonButton(
              label: 'احفظ المصاريف',
              icon: Icons.calculate_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyField extends StatelessWidget {
  const _MoneyField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        hintText: '0.00',
      ),
      validator: validator,
    );
  }
}

class _SheetShell extends StatelessWidget {
  const _SheetShell({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          top: 24,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 12,
        ),
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: PremiumGlassCard(
                accent: AppColors.blue,
                blurSigma: 26,
                backgroundOpacity: 0.92,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: BidiText(
                            title,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    BidiText(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.45,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 19),
                    child,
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

Color _statusColor(OutsideRunStatus status) {
  return switch (status) {
    OutsideRunStatus.open => AppColors.success,
    OutsideRunStatus.locked => AppColors.gold,
    OutsideRunStatus.settled => AppColors.blue,
    OutsideRunStatus.cancelled => AppColors.danger,
  };
}

String _deadlineLabel(DateTime closesAt) {
  final remaining = closesAt.difference(DateTime.now());
  if (remaining.isNegative || remaining == Duration.zero) {
    return 'الوقت خلص';
  }
  if (remaining.inMinutes < 1) return 'بيقفل في أقل من دقيقة';
  if (remaining.inHours < 1) return 'بيقفل في ${remaining.inMinutes} د';
  final minutes = remaining.inMinutes.remainder(60);
  return minutes == 0
      ? 'بيقفل في ${remaining.inHours} س'
      : 'بيقفل في ${remaining.inHours} س و$minutes د';
}

String _dateLabel(DateTime value) {
  final hour = value.hour == 0
      ? 12
      : value.hour > 12
      ? value.hour - 12
      : value.hour;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'م' : 'ص';
  return '${value.day}/${value.month} · $hour:$minute $period';
}

int? _parseMoneyMinor(String input) {
  return OutsideRunMoney.parseMinor(input);
}

String _moneyInput(int minor) {
  if (minor == 0) return '0';
  final pounds = minor ~/ 100;
  final piasters = minor.remainder(100);
  return piasters == 0
      ? pounds.toString()
      : '$pounds.${piasters.toString().padLeft(2, '0')}';
}
