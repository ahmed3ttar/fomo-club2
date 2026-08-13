import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/release_config.dart';
import '../../core/ui.dart';
import '../auth/app_user.dart';
import '../fuel/fuel_models.dart';
import '../fuel/fuel_repository.dart';
import 'hospitality_models.dart';
import 'hospitality_repository.dart';

class HospitalityHubScreen extends ConsumerStatefulWidget {
  const HospitalityHubScreen({super.key, required this.profile});

  final AppUserProfile profile;

  @override
  ConsumerState<HospitalityHubScreen> createState() =>
      _HospitalityHubScreenState();
}

class _HospitalityHubScreenState extends ConsumerState<HospitalityHubScreen> {
  bool _submitting = false;
  String? _busySessionId;

  Future<void> _startSession(
    List<FuelCatalogItem> catalog,
    Map<String, bool> stock,
    List<HospitalityRoom> rooms,
  ) async {
    if (_submitting) return;
    final draft = await showModalBottomSheet<HospitalityDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) =>
          _GuestSessionBuilder(catalog: catalog, stock: stock, rooms: rooms),
    );
    if (draft == null || !mounted) return;

    if (!HospitalityPackages.isAvailable(
      protocol: draft.protocol,
      catalog: catalog,
      stock: stock,
    )) {
      showActionMessage(
        context,
        'الباكدج دي ناقصها حاجة من المخزون. اختار غيرها أو زوّد الستوك.',
        error: true,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final session = await ref
          .read(hospitalityRepositoryProvider)
          .createSession(
            profile: widget.profile,
            draft: draft,
            catalog: catalog,
          );
      if (!mounted) return;
      await _showGuestPass(session);
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'بوابة الضيف علّقت لحظة. جرّب تعمل الـPass تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _updateStatus(
    GuestSession session,
    GuestSessionStatus status,
  ) async {
    if (_busySessionId != null) return;
    setState(() => _busySessionId = session.id);
    try {
      await ref
          .read(hospitalityRepositoryProvider)
          .updateStatus(
            session: session,
            status: status,
            actorUid: widget.profile.uid,
          );
      if (mounted) {
        showActionMessage(context, 'زيارة الضيف بقت: ${status.label}.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'حالة الضيف ما اتحدّثتش المرة دي. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busySessionId = null);
    }
  }

  Future<void> _requestRefill(
    GuestSession session,
    List<FuelCatalogItem> catalog,
    Map<String, bool> stock,
  ) async {
    if (_busySessionId != null) return;
    if (!HospitalityPackages.isAvailable(
      protocol: session.protocol,
      catalog: catalog,
      stock: stock,
    )) {
      showActionMessage(
        context,
        'مش هنقدر نزود نفس الباكدج دلوقتي؛ في حاجة منها خلصت.',
        error: true,
      );
      return;
    }
    setState(() => _busySessionId = session.id);
    try {
      await ref
          .read(hospitalityRepositoryProvider)
          .requestRefill(
            profile: widget.profile,
            session: session,
            catalog: catalog,
          );
      if (mounted) {
        showActionMessage(context, 'الزيادة دخلت طابور الـVIP من أوسع باب.');
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الـRefill علّق لحظة. جرّب تبعته تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busySessionId = null);
    }
  }

  Future<void> _requestCelebration(
    GuestSession session,
    List<FuelCatalogItem> catalog,
    Map<String, bool> stock,
  ) async {
    if (_busySessionId != null) return;
    if (!HospitalityPackages.isAvailable(
      protocol: HospitalityProtocol.celebration,
      catalog: catalog,
      stock: stock,
    )) {
      showActionMessage(
        context,
        'دخلة الاحتفال مستنية حاجة ناقصة من المخزون.',
        error: true,
      );
      return;
    }
    setState(() => _busySessionId = session.id);
    try {
      await ref
          .read(hospitalityRepositoryProvider)
          .requestCelebration(
            profile: widget.profile,
            session: session,
            catalog: catalog,
          );
      if (mounted) {
        showActionMessage(
          context,
          'دخلة الاحتفال اشتغلت. الـPitch جاب نتيجة يا نجم.',
        );
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'الاحتفال واقف يظبط دخلة. جرّب تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busySessionId = null);
    }
  }

  Future<void> _showGuestPass(GuestSession session) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GuestPassSheet(session: session),
    );
  }

  Future<void> _showPermanentOfficeQr() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PermanentOfficeQrSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionsState = ref.watch(
      hostedGuestSessionsProvider(widget.profile.uid),
    );
    final catalogState = ref.watch(fuelCatalogProvider);
    final stockState = ref.watch(ingredientAvailabilityProvider);
    final roomsState = ref.watch(hospitalityRoomsProvider);
    final catalog = catalogState.asData?.value ?? const <FuelCatalogItem>[];
    final stock = stockState.asData?.value ?? const <String, bool>{};
    final rooms = roomsState.asData?.value ?? HospitalityRooms.defaults;
    final sessions = sessionsState.asData?.value ?? const <GuestSession>[];
    final active = sessions.where((session) => session.isActive).toList();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 175),
          children: [
            _HospitalityHero(
              activeCount: active.length,
              loading: _submitting,
              onStart: catalog.isEmpty || rooms.isEmpty
                  ? null
                  : () => _startSession(catalog, stock, rooms),
            ),
            const SizedBox(height: 12),
            PremiumGlassCard(
              blurSigma: 0,
              accent: AppColors.blue,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    Icons.qr_code_2_rounded,
                    color: AppColors.blue,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BidiText(
                          'QR المكتب الثابت',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 3),
                        BidiText(
                          'اطبعه مرة واحدة؛ كل ضيف يبدأ Session جديدة من نفس اللينك.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _showPermanentOfficeQr,
                    child: const BidiText('اعرضه'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Row(
              children: [
                Expanded(
                  child: BidiText(
                    'أوضاع الضيافة',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
                BidiText(
                  'VIP من الباب للباب',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 168,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  for (final protocol in HospitalityProtocol.values.where(
                    (value) => value.isSelectable,
                  )) ...[
                    _ProtocolPreview(
                      protocol: protocol,
                      available: HospitalityPackages.isAvailable(
                        protocol: protocol,
                        catalog: catalog,
                        stock: stock,
                      ),
                    ),
                    const SizedBox(width: 11),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                const Expanded(
                  child: BidiText(
                    'تصاريح الضيوف الشغّالة',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
                _StatusPill(
                  label: '${active.length} شغّال',
                  color: active.isEmpty ? AppColors.blue : AppColors.gold,
                ),
              ],
            ),
            const SizedBox(height: 12),
            sessionsState.when(
              data: (_) => active.isEmpty
                  ? const PremiumGlassCard(
                      accent: AppColors.blue,
                      child: EmptyState(
                        icon: Icons.badge_outlined,
                        title: 'مفيش ضيوف عندنا دلوقتي',
                        message: 'طلّع تصريح مؤقت أول ما الكلاينت الجاي يوصل.',
                      ),
                    )
                  : Column(
                      children: [
                        for (final session in active) ...[
                          _GuestSessionCard(
                            session: session,
                            busy: _busySessionId == session.id,
                            onShowPass: () => _showGuestPass(session),
                            onCheckIn:
                                session.status == GuestSessionStatus.scheduled
                                ? () => _updateStatus(
                                    session,
                                    GuestSessionStatus.checkedIn,
                                  )
                                : null,
                            onRefill:
                                session.status == GuestSessionStatus.checkedIn
                                ? () => _requestRefill(session, catalog, stock)
                                : null,
                            onCelebrate:
                                session.status == GuestSessionStatus.checkedIn
                                ? () => _requestCelebration(
                                    session,
                                    catalog,
                                    stock,
                                  )
                                : null,
                            onClose: () => _updateStatus(
                              session,
                              session.status == GuestSessionStatus.scheduled
                                  ? GuestSessionStatus.cancelled
                                  : GuestSessionStatus.completed,
                            ),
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
                  ? const FirestoreAccessNotice(
                      area: 'تصاريح الضيوف',
                      roleHint: 'الحساب لازم يكون متفعّل وصلاحيته سليمة',
                    )
                  : const PremiumGlassCard(
                      accent: AppColors.magenta,
                      child: EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'بوابة الضيوف واخدة بريك',
                        message:
                            'بوابة الضيوف واخدة بريك صغير. جرّب Refresh بعد لحظة.',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HospitalityHero extends StatelessWidget {
  const _HospitalityHero({
    required this.activeCount,
    required this.loading,
    required this.onStart,
  });

  final int activeCount;
  final bool loading;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Image.asset(
              'assets/images/experience/shortcut_host_guest.webp',
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
        PremiumGlassCard(
          accent: AppColors.gold,
          borderRadius: 32,
          blurSigma: 18,
          backgroundOpacity: 0.62,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 720;
              final copy = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('ضيافة وVIP', color: AppColors.gold),
                  const SizedBox(height: 10),
                  BidiText(
                    'خلّي الأوضة\nتفتكرنا بالخير.',
                    style: TextStyle(
                      fontSize: wide ? 36 : 29,
                      height: 1.24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const BidiText(
                    'دخول مؤقت للضيف، أوردر للأوضة، وVIP Lane للحظات اللي بجد.',
                    style: TextStyle(
                      color: AppColors.muted,
                      height: 1.5,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
              final action = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.workspace_premium_rounded,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BidiText(
                            '$activeCount ضيف شغّال',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  UltraNeonButton(
                    label: 'ضيف عندنا',
                    icon: Icons.add_rounded,
                    isLoading: loading,
                    onPressed: loading ? null : onStart,
                    height: 58,
                  ),
                ],
              );

              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [copy, const SizedBox(height: 22), action],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 3, child: copy),
                  const SizedBox(width: 32),
                  Expanded(flex: 2, child: action),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ProtocolPreview extends StatelessWidget {
  const _ProtocolPreview({required this.protocol, required this.available});

  final HospitalityProtocol protocol;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: 230,
      child: TweenAnimationBuilder<double>(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(14 * (1 - value), 0),
            child: child,
          ),
        ),
        child: Opacity(
          opacity: available ? 1 : 0.56,
          child: PremiumGlassCard(
            padding: EdgeInsets.zero,
            borderRadius: 24,
            blurSigma: 12,
            backgroundOpacity: 0.44,
            accent: available ? protocol.accent : AppColors.muted,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  protocol.imageAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  filterQuality: FilterQuality.medium,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.black.withValues(alpha: 0.08),
                        AppColors.black.withValues(alpha: 0.56),
                        AppColors.black.withValues(alpha: 0.96),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.black.withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: protocol.accent.withValues(alpha: 0.50),
                              ),
                            ),
                            child: Icon(
                              protocol.icon,
                              color: protocol.accent,
                              size: 20,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            available
                                ? Icons.check_circle_rounded
                                : Icons.lock_rounded,
                            color: available
                                ? AppColors.success
                                : AppColors.muted,
                            size: 18,
                          ),
                        ],
                      ),
                      const Spacer(),
                      BidiText(
                        protocol.label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          shadows: [
                            Shadow(color: AppColors.black, blurRadius: 12),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      BidiText(
                        protocol.helper,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.70),
                          fontSize: 9.5,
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
      ),
    );
  }
}

class _GuestSessionCard extends StatelessWidget {
  const _GuestSessionCard({
    required this.session,
    required this.busy,
    required this.onShowPass,
    required this.onCheckIn,
    required this.onRefill,
    required this.onCelebrate,
    required this.onClose,
  });

  final GuestSession session;
  final bool busy;
  final VoidCallback onShowPass;
  final VoidCallback? onCheckIn;
  final VoidCallback? onRefill;
  final VoidCallback? onCelebrate;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final accent = session.isVip ? AppColors.gold : session.protocol.accent;
    return PremiumGlassCard(
      accent: accent,
      blurSigma: 18,
      backgroundOpacity: 0.72,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatusPill(
                label: session.isVip ? 'VIP جولد' : 'ضيف',
                color: accent,
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: session.status.label.toUpperCase(),
                color: session.status == GuestSessionStatus.checkedIn
                    ? AppColors.success
                    : AppColors.blue,
              ),
              const Spacer(),
              IconButton(
                tooltip: 'ورّيني QR الضيف',
                onPressed: onShowPass,
                icon: const Icon(Icons.qr_code_2_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [accent, AppColors.blue]),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: BidiText(
                  session.guestName.isEmpty
                      ? '?'
                      : session.guestName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      session.guestName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    BidiText(
                      '${session.room} · ${session.guestCount} ضيف · ${session.language.shortLabel}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    BidiText(
                      session.protocol.label.toUpperCase(),
                      style: TextStyle(
                        color: accent,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (session.allergies.isNotEmpty) ...[
            const SizedBox(height: 13),
            _InstructionStrip(
              icon: Icons.health_and_safety_rounded,
              label: 'حساسية: ${session.allergies}',
              color: AppColors.danger,
            ),
          ],
          if (session.noKnock || session.leaveQuietly) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (session.noKnock)
                  const _StatusPill(label: 'من غير خبط', color: AppColors.blue),
                if (session.leaveQuietly)
                  const _StatusPill(
                    label: 'سيبه وامشي بهدوء',
                    color: AppColors.magenta,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (busy)
            const LinearProgressIndicator(color: AppColors.gold)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onCheckIn != null)
                  _SmallAction(
                    label: 'وصل',
                    icon: Icons.login_rounded,
                    color: AppColors.success,
                    onTap: onCheckIn!,
                  ),
                if (onRefill != null)
                  _SmallAction(
                    label: 'زوّد تاني',
                    icon: Icons.autorenew_rounded,
                    color: AppColors.blue,
                    onTap: onRefill!,
                  ),
                if (onCelebrate != null)
                  _SmallAction(
                    label: 'الـPitch كسب',
                    icon: Icons.celebration_rounded,
                    color: AppColors.gold,
                    onTap: onCelebrate!,
                  ),
                _SmallAction(
                  label: 'اقفل الزيارة',
                  icon: Icons.done_all_rounded,
                  color: AppColors.magenta,
                  onTap: onClose,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _GuestSessionBuilder extends StatefulWidget {
  const _GuestSessionBuilder({
    required this.catalog,
    required this.stock,
    required this.rooms,
  });

  final List<FuelCatalogItem> catalog;
  final Map<String, bool> stock;
  final List<HospitalityRoom> rooms;

  @override
  State<_GuestSessionBuilder> createState() => _GuestSessionBuilderState();
}

class _GuestSessionBuilderState extends State<_GuestSessionBuilder> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _allergyController = TextEditingController();
  GuestLanguage _language = GuestLanguage.english;
  HospitalityProtocol _protocol = HospitalityProtocol.welcome;
  late String _room;
  int _guestCount = 1;
  bool _vip = true;
  bool _preArrival = false;
  bool _noKnock = false;
  bool _leaveQuietly = false;
  DateTime? _scheduledFor;

  List<HospitalityRoom> get _rooms =>
      widget.rooms.isEmpty ? HospitalityRooms.defaults : widget.rooms;

  @override
  void initState() {
    super.initState();
    _room = _rooms.first.name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _allergyController.dispose();
    super.dispose();
  }

  Future<void> _pickArrival() async {
    final initial =
        _scheduledFor ?? DateTime.now().add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _scheduledFor = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _selectProtocol(HospitalityProtocol protocol) {
    setState(() {
      _protocol = protocol;
      if (protocol == HospitalityProtocol.boardroom) {
        _room = _rooms
            .firstWhere((room) => room.isBoardroom, orElse: () => _rooms.first)
            .name;
      }
      if (protocol == HospitalityProtocol.deepFocus) {
        _noKnock = true;
        _leaveQuietly = true;
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_preArrival && _scheduledFor == null) {
      showActionMessage(context, 'اختار الضيف جاي إمتى الأول.', error: true);
      return;
    }
    if (_preArrival &&
        !_scheduledFor!.isAfter(
          DateTime.now().add(const Duration(minutes: 10)),
        )) {
      showActionMessage(
        context,
        'ادّينا 10 دقايق على الأقل قبل ما الضيف يوصل.',
        error: true,
      );
      return;
    }
    Navigator.of(context).pop(
      HospitalityDraft(
        guestName: _nameController.text.trim(),
        language: _language,
        room: _room,
        guestCount: _guestCount,
        protocol: _protocol,
        isVip: _vip,
        boardroom: _rooms.any((room) => room.name == _room && room.isBoardroom),
        deepFocus: _protocol == HospitalityProtocol.deepFocus,
        noKnock: _noKnock,
        leaveQuietly: _leaveQuietly,
        allergies: _allergyController.text.trim(),
        scheduledFor: _preArrival ? _scheduledFor : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.94,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFF09090D),
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const SectionLabel('زيارة جديدة', color: AppColors.gold),
              const SizedBox(height: 7),
              const BidiText(
                'جهّز الترحيب',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const BidiText(
                'تصريح مؤقت، أوردر واضح، ومن غير مكالمات استقبال ملخبطة.',
                style: TextStyle(color: AppColors.muted, height: 1.45),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: _fieldDecoration(
                  'اسم الضيف أو الكلاينت',
                  Icons.person_outline_rounded,
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.length < 2) return 'اكتب اسم الضيف';
                  if (name.length > 80) return 'خلّي الاسم أقل من 80 حرف';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<GuestLanguage>(
                      initialValue: _language,
                      isExpanded: true,
                      decoration: _fieldDecoration(
                        'اللغة',
                        Icons.translate_rounded,
                      ),
                      items: [
                        for (final language in GuestLanguage.values)
                          DropdownMenuItem(
                            value: language,
                            child: BidiText(language.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _language = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _room,
                      isExpanded: true,
                      decoration: _fieldDecoration(
                        'الأوضة',
                        Icons.meeting_room_outlined,
                      ),
                      items: [
                        for (final room in _rooms)
                          DropdownMenuItem(
                            value: room.name,
                            child: BidiText(
                              room.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _room = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _CounterRow(
                value: _guestCount,
                onChanged: (value) => setState(() => _guestCount = value),
              ),
              const SizedBox(height: 18),
              const SectionLabel('باكدج الضيافة', color: AppColors.magenta),
              const SizedBox(height: 10),
              for (final protocol in HospitalityProtocol.values.where(
                (value) => value.isSelectable,
              )) ...[
                _ProtocolOption(
                  protocol: protocol,
                  selected: _protocol == protocol,
                  available: HospitalityPackages.isAvailable(
                    protocol: protocol,
                    catalog: widget.catalog,
                    stock: widget.stock,
                  ),
                  onTap: () => _selectProtocol(protocol),
                ),
                const SizedBox(height: 9),
              ],
              const SizedBox(height: 9),
              TextFormField(
                controller: _allergyController,
                maxLength: 160,
                maxLines: 2,
                decoration: _fieldDecoration(
                  'حساسية أو أكل مخصوص (اختياري)',
                  Icons.health_and_safety_outlined,
                ),
              ),
              const SizedBox(height: 8),
              _GlassSwitch(
                title: 'VIP جولد',
                subtitle: 'يخلّي أوردر الأوضة في أول الـQueue.',
                value: _vip,
                color: AppColors.gold,
                onChanged: (value) => setState(() => _vip = value),
              ),
              const SizedBox(height: 9),
              _GlassSwitch(
                title: 'أوردر قبل ما يوصل',
                subtitle: !_preArrival || _scheduledFor == null
                    ? 'جهّز الأوضة قبل وصول الضيف.'
                    : '${MaterialLocalizations.of(context).formatFullDate(_scheduledFor!)}'
                          ' · ${TimeOfDay.fromDateTime(_scheduledFor!).format(context)}',
                value: _preArrival,
                color: AppColors.blue,
                onChanged: (value) {
                  setState(() {
                    _preArrival = value;
                    _scheduledFor ??= DateTime.now().add(
                      const Duration(hours: 1),
                    );
                  });
                },
                onTap: _preArrival ? _pickArrival : null,
              ),
              const SizedBox(height: 9),
              _GlassSwitch(
                title: 'من غير خبط',
                subtitle: 'محدش يقاطع الأوضة.',
                value: _noKnock,
                color: AppColors.blue,
                onChanged: (value) => setState(() => _noKnock = value),
              ),
              const SizedBox(height: 9),
              _GlassSwitch(
                title: 'سيبه وامشي بهدوء',
                subtitle: 'حط الأوردر في هدوء واختفي بشياكة.',
                value: _leaveQuietly,
                color: AppColors.magenta,
                onChanged: (value) => setState(() => _leaveQuietly = value),
              ),
              const SizedBox(height: 22),
              UltraNeonButton(
                label: _preArrival ? 'احجز الترحيب' : 'فعّل QR الضيف',
                icon: Icons.qr_code_2_rounded,
                onPressed:
                    HospitalityPackages.isAvailable(
                      protocol: _protocol,
                      catalog: widget.catalog,
                      stock: widget.stock,
                    )
                    ? _submit
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static InputDecoration _fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: AppColors.white.withValues(alpha: 0.05),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.white.withValues(alpha: 0.12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: AppColors.white.withValues(alpha: 0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.gold),
      ),
    );
  }
}

class _PermanentOfficeQrSheet extends StatelessWidget {
  const _PermanentOfficeQrSheet();

  String _officeUrl() {
    final configured = Uri.parse(
      ReleaseConfigController.instance.config.guestPortalBaseUrl,
    );
    if (configured.fragment.isNotEmpty) {
      return configured.replace(fragment: '/guest').toString();
    }
    return configured.replace(path: '/guest', query: '').toString();
  }

  @override
  Widget build(BuildContext context) {
    final url = _officeUrl();
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF08080C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 22),
            const SectionLabel('OFFICE ENTRY', color: AppColors.blue),
            const SizedBox(height: 8),
            const BidiText(
              'QR ثابت للمكتب',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const BidiText(
              'علّقه على المكتب أو باب الميتينج. نفس الكود بيفتح فورم الضيف والمنيو كل مرة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.blue.withValues(alpha: 0.28),
                    blurRadius: 34,
                  ),
                ],
              ),
              child: QrImageView(
                data: url,
                version: QrVersions.auto,
                size: 228,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SelectableText(
              url,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.blue, fontSize: 11),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: url));
                  if (context.mounted) {
                    showActionMessage(context, 'لينك المكتب الثابت اتنسخ.');
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.blue,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(54),
                ),
                icon: const Icon(Icons.copy_rounded),
                label: const BidiText(
                  'انسخ اللينك الثابت',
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

class _GuestPassSheet extends StatelessWidget {
  const _GuestPassSheet({required this.session});

  final GuestSession session;

  String _passUrl() {
    final configured = Uri.parse(
      ReleaseConfigController.instance.config.guestPortalBaseUrl,
    );
    final query = <String, String>{
      'session': session.id,
      'code': session.accessCode,
    };
    if (configured.fragment.isNotEmpty) {
      final route = Uri.tryParse(configured.fragment) ?? Uri(path: '/guest');
      return configured
          .replace(fragment: route.replace(queryParameters: query).toString())
          .toString();
    }
    return configured.replace(queryParameters: query).toString();
  }

  @override
  Widget build(BuildContext context) {
    final passData = _passUrl();
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF08080C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 22),
            const SectionLabel('QR الضيف', color: AppColors.gold),
            const SizedBox(height: 8),
            BidiText(
              session.guestName.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            BidiText(
              '${session.room} · ${session.language.label} · ${session.guestCount} ضيف',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.30),
                    blurRadius: 34,
                  ),
                ],
              ),
              child: QrImageView(
                data: passData,
                version: QrVersions.auto,
                size: 212,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 18),
            BidiText(
              session.accessCode,
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: 4.5,
              ),
            ),
            const SizedBox(height: 6),
            const BidiText(
              'اللينك مؤقت وبيقفل لوحده بعد وقت الزيارة.',
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text:
                          'لينك ضيف FOMO: ${session.guestName}\nالكود: ${session.accessCode}\nالأوضة: ${session.room}\n$passData',
                    ),
                  );
                  if (context.mounted) {
                    showActionMessage(
                      context,
                      'لينك الضيف اتنسخ. ابعته أو اطبع الـQR.',
                    );
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.black,
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                icon: const Icon(Icons.copy_rounded),
                label: const BidiText(
                  'انسخ لينك الضيف',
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

class _ProtocolOption extends StatelessWidget {
  const _ProtocolOption({
    required this.protocol,
    required this.selected,
    required this.available,
    required this.onTap,
  });

  final HospitalityProtocol protocol;
  final bool selected;
  final bool available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: available ? 1 : 0.42,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: available ? onTap : null,
          borderRadius: BorderRadius.circular(21),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? protocol.accent.withValues(alpha: 0.12)
                  : AppColors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: selected
                    ? protocol.accent
                    : AppColors.white.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        protocol.imageAsset,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                      ),
                      Container(
                        width: 52,
                        height: 52,
                        color: AppColors.black.withValues(alpha: 0.38),
                      ),
                      Icon(protocol.icon, color: protocol.accent, size: 22),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BidiText(
                        protocol.label.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      BidiText(
                        available
                            ? protocol.helper
                            : 'ناقص حاجة من المخزون دلوقتي',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 9.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : available
                      ? Icons.radio_button_off_rounded
                      : Icons.lock_rounded,
                  color: selected ? protocol.accent : AppColors.muted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 9, 9, 9),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        children: [
          const Icon(Icons.groups_rounded, color: AppColors.gold),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BidiText(
                  'عدد الضيوف',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
                ),
                BidiText(
                  'آخرنا 10 ضيوف في الزيارة',
                  style: TextStyle(color: AppColors.muted, fontSize: 9),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          BidiText(
            '$value',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          IconButton(
            onPressed: value < 10 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _GlassSwitch extends StatelessWidget {
  const _GlassSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.color,
    required this.onChanged,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final bool value;
  final Color color;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 9, 8, 9),
          decoration: BoxDecoration(
            color: value
                ? color.withValues(alpha: 0.08)
                : AppColors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: value
                  ? color.withValues(alpha: 0.35)
                  : AppColors.white.withValues(alpha: 0.09),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      title,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    BidiText(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9.2,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                activeThumbColor: color,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.14),
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.32)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      icon: Icon(icon, size: 17),
      label: BidiText(
        label,
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _InstructionStrip extends StatelessWidget {
  const _InstructionStrip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: BidiText(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: BidiText(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.65,
        ),
      ),
    );
  }
}
