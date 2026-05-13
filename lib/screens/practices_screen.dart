import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/practice_catalog.dart';
import '../models/practice_recommendation.dart';
import '../models/stress_analysis.dart';
import '../models/stress_prediction.dart';
import '../models/user_event.dart';
import '../models/user_profile.dart';
import '../services/user_profile_updater.dart';
import 'home_screen.dart';
import 'manual_input_screen.dart';
import 'practice_album_screen.dart';
import 'practice_session_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

class PracticesScreen extends StatefulWidget {
  final List<PracticeRecommendation> recommendations;
  final StressLevel? stressLevel;
  final ManualInputData manualInputData;
  final StressPrediction stressPrediction;
  final UserProfile userProfile;
  final List<UserEvent> history;
  final String selectedGoal;
  final Future<void> Function(String practiceId)? onPracticeSelected;
  final Future<void> Function(String practiceId)? onPracticeStarted;
  final Future<void> Function(String practiceId, int followupStressPercent)?
      onPracticeCompleted;
  final Future<void> Function()? onClearHistory;

  const PracticesScreen({
    super.key,
    required this.manualInputData,
    required this.stressPrediction,
    required this.userProfile,
    required this.history,
    this.selectedGoal = '',
    required this.recommendations,
    required this.stressLevel,
    this.onPracticeSelected,
    this.onPracticeStarted,
    this.onPracticeCompleted,
    this.onClearHistory,
  });

  @override
  State<PracticesScreen> createState() => _PracticesScreenState();
}

class _PracticesScreenState extends State<PracticesScreen>
    with TickerProviderStateMixin {
  late final AnimationController _b1x;
  late final AnimationController _b1y;
  late final AnimationController _b2x;
  late final AnimationController _b2y;
  late final AnimationController _b3x;
  late final AnimationController _b3y;

  final UserProfileUpdater _profileUpdater = const UserProfileUpdater();
  int _selectedCategory = 0;
  final int _selectedNavItem = 1;
  late List<UserEvent> _history;
  late UserProfile _userProfile;

  final List<String> _categories = ['Все', 'Медитации', 'Дыхание', 'Звуки'];

  final List<_PracticeCardItem> _practiceCards = const [
    _PracticeCardItem(
      album: PracticeAlbum.sleep,
      title: 'Для сна',
      subtitle: 'Отправся в мир\nспокойствия',
      iconAsset: 'assets/icons/Activity.svg',
      iconRotation: -0.75,
      glowColor: Color(0xFF94A2FF),
      glowLeft: 8,
      glowTop: 132,
      glowSize: 190,
      iconSize: 96,
      iconRight: 14,
      iconBottom: 14,
    ),
    _PracticeCardItem(
      album: PracticeAlbum.calm,
      title: 'Нежное\nспокойствие',
      subtitle: 'Успокоемся вместе',
      iconAsset: 'assets/icons/Coffee.svg',
      iconRotation: -0.18,
      glowColor: Color(0xFFF07CD6),
      glowLeft: 48,
      glowTop: 128,
      glowSize: 190,
      iconSize: 96,
      iconRight: 14,
      iconBottom: 14,
    ),
    _PracticeCardItem(
      album: PracticeAlbum.focus,
      title: 'Собраться',
      subtitle: 'Перед важным\nделом',
      iconAsset: 'assets/icons/Grid.svg',
      iconRotation: 0.10,
      glowColor: Color(0xFF7EC8E3),
      glowLeft: 30,
      glowTop: 130,
      glowSize: 190,
      iconSize: 90,
      iconRight: 14,
      iconBottom: 14,
    ),
  ];

  final List<_NavItem> _navItems = const [
    _NavItem(asset: 'assets/icons/Home.svg'),
    _NavItem(asset: 'assets/icons/Grid.svg'),
    _NavItem(asset: 'assets/icons/Activity2.svg'),
    _NavItem(asset: 'assets/icons/Settings.svg'),
  ];

  @override
  void initState() {
    super.initState();
    _history = List<UserEvent>.from(widget.history);
    _userProfile = widget.userProfile;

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

  List<_RecommendationItem> get _recommendationItems {
    if (widget.recommendations.isEmpty) {
      final level = widget.stressLevel;
      final practices = level == null
          ? PracticeCatalog.all.where((practice) => practice.isFeatured)
          : PracticeCatalog.all.where(
              (practice) => practice.supportedLevels.contains(level),
            );

      return practices.take(3).map((practice) {
        return _RecommendationItem(
          practiceId: practice.id,
          title: practice.title,
          subtitle: level == null
              ? 'Подходит как базовая практика'
              : 'Подходит по текущему уровню стресса',
          minutes: _minutesForPractice(practice.id),
        );
      }).toList();
    }

    return widget.recommendations.map((recommendation) {
      final practice = PracticeCatalog.byId(recommendation.practiceId);

      return _RecommendationItem(
        practiceId: recommendation.practiceId,
        title: practice?.title ?? recommendation.practiceId,
        subtitle: recommendation.reason,
        minutes: _minutesForPractice(recommendation.practiceId),
      );
    }).toList();
  }

  List<_RecommendationItem> get _filteredRecommendationItems {
    final items = _recommendationItems;

    if (_selectedCategory == 0) {
      return items;
    }

    if (_selectedCategory == 1) {
      return items.where((item) => _isMeditation(item.practiceId)).toList();
    }

    if (_selectedCategory == 2) {
      return items.where((item) => _isBreathing(item.practiceId)).toList();
    }

    return items.where((item) => _isSound(item.practiceId)).toList();
  }

  String _minutesForPractice(String practiceId) {
    return (PracticeCatalog.byId(practiceId)?.minutes ?? 7).toString();
  }

  String _stressLabel(StressLevel level) {
    switch (level) {
      case StressLevel.low:
        return 'низкого стресса';
      case StressLevel.medium:
        return 'умеренного стресса';
      case StressLevel.high:
        return 'высокого стресса';
    }
  }

  bool _isMeditation(String practiceId) {
    return PracticeCatalog.byId(practiceId)?.kind == PracticeKind.meditation;
  }

  bool _isBreathing(String practiceId) {
    return PracticeCatalog.byId(practiceId)?.kind == PracticeKind.breathing;
  }

  bool _isSound(String practiceId) {
    return PracticeCatalog.byId(practiceId)?.kind == PracticeKind.sound;
  }

  Future<void> _selectPractice(String practiceId) async {
    _appendLocalEvent(
      UserEvent(
        type: UserEventType.practiceOpened,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );
    await widget.onPracticeSelected?.call(practiceId);

    final practice = PracticeCatalog.byId(practiceId);
    if (practice == null || !mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionScreen(
          practice: practice,
          stressPrediction: widget.stressPrediction,
          onPracticeStarted: _recordPracticeStart,
          onPracticeCompleted: _recordPracticeCompletion,
        ),
      ),
    );
  }

  Future<void> _openAlbum(PracticeAlbum album) async {
    final definition = PracticeCatalog.albums.firstWhere(
      (item) => item.album == album,
    );

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeAlbumScreen(
          album: definition,
          stressPrediction: widget.stressPrediction,
          onPracticeOpened: _recordPracticeOpen,
          onPracticeStarted: _recordPracticeStart,
          onPracticeCompleted: _recordPracticeCompletion,
        ),
      ),
    );
  }

  Future<void> _recordPracticeOpen(String practiceId) async {
    _appendLocalEvent(
      UserEvent(
        type: UserEventType.practiceOpened,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );
    await widget.onPracticeSelected?.call(practiceId);
  }

  Future<void> _recordPracticeStart(String practiceId) async {
    _appendLocalEvent(
      UserEvent(
        type: UserEventType.practiceStarted,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );
    await widget.onPracticeStarted?.call(practiceId);
  }

  Future<void> _recordPracticeCompletion(
    String practiceId,
    int followupStressPercent,
  ) async {
    _appendLocalEvent(
      UserEvent(
        type: UserEventType.practiceCompleted,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
      ),
    );
    _appendLocalEvent(
      UserEvent(
        type: UserEventType.followupPredictionCaptured,
        occurredAt: DateTime.now(),
        practiceId: practiceId,
        prediction: _predictionFromStressPercent(followupStressPercent),
      ),
    );
    await widget.onPracticeCompleted?.call(practiceId, followupStressPercent);
  }

  void _appendLocalEvent(UserEvent event) {
    setState(() {
      _history = [..._history, event];
      _userProfile = _profileUpdater.rebuildFromHistory(_history);
    });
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

  void _goHome() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  void _openStats() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => StatsScreen(
          manualInputData: widget.manualInputData,
          stressPrediction: widget.stressPrediction,
          userProfile: _userProfile,
          history: _history,
          onClearHistory: widget.onClearHistory,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          manualInputData: widget.manualInputData,
          stressPrediction: widget.stressPrediction,
          userProfile: _userProfile,
          history: _history,
          onClearHistory: widget.onClearHistory,
        ),
      ),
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
      case 2:
        _openStats();
        break;
      case 3:
        _openSettings();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final recommendationItems = _filteredRecommendationItems;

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
                          'Мои практики',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 44,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _categories.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final selected = index == _selectedCategory;

                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = index;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: index == 0 ? 22 : 18,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(0xFFC58BFF)
                                        : Colors.white.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(
                                        selected ? 0.0 : 0.18,
                                      ),
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      _categories[index],
                                      style: TextStyle(
                                        color: selected
                                            ? const Color(0xFF1E1725)
                                            : Colors.white.withOpacity(0.72),
                                        fontSize: 16,
                                        fontFamily: 'Stem',
                                        fontWeight: selected
                                            ? FontWeight.w500
                                            : FontWeight.w300,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 34),
                        Text(
                          widget.stressLevel == null
                              ? 'Рекомендации\nдля вас'
                              : 'Рекомендации\nдля ${_stressLabel(widget.stressLevel!)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontFamily: 'Stem',
                            fontWeight: FontWeight.w500,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (recommendationItems.isEmpty)
                          _buildEmptyRecommendationCard()
                        else
                          ...recommendationItems.map(_buildRecommendationCard),
                        const SizedBox(height: 18),
                        const Text(
                          'Все практики',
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
                          children: _practiceCards.map((card) {
                            return SizedBox(
                              width: (MediaQuery.of(context).size.width - 54) / 2,
                              child: _buildPracticeCard(card),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),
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

  Widget _buildRecommendationCard(_RecommendationItem item) {
    return GestureDetector(
      onTap: () => _selectPractice(item.practiceId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 22),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Row(
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFC58BFF),
              ),
              child: Icon(
                _iconForPractice(item.practiceId),
                color: const Color(0xFF181818),
                size: 34,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
                      fontSize: 15,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w300,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: item.minutes,
                    style: const TextStyle(
                      color: Color(0xFFC58BFF),
                      fontSize: 18,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                  const TextSpan(
                    text: ' мин.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.right,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyRecommendationCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      child: Text(
        'В этой категории пока нет рекомендаций под текущее состояние',
        style: TextStyle(
          color: Colors.white.withOpacity(0.72),
          fontSize: 15,
          fontFamily: 'Stem',
          fontWeight: FontWeight.w300,
          height: 1.15,
        ),
      ),
    );
  }

  IconData _iconForPractice(String practiceId) {
    final kind = PracticeCatalog.byId(practiceId)?.kind;

    return switch (kind) {
      PracticeKind.breathing => Icons.air_rounded,
      PracticeKind.meditation => Icons.self_improvement_rounded,
      PracticeKind.sound => Icons.graphic_eq_rounded,
      null => Icons.self_improvement_rounded,
    };
  }

  Widget _buildPracticeCard(_PracticeCardItem item) {
    return GestureDetector(
      onTap: () => _openAlbum(item.album),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            height: 252,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              border: Border.all(
                color: Colors.white.withOpacity(0.10),
                width: 1,
              ),
              color: Colors.white.withOpacity(0.06),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.10),
                  Colors.white.withOpacity(0.04),
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withOpacity(0.04),
                          Colors.transparent,
                          Colors.black.withOpacity(0.10),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: item.glowLeft,
                  top: item.glowTop,
                  child: IgnorePointer(
                    child: Container(
                      width: item.glowSize,
                      height: item.glowSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.transparent,
                        boxShadow: [
                          BoxShadow(
                            color: item.glowColor.withValues(alpha: 0.8),
                            blurRadius: 120,
                            spreadRadius: 28,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: item.iconRight,
                  bottom: item.iconBottom,
                  child: Transform.rotate(
                    angle: item.iconRotation,
                    child: SvgPicture.asset(
                      item.iconAsset,
                      width: item.iconSize,
                      height: item.iconSize,
                      colorFilter: const ColorFilter.mode(
                        Color(0xFF2A2131),
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontFamily: 'Stem',
                          fontWeight: FontWeight.w500,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.78),
                          fontSize: 15,
                          fontFamily: 'Stem',
                          fontWeight: FontWeight.w300,
                          height: 1.15,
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
                        ? (index == 1 ? const Color(0xFFC58BFF) : Colors.white)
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

class _RecommendationItem {
  final String practiceId;
  final String title;
  final String subtitle;
  final String minutes;

  const _RecommendationItem({
    required this.practiceId,
    required this.title,
    required this.subtitle,
    required this.minutes,
  });
}

class _PracticeCardItem {
  final PracticeAlbum album;
  final String title;
  final String subtitle;
  final String iconAsset;
  final double iconRotation;
  final Color glowColor;
  final double glowLeft;
  final double glowTop;
  final double glowSize;
  final double iconSize;
  final double iconRight;
  final double iconBottom;

  const _PracticeCardItem({
    required this.album,
    required this.title,
    required this.subtitle,
    required this.iconAsset,
    required this.iconRotation,
    required this.glowColor,
    required this.glowLeft,
    required this.glowTop,
    required this.glowSize,
    required this.iconSize,
    required this.iconRight,
    required this.iconBottom,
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
