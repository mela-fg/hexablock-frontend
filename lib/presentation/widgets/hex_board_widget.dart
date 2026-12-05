import 'package:flutter/material.dart';

import '../../domain/board/cell.dart';
import '../../domain/board/hex_board.dart';
import '../../domain/geometry/hex_coord.dart';
import '../../domain/geometry/hex_direction.dart';
import 'hex_layout_math.dart';

/// Visual styling descriptor returned by each variant for a single cell.
final class HexCellVisual {
  const HexCellVisual({
    required this.fillColor,
    required this.borderColor,
    this.label,
    this.textColor = Colors.white,
  });

  final Color fillColor;
  final Color borderColor;
  final String? label;
  final Color textColor;
}

/// Signature mapping a typed [Cell] into its visual presentation.
typedef HexCellBuilder<TCell> = HexCellVisual Function(Cell<TCell> cell);

/// Shared hexagonal board renderer and gesture surface reused by all 4 variants.
final class HexBoardWidget<TCell> extends StatefulWidget {
  const HexBoardWidget({
    super.key,
    required this.board,
    required this.cellBuilder,
    this.onCellTap,
    this.onSwipeDirection,
  });

  final HexBoard<TCell> board;
  final HexCellBuilder<TCell> cellBuilder;
  final ValueChanged<HexCoord>? onCellTap;
  final ValueChanged<HexDirection>? onSwipeDirection;

  @override
  State<HexBoardWidget<TCell>> createState() => _HexBoardWidgetState<TCell>();
}

class _HexBoardWidgetState<TCell> extends State<HexBoardWidget<TCell>> {
  Offset? _panStart;
  Offset? _panCurrent;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 320,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 320,
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: widget.onCellTap == null
              ? null
              : (details) {
                  final hit = HexLayoutMath.hitTest(
                    widget.board.shape,
                    size,
                    details.localPosition,
                  );
                  if (hit != null) {
                    widget.onCellTap!(hit);
                  }
                },
          onPanStart: widget.onSwipeDirection == null
              ? null
              : (details) {
                  _panStart = details.localPosition;
                  _panCurrent = details.localPosition;
                },
          onPanUpdate: widget.onSwipeDirection == null
              ? null
              : (details) {
                  _panCurrent = details.localPosition;
                },
          onPanEnd: widget.onSwipeDirection == null
              ? null
              : (_) {
                  if (_panStart != null && _panCurrent != null) {
                    final dir = HexLayoutMath.deltaToDirection(
                      _panCurrent! - _panStart!,
                    );
                    if (dir != null) {
                      widget.onSwipeDirection!(dir);
                    }
                  }
                  _panStart = null;
                  _panCurrent = null;
                },
          child: CustomPaint(
            size: size,
            painter: _HexBoardPainter<TCell>(
              board: widget.board,
              cellBuilder: widget.cellBuilder,
            ),
          ),
        );
      },
    );
  }
}

final class _HexBoardPainter<TCell> extends CustomPainter {
  _HexBoardPainter({
    required this.board,
    required this.cellBuilder,
  });

  final HexBoard<TCell> board;
  final HexCellBuilder<TCell> cellBuilder;

  @override
  void paint(Canvas canvas, Size size) {
    final hexSize = HexLayoutMath.fitHexSize(board.shape, size);
    final origin = HexLayoutMath.boardOrigin(board.shape, size, hexSize);
    final drawRadius = hexSize * 0.92;

    for (final coord in board.shape.coordinates) {
      final cell = board.getCell(coord);
      if (cell == null) continue;
      final visual = cellBuilder(cell);
      final center = HexLayoutMath.axialToPixel(coord, hexSize, origin);
      final path = HexLayoutMath.hexPath(center, drawRadius);

      final fillPaint = Paint()
        ..color = visual.fillColor
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = visual.borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, borderPaint);

      final label = visual.label;
      if (label != null && label.isNotEmpty) {
        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: visual.textColor,
              fontWeight: FontWeight.bold,
              fontSize: (drawRadius * 0.56).clamp(10, 22),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(
          canvas,
          center - Offset(painter.width / 2, painter.height / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HexBoardPainter<TCell> oldDelegate) => true;
}
