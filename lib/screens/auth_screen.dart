import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/local_user_profile.dart';
import '../services/app_preferences_store.dart';
import 'home_screen.dart';
import 'onboarding_questions_screen.dart';

enum _AuthStep {
  choice,
  createMethod,
  emailRegistration,
  login,
  localRegistration,
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  final AppPreferencesStore _preferencesStore = const AppPreferencesStore();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final AnimationController _blobController;

  _AuthStep _step = _AuthStep.choice;
  String _gender = 'Не указан';

  @override
  void initState() {
    super.initState();
    _blobController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _blobController.dispose();
    super.dispose();
  }

  Future<void> _registerWithEmail() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty) {
      _showMessage('Введите имя');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      _showMessage('Введите корректную почту');
      return;
    }
    if (password.length < 4) {
      _showMessage('Пароль должен быть хотя бы 4 символа');
      return;
    }

    try {
      await _preferencesStore.registerEmailAccount(
        LocalUserProfile.empty().copyWith(
          name: name,
          email: email,
          password: password,
        ),
      );
    } on StateError {
      _showMessage('Аккаунт с такой почтой уже существует');
      return;
    }

    _openQuestions();
  }

  Future<void> _loginWithEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final loggedIn = await _preferencesStore.loginWithEmail(
      email: email,
      password: password,
    );

    if (!loggedIn) {
      _showMessage('Почта или пароль не совпадают');
      return;
    }

    await _openAfterAuth();
  }

  Future<void> _continueLocal() async {
    final name = _nameController.text.trim();
    final age = int.tryParse(_ageController.text.trim());

    if (name.isEmpty) {
      _showMessage('Введите имя');
      return;
    }

    await _preferencesStore.createLocalAccount(
      LocalUserProfile.empty().copyWith(
        name: name,
        age: age,
        clearAge: age == null,
        gender: _gender,
      ),
    );
    _openQuestions();
  }

  Future<void> _openAfterAuth() async {
    final completed = await _preferencesStore.isOnboardingCompleted();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (context, animation, secondaryAnimation) =>
            completed ? const HomeScreen() : const OnboardingQuestionsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
      ),
    );
  }

  void _openQuestions() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const OnboardingQuestionsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0.08, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 34, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _titleForStep(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _subtitleForStep(),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.68),
                      fontSize: 16,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w300,
                      height: 1.25,
                    ),
                  ),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: _buildStepContent(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _titleForStep() {
    switch (_step) {
      case _AuthStep.choice:
        return 'Аккаунт';
      case _AuthStep.createMethod:
        return 'Создание';
      case _AuthStep.emailRegistration:
        return 'Почта';
      case _AuthStep.login:
        return 'Вход';
      case _AuthStep.localRegistration:
        return 'Локально';
    }
  }

  String _subtitleForStep() {
    switch (_step) {
      case _AuthStep.choice:
        return 'Выберите, создать новый профиль или войти в уже созданный.';
      case _AuthStep.createMethod:
        return 'Можно создать аккаунт по почте или использовать приложение локально.';
      case _AuthStep.emailRegistration:
        return 'Для прототипа данные сохраняются локально на устройстве.';
      case _AuthStep.login:
        return 'Введите почту и пароль локального аккаунта.';
      case _AuthStep.localRegistration:
        return 'Минимальный профиль без почты и пароля.';
    }
  }

  Widget _buildStepContent() {
    switch (_step) {
      case _AuthStep.choice:
        return Column(
          key: const ValueKey('choice'),
          children: [
            _buildPrimaryButton(
              label: 'Создать аккаунт',
              onTap: () => setState(() => _step = _AuthStep.createMethod),
            ),
            const SizedBox(height: 12),
            _buildSecondaryButton(
              label: 'Уже есть аккаунт',
              onTap: () => setState(() => _step = _AuthStep.login),
            ),
          ],
        );
      case _AuthStep.createMethod:
        return Column(
          key: const ValueKey('createMethod'),
          children: [
            _buildPrimaryButton(
              label: 'Создать через почту',
              onTap: () => setState(() => _step = _AuthStep.emailRegistration),
            ),
            const SizedBox(height: 12),
            _buildSecondaryButton(
              label: 'Использовать локально',
              onTap: () => setState(() => _step = _AuthStep.localRegistration),
            ),
            const SizedBox(height: 12),
            _buildTextButton('Назад', () {
              setState(() => _step = _AuthStep.choice);
            }),
          ],
        );
      case _AuthStep.emailRegistration:
        return Column(
          key: const ValueKey('emailRegistration'),
          children: [
            _buildTextField(controller: _nameController, label: 'Имя'),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _emailController,
              label: 'Почта / логин',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _passwordController,
              label: 'Пароль',
              obscureText: true,
            ),
            const SizedBox(height: 18),
            _buildPrimaryButton(
              label: 'Создать аккаунт',
              onTap: _registerWithEmail,
            ),
            const SizedBox(height: 12),
            _buildTextButton('Назад', () {
              setState(() => _step = _AuthStep.createMethod);
            }),
          ],
        );
      case _AuthStep.login:
        return Column(
          key: const ValueKey('login'),
          children: [
            _buildTextField(
              controller: _emailController,
              label: 'Почта / логин',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _passwordController,
              label: 'Пароль',
              obscureText: true,
            ),
            const SizedBox(height: 18),
            _buildPrimaryButton(label: 'Войти', onTap: _loginWithEmail),
            const SizedBox(height: 12),
            _buildTextButton('Назад', () {
              setState(() => _step = _AuthStep.choice);
            }),
          ],
        );
      case _AuthStep.localRegistration:
        return Column(
          key: const ValueKey('localRegistration'),
          children: [
            _buildTextField(controller: _nameController, label: 'Имя'),
            const SizedBox(height: 14),
            _buildTextField(
              controller: _ageController,
              label: 'Возраст',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            _buildGenderPicker(),
            const SizedBox(height: 18),
            _buildPrimaryButton(
              label: 'Продолжить локально',
              onTap: _continueLocal,
            ),
            const SizedBox(height: 12),
            _buildTextButton('Назад', () {
              setState(() => _step = _AuthStep.createMethod);
            }),
          ],
        );
    }
  }

  Widget _buildBackground(Size size) {
    return AnimatedBuilder(
      animation: _blobController,
      builder: (context, child) {
        return Stack(
          children: [
            _blob(
              x: size.width * 0.2 + sin(_blobController.value * 2 * pi) * 90,
              y: size.height * 0.28,
              size: 360,
              color: const Color(0xFFC58BFF).withOpacity(0.22),
            ),
            _blob(
              x: size.width * 0.86,
              y: size.height * 0.62 + cos(_blobController.value * 2 * pi) * 90,
              size: 420,
              color: const Color(0xFF7B4FBF).withOpacity(0.26),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    bool obscureText = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white, fontFamily: 'Stem'),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.white.withOpacity(0.62),
          fontFamily: 'Stem',
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: const BorderSide(color: Color(0xFFC58BFF)),
        ),
      ),
    );
  }

  Widget _buildGenderPicker() {
    return Row(
      children: ['Не указан', 'Женский', 'Мужской'].map((gender) {
        final selected = gender == _gender;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _gender = gender),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFC58BFF)
                    : Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: selected
                      ? Colors.transparent
                      : Colors.white.withOpacity(0.14),
                ),
              ),
              child: Center(
                child: Text(
                  gender,
                  style: TextStyle(
                    color: selected ? const Color(0xFF181818) : Colors.white,
                    fontSize: 13,
                    fontFamily: 'Stem',
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w300,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFFC58BFF),
          borderRadius: BorderRadius.circular(32),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF181818),
              fontSize: 18,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Center(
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
      ),
    );
  }

  Widget _buildTextButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              fontFamily: 'Stem',
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
      ),
    );
  }
}
