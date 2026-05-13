import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/manual_input_snapshot.dart';
import '../models/stress_analysis.dart';
import '../models/stress_prediction.dart';
import '../models/user_event.dart';
import '../models/user_profile.dart';
import '../services/recommendation_engine.dart';
import 'home_screen.dart';
import 'manual_input_screen.dart';
import 'practices_screen.dart';
import 'settings_screen.dart';

class StatsScreen extends StatefulWidget {
  final ManualInputData manualInputData;
  final StressPrediction stressPrediction;
  final UserProfile userProfile;
  final List<UserEvent> history;
  final Future<void> Function()? onClearHistory;

  const StatsScreen({
    super.key,
    required this.manualInputData,
    required this.stressPrediction,
    required this.userProfile,
    required this.history,
    this.onClearHistory,
  });

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
    with TickerProviderStateMixin {
  late final AnimationController _b1x;
  late final AnimationController _b1y;
  late final AnimationController _b2x;
  late final AnimationController _b2y;
  late final AnimationController _b3x;
  late final AnimationController _b3y;

  final int _selectedNavItem = 2;

  final List<_NavItem> _navItems = const [
    _NavItem(asset: 'assets/icons/Home.svg'),
    _NavItem(asset: 'assets/icons/Grid.svg'),
    _NavItem(asset: 'assets/icons/Activity2.svg'),
    _NavItem(asset: 'assets/icons/Settings.svg'),
  ];

  @override
  void initState() {
    super.initState();

    _b1x = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _b1y = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
    _b2x = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 32),
    )..repeat();
    _b2y = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
    _b3x = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 38),
    )..repeat();
    _b3y = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 42),
    )..repeat();
  }

  @override
  void dispose() {
    _b1x.dispose();
    _b1y.dispose();
    _b2x.dispose();
    _b2y.dispose();
    _b3x.dispose();
    _b3y.dispose();
    super.dispose();
  }

  List<UserEvent> get _manualMetricEvents {
    return widget.history
        .where(
          (event) =>
              event.type == UserEventType.manualMetricsSaved &&
              event.metrics != null,
        )
        .toList();
  }

  int get _practiceOpenCount {
    return widget.userProfile.practiceOpens.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
  }

  void _handleNavTap(int index) {
    if (index == _selectedNavItem) {
      return;
    }

    switch (index) {
      case 0:
        _goHome();
        break;
      case 1:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => PracticesScreen(
              manualInputData: widget.manualInputData,
              stressPrediction: widget.stressPrediction,
              userProfile: widget.userProfile,
              history: widget.history,
              recommendations: const RecommendationEngine().recommend(
                prediction: widget.stressPrediction,
                profile: widget.userProfile,
              ),
              stressLevel: widget.stressPrediction.level,
              onClearHistory: widget.onClearHistory,
            ),
          ),
        );
        break;
      case 3:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => SettingsScreen(
              manualInputData: widget.manualInputData,
              stressPrediction: widget.stressPrediction,
              userProfile: widget.userProfile,
              history: widget.history,
              onClearHistory: widget.onClearHistory,
            ),
          ),
        );
        break;
    }
  }

  void _goHome() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(child: _buildBackgroundBlobs(size)),
          ),
          SafeArea(
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 144),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 34),
                        const Text(
                          'Статистика',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 28),
                        _buildStressCard(),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSmallStatCard(
                                title: 'Пульс',
                                value: widget.manualInputData.heartRate
                                    .round()
                                    .toString(),
                                unit: 'уд/мин',
                                icon: Icons.favorite_border_rounded,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildSmallStatCard(
                                title: 'Сон',
                                value: _formatDecimal(
                                  widget.manualInputData.sleepHours,
                                ),
                                unit: 'ч',
                                icon: Icons.nightlight_round,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSmallStatCard(
                                title: 'Шаги',
                                value: _formatSteps(
                                  widget.manualInputData.steps,
                                ),
                                unit: '',
                                icon: Icons.directions_walk_rounded,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildSmallStatCard(
                                title: 'Практики',
                                value: _practiceOpenCount.toString(),
                                unit: 'открыто',
                                icon: Icons.self_improvement_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          'Динамика',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w500,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildTrendCard(),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 18,
                  child: _buildBottomNavigation(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStressCard() {
    final color = _stressColor(widget.stressPrediction.level);

    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Текущий стресс',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 16,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${widget.stressPrediction.stressPercent}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _stressLevelLabel(widget.stressPrediction.level),
                      style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 8),
                  boxShadow: [
                    BoxShadow(color: color.withOpacity(0.35), blurRadius: 38),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.monitor_heart_outlined,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmallStatCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          height: 150,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: const Color(0xFFC58BFF), size: 30),
              const Spacer(),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontFamily: 'Stem',
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                unit.isEmpty ? title : '$title · $unit',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 14,
                  fontFamily: 'Stem',
                  fontWeight: FontWeight.w300,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendCard() {
    final points = _buildDailyTrendPoints();

    if (points.isEmpty) {
      return _buildEmptyTrendCard();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          height: 210,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(points.length, (index) {
              final point = points[index];
              final isCurrent = index == points.length - 1;

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      width: 18,
                      height: 120 * (point.percent / 100).clamp(0.08, 1.0),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? const Color(0xFFC58BFF)
                            : Colors.white.withOpacity(0.28),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: const Color(
                                    0xFFC58BFF,
                                  ).withOpacity(0.38),
                                  blurRadius: 24,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      point.label,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.62),
                        fontSize: 13,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyTrendCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Text(
            'Пока нет сохранённых измерений для графика',
            style: TextStyle(
              color: Colors.white.withOpacity(0.72),
              fontSize: 15,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w300,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }

  List<_TrendPoint> _buildDailyTrendPoints() {
    final grouped = <DateTime, List<ManualInputSnapshot>>{};

    for (final event in _manualMetricEvents) {
      final metrics = event.metrics;
      if (metrics == null) {
        continue;
      }

      final day = DateTime(
        event.occurredAt.year,
        event.occurredAt.month,
        event.occurredAt.day,
      );
      grouped.putIfAbsent(day, () => []).add(metrics);
    }

    final days = grouped.keys.toList()..sort();
    final recentDays = days.length > 7 ? days.sublist(days.length - 7) : days;

    return recentDays.map((day) {
      final dailySnapshot = _averageDailySnapshot(grouped[day]!);

      return _TrendPoint(
        percent: _estimateStressPercent(dailySnapshot),
        label: _weekdayLabel(day.weekday),
      );
    }).toList();
  }

  ManualInputSnapshot _averageDailySnapshot(List<ManualInputSnapshot> snapshots) {
    return ManualInputSnapshot(
      heartRate: _average(
        snapshots.map((snapshot) => snapshot.heartRate).toList(),
        fallback: widget.manualInputData.heartRate,
      ),
      sleepHours: _average(
        snapshots.map((snapshot) => snapshot.sleepHours).toList(),
        fallback: widget.manualInputData.sleepHours,
      ),
      sleepQuality: _averageSleepQuality(snapshots),
      steps: _average(
        snapshots.map((snapshot) => snapshot.steps).toList(),
        fallback: widget.manualInputData.steps,
      ),
    );
  }

  double _average(List<double> values, {required double fallback}) {
    if (values.isEmpty) {
      return fallback;
    }
    final sum = values.fold<double>(0, (current, value) => current + value);
    return sum / values.length;
  }

  String _averageSleepQuality(List<ManualInputSnapshot> snapshots) {
    final averageScore = _average(
      snapshots
          .map((snapshot) => _sleepQualityScore(snapshot.sleepQuality))
          .toList(),
      fallback: 3,
    );

    if (averageScore < 1.5) {
      return 'Плохое';
    }
    if (averageScore < 2.5) {
      return 'Среднее';
    }
    if (averageScore < 3.5) {
      return 'Хорошее';
    }
    return 'Отличное';
  }

  double _sleepQualityScore(String quality) {
    switch (quality) {
      case 'Плохое':
        return 1;
      case 'Среднее':
        return 2;
      case 'Хорошее':
        return 3;
      case 'Отличное':
        return 4;
      default:
        return 3;
    }
  }

  int _estimateStressPercent(ManualInputSnapshot snapshot) {
    final hrPressure =
        ((snapshot.heartRate - widget.userProfile.baselineHeartRate) / 35)
            .clamp(-0.2, 1.0);
    final sleepPressure =
        ((widget.userProfile.baselineSleepHours - snapshot.sleepHours) / 5)
            .clamp(0.0, 1.0);
    final activityRelief =
        ((snapshot.steps - widget.userProfile.baselineSteps) / 15000)
            .clamp(-0.4, 0.3);

    final sleepQualityPressure = switch (snapshot.sleepQuality) {
      'Плохое' => 0.35,
      'Среднее' => 0.18,
      'Хорошее' => 0.08,
      _ => 0.0,
    };

    final rawScore = 0.45 +
        (hrPressure * 0.35) +
        (sleepPressure * 0.28) +
        sleepQualityPressure -
        (activityRelief * 0.15);

    return (rawScore.clamp(0.05, 0.95) * 100).round();
  }

  Color _stressColor(StressLevel level) {
    switch (level) {
      case StressLevel.low:
        return const Color(0xFF8CE6B4);
      case StressLevel.medium:
        return const Color(0xFFFFC670);
      case StressLevel.high:
        return const Color(0xFFFF9696);
    }
  }

  String _stressLevelLabel(StressLevel level) {
    switch (level) {
      case StressLevel.low:
        return 'Низкий уровень';
      case StressLevel.medium:
        return 'Умеренный уровень';
      case StressLevel.high:
        return 'Высокий уровень';
    }
  }

  String _weekdayLabel(int weekday) {
    const labels = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return labels[(weekday - 1).clamp(0, 6)];
  }

  String _formatDecimal(double value) {
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }

  String _formatSteps(double value) {
    final steps = value.round().toString();
    final chars = steps.split('').reversed.toList();
    final chunks = <String>[];

    for (int i = 0; i < chars.length; i += 3) {
      chunks.add(chars.skip(i).take(3).join());
    }

    return chunks
        .map((chunk) => chunk.split('').reversed.join())
        .toList()
        .reversed
        .join(' ');
  }

  Widget _buildBackgroundBlobs(Size size) {
    return Stack(
      children: [
        AnimatedBuilder(
          animation: Listenable.merge([_b1x, _b1y]),
          builder: (context, child) {
            final x =
                size.width * 0.5 + sin(_b1x.value * 2 * pi) * size.width * 0.4;
            final y =
                size.height * 0.25 +
                sin(_b1y.value * 2 * pi) * size.height * 0.2;
            final t = (sin(_b1x.value * 2 * pi) + 1) / 2;
            final color = Color.lerp(
              const Color.fromARGB(255, 203, 151, 255),
              const Color.fromARGB(255, 140, 95, 255),
              t,
            )!.withValues(alpha: 0.2);

            return Positioned(
              left: x - 300,
              top: y - 300,
              child: CustomPaint(
                size: const Size(600, 600),
                painter: _BlobPainter(color: color, sigma: 65),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: Listenable.merge([_b2x, _b2y]),
          builder: (context, child) {
            final x =
                size.width * 0.3 + sin(_b2x.value * 2 * pi) * size.width * 0.38;
            final y =
                size.height * 0.6 +
                sin(_b2y.value * 2 * pi) * size.height * 0.22;
            final t = (sin(_b2x.value * 2 * pi) + 1) / 2;
            final color = Color.lerp(
              const Color.fromARGB(255, 124, 79, 191),
              const Color.fromARGB(255, 169, 112, 255),
              t,
            )!.withValues(alpha: 0.2);

            return Positioned(
              left: x - 220,
              top: y - 220,
              child: CustomPaint(
                size: const Size(440, 440),
                painter: _BlobPainter(color: color, sigma: 55),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: Listenable.merge([_b3x, _b3y]),
          builder: (context, child) {
            final x =
                size.width * 0.7 + sin(_b3x.value * 2 * pi) * size.width * 0.3;
            final y =
                size.height * 0.5 +
                sin(_b3y.value * 2 * pi) * size.height * 0.25;
            final t = (sin(_b3x.value * 2 * pi) + 1) / 2;
            final color = Color.lerp(
              const Color.fromARGB(255, 97, 48, 170),
              const Color.fromARGB(255, 187, 128, 255),
              t,
            )!.withValues(alpha: 0.2);

            return Positioned(
              left: x - 150,
              top: y - 150,
              child: CustomPaint(
                size: const Size(300, 300),
                painter: _BlobPainter(color: color, sigma: 45),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNavigation() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFF3A3A3A).withOpacity(0.58),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.white.withOpacity(0.18),
              width: 1.1,
            ),
            gradient: LinearGradient(
              begin: const Alignment(-0.7, -1.0),
              end: const Alignment(0.9, 1.0),
              colors: [
                Colors.white.withOpacity(0.12),
                Colors.white.withOpacity(0.05),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_navItems.length, (index) {
              final selected = index == _selectedNavItem;
              final item = _navItems[index];

              return GestureDetector(
                onTap: () => _handleNavTap(index),
                child: SvgPicture.asset(
                  item.asset,
                  width: 34,
                  height: 34,
                  colorFilter: ColorFilter.mode(
                    selected
                        ? const Color(0xFFC58BFF)
                        : Colors.white.withOpacity(0.92),
                    BlendMode.srcIn,
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TrendPoint {
  final int percent;
  final String label;

  const _TrendPoint({
    required this.percent,
    required this.label,
  });
}

class _NavItem {
  final String asset;

  const _NavItem({required this.asset});
}

class _BlobPainter extends CustomPainter {
  final Color color;
  final double sigma;

  const _BlobPainter({required this.color, required this.sigma});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width * 0.68,
        height: size.height * 0.72,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) {
    return color != oldDelegate.color || sigma != oldDelegate.sigma;
  }
}
