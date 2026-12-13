import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';
import 'home_screen.dart';

/// Synthwave Arcade splash / title screen with "PRESS TO START" prompt that
/// unlocks browser audio and transitions smoothly into [HomeScreen].
final class TitleScreen extends ConsumerStatefulWidget {
  const TitleScreen({super.key});

  @override
  ConsumerState<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends ConsumerState<TitleScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
      value: 0.5,
    );
    if (ref.read(ambientAnimationsProvider)) {
      _pulseController.repeat(reverse: true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ref.read(audioMutedProvider)) {
        return;
      }
      final audio = ref.read(audioServiceProvider);
      audio.playEffect(AudioEffectIds.titleIntro);
      audio.startMusic();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _syncPulse(bool enabled) {
    if (enabled && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!enabled && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0.5;
    }
  }

  Future<void> _startGame() async {
    if (_isStarting || !mounted) {
      return;
    }
    setState(() => _isStarting = true);

    final audio = ref.read(audioServiceProvider);
    if (!audio.isMusicPlaying && !audio.isMuted) {
      await audio.playEffect(AudioEffectIds.titleIntro);
      await audio.startMusic();
    } else {
      await audio.playEffect(AudioEffectIds.uiClick);
    }
    if (!mounted) {
      return;
    }

    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(appLanguageProvider);
    final muted = ref.watch(audioMutedProvider);
    final ambientEnabled = ref.watch(ambientAnimationsProvider);
    final strings = AppStrings.of(language);
    _syncPulse(ambientEnabled);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _startGame,
        const SingleActivator(LogicalKeyboardKey.space): _startGame,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: ArcadeBackdrop(
            intensity: ArcadeBackdropIntensity.full,
            showRetroSun: true,
            child: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _startGame,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 56,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppPalette.midnightPurple
                                      .withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppPalette.electricCyan
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                child: Text(
                                  strings.arcadeEdition,
                                  style: const TextStyle(
                                    color: AppPalette.electricCyan,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              const SizedBox(
                                width: 96,
                                height: 96,
                                child: CustomPaint(
                                  painter: _HexLogoEmblemPainter(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppPalette.electricCyan,
                                    AppPalette.softWhite,
                                    AppPalette.hotPink,
                                  ],
                                ).createShader(bounds),
                                child: const Text(
                                  'HEXA\nBLOCK',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppPalette.softWhite,
                                    fontSize: 52,
                                    height: 0.94,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 4.0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppPalette.midnightPurple
                                      .withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: AppPalette.electricCyan,
                                    width: 1.6,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppPalette.electricCyan
                                          .withValues(alpha: 0.35),
                                      blurRadius: 14,
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'SUITE',
                                  style: TextStyle(
                                    color: AppPalette.softWhite,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 5.0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                strings.subtitle,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: AppPalette.softWhite
                                          .withValues(alpha: 0.88),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 16),
                              const Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  _VariantPill(
                                    label: 'LINES',
                                    color: AppPalette.hotPink,
                                  ),
                                  _VariantPill(
                                    label: 'FIT',
                                    color: AppPalette.neonYellow,
                                  ),
                                  _VariantPill(
                                    label: 'SORT',
                                    color: AppPalette.electricCyan,
                                  ),
                                  _VariantPill(
                                    label: 'MERGE',
                                    color: AppPalette.laserPurple,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 36),
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, child) {
                                  final t = Curves.easeInOut
                                      .transform(_pulseController.value);
                                  final scale = 0.98 + t * 0.05;
                                  final glowAlpha = 0.25 + t * 0.38;
                                  return Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(32),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppPalette.hotPink
                                                .withValues(alpha: glowAlpha),
                                            blurRadius: 22,
                                            spreadRadius: 2,
                                          ),
                                          BoxShadow(
                                            color: AppPalette.electricCyan
                                                .withValues(
                                              alpha: glowAlpha * 0.65,
                                            ),
                                            blurRadius: 28,
                                          ),
                                        ],
                                      ),
                                      child: child,
                                    ),
                                  );
                                },
                                child: FilledButton.icon(
                                  key: const ValueKey('title-press-to-start'),
                                  onPressed: _isStarting ? null : _startGame,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppPalette.hotPink,
                                    foregroundColor: AppPalette.deepNavy,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 30,
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(32),
                                      side: const BorderSide(
                                        color: AppPalette.softWhite,
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 26,
                                  ),
                                  label: Text(
                                    strings.pressToStart,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                strings.tapAnywhereHint,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppPalette.softWhite
                                      .withValues(alpha: 0.65),
                                  fontSize: 12,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 14,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Material(
                          color: AppPalette.midnightPurple.withValues(alpha: 0.8),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppPalette.laserPurple
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () {
                              ref
                                  .read(audioServiceProvider)
                                  .playEffect(AudioEffectIds.uiClick);
                              ref.read(appLanguageProvider.notifier).state =
                                  language == AppLanguage.en
                                      ? AppLanguage.es
                                      : AppLanguage.en;
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.language,
                                    size: 16,
                                    color: AppPalette.electricCyan,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    language == AppLanguage.en ? 'EN' : 'ES',
                                    style: const TextStyle(
                                      color: AppPalette.softWhite,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: AppPalette.midnightPurple.withValues(alpha: 0.8),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: AppPalette.hotPink.withValues(alpha: 0.65),
                            ),
                          ),
                          child: IconButton(
                            tooltip: strings.audioMutedLabel,
                            icon: Icon(
                              muted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              color: muted
                                  ? AppPalette.softWhite.withValues(alpha: 0.55)
                                  : AppPalette.hotPink,
                            ),
                            onPressed: () async {
                              final nextMuted = !muted;
                              ref.read(audioMutedProvider.notifier).state =
                                  nextMuted;
                              final audio = ref.read(audioServiceProvider);
                              await audio.setMuted(nextMuted);
                              if (!nextMuted) {
                                await audio.playEffect(AudioEffectIds.uiClick);
                              }
                            },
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
      ),
    );
  }
}

final class _VariantPill extends StatelessWidget {
  const _VariantPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppPalette.midnightPurple.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

final class _HexLogoEmblemPainter extends CustomPainter {
  const _HexLogoEmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = math.min(size.width, size.height) * 0.45;
    final innerRadius = outerRadius * 0.76;

    final outerPath = _hexPath(center, outerRadius);
    final innerPath = _hexPath(center, innerRadius);

    // Outer neon halo.
    canvas.drawPath(
      outerPath,
      Paint()
        ..color = AppPalette.hotPink.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    canvas.drawPath(
      outerPath,
      Paint()..color = AppPalette.midnightPurple,
    );

    canvas.drawPath(
      outerPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppPalette.electricCyan, AppPalette.hotPink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCircle(center: center, radius: outerRadius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    canvas.drawPath(
      innerPath,
      Paint()
        ..color = AppPalette.electricCyan.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Three jewel mini-hexes inside representing puzzle clusters.
    final miniR = outerRadius * 0.21;
    final clusters = [
      (Offset(center.dx, center.dy - miniR * 1.15), AppPalette.neonYellow),
      (
        Offset(center.dx - miniR * 1.05, center.dy + miniR * 0.72),
        AppPalette.hotPink,
      ),
      (
        Offset(center.dx + miniR * 1.05, center.dy + miniR * 0.72),
        AppPalette.electricCyan,
      ),
    ];

    for (final (pos, color) in clusters) {
      final path = _hexPath(pos, miniR * 0.88);
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(
        path,
        Paint()
          ..color = AppPalette.softWhite.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
  }

  static Path _hexPath(Offset center, double radius) {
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
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
