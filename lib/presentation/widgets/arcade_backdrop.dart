import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../theme/app_theme.dart';

/// Visual density levels for [ArcadeBackdrop].
enum ArcadeBackdropIntensity { full, subtle }

/// Synthwave / Neon Arcade animated backdrop featuring floating particles,
/// perspective neon floor grid, and an optional striped Outrun sunset sun.
final class ArcadeBackdrop extends ConsumerStatefulWidget {
  const ArcadeBackdrop({
    super.key,
    required this.child,
    this.intensity = ArcadeBackdropIntensity.subtle,
    this.showRetroSun = false,
  });

  final Widget child;
  final ArcadeBackdropIntensity intensity;
  final bool showRetroSun;

  @override
  ConsumerState<ArcadeBackdrop> createState() => _ArcadeBackdropState();
}

class _ArcadeBackdropState extends ConsumerState<ArcadeBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
      value: 0.35,
    );
    if (ref.read(ambientAnimationsProvider)) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncTicker(bool enabled) {
    if (enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!enabled && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0.35;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ambientEnabled = ref.watch(ambientAnimationsProvider);
    _syncTicker(ambientEnabled);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _ArcadeBackdropPainter(
                    progress: _controller.value,
                    intensity: widget.intensity,
                    showRetroSun: widget.showRetroSun,
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

enum _ParticleShape { hex, star, pixel }

final class _AmbientParticle {
  const _AmbientParticle({
    required this.x0,
    required this.y0,
    required this.speed,
    required this.driftAmp,
    required this.driftPhase,
    required this.size,
    required this.color,
    required this.shape,
  });

  final double x0;
  final double y0;
  final double speed;
  final double driftAmp;
  final double driftPhase;
  final double size;
  final Color color;
  final _ParticleShape shape;
}

final class _ArcadeBackdropPainter extends CustomPainter {
  _ArcadeBackdropPainter({
    required this.progress,
    required this.intensity,
    required this.showRetroSun,
  });

  final double progress;
  final ArcadeBackdropIntensity intensity;
  final bool showRetroSun;

  static final List<_AmbientParticle> _particles = _buildParticles(28);

  static List<_AmbientParticle> _buildParticles(int count) {
    const palette = [
      AppPalette.electricCyan,
      AppPalette.hotPink,
      AppPalette.neonYellow,
      AppPalette.laserPurple,
      AppPalette.arcadeBlue,
    ];
    return [
      for (var i = 0; i < count; i++)
        _AmbientParticle(
          x0: ((i * 0.61803398875 + 0.13) % 1.0),
          y0: ((i * 0.38196601125 + 0.07) % 1.0),
          speed: 1.0 + (i % 3),
          driftAmp: 0.012 + (i % 4) * 0.005,
          driftPhase: i * 0.9,
          size: 3.0 + (i % 4) * 1.4,
          color: palette[i % palette.length],
          shape: _ParticleShape.values[i % _ParticleShape.values.length],
        ),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final isFull = intensity == ArcadeBackdropIntensity.full;
    final alphaScale = isFull ? 1.0 : 0.32;
    final horizonY = size.height * 0.68;

    // 1. Deep Synthwave sky & subtle horizon glow.
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppPalette.deepNavy,
          AppPalette.midnightPurple,
          Color.lerp(
                AppPalette.midnightPurple,
                AppPalette.laserPurple,
                0.22 * alphaScale,
              ) ??
              AppPalette.midnightPurple,
          AppPalette.deepNavy,
        ],
        stops: const [0.0, 0.5, 0.68, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyPaint);

    // 2. Optional striped Outrun sunset sun (TitleScreen).
    if (showRetroSun) {
      _paintRetroSun(canvas, size, horizonY);
    }

    // 3. Perspective neon floor grid.
    _paintPerspectiveGrid(canvas, size, horizonY, alphaScale);

    // 4. Floating neon particles (hexes, 4-point sparkles, arcade pixels).
    final particleCount = isFull ? _particles.length : 16;
    for (var i = 0; i < particleCount; i++) {
      final p = _particles[i];
      final yNorm = (p.y0 - progress * p.speed) % 1.0;
      final wrappedY = yNorm < 0 ? yNorm + 1.0 : yNorm;
      final xNorm = p.x0 +
          math.sin(progress * math.pi * 2 * p.speed + p.driftPhase) *
              p.driftAmp;
      final center = Offset(xNorm * size.width, wrappedY * size.height);
      final twinkle = 0.65 +
          0.35 * math.sin(progress * math.pi * 4 + p.driftPhase);
      final alpha = (isFull ? 0.58 : 0.24) * twinkle;
      final color = p.color.withValues(alpha: alpha);

      switch (p.shape) {
        case _ParticleShape.hex:
          _paintMiniHex(canvas, center, p.size, color);
        case _ParticleShape.star:
          _paintSparkleStar(canvas, center, p.size * 1.15, color);
        case _ParticleShape.pixel:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: center,
                width: p.size * 1.3,
                height: p.size * 1.3,
              ),
              const Radius.circular(1.5),
            ),
            Paint()..color = color,
          );
      }
    }
  }

  void _paintRetroSun(Canvas canvas, Size size, double horizonY) {
    final radius = (math.min(size.width, size.height) * 0.24).clamp(72.0, 148.0);
    final sunCenter = Offset(size.width / 2, horizonY - radius * 0.68);

    // Soft outer halo behind the sun.
    final haloRect = Rect.fromCircle(center: sunCenter, radius: radius * 1.65);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppPalette.hotPink.withValues(alpha: 0.34),
          AppPalette.laserPurple.withValues(alpha: 0.14),
          AppPalette.deepNavy.withValues(alpha: 0.0),
        ],
      ).createShader(haloRect);
    canvas.drawCircle(sunCenter, radius * 1.65, haloPaint);

    // Striped sunset sun disc clipped cleanly with scanline gaps.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: sunCenter, radius: radius)),
    );

    final sunRect = Rect.fromCircle(center: sunCenter, radius: radius);
    final sunPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppPalette.neonYellow,
          Color(0xFFFF9A5A),
          AppPalette.hotPink,
          AppPalette.laserPurple,
        ],
        stops: [0.0, 0.42, 0.76, 1.0],
      ).createShader(sunRect);
    canvas.drawRect(sunRect, sunPaint);

    // Horizontal scanline cutouts over lower half of the sun.
    final stripePaint = Paint()..color = AppPalette.midnightPurple;
    for (var i = 0; i < 6; i++) {
      final t = i / 6.0;
      final stripeY = sunCenter.dy + radius * (0.04 + t * 0.88);
      final stripeHeight = radius * (0.025 + t * 0.075);
      canvas.drawRect(
        Rect.fromLTWH(
          sunCenter.dx - radius,
          stripeY,
          radius * 2,
          stripeHeight,
        ),
        stripePaint,
      );
    }
    canvas.restore();
  }

  void _paintPerspectiveGrid(
    Canvas canvas,
    Size size,
    double horizonY,
    double alphaScale,
  ) {
    final floorHeight = size.height - horizonY;
    if (floorHeight <= 4) {
      return;
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, horizonY, size.width, floorHeight));

    // Radial perspective lines from horizon center.
    final rayPaint = Paint()
      ..color = AppPalette.laserPurple.withValues(alpha: 0.36 * alphaScale)
      ..strokeWidth = 1.0;
    const rayCount = 12;
    for (var i = -rayCount; i <= rayCount; i++) {
      final ratio = i / rayCount;
      final topX = size.width / 2 + ratio * size.width * 0.28;
      final bottomX = size.width / 2 + ratio * size.width * 1.45;
      canvas.drawLine(
        Offset(topX, horizonY),
        Offset(bottomX, size.height),
        rayPaint,
      );
    }

    // Scrolling horizontal depth lines.
    final horizPaint = Paint()..strokeWidth = 1.1;
    const rowCount = 9;
    final scroll = (progress * 3) % 1.0;
    for (var i = 0; i < rowCount; i++) {
      final t = (i + scroll) / rowCount;
      final depth = t * t;
      final y = horizonY + depth * floorHeight;
      horizPaint.color = AppPalette.electricCyan
          .withValues(alpha: (0.14 + 0.30 * depth) * alphaScale);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), horizPaint);
    }

    canvas.restore();

    // Crisp glowing horizon line.
    final horizonGlow = Paint()
      ..color = AppPalette.hotPink.withValues(alpha: 0.45 * alphaScale)
      ..strokeWidth = 3.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    final horizonCore = Paint()
      ..color = AppPalette.electricCyan.withValues(alpha: 0.65 * alphaScale)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      horizonGlow,
    );
    canvas.drawLine(
      Offset(0, horizonY),
      Offset(size.width, horizonY),
      horizonCore,
    );
  }

  void _paintMiniHex(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (60 * i - 30) * math.pi / 180;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  void _paintSparkleStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    final inner = radius * 0.32;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + inner, center.dy - inner)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + inner, center.dy + inner)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - inner, center.dy + inner)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - inner, center.dy - inner)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ArcadeBackdropPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.intensity != intensity ||
      oldDelegate.showRetroSun != showRetroSun;
}
