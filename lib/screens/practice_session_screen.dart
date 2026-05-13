import 'dart:math';
import 'dart:ui';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../models/practice_catalog.dart';
import '../models/stress_prediction.dart';

class PracticeSessionScreen extends StatefulWidget {
  final PracticeDefinition practice;
  final StressPrediction stressPrediction;
  final Future<void> Function(String practiceId)? onPracticeStarted;
  final Future<void> Function(String practiceId, int followupStressPercent)?
      onPracticeCompleted;

  const PracticeSessionScreen({
    super.key,
    required this.practice,
    required this.stressPrediction,
    this.onPracticeStarted,
    this.onPracticeCompleted,
  });

  @override
  State<PracticeSessionScreen> createState() => _PracticeSessionScreenState();
}

class _PracticeSessionScreenState extends State<PracticeSessionScreen>
    with TickerProviderStateMixin {
  late final AnimationController _blobController;
  late final AnimationController _breathingController;
  late final AudioPlayer _audioPlayer;

  bool _started = false;
  bool _muted = false;
  double _volume = 0.65;
  int _stepIndex = 0;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer.audioCache = AudioCache(prefix: '');
    _blobController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _blobController.dispose();
    _breathingController.dispose();
    super.dispose();
  }

  Future<void> _startPractice() async {
    if (_started) {
      return;
    }

    setState(() {
      _started = true;
    });
    if (widget.practice.kind == PracticeKind.breathing) {
      final totalSeconds = _breathingPatternTotalSeconds(widget.practice);
      _breathingController.duration = Duration(seconds: totalSeconds);
      _breathingController.repeat();
    }
    await _startAudio();
    await widget.onPracticeStarted?.call(widget.practice.id);
  }

  Future<void> _startAudio() async {
    final assetPath = _audioAssetForPractice(widget.practice.id);

    try {
      await _audioPlayer.stop();
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(_muted ? 0 : _volume);
      await _audioPlayer.play(AssetSource(assetPath));
      debugPrint('Practice audio started: $assetPath');
    } catch (error, stackTrace) {
      debugPrint('Practice audio failed: $assetPath');
      debugPrint('$error');
      debugPrint('$stackTrace');
    }
  }

  void _nextStep() {
    if (_stepIndex < widget.practice.steps.length - 1) {
      setState(() {
        _stepIndex += 1;
      });
      return;
    }

    _finishPractice();
  }

  Future<void> _finishPractice() async {
    final stress = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        var value = widget.stressPrediction.stressPercent.toDouble();

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(34),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
                  decoration: BoxDecoration(
                    color: const Color(0xFF24202A).withOpacity(0.96),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Какой стресс сейчас?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontFamily: 'Stem',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Это поможет понять, какие практики реально работают.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.68),
                          fontSize: 15,
                          fontFamily: 'Stem',
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Center(
                        child: Text(
                          '${value.round()}%',
                          style: const TextStyle(
                            color: Color(0xFFC58BFF),
                            fontSize: 44,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          activeTrackColor: const Color(0xFFC58BFF),
                          inactiveTrackColor: Colors.white.withOpacity(0.22),
                          thumbColor: const Color(0xFFC58BFF),
                          overlayColor:
                              const Color(0xFFC58BFF).withOpacity(0.12),
                        ),
                        child: Slider(
                          value: value,
                          min: 0,
                          max: 100,
                          onChanged: (next) {
                            setSheetState(() {
                              value = next;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 18),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(value.round()),
                        child: Container(
                          height: 62,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC58BFF),
                            borderRadius: BorderRadius.circular(31),
                          ),
                          child: const Center(
                            child: Text(
                              'Сохранить результат',
                              style: TextStyle(
                                color: Color(0xFF181818),
                                fontSize: 18,
                                fontFamily: 'Stem',
                                fontWeight: FontWeight.w500,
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
          },
        );
      },
    );

    if (stress == null) {
      return;
    }

    await _audioPlayer.stop();
    await widget.onPracticeCompleted?.call(widget.practice.id, stress);

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final practice = widget.practice;

    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: Stack(
        children: [
          Positioned.fill(child: _buildBackground(size)),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 24),
                  Text(
                    practice.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    practice.subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.68),
                      fontSize: 16,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 26),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 520),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: _started
                        ? _buildActiveContent(practice)
                        : _buildPreviewContent(practice),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewContent(PracticeDefinition practice) {
    return Column(
      key: const ValueKey('practice-preview'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBenefitCard(practice),
        const SizedBox(height: 20),
        _buildPreviewImageCard(practice),
        const SizedBox(height: 24),
        _buildActionButton(),
      ],
    );
  }

  Widget _buildActiveContent(PracticeDefinition practice) {
    return Column(
      key: const ValueKey('practice-active'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildVisualCard(practice),
        const SizedBox(height: 20),
        _buildAudioControls(practice),
        const SizedBox(height: 20),
        _buildInstructionCard(practice),
        const SizedBox(height: 24),
        _buildActionButton(),
      ],
    );
  }

  Widget _buildBenefitCard(PracticeDefinition practice) {
    return _glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Чем поможет',
            style: TextStyle(
              color: Color(0xFFC58BFF),
              fontSize: 15,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _benefitText(practice),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'После запуска появятся пошаговые инструкции, управление звуком и экран оценки стресса после завершения.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.68),
              fontSize: 15,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w300,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewImageCard(PracticeDefinition practice) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 210,
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _previewIconFor(practice.kind),
                color: const Color(0xFFC58BFF),
                size: 90,
              ),
              const SizedBox(height: 18),
              Text(
                practice.imageHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.78),
                  fontSize: 15,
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

  Widget _buildTopBar() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.14)),
            ),
            child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
        ),
        const Spacer(),
        Text(
          '${widget.practice.minutes} мин.',
          style: TextStyle(
            color: Colors.white.withOpacity(0.74),
            fontSize: 15,
            fontFamily: 'Stem',
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }

  Widget _buildVisualCard(PracticeDefinition practice) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 250,
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Stack(
            children: [
              Center(child: _buildKindVisual(practice)),
              Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  practice.imageHint,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.78),
                    fontSize: 15,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKindVisual(PracticeDefinition practice) {
    if (practice.kind == PracticeKind.breathing) {
      return AnimatedBuilder(
        animation: _breathingController,
        builder: (context, child) {
          final state = _breathingStateFor(practice);
          return Transform.scale(
            scale: state.scale,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFC58BFF).withOpacity(0.22),
                border: Border.all(color: const Color(0xFFC58BFF), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFC58BFF).withOpacity(0.28),
                    blurRadius: 56,
                    spreadRadius: 14,
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.secondsLeft} сек',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.70),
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
        },
      );
    }

    if (practice.kind == PracticeKind.sound) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(5, (index) {
          return AnimatedBuilder(
            animation: _blobController,
            builder: (context, child) {
              final height =
                  52 + sin((_blobController.value * 2 * pi) + index) * 24;
              return Container(
                width: 14,
                height: height.abs(),
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFC58BFF),
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            },
          );
        }),
      );
    }

    return const Icon(
      Icons.self_improvement_rounded,
      color: Color(0xFFC58BFF),
      size: 120,
    );
  }

  Widget _buildAudioControls(PracticeDefinition practice) {
    return _glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  practice.soundTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() => _muted = !_muted);
                  _audioPlayer.setVolume(_muted ? 0 : _volume);
                },
                child: Icon(
                  _muted
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  color: const Color(0xFFC58BFF),
                  size: 30,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: const Color(0xFFC58BFF),
              inactiveTrackColor: Colors.white.withOpacity(0.22),
              thumbColor: const Color(0xFFC58BFF),
              overlayColor: const Color(0xFFC58BFF).withOpacity(0.12),
            ),
            child: Slider(
              value: _muted ? 0 : _volume,
              min: 0,
              max: 1,
              onChanged: (value) {
                setState(() {
                  _muted = value == 0;
                  _volume = value;
                });
                _audioPlayer.setVolume(_muted ? 0 : _volume);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionCard(PracticeDefinition practice) {
    final step = practice.steps[_stepIndex];

    return _glass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Шаг ${_stepIndex + 1} из ${practice.steps.length}',
            style: const TextStyle(
              color: Color(0xFFC58BFF),
              fontSize: 15,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            step,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    return GestureDetector(
      onTap: _started ? _nextStep : _startPractice,
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: const Color(0xFFC58BFF),
          borderRadius: BorderRadius.circular(34),
        ),
        child: Center(
          child: Text(
            !_started
                ? 'Начать практику'
                : _stepIndex == widget.practice.steps.length - 1
                    ? 'Завершить'
                    : 'Следующий шаг',
            style: const TextStyle(
              color: Color(0xFF181818),
              fontSize: 20,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  IconData _previewIconFor(PracticeKind kind) {
    return switch (kind) {
      PracticeKind.breathing => Icons.air_rounded,
      PracticeKind.meditation => Icons.self_improvement_rounded,
      PracticeKind.sound => Icons.graphic_eq_rounded,
    };
  }

  String _audioAssetForPractice(String practiceId) {
    return switch (practiceId) {
      'breathing_478' => 'music/Soft_Air.ogg',
      'box_breathing' => 'music/Focus_Metronome.ogg',
      'nature_sounds' => 'music/Rain_Forest.ogg',
      'gentle_meditation' => 'music/Warm_Background.ogg',
      'sleep_recovery' => 'music/Gentle_Night_Noise.ogg',
      'long_audio_meditation' => 'music/Deep_Ambient.ogg',
      'short_breathing' => 'music/Soft_Air.ogg',
      'ocean_sleep' => 'music/ocean_sleep.ogg',
      'grounding_54321' => 'music/Quiet_Grounding.ogg',
      _ => 'music/Warm_Background.ogg',
    };
  }

  int _breathingPatternTotalSeconds(PracticeDefinition practice) {
    if (practice.breathingPattern.isEmpty) {
      return 8;
    }

    return practice.breathingPattern.fold<int>(
      0,
      (sum, phase) => sum + phase.seconds,
    );
  }

  _BreathingAnimationState _breathingStateFor(PracticeDefinition practice) {
    final pattern = practice.breathingPattern;

    if (pattern.isEmpty) {
      final progress = _breathingController.value;
      return _BreathingAnimationState(
        label: progress < 0.5 ? 'Вдох' : 'Выдох',
        secondsLeft: 4,
        scale: 0.72 + (progress * 0.38),
      );
    }

    final totalSeconds = _breathingPatternTotalSeconds(practice);
    final elapsed = _breathingController.value * totalSeconds;
    var cursor = 0.0;

    for (var index = 0; index < pattern.length; index++) {
      final phase = pattern[index];
      final phaseEnd = cursor + phase.seconds;

      if (elapsed <= phaseEnd || index == pattern.length - 1) {
        final phaseProgress =
            ((elapsed - cursor) / phase.seconds).clamp(0.0, 1.0);
        final secondsLeft =
            max(1, (phase.seconds - (elapsed - cursor)).ceil());
        return _BreathingAnimationState(
          label: _breathingLabel(phase.type),
          secondsLeft: secondsLeft,
          scale: _scaleForBreathingPhase(pattern, index, phaseProgress),
        );
      }

      cursor = phaseEnd;
    }

    return const _BreathingAnimationState(
      label: 'Вдох',
      secondsLeft: 1,
      scale: 0.72,
    );
  }

  double _scaleForBreathingPhase(
    List<BreathingPhase> pattern,
    int index,
    double progress,
  ) {
    final phase = pattern[index];

    return switch (phase.type) {
      BreathingPhaseType.inhale => 0.72 + (0.38 * progress),
      BreathingPhaseType.exhale => 1.10 - (0.38 * progress),
      BreathingPhaseType.hold => _holdScale(pattern, index),
    };
  }

  double _holdScale(List<BreathingPhase> pattern, int index) {
    if (index == 0) {
      return 1.10;
    }

    final previousPhase = pattern[index - 1].type;
    return previousPhase == BreathingPhaseType.exhale ? 0.72 : 1.10;
  }

  String _breathingLabel(BreathingPhaseType type) {
    return switch (type) {
      BreathingPhaseType.inhale => 'Вдох',
      BreathingPhaseType.hold => 'Пауза',
      BreathingPhaseType.exhale => 'Выдох',
    };
  }

  String _benefitText(PracticeDefinition practice) {
    return switch (practice.kind) {
      PracticeKind.breathing =>
        'Эта дыхательная техника помогает замедлить ритм, вернуть ощущение контроля и снизить телесное напряжение.',
      PracticeKind.meditation =>
        'Эта медитация помогает переключить внимание с тревожных мыслей на тело, дыхание и ощущение опоры.',
      PracticeKind.sound =>
        'Эта звуковая практика создаёт мягкий фон, который помогает нервной системе успокоиться и меньше цепляться за мысли.',
    };
  }

  Widget _glass({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildBackground(Size size) {
    return AnimatedBuilder(
      animation: _blobController,
      builder: (context, child) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            _backgroundBlob(
              size.width * 0.5 +
                  sin(_blobController.value * 2 * pi) * size.width * 0.4,
              size.height * 0.25 +
                  sin(_blobController.value * 2.4 * pi) * size.height * 0.2,
              600,
              65,
              Color.lerp(
                const Color(0xFFCB97FF),
                const Color(0xFF8B5FFF),
                (sin(_blobController.value * 2 * pi) + 1) / 2,
              )!
                  .withValues(alpha: 0.20),
            ),
            _backgroundBlob(
              size.width * 0.3 +
                  sin(_blobController.value * 1.45 * 2 * pi) *
                      size.width *
                      0.38,
              size.height * 0.6 +
                  sin(_blobController.value * 1.15 * 2 * pi) *
                      size.height *
                      0.22,
              440,
              55,
              Color.lerp(
                const Color(0xFF7B4FBF),
                const Color(0xFFAA70FF),
                (sin(_blobController.value * 2 * pi) + 1) / 2,
              )!
                  .withValues(alpha: 0.20),
            ),
            _backgroundBlob(
              size.width * 0.7 +
                  sin(_blobController.value * 0.86 * 2 * pi) *
                      size.width *
                      0.3,
              size.height * 0.5 +
                  sin(_blobController.value * 0.92 * 2 * pi) *
                      size.height *
                      0.25,
              300,
              45,
              Color.lerp(
                const Color(0xFF6030AA),
                const Color(0xFFBB80FF),
                (sin(_blobController.value * 2 * pi) + 1) / 2,
              )!
                  .withValues(alpha: 0.20),
            ),
          ],
        );
      },
    );
  }

  Widget _backgroundBlob(
    double x,
    double y,
    double size,
    double sigma,
    Color color,
  ) {
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: CustomPaint(
        size: Size(size, size),
        painter: _BlobPainter(color: color, sigma: sigma),
      ),
    );
  }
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

class _BreathingAnimationState {
  final String label;
  final int secondsLeft;
  final double scale;

  const _BreathingAnimationState({
    required this.label,
    required this.secondsLeft,
    required this.scale,
  });
}
