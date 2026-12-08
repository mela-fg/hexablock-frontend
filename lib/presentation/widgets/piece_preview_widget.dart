import 'package:flutter/material.dart';

import '../../domain/geometry/board_shape.dart';
import '../../domain/pieces/hex_color.dart';
import '../../domain/pieces/poly_hex_piece.dart';
import '../theme/app_theme.dart';
import 'hex_layout_math.dart';

/// Maps a domain [HexColor] into the Synthwave Neon Arcade palette.
Color hexColorToMaterial(HexColor color) => switch (color) {
      HexColor.red => AppPalette.hotPink,
      HexColor.blue => AppPalette.arcadeBlue,
      HexColor.green => AppPalette.neonMint,
      HexColor.amber => AppPalette.neonYellow,
      HexColor.purple => AppPalette.laserPurple,
      HexColor.teal => AppPalette.electricCyan,
    };

/// Compact preview widget rendering a tray [PolyHexPiece] using [HexLayoutMath].
final class PiecePreviewWidget extends StatelessWidget {
  const PiecePreviewWidget({
    super.key,
    required this.piece,
    this.selected = false,
    this.dimmed = false,
    this.onTap,
  });

  final PolyHexPiece piece;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BoardShape(piece.offsets);
    final fillColor = hexColorToMaterial(piece.color);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: dimmed ? 0.25 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 88,
          height: 88,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: selected
                ? fillColor.withValues(alpha: 0.18)
                : AppPalette.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? fillColor
                  : AppPalette.laserPurple.withValues(alpha: 0.45),
              width: selected ? 2.2 : 1.2,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: fillColor.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : const [],
          ),
          child: CustomPaint(
            painter: _PiecePainter(shape: shape, fillColor: fillColor),
          ),
        ),
      ),
    );
  }
}

/// Transparent floating drag feedback showing the glowing polyhex under drag.
final class PieceDragFeedback extends StatelessWidget {
  const PieceDragFeedback({
    super.key,
    required this.piece,
    this.size = 104,
  });

  final PolyHexPiece piece;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shape = BoardShape(piece.offsets);
    final fillColor = hexColorToMaterial(piece.color);

    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PiecePainter(
            shape: shape,
            fillColor: fillColor.withValues(alpha: 0.92),
            glow: true,
            maxHexSize: 18.0,
          ),
        ),
      ),
    );
  }
}

final class _PiecePainter extends CustomPainter {
  _PiecePainter({
    required this.shape,
    required this.fillColor,
    this.glow = false,
    this.maxHexSize = 14.0,
  });

  final BoardShape shape;
  final Color fillColor;
  final bool glow;
  final double maxHexSize;

  @override
  void paint(Canvas canvas, Size size) {
    final hexSize = HexLayoutMath.fitHexSize(shape, size, padding: 4)
        .clamp(6.0, maxHexSize);
    final origin = HexLayoutMath.boardOrigin(shape, size, hexSize);
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = AppPalette.softWhite.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final glowPaint = glow
        ? (Paint()
          ..color = fillColor.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4))
        : null;

    for (final coord in shape.coordinates) {
      final center = HexLayoutMath.axialToPixel(coord, hexSize, origin);
      final path = HexLayoutMath.hexPath(center, hexSize * 0.9);
      if (glowPaint != null) {
        canvas.drawPath(path, glowPaint);
      }
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PiecePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.shape != shape ||
      oldDelegate.glow != glow ||
      oldDelegate.maxHexSize != maxHexSize;
}
