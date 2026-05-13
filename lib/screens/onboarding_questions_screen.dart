import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/app_preferences_store.dart';
import 'home_screen.dart';

class OnboardingQuestionsScreen extends StatefulWidget {
  const OnboardingQuestionsScreen({super.key});

  @override
  State<OnboardingQuestionsScreen> createState() =>
      _OnboardingQuestionsScreenState();
}

class _OnboardingQuestionsScreenState extends State<OnboardingQuestionsScreen>
    with TickerProviderStateMixin {
  final AppPreferencesStore _preferencesStore = const AppPreferencesStore();
  final TextEditingController _ageController = TextEditingController();
  late final AnimationController _blobController;

  String _gender = 'Не указан';
  String _primaryGoal = 'Снизить стресс';
  final Set<String> _preferredPractices = {'Дыхание'};
  final Set<String> _stressTriggers = {};

  final List<String> _goals = const [
    'Снизить стресс',
    'Лучше спать',
    'Подготовиться к выступлению',
    'Справляться с паникой',
  ];

  final List<String> _practiceOptions = const [
    'Дыхание',
    'Медитации',
    'Звуки природы',
    'Короткие практики',
  ];

  final List<String> _triggerOptions = const [
    'Учёба',
    'Работа',
    'Выступления',
    'Сон',
    'Соцсети',
    'Тревожные мысли',
  ];

  @override
  void initState() {
    super.initState();
    _blobController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _ageController.dispose();
    _blobController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final currentProfile = await _preferencesStore.loadProfile();
    final age = int.tryParse(_ageController.text.trim());
    final profile = currentProfile.copyWith(
      age: age,
      clearAge: age == null,
      gender: _gender,
      primaryGoal: _primaryGoal,
      preferredPractices: _preferredPractices.toList(),
      stressTriggers: _stressTriggers.toList(),
    );

    await _preferencesStore.saveProfile(profile);
    await _preferencesStore.setOnboardingCompleted(true);

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          );
        },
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
          Positioned.fill(child: _buildBackground(size)),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 34, 22, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Пару вопросов',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Это поможет подбирать практики и рекомендации ближе к твоему состоянию.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.68),
                      fontSize: 16,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w300,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _buildCard(
                    title: 'Возраст и пол',
                    child: Column(
                      children: [
                        TextField(
                          controller: _ageController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Stem',
                          ),
                          decoration: _inputDecoration('Возраст'),
                        ),
                        const SizedBox(height: 14),
                        _buildSingleChoice(
                          options: const ['Не указан', 'Женский', 'Мужской'],
                          selected: _gender,
                          onSelected: (value) {
                            setState(() => _gender = value);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildCard(
                    title: 'С чем чаще нужна помощь?',
                    child: _buildSingleChoice(
                      options: _goals,
                      selected: _primaryGoal,
                      onSelected: (value) {
                        setState(() => _primaryGoal = value);
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildCard(
                    title: 'Какие практики приятнее?',
                    child: _buildMultiChoice(
                      options: _practiceOptions,
                      selected: _preferredPractices,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildCard(
                    title: 'Что чаще запускает стресс?',
                    child: _buildMultiChoice(
                      options: _triggerOptions,
                      selected: _stressTriggers,
                    ),
                  ),
                  const SizedBox(height: 26),
                  GestureDetector(
                    onTap: _finish,
                    child: Container(
                      height: 66,
                      decoration: BoxDecoration(
                        color: const Color(0xFFC58BFF),
                        borderRadius: BorderRadius.circular(34),
                      ),
                      child: const Center(
                        child: Text(
                          'Готово',
                          style: TextStyle(
                            color: Color(0xFF181818),
                            fontSize: 20,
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
        ],
      ),
    );
  }

  Widget _buildBackground(Size size) {
    return AnimatedBuilder(
      animation: _blobController,
      builder: (context, child) {
        return Stack(
          children: [
            _blob(
              x: size.width * 0.1 +
                  sin(_blobController.value * 2 * pi) * 110,
              y: size.height * 0.2,
              size: 380,
              color: const Color(0xFF7EC8E3).withOpacity(0.16),
            ),
            _blob(
              x: size.width * 0.82,
              y: size.height * 0.52 +
                  cos(_blobController.value * 2 * pi) * 120,
              size: 480,
              color: const Color(0xFFC58BFF).withOpacity(0.24),
            ),
          ],
        );
      },
    );
  }

  Widget _blob({
    required double x,
    required double y,
    required double size,
    required Color color,
  }) {
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 64, sigmaY: 64),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontFamily: 'Stem',
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSingleChoice({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final active = selected == option;
        return _chip(
          label: option,
          active: active,
          onTap: () => onSelected(option),
        );
      }).toList(),
    );
  }

  Widget _buildMultiChoice({
    required List<String> options,
    required Set<String> selected,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options.map((option) {
        final active = selected.contains(option);
        return _chip(
          label: option,
          active: active,
          onTap: () {
            setState(() {
              active ? selected.remove(option) : selected.add(option);
            });
          },
        );
      }).toList(),
    );
  }

  Widget _chip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFC58BFF) : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: active ? Colors.transparent : Colors.white.withOpacity(0.14),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF181818) : Colors.white,
            fontSize: 14,
            fontFamily: 'Stem',
            fontWeight: active ? FontWeight.w500 : FontWeight.w300,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.62)),
      filled: true,
      fillColor: Colors.white.withOpacity(0.08),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.14)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFC58BFF)),
      ),
    );
  }
}
