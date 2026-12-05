import 'package:flutter/material.dart';

import '../../domain/geometry/board_shape.dart';
import '../../domain/pieces/hex_color.dart';
import '../../domain/pieces/poly_hex_piece.dart';
import 'hex_layout_math.dart';

/// Maps a domain [HexColor] into a Material display color.
Color hexColorToMaterial(HexColor color) => switch (color) {
      HexColor.red => const Color(0xFFE53935),
      HexColor.blue => const Color(0xFF1E88E5),
      HexColor.green => const Color(0xFF43A047),
      HexColor.amber => const Color(0xFFFB8C00),
      HexColor.purple => const Color(0xFF8E24AA),
      HexColor.teal => const Color(0xFF00897B),
    };

/// Compact preview widget rendering a tray [PolyHexPiece] using [HexLayoutMath].
final class PiecePreviewWidget extends StatelessWidget {
  const PiecePreviewWidget({
    super.key,
    required this.piece,
    this.selected = false,
    this.onTap,
  });

  final PolyHexPiece piece;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BoardShape(piece.offsets);
    final fillColor = hexColorToMaterial(piece.color);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 88,
        height: 88,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? fillColor.withValues(alpha: 0.16) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? fillColor : Colors.grey.shade300,
            width: selected ? 2.5 : 1.2,
          ),
        ),
        child: CustomPaint(
          painter: _PiecePainter(shape: shape, fillColor: fillColor),
        ),
      ),
    );
  }
}

final class _PiecePainter extends CustomPainter {
  _PiecePainter({required this.shape, required this.fillColor});

  final BoardShape shape;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    final hexSize = HexLayoutMath.fitHexSize(shape, size, padding: 4)
        .clamp(6.0, 14.0);
    final origin = HexLayoutMath.boardOrigin(shape, size, hexSize);
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final coord in shape.coordinates) {
      final center = HexLayoutMath.axialToPixel(coord, hexSize, origin);
      final path = HexLayoutMath.hexPath(center, hexSize * 0.9);
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PiecePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.shape != shape;
}
