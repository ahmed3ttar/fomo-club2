import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';

class AgencyPlaygroundScreen extends StatelessWidget {
  const AgencyPlaygroundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const BidiText('فاصل دماغك · Agency Playground'),
        backgroundColor: Colors.transparent,
      ),
      body: GlowBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 36),
            children: [
              const SectionLabel(
                'ألعاب خفيفة وقت انتظار الأوردر',
                color: AppColors.gold,
              ),
              const SizedBox(height: 8),
              const BidiText(
                'كل الألعاب بتشتغل على الموبايل نفسه؛ مفيش تحميل ولا تسجيل نقاط على Firebase.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              _PlayCard(
                icon: Icons.flight_rounded,
                color: AppColors.magenta,
                title: 'تخطي الديدلاين',
                helper: 'طير بلوجو العميل بين ASAP وDeadline وBrief.',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const FlappyLogoScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PlayCard(
                icon: Icons.move_to_inbox_rounded,
                color: AppColors.blue,
                title: 'تجميع البريف',
                helper: 'لمّ Brief وBudget وDeadline، وابعد عن Revisions.',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const CatchTheBriefScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PlayCard(
                icon: Icons.casino_rounded,
                color: AppColors.gold,
                title: 'مين هيدفع؟',
                helper: 'اكتب أسماء التيم وسيب عجلة الحظ تختار الضحية.',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const QuickPantryRouletteScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PlayCard(
                icon: Icons.warning_amber_rounded,
                color: AppColors.danger,
                title: 'أنا اتفضحت',
                helper:
                    'زرار الطوارئ الوهمي بعد رسالة راحت لجروب العميل بالغلط.',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const WrongGroupPanicScreen(),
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

class _PlayCard extends StatelessWidget {
  const _PlayCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.helper,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String helper;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: PremiumGlassCard(
        accent: color,
        blurSigma: 0,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19),
                color: color.withValues(alpha: 0.15),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BidiText(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  BidiText(
                    helper,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: color),
          ],
        ),
      ),
    );
  }
}

class FlappyLogoScreen extends StatefulWidget {
  const FlappyLogoScreen({super.key});

  @override
  State<FlappyLogoScreen> createState() => _FlappyLogoScreenState();
}

class _FlappyLogoScreenState extends State<FlappyLogoScreen> {
  final Random _random = Random();
  final List<_FlappyObstacle> _obstacles = <_FlappyObstacle>[];
  Timer? _timer;
  double _logoY = 0.5;
  double _velocity = 0;
  int _score = 0;
  bool _running = false;
  bool _gameOver = false;

  @override
  void initState() {
    super.initState();
    _resetObstacles();
  }

  void _resetObstacles() {
    _obstacles
      ..clear()
      ..addAll(
        List<_FlappyObstacle>.generate(
          3,
          (index) => _FlappyObstacle(
            x: 0.88 + (index * 0.52),
            gapY: 0.27 + (_random.nextDouble() * 0.46),
            label: const ['ASAP', 'Deadline', 'Brief'][index],
          ),
        ),
      );
  }

  void _tap() {
    if (_gameOver) {
      setState(() {
        _logoY = 0.5;
        _velocity = 0;
        _score = 0;
        _gameOver = false;
        _resetObstacles();
      });
    }
    if (!_running) {
      _running = true;
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
    }
    _velocity = -0.54;
  }

  void _tick() {
    if (!mounted || !_running) return;
    const dt = 0.016;
    _velocity += 1.36 * dt;
    _logoY += _velocity * dt;
    for (final obstacle in _obstacles) {
      obstacle.x -= 0.31 * dt;
      if (!obstacle.passed && obstacle.x < 0.2) {
        obstacle.passed = true;
        _score += 1;
      }
      if (obstacle.x < -0.16) {
        obstacle
          ..x += 1.56
          ..gapY = 0.27 + (_random.nextDouble() * 0.46)
          ..passed = false;
      }
    }
    final hitBoundary = _logoY < 0.05 || _logoY > 0.95;
    final hitObstacle = _obstacles.any((obstacle) {
      final horizontalHit = obstacle.x > 0.12 && obstacle.x < 0.29;
      final outsideGap = (_logoY - obstacle.gapY).abs() > 0.16;
      return horizontalHit && outsideGap;
    });
    if (hitBoundary || hitObstacle) {
      _timer?.cancel();
      _running = false;
      _gameOver = true;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const BidiText('تخطي الديدلاين')),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _FlappyPainter(
                    logoY: _logoY,
                    obstacles: _obstacles,
                    score: _score,
                  ),
                ),
                if (!_running)
                  Center(
                    child: PremiumGlassCard(
                      blurSigma: 0,
                      accent: _gameOver ? AppColors.danger : AppColors.magenta,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _gameOver
                                ? Icons.restart_alt_rounded
                                : Icons.touch_app_rounded,
                            color: _gameOver
                                ? AppColors.danger
                                : AppColors.magenta,
                            size: 42,
                          ),
                          const SizedBox(height: 10),
                          BidiText(
                            _gameOver
                                ? 'الديدلاين مسكك · النتيجة $_score'
                                : 'دوس عشان تطير باللوجو',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const BidiText(
                            'دوس في أي مكان للبدء',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FlappyObstacle {
  _FlappyObstacle({required this.x, required this.gapY, required this.label});

  double x;
  double gapY;
  final String label;
  bool passed = false;
}

class _FlappyPainter extends CustomPainter {
  const _FlappyPainter({
    required this.logoY,
    required this.obstacles,
    required this.score,
  });

  final double logoY;
  final List<_FlappyObstacle> obstacles;
  final int score;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF170315), AppColors.black, Color(0xFF021536)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, background);

    final obstaclePaint = Paint()
      ..color = AppColors.blue.withValues(alpha: 0.72);
    final edgePaint = Paint()
      ..color = AppColors.magenta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final obstacle in obstacles) {
      final x = obstacle.x * size.width;
      final gapCenter = obstacle.gapY * size.height;
      const gapHalf = 0.16;
      final topBottom = gapCenter - (gapHalf * size.height);
      final bottomTop = gapCenter + (gapHalf * size.height);
      final topRect = Rect.fromLTWH(
        x,
        0,
        size.width * 0.13,
        max(0.0, topBottom),
      );
      final bottomRect = Rect.fromLTWH(
        x,
        bottomTop,
        size.width * 0.13,
        max(0.0, size.height - bottomTop),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(topRect, const Radius.circular(14)),
        obstaclePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bottomRect, const Radius.circular(14)),
        obstaclePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(topRect, const Radius.circular(14)),
        edgePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bottomRect, const Radius.circular(14)),
        edgePaint,
      );
      final labelPainter = TextPainter(
        text: TextSpan(
          text: obstacle.label,
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.12);
      labelPainter.paint(canvas, Offset(x + 4, max(8.0, topBottom - 25)));
    }

    final center = Offset(size.width * 0.2, logoY * size.height);
    canvas.drawCircle(center, 22, Paint()..color = AppColors.magenta);
    canvas.drawCircle(
      center,
      22,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final logoText = TextPainter(
      text: const TextSpan(
        text: 'F',
        style: TextStyle(
          color: AppColors.white,
          fontSize: 24,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    logoText.paint(
      canvas,
      center - Offset(logoText.width / 2, logoText.height / 2),
    );

    final scorePainter = TextPainter(
      text: TextSpan(
        text: '$score',
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 34,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    scorePainter.paint(
      canvas,
      Offset((size.width - scorePainter.width) / 2, 24),
    );
  }

  @override
  bool shouldRepaint(covariant _FlappyPainter oldDelegate) => true;
}

class CatchTheBriefScreen extends StatefulWidget {
  const CatchTheBriefScreen({super.key});

  @override
  State<CatchTheBriefScreen> createState() => _CatchTheBriefScreenState();
}

class _CatchTheBriefScreenState extends State<CatchTheBriefScreen> {
  static const _goodLabels = ['Brief', 'Budget', 'Deadline'];
  static const _badLabels = ['ASAP', 'Revisions', 'Make it pop'];
  final Random _random = Random();
  final List<_FallingBrief> _items = <_FallingBrief>[];
  Timer? _timer;
  double _basketX = 0.5;
  double _spawnClock = 0;
  int _score = 0;
  int _lives = 3;
  bool _running = false;

  void _start() {
    _timer?.cancel();
    setState(() {
      _items.clear();
      _score = 0;
      _lives = 3;
      _spawnClock = 0;
      _running = true;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  void _tick() {
    if (!mounted || !_running) return;
    const dt = 0.016;
    _spawnClock += dt;
    if (_spawnClock >= 0.7) {
      _spawnClock = 0;
      final good = _random.nextDouble() > 0.38;
      final labels = good ? _goodLabels : _badLabels;
      _items.add(
        _FallingBrief(
          x: 0.08 + (_random.nextDouble() * 0.84),
          y: -0.08,
          label: labels[_random.nextInt(labels.length)],
          good: good,
        ),
      );
    }
    for (final item in _items) {
      item.y += (0.23 + (_score * 0.002).clamp(0.0, 0.14).toDouble()) * dt;
    }
    final caught = _items
        .where((item) {
          return item.y >= 0.82 &&
              item.y <= 0.93 &&
              (item.x - _basketX).abs() < 0.16;
        })
        .toList(growable: false);
    for (final item in caught) {
      if (item.good) {
        _score += 2;
      } else {
        _score = max(0, _score - 2);
        _lives -= 1;
      }
      _items.remove(item);
    }
    final missedGood = _items
        .where((item) => item.y > 1.05 && item.good)
        .length;
    if (missedGood > 0) _lives -= missedGood;
    _items.removeWhere((item) => item.y > 1.05);
    if (_lives <= 0) {
      _running = false;
      _timer?.cancel();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const BidiText('تجميع البريف')),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) {
          final width = MediaQuery.sizeOf(context).width;
          setState(
            () => _basketX = (_basketX + details.delta.dx / width)
                .clamp(0.1, 0.9)
                .toDouble(),
          );
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _CatchPainter(
                items: _items,
                basketX: _basketX,
                score: _score,
                lives: max(0, _lives),
              ),
            ),
            if (!_running)
              Center(
                child: PremiumGlassCard(
                  blurSigma: 0,
                  accent: AppColors.blue,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.move_to_inbox_rounded,
                        color: AppColors.blue,
                        size: 44,
                      ),
                      const SizedBox(height: 10),
                      BidiText(
                        _lives <= 0
                            ? 'النتيجة $_score · البريف وقع منك'
                            : 'حرّك الكرتونة يمين وشمال',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _start,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const BidiText('ابدأ اللعبة'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FallingBrief {
  _FallingBrief({
    required this.x,
    required this.y,
    required this.label,
    required this.good,
  });

  final double x;
  double y;
  final String label;
  final bool good;
}

class _CatchPainter extends CustomPainter {
  const _CatchPainter({
    required this.items,
    required this.basketX,
    required this.score,
    required this.lives,
  });

  final List<_FallingBrief> items;
  final double basketX;
  final int score;
  final int lives;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF031533), AppColors.black, Color(0xFF250018)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, background);
    for (final item in items) {
      final center = Offset(item.x * size.width, item.y * size.height);
      final rect = Rect.fromCenter(center: center, width: 96, height: 42);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        Paint()..color = item.good ? AppColors.success : AppColors.danger,
      );
      final painter = TextPainter(
        text: TextSpan(
          text: item.label,
          style: const TextStyle(
            color: AppColors.black,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: 88);
      painter.paint(
        canvas,
        center - Offset(painter.width / 2, painter.height / 2),
      );
    }
    final basketCenter = Offset(basketX * size.width, size.height * 0.9);
    final basketRect = Rect.fromCenter(
      center: basketCenter,
      width: 126,
      height: 42,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(basketRect, const Radius.circular(12)),
      Paint()..color = AppColors.blue,
    );
    final basketText = TextPainter(
      text: const TextSpan(
        text: 'INBOX',
        style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    basketText.paint(
      canvas,
      basketCenter - Offset(basketText.width / 2, basketText.height / 2),
    );
    final scoreText = TextPainter(
      text: TextSpan(
        text: '$score  ·  ${List.filled(lives, '♥').join()}',
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 23,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    scoreText.paint(canvas, const Offset(18, 20));
  }

  @override
  bool shouldRepaint(covariant _CatchPainter oldDelegate) => true;
}

class QuickPantryRouletteScreen extends StatefulWidget {
  const QuickPantryRouletteScreen({super.key});

  @override
  State<QuickPantryRouletteScreen> createState() =>
      _QuickPantryRouletteScreenState();
}

class _QuickPantryRouletteScreenState extends State<QuickPantryRouletteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final TextEditingController _namesController;
  double _rotation = 0;
  double _startRotation = 0;
  double _targetRotation = 0;
  String? _winner;

  List<String> get _names => _namesController.text
      .split(RegExp(r'[,\n،]+'))
      .map((name) => name.trim())
      .where((name) => name.length >= 2)
      .toSet()
      .take(12)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _namesController = TextEditingController(text: 'أحمد\nسارة\nمحمود\nنور');
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 3400),
        )..addListener(() {
          final eased = Curves.easeOutCubic.transform(_controller.value);
          setState(
            () => _rotation =
                _startRotation + ((_targetRotation - _startRotation) * eased),
          );
        });
  }

  Future<void> _spin() async {
    final names = _names;
    if (names.length < 2 || _controller.isAnimating) {
      if (names.length < 2) {
        showActionMessage(context, 'اكتب اسمين على الأقل.', error: true);
      }
      return;
    }
    final selectedIndex = Random.secure().nextInt(names.length);
    _winner = null;
    _startRotation = _rotation;
    _targetRotation =
        _rotation +
        (pi * 10) +
        ((names.length - selectedIndex) * 2 * pi / names.length);
    await _controller.forward(from: 0);
    if (!mounted) return;
    setState(() => _winner = names[selectedIndex]);
  }

  @override
  void dispose() {
    _controller.dispose();
    _namesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final names = _names;
    return Scaffold(
      appBar: AppBar(title: const BidiText('مين هيدفع؟')),
      body: GlowBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 34),
            children: [
              TextField(
                controller: _namesController,
                minLines: 3,
                maxLines: 5,
                onChanged: (_) => setState(() => _winner = null),
                decoration: const InputDecoration(
                  labelText: 'أسماء التيم',
                  hintText: 'كل اسم في سطر أو افصل بينهم بفاصلة',
                  prefixIcon: Icon(Icons.groups_rounded),
                ),
              ),
              const SizedBox(height: 22),
              Center(
                child: SizedBox.square(
                  dimension: min(MediaQuery.sizeOf(context).width - 42, 380.0),
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Transform.rotate(
                        angle: _rotation,
                        child: CustomPaint(
                          size: Size.square(
                            min(MediaQuery.sizeOf(context).width - 42, 380.0),
                          ),
                          painter: _RoulettePainter(names: names),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_drop_down_rounded,
                        color: AppColors.white,
                        size: 52,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (_winner != null) ...[
                PremiumGlassCard(
                  blurSigma: 0,
                  accent: AppColors.gold,
                  child: Column(
                    children: [
                      const BidiText(
                        'الضحية الرسمية',
                        style: TextStyle(color: AppColors.gold),
                      ),
                      const SizedBox(height: 5),
                      BidiText(
                        _winner!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const BidiText('هو اللي هيتحاسب على الأوردر الجماعي 😄'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: names.length >= 2 && !_controller.isAnimating
                      ? _spin
                      : null,
                  icon: const Icon(Icons.casino_rounded),
                  label: const BidiText('لف العجلة'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoulettePainter extends CustomPainter {
  const _RoulettePainter({required this.names});

  final List<String> names;

  static const _colors = <Color>[
    AppColors.magenta,
    AppColors.blue,
    AppColors.gold,
    AppColors.success,
    Color(0xFF8B5CF6),
    Color(0xFFFF7043),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 8;
    if (names.isEmpty) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = AppColors.surfaceRaised,
      );
      return;
    }
    final sweep = (2 * pi) / names.length;
    for (var index = 0; index < names.length; index++) {
      final start = (-pi / 2) + (index * sweep);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        true,
        Paint()..color = _colors[index % _colors.length],
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(start + (sweep / 2));
      final text = TextPainter(
        text: TextSpan(
          text: names[index],
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: naturalTextDirection(names[index]),
      )..layout(maxWidth: radius * 0.55);
      text.paint(canvas, Offset(radius * 0.34, -text.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(center, 28, Paint()..color = AppColors.black);
    canvas.drawCircle(
      center,
      28,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _RoulettePainter oldDelegate) =>
      oldDelegate.names != names;
}

class WrongGroupPanicScreen extends StatefulWidget {
  const WrongGroupPanicScreen({super.key});

  @override
  State<WrongGroupPanicScreen> createState() => _WrongGroupPanicScreenState();
}

class _WrongGroupPanicScreenState extends State<WrongGroupPanicScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final pulse = Curves.easeInOut.transform(_controller.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppColors.danger.withValues(alpha: 0.42 + (pulse * 0.35)),
                  const Color(0xFF3A0007),
                  AppColors.black,
                ],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.92 + (pulse * 0.16),
                        child: const Icon(
                          Icons.crisis_alert_rounded,
                          color: AppColors.danger,
                          size: 106,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const BidiText(
                        'مفيش قهوة هتنقذك…\nجهّز الـCV بتاعك يا بطل.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.45,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const BidiText(
                        'بهزر معاك. اقفل الشاشة، خد نفس، وابعت توضيح محترم.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 28),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.exit_to_app_rounded),
                        label: const BidiText('اهرب بهدوء'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
