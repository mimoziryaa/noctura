import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/manual_input_snapshot.dart';
import '../models/stress_analysis.dart';
import '../models/stress_prediction.dart';
import '../models/user_event.dart';
import '../models/user_profile.dart';
import '../services/app_preferences_store.dart';
import '../services/recommendation_engine.dart';
import '../services/user_history_store.dart';
import '../services/user_profile_updater.dart';
import 'manual_input_screen.dart';
import 'practices_screen.dart';
import '../services/stress_api_service.dart';


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _b1x, _b1y, _b2x, _b2y, _b3x, _b3y;
  late AnimationController _textController;

  final List<String> _phrases = [
    'Твой островок\nтишины среди\nсуеты',
    'Дыши глубже.\nВсё идёт\nсвоим путём',
    'Ты сильнее,\nчем думаешь\nсегодня',
    'Спокойствие —\nэто твоя\nсуперсила',
  ];

  final UserHistoryStore _historyStore = UserHistoryStore();
  final AppPreferencesStore _preferencesStore = const AppPreferencesStore();
  final UserProfileUpdater _profileUpdater = const UserProfileUpdater();
  final RecommendationEngine _recommendationEngine =
      const RecommendationEngine();
  final StressApiService _stressApiService = const StressApiService();


  int _currentPhraseIndex = 0;
  bool _isConnected = false;
  String _selectedGoal = '';

  ManualInputData _manualInputData = const ManualInputData.initial();
  UserProfile _userProfile = const UserProfile.initial();
  StressPrediction _stressPrediction = StressPrediction(
    stressPercent: 48,
    level: StressLevel.medium,
    lowProbability: 0.22,
    mediumProbability: 0.56,
    highProbability: 0.22,
    createdAt: DateTime.now(),
  );

  @override
  void initState() {
    super.initState();

    _b1x =
        AnimationController(vsync: this, duration: const Duration(seconds: 19))
          ..repeat();
    _b1y =
        AnimationController(vsync: this, duration: const Duration(seconds: 23))
          ..repeat();
    _b2x =
        AnimationController(vsync: this, duration: const Duration(seconds: 31))
          ..repeat();
    _b2y =
        AnimationController(vsync: this, duration: const Duration(seconds: 27))
          ..repeat();
    _b3x =
        AnimationController(vsync: this, duration: const Duration(seconds: 37))
          ..repeat();
    _b3y =
        AnimationController(vsync: this, duration: const Duration(seconds: 41))
          ..repeat();

    _textController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _textController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _currentPhraseIndex = (_currentPhraseIndex + 1) % _phrases.length;
        });
        _textController.forward(from: 0);
      }
    });

    _textController.forward();
    _initializeState();
  }

  Future<void> _initializeState() async {
    final localProfile = await _preferencesStore.loadProfile();

    if (mounted) {
      setState(() {
        _selectedGoal = localProfile.primaryGoal;
      });
    }

    final history = await _historyStore.loadAll();

    if (history.isEmpty) {
      await _historyStore.append(
        UserEvent(
          type: UserEventType.manualMetricsSaved,
          occurredAt: DateTime.now(),
          metrics: _toSnapshot(_manualInputData),
        ),
      );
    } else {
      final lastManualInput = _lastManualInputFromHistory(history);
      if (lastManualInput != null && mounted) {
        setState(() {
          _manualInputData = lastManualInput;
        });
      }
    }

    await _rebuildUserState();
    await _showHelpGoalPromptIfNeeded();
  }

  @override
  void dispose() {
    _b1x.dispose();
    _b1y.dispose();
    _b2x.dispose();
    _b2y.dispose();
    _b3x.dispose();
    _b3y.dispose();
    _textController.dispose();
    super.dispose();
  }

  ManualInputSnapshot _toSnapshot(ManualInputData data) {
    return ManualInputSnapshot(
      heartRate: data.heartRate,
      sleepHours: data.sleepHours,
      sleepQuality: data.sleepQuality,
      steps: data.steps,
    );
  }

  Future<void> _rebuildUserState() async {
  final history = await _historyStore.loadAll();
  final profile = _profileUpdater.rebuildFromHistory(history);

  final prediction = await _predictStress(
    data: _manualInputData,
    profile: profile,
  );

  if (!mounted) {
    return;
  }

  setState(() {
    _userProfile = profile;
    _stressPrediction = prediction;
  });
}

Future<StressPrediction> _predictStress({
  required ManualInputData data,
  required UserProfile profile,
}) async {
  try {
    final prediction = await _stressApiService.predictStress(
      data: data,
      baselineHeartRate: profile.baselineHeartRate,
    );

    debugPrint(
      'Stress API prediction: ${prediction.level} ${prediction.stressPercent}%',
    );

    return prediction;
  } catch (error) {
    debugPrint('Stress API fallback: $error');

    return _estimateStressPrediction(
      data: data,
      profile: profile,
    );
  }
}



  StressPrediction _estimateStressPrediction({
    required ManualInputData data,
    required UserProfile profile,
  }) {
    final hrPressure =
        ((data.heartRate - profile.baselineHeartRate) / 35).clamp(-0.2, 1.0);
    final sleepPressure =
        ((profile.baselineSleepHours - data.sleepHours) / 5).clamp(0.0, 1.0);
    final activityRelief =
        ((data.steps - profile.baselineSteps) / 15000).clamp(-0.4, 0.3);

    final sleepQualityPressure = switch (data.sleepQuality) {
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

    final stressPercent = (rawScore.clamp(0.05, 0.95) * 100).round();

    if (stressPercent >= 67) {
      return StressPrediction(
        stressPercent: stressPercent,
        level: StressLevel.high,
        lowProbability: 0.08,
        mediumProbability: 0.22,
        highProbability: 0.70,
        createdAt: DateTime.now(),
      );
    }

    if (stressPercent >= 34) {
      return StressPrediction(
        stressPercent: stressPercent,
        level: StressLevel.medium,
        lowProbability: 0.20,
        mediumProbability: 0.58,
        highProbability: 0.22,
        createdAt: DateTime.now(),
      );
    }

    return StressPrediction(
      stressPercent: stressPercent,
      level: StressLevel.low,
      lowProbability: 0.72,
      mediumProbability: 0.20,
      highProbability: 0.08,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _openManualInput() async {
    final result = await Navigator.push<ManualInputData>(
      context,
      MaterialPageRoute(
        builder: (context) => ManualInputScreen(
          initialData: _manualInputData,
        ),
      ),
    );

    if (result == null) {
      return;
    }

    await _historyStore.append(
      UserEvent(
        type: UserEventType.manualMetricsSaved,
        occurredAt: DateTime.now(),
        metrics: _toSnapshot(result),
      ),
    );

    setState(() {
      _manualInputData = result;
    });

    await _rebuildUserState();
  }

  Future<void> _openPractices() async {
    final localProfile = (await _preferencesStore.loadProfile()).copyWith(
      primaryGoal: _selectedGoal,
    );
    final recommendations = _recommendationEngine.recommend(
      prediction: _stressPrediction,
      profile: _userProfile,
      localProfile: localProfile,
    );
    final history = await _historyStore.loadAll();

    if (!mounted) {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PracticesScreen(
          recommendations: recommendations,
          stressLevel: _stressPrediction.level,
          manualInputData: _manualInputData,
          stressPrediction: _stressPrediction,
          userProfile: _userProfile,
          history: history,
          selectedGoal: _selectedGoal,
          onPracticeSelected: _recordPracticeSelection,
          onPracticeStarted: _recordPracticeStart,
          onPracticeCompleted: _recordPracticeCompletion,
          onClearHistory: _clearHistory,
        ),
      ),
    );
  }

  ManualInputData? _lastManualInputFromHistory(List<UserEvent> history) {
    for (final event in history.reversed) {
      final metrics = event.metrics;
      if (event.type == UserEventType.manualMetricsSaved && metrics != null) {
        return ManualInputData(
          heartRate: metrics.heartRate,
          sleepHours: metrics.sleepHours,
          sleepQuality: metrics.sleepQuality,
          steps: metrics.steps,
        );
      }
    }
    return null;
  }

  Future<void> _clearHistory() async {
    await _historyStore.clear();
    await _historyStore.append(
      UserEvent(
        type: UserEventType.manualMetricsSaved,
        occurredAt: DateTime.now(),
        metrics: _toSnapshot(_manualInputData),
      ),
    );
    await _rebuildUserState();
  }

  Future<void> _recordPracticeSelection(String practiceId) async {
    await _historyStore.append(
      UserEvent(
        type: UserEventType.practiceOpened,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );

    await _rebuildUserState();
  }

  Future<void> _recordPracticeStart(String practiceId) async {
    await _historyStore.append(
      UserEvent(
        type: UserEventType.practiceStarted,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );

    await _rebuildUserState();
  }

  Future<void> _recordPracticeCompletion(
    String practiceId,
    int followupStressPercent,
  ) async {
    await _historyStore.append(
      UserEvent(
        type: UserEventType.practiceCompleted,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );
    await _historyStore.append(
      UserEvent(
        type: UserEventType.followupPredictionCaptured,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
        prediction: _predictionFromStressPercent(followupStressPercent),
      ),
    );

    await _rebuildUserState();
  }

  StressPrediction _predictionFromStressPercent(int stressPercent) {
    final level = stressPercent >= 67
        ? StressLevel.high
        : stressPercent >= 34
            ? StressLevel.medium
            : StressLevel.low;

    return StressPrediction(
      stressPercent: stressPercent.clamp(0, 100),
      level: level,
      lowProbability: level == StressLevel.low ? 0.72 : 0.14,
      mediumProbability: level == StressLevel.medium ? 0.72 : 0.14,
      highProbability: level == StressLevel.high ? 0.72 : 0.14,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _showHelpGoalPromptIfNeeded() async {
    final shown = await _preferencesStore.isHomeGoalPromptShown();
    if (shown || !mounted) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _showHelpGoalPrompt();
      }
    });
  }

  Future<void> _showHelpGoalPrompt() async {
    await _openHelpGoalPrompt(markAsShown: true);
  }

  Future<void> _openHelpGoalPrompt({required bool markAsShown}) async {
    final goal = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (context) {
        return Dialog(
          backgroundColor: const Color(0xFF24202A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(34),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'С чем помочь сейчас?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Выберем практики чуть точнее под текущую задачу.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.68),
                    fontSize: 15,
                    fontFamily: 'Stem',
                    fontWeight: FontWeight.w300,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 18),
                _buildGoalOption(context, 'Заснуть'),
                _buildGoalOption(context, 'Подготовиться к выступлению'),
                _buildGoalOption(context, 'Справиться с панической атакой'),
                _buildGoalOption(context, 'Снизить тревогу'),
                _buildGoalOption(context, 'Просто успокоиться'),
              ],
            ),
          ),
        );
      },
    );

    if (markAsShown) {
      await _preferencesStore.setHomeGoalPromptShown(true);
    }

    if (goal == null) {
      return;
    }

    final profile = await _preferencesStore.loadProfile();
    await _preferencesStore.saveProfile(
      profile.copyWith(primaryGoal: goal),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _selectedGoal = goal;
    });
  }

  Widget _buildGoalOption(BuildContext context, String label) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(label),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontFamily: 'Stem',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([_b1x, _b1y]),
            builder: (context, child) {
              final x =
                  size.width * 0.5 + sin(_b1x.value * 2 * pi) * size.width * 0.4;
              final y = size.height * 0.25 +
                  sin(_b1y.value * 2 * pi) * size.height * 0.2;
              final t = (sin(_b1x.value * 2 * pi) + 1) / 2;

              final color = Color.lerp(
                const Color(0xFFCB97FF),
                const Color(0xFF8B5FFF),
                t,
              )!
                  .withOpacity(0.65);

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
              final y = size.height * 0.6 +
                  sin(_b2y.value * 2 * pi) * size.height * 0.22;
              final t = (sin(_b2x.value * 2 * pi) + 1) / 2;

              final color = Color.lerp(
                const Color(0xFF7B4FBF),
                const Color(0xFFAA70FF),
                t,
              )!
                  .withOpacity(0.5);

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
                const Color(0xFF6030AA),
                const Color(0xFFBB80FF),
                t,
              )!
                  .withOpacity(0.4);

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
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () =>
                              setState(() => _isConnected = !_isConnected),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(50),
                            child: BackdropFilter(
                              filter:
                                  ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                width: 180,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(50),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.15),
                                    width: 1,
                                  ),
                                ),
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: _isConnected
                                              ? const Color(0xFF7EC8E3)
                                              : Colors.white30,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _isConnected
                                            ? 'Mi Band 7'
                                            : 'Нет подключения',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                          fontFamily: 'Stem',
                                          fontWeight: FontWeight.w300,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => _openHelpGoalPrompt(markAsShown: false),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(50),
                            child: BackdropFilter(
                              filter:
                                  ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.15),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Color(0xFFC58BFF),
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 360),
                  SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 1200),
                        switchInCurve: Curves.easeInOut,
                        switchOutCurve: Curves.easeInOut,
                        layoutBuilder:
                            (Widget? currentChild, List<Widget> previousChildren) {
                          return Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              ...previousChildren,
                              if (currentChild != null) currentChild,
                            ],
                          );
                        },
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: Text(
                          _phrases[_currentPhraseIndex],
                          key: ValueKey<int>(_currentPhraseIndex),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w700,
                            height: 1.10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Ваш текущий уровень стресса ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w300,
                            height: 1.10,
                          ),
                        ),
                        TextSpan(
                          text: '${_stressPrediction.stressPercent}%',
                          style: TextStyle(
                            color: _stressPrediction.level == StressLevel.high
                                ? const Color(0xFFFF9696)
                                : _stressPrediction.level == StressLevel.medium
                                    ? const Color(0xFFFFC670)
                                    : const Color(0xFF8CE6B4),
                            fontSize: 18,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w700,
                            height: 1.10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _stressSubtitle(_stressPrediction.level),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.72),
                      fontSize: 14,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _openManualInput,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(50),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              width: 155,
                              height: 90,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(50),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.15),
                                  width: 1,
                                ),
                              ),
                              child: const Center(
                                child: Text(
                                  'Ввести\nданные',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontFamily: 'Stem',
                                    fontWeight: FontWeight.w500,
                                    height: 1.10,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: GestureDetector(
                          onTap: _openPractices,
                          child: Container(
                            height: 90,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCA96FF),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Начать',
                                  style: TextStyle(
                                    color: Color(0xFF181818),
                                    fontSize: 22,
                                    fontFamily: 'Stem',
                                    fontWeight: FontWeight.w500,
                                    height: 1.10,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_outward,
                                  color: Color(0xFF181818),
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _stressSubtitle(StressLevel level) {
    switch (level) {
      case StressLevel.low:
        return 'Состояние спокойное, можно поддержать его мягкой практикой';
      case StressLevel.medium:
        return 'Есть напряжение, лучше подойдут дыхательные техники и медитации';
      case StressLevel.high:
        return 'Стресс повышен, попробуйте более глубокую успокаивающую практику';
    }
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
        width: size.width * 0.6,
        height: size.height * 0.6,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) =>
      color != oldDelegate.color || sigma != oldDelegate.sigma;
}
