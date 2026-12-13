import 'package:flutter/material.dart';

import '../../domain/variants/hexa_sort/color_stack.dart';
import '../theme/app_theme.dart';
import 'hex_layout_math.dart';
import 'piece_preview_widget.dart';

/// Compact Synthwave preview card rendering a tray [ColorStack] with layered
/// hexagonal slices and tile count badge (`FR-024`, `C-010`).
final class ColorStackPreviewWidget extends StatelessWidget {
  const ColorStackPreviewWidget({
    super.key,
    required this.stack,
    this.selected = false,
    this.dimmed = false,
    this.onTap,
  });

  final ColorStack stack;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = stack.topColor != null
        ? hexColorToMaterial(stack.topColor!)
        : AppPalette.electricCyan;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: dimmed ? 0.25 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 92,
          height: 92,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.18)
                : AppPalette.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? accent
                  : AppPalette.laserPurple.withValues(alpha: 0.45),
              width: selected ? 2.2 : 1.2,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : const [],
          ),
          child: CustomPaint(
            painter: _ColorStackPainter(stack: stack, glow: selected),
          ),
        ),
      ),
    );
  }
}

/// Floating drag feedback showing a glowing layered [ColorStack] under drag.
final class ColorStackDragFeedback extends StatelessWidget {
  const ColorStackDragFeedback({
    super.key,
    required this.stack,
    this.size = 96,
  });

  final ColorStack stack;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ColorStackPainter(stack: stack, glow: true),
        ),
      ),
    );
  }
}

final class _ColorStackPainter extends CustomPainter {
  _ColorStackPainter({
    required this.stack,
    this.glow = false,
  });

  final ColorStack stack;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (stack.isEmpty) {
      return;
    }

    final layers = stack.layers;
    final visibleCount = layers.length.clamp(1, 7);
    final startIndex = layers.length - visibleCount;
    final radius = (size.shortestSide * 0.31).clamp(12.0, 26.0);
    final stepY = (radius * 0.26).clamp(3.0, 6.0);
    final baseY = size.height * 0.56 + (visibleCount - 1) * stepY * 0.45;
    final centerX = size.width / 2;

    final borderPaint = Paint()
      ..color = AppPalette.deepNavy.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    var topCenter = Offset(centerX, baseY);
    for (var i = 0; i < visibleCount; i++) {
      final sliceColor = hexColorToMaterial(layers[startIndex + i]);
      final center = Offset(centerX, baseY - i * stepY);
      final path = HexLayoutMath.hexPath(center, radius);

      if (glow && i == visibleCount - 1) {
        final glowPaint = Paint()
          ..color = sliceColor.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawPath(path, glowPaint);
      }

      final fillPaint = Paint()
        ..color = sliceColor
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, borderPaint);
      topCenter = center;
    }

    final labelPainter = TextPainter(
      text: TextSpan(
        text: '${stack.length}',
        style: TextStyle(
          color: AppPalette.deepNavy,
          fontWeight: FontWeight.w900,
          fontSize: (radius * 0.62).clamp(11.0, 18.0),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    labelPainter.paint(
      canvas,
      topCenter - Offset(labelPainter.width / 2, labelPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ColorStackPainter oldDelegate) =>
      oldDelegate.stack != stack || oldDelegate.glow != glow;
}
