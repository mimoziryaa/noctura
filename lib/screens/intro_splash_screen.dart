import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'auth_screen.dart';

class IntroSplashScreen extends StatefulWidget {
  const IntroSplashScreen({super.key});

  @override
  State<IntroSplashScreen> createState() => _IntroSplashScreenState();
}

class _IntroSplashScreenState extends State<IntroSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _blobController;
  late final AnimationController _titleController;
  late final AnimationController _textController;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _blobController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _titleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _titleController.forward().whenComplete(() {
      if (mounted) {
        _textController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _blobController.dispose();
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _openAuth() {
    if (_opened) {
      return;
    }
    _opened = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 900),
        pageBuilder: (_, __, ___) => const AuthScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.08, end: 1).animate(curved),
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

    return GestureDetector(
      onTap: _openAuth,
      child: Scaffold(
        backgroundColor: const Color(0xFF181818),
        body: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _blobController,
                builder: (context, child) {
                  return Stack(
                    children: [
                      _buildBlob(
                        size,
                        color: const Color(0xFFC58BFF).withOpacity(0.55),
                        radius: 260,
                        x: size.width * 0.5 +
                            sin(_blobController.value * 2 * pi) * 90,
                        y: size.height * 0.38 +
                            cos(_blobController.value * 2 * pi) * 130,
                      ),
                      _buildBlob(
                        size,
                        color: const Color(0xFF7EC8E3).withOpacity(0.26),
                        radius: 210,
                        x: size.width * 0.26 +
                            cos(_blobController.value * 2 * pi) * 70,
                        y: size.height * 0.56 +
                            sin(_blobController.value * 2 * pi) * 90,
                      ),
                      _buildBlob(
                        size,
                        color: const Color(0xFFFF9696).withOpacity(0.18),
                        radius: 180,
                        x: size.width * 0.76 +
                            sin(_blobController.value * 4 * pi) * 52,
                        y: size.height * 0.48 +
                            cos(_blobController.value * 2 * pi) * 80,
                      ),
                    ],
                  );
                },
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: CurvedAnimation(
                      parent: _titleController,
                      curve: Curves.easeOut,
                    ),
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.08),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: _titleController,
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: const Text(
                        'Noctura',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 54,
                          fontFamily: 'Stem',
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeTransition(
                    opacity: Tween<double>(begin: 0.28, end: 1).animate(
                      CurvedAnimation(
                        parent: _textController,
                        curve: Curves.easeInOut,
                      ),
                    ),
                    child: const Text(
                      'начать?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontFamily: 'Stem',
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlob(
    Size screenSize, {
    required Color color,
    required double radius,
    required double x,
    required double y,
  }) {
    return Positioned(
      left: x - radius,
      top: y - radius,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
        child: Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
