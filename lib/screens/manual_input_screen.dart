import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

class ManualInputData {
  final double heartRate;
  final double sleepHours;
  final String sleepQuality;
  final double steps;

  const ManualInputData({
    required this.heartRate,
    required this.sleepHours,
    required this.sleepQuality,
    required this.steps,
  });

  const ManualInputData.initial()
      : heartRate = 72,
        sleepHours = 7,
        sleepQuality = 'Отличное',
        steps = 15500;
}

class ManualInputScreen extends StatefulWidget {
  final ManualInputData initialData;

  const ManualInputScreen({
    super.key,
    required this.initialData,
  });

  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen>
    with TickerProviderStateMixin {
  late final AnimationController _b1x;
  late final AnimationController _b1y;
  late final AnimationController _b2x;
  late final AnimationController _b2y;
  late final AnimationController _b3x;
  late final AnimationController _b3y;

  late double _heartRate;
  late double _sleepHours;
  late double _steps;
  late String _sleepQuality;

  final List<String> _sleepQualities = const [
    'Плохое',
    'Среднее',
    'Хорошее',
    'Отличное',
  ];

  @override
  void initState() {
    super.initState();

    _heartRate = widget.initialData.heartRate;
    _sleepHours = widget.initialData.sleepHours;
    _steps = widget.initialData.steps;
    _sleepQuality = widget.initialData.sleepQuality;

    _b1x =
        AnimationController(vsync: this, duration: const Duration(seconds: 20))
          ..repeat();
    _b1y =
        AnimationController(vsync: this, duration: const Duration(seconds: 24))
          ..repeat();
    _b2x =
        AnimationController(vsync: this, duration: const Duration(seconds: 32))
          ..repeat();
    _b2y =
        AnimationController(vsync: this, duration: const Duration(seconds: 28))
          ..repeat();
    _b3x =
        AnimationController(vsync: this, duration: const Duration(seconds: 38))
          ..repeat();
    _b3y =
        AnimationController(vsync: this, duration: const Duration(seconds: 42))
          ..repeat();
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

  void _saveAndClose() {
    Navigator.of(context).pop(
      ManualInputData(
        heartRate: _heartRate,
        sleepHours: _sleepHours,
        sleepQuality: _sleepQuality,
        steps: _steps,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final chipWidth = (size.width - 54) / 2;

    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: _buildBackgroundBlobs(size),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 18),
                  const Text(
                    'Введите данные',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'Сердечный ритм',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildMetricCard(
                    icon: Icons.favorite_border_rounded,
                    label: 'Пульс',
                    valueNumber: _heartRate.round().toString(),
                    valueUnit: 'уд/мин',
                    slider: Slider(
                      value: _heartRate,
                      min: 40,
                      max: 120,
                      onChanged: (value) {
                        setState(() {
                          _heartRate = value;
                        });
                      },
                    ),
                    minLabel: '40',
                    maxLabel: '120',
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Сон',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildMetricCard(
                    icon: Icons.nightlight_round,
                    label: 'Продолжительность',
                    valueNumber: _sleepHours.round().toString(),
                    valueUnit: 'ч',
                    slider: Slider(
                      value: _sleepHours,
                      min: 1,
                      max: 12,
                      onChanged: (value) {
                        setState(() {
                          _sleepHours = value;
                        });
                      },
                    ),
                    minLabel: '1',
                    maxLabel: '12',
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Качество сна',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: _sleepQualities.map((quality) {
                      final selected = quality == _sleepQuality;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _sleepQuality = quality;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: chipWidth,
                          height: 66,
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFC58BFF)
                                : Colors.white.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withOpacity(
                                selected ? 0.0 : 0.18,
                              ),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              quality,
                              style: TextStyle(
                                color: selected
                                    ? const Color(0xFF1E1725)
                                    : Colors.white.withOpacity(0.72),
                                fontSize: 18,
                                fontFamily: 'Stem',
                                fontWeight: selected
                                    ? FontWeight.w500
                                    : FontWeight.w300,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Активность',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildMetricCard(
                    icon: Icons.accessibility_new_rounded,
                    label: 'Шаги',
                    valueNumber: _formatSteps(_steps),
                    valueUnit: '',
                    slider: Slider(
                      value: _steps,
                      min: 0,
                      max: 30000,
                      onChanged: (value) {
                        setState(() {
                          _steps = value;
                        });
                      },
                    ),
                    minLabel: '0',
                    maxLabel: '30K',
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).maybePop(),
                          child: _buildBottomButton(
                            label: 'Назад',
                            isPrimary: false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: GestureDetector(
                          onTap: _saveAndClose,
                          child: _buildBottomButton(
                            label: 'Сохранить',
                            isPrimary: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String label,
    required String valueNumber,
    required String valueUnit,
    required Widget slider,
    required String minLabel,
    required String maxLabel,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(
              color: Colors.white.withOpacity(0.14),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: 75,
                top: 6,
                child: IgnorePointer(
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.transparent,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFC58BFF).withOpacity(0.20),
                          blurRadius: 110,
                          spreadRadius: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Theme(
                  data: Theme.of(context).copyWith(
                    sliderTheme: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      activeTrackColor: const Color(0xFFC58BFF),
                      inactiveTrackColor: Colors.white.withOpacity(0.24),
                      thumbColor: const Color(0xFFC58BFF),
                      overlayColor: const Color(0xFFC58BFF).withOpacity(0.12),
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 10),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 18),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            icon,
                            color: const Color(0xFFC58BFF),
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontFamily: 'Stem',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: valueNumber,
                                  style: const TextStyle(
                                    color: Color(0xFFC58BFF),
                                    fontSize: 18,
                                    fontFamily: 'Stem',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (valueUnit.isNotEmpty)
                                  TextSpan(
                                    text: ' $valueUnit',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontFamily: 'Stem',
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      slider,
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Text(
                              minLabel,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.62),
                                fontSize: 16,
                                fontFamily: 'Stem',
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              maxLabel,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.62),
                                fontSize: 16,
                                fontFamily: 'Stem',
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomButton({
    required String label,
    required bool isPrimary,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: isPrimary
                ? const Color(0xFFC58BFF)
                : Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withOpacity(isPrimary ? 0.0 : 0.18),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isPrimary ? const Color(0xFF1E1725) : Colors.white,
                fontSize: 20,
                fontFamily: 'Stem',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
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
                size.height * 0.25 + sin(_b1y.value * 2 * pi) * size.height * 0.2;
            final t = (sin(_b1x.value * 2 * pi) + 1) / 2;

            final color = Color.lerp(
              const Color.fromARGB(255, 203, 151, 255),
              const Color.fromARGB(255, 140, 95, 255),
              t,
            )!
                .withValues(alpha: 0.2);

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
                size.height * 0.6 + sin(_b2y.value * 2 * pi) * size.height * 0.22;
            final t = (sin(_b2x.value * 2 * pi) + 1) / 2;

            final color = Color.lerp(
              const Color.fromARGB(255, 124, 79, 191),
              const Color.fromARGB(255, 169, 112, 255),
              t,
            )!
                .withValues(alpha: 0.2);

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
                size.height * 0.5 + sin(_b3y.value * 2 * pi) * size.height * 0.25;
            final t = (sin(_b3x.value * 2 * pi) + 1) / 2;

            final color = Color.lerp(
              const Color.fromARGB(255, 97, 48, 170),
              const Color.fromARGB(255, 187, 128, 255),
              t,
            )!
                .withValues(alpha: 0.2);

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
}

class _BlobPainter extends CustomPainter {
  final Color color;
  final double sigma;

  const _BlobPainter({
    required this.color,
    required this.sigma,
  });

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
