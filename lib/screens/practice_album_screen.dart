import 'dart:math';

import 'package:flutter/material.dart';

import '../models/practice_catalog.dart';
import '../models/stress_prediction.dart';
import 'practice_session_screen.dart';

class PracticeAlbumScreen extends StatefulWidget {
  final PracticeAlbumDefinition album;
  final StressPrediction stressPrediction;
  final Future<void> Function(String practiceId)? onPracticeOpened;
  final Future<void> Function(String practiceId)? onPracticeStarted;
  final Future<void> Function(String practiceId, int followupStressPercent)?
      onPracticeCompleted;

  const PracticeAlbumScreen({
    super.key,
    required this.album,
    required this.stressPrediction,
    this.onPracticeOpened,
    this.onPracticeStarted,
    this.onPracticeCompleted,
  });

  @override
  State<PracticeAlbumScreen> createState() => _PracticeAlbumScreenState();
}

class _PracticeAlbumScreenState extends State<PracticeAlbumScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blobController;
  PracticeKind? _selectedKind;

  @override
  void initState() {
    super.initState();
    _blobController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();
  }

  @override
  void dispose() {
    _blobController.dispose();
    super.dispose();
  }

  List<PracticeDefinition> get _practices {
    final practices = PracticeCatalog.byAlbum(widget.album.album);
    if (_selectedKind == null) {
      return practices;
    }
    return practices
        .where((practice) => practice.kind == _selectedKind)
        .toList();
  }

  Future<void> _openPractice(PracticeDefinition practice) async {
    await widget.onPracticeOpened?.call(practice.id);

    if (!mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeSessionScreen(
          practice: practice,
          stressPrediction: widget.stressPrediction,
          onPracticeStarted: widget.onPracticeStarted,
          onPracticeCompleted: widget.onPracticeCompleted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final practices = _practices;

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
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.10),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.14),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.album.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 44,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.album.subtitle,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.68),
                      fontSize: 16,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _buildFilters(),
                  const SizedBox(height: 22),
                  ...practices.map(_buildPracticeTile),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final filters = <({String title, PracticeKind? kind})>[
      (title: 'Все', kind: null),
      (title: 'Медитации', kind: PracticeKind.meditation),
      (title: 'Звуки', kind: PracticeKind.sound),
      (title: 'Дыхание', kind: PracticeKind.breathing),
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final selected = filter.kind == _selectedKind;

          return GestureDetector(
            onTap: () => setState(() => _selectedKind = filter.kind),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFC58BFF)
                    : Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(selected ? 0 : 0.16),
                ),
              ),
              child: Center(
                child: Text(
                  filter.title,
                  style: TextStyle(
                    color: selected ? const Color(0xFF181818) : Colors.white,
                    fontSize: 15,
                    fontFamily: 'Stem',
                    fontWeight: selected ? FontWeight.w500 : FontWeight.w300,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPracticeTile(PracticeDefinition practice) {
    return GestureDetector(
      onTap: () => _openPractice(practice),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: Color(0xFFC58BFF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _iconFor(practice.kind),
                color: const Color(0xFF181818),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    practice.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontFamily: 'Stem',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    practice.subtitle,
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
            Text(
              '${practice.minutes} мин.',
              style: const TextStyle(
                color: Color(0xFFC58BFF),
                fontSize: 15,
                fontFamily: 'Stem',
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(PracticeKind kind) {
    return switch (kind) {
      PracticeKind.breathing => Icons.air_rounded,
      PracticeKind.meditation => Icons.self_improvement_rounded,
      PracticeKind.sound => Icons.graphic_eq_rounded,
    };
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
