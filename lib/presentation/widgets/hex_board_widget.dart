import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/board/cell.dart';
import '../../domain/board/hex_board.dart';
import '../../domain/geometry/hex_coord.dart';
import '../../domain/geometry/hex_direction.dart';
import '../../domain/geometry/hex_geometry.dart';
import '../theme/app_theme.dart';
import 'hex_layout_math.dart';

/// Visual styling descriptor returned by each variant for a single cell.
final class HexCellVisual {
  const HexCellVisual({
    required this.fillColor,
    required this.borderColor,
    this.label,
    this.textColor = AppPalette.softWhite,
    this.glowColor,
    this.stackColors,
  });

  final Color fillColor;
  final Color borderColor;
  final String? label;
  final Color textColor;
  final Color? glowColor;

  /// Optional ordered bottom-to-top slice colors rendered as a layered hex stack.
  final List<Color>? stackColors;
}

/// Variant-agnostic ghost placement overlay rendered over [HexBoardWidget].
final class HexGhostPreview {
  const HexGhostPreview({
    required this.cells,
    required this.isValid,
    required this.color,
  });

  final Set<HexCoord> cells;
  final bool isValid;
  final Color color;
}

/// Signature mapping a typed [Cell] into its visual presentation.
typedef HexCellBuilder<TCell> = HexCellVisual Function(Cell<TCell> cell);

/// Shared hexagonal board renderer and gesture surface reused by all 4 variants,
/// including generic slide, pop-in, merge shockwave, and clear-burst animations.
final class HexBoardWidget<TCell> extends StatefulWidget {
  const HexBoardWidget({
    super.key,
    required this.board,
    required this.cellBuilder,
    this.ghostPreview,
    this.animationRevision = 0,
    this.slideDirection,
    this.onCellTap,
    this.onSwipeDirection,
  });

  final HexBoard<TCell> board;
  final HexCellBuilder<TCell> cellBuilder;
  final HexGhostPreview? ghostPreview;
  final int animationRevision;
  final HexDirection? slideDirection;
  final ValueChanged<HexCoord>? onCellTap;
  final ValueChanged<HexDirection>? onSwipeDirection;

  @override
  State<HexBoardWidget<TCell>> createState() => _HexBoardWidgetState<TCell>();
}

class _HexBoardWidgetState<TCell> extends State<HexBoardWidget<TCell>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  Offset? _panStart;
  Offset? _panCurrent;

  Map<HexCoord, TCell?> _prevContents = {};
  Map<HexCoord, Color> _prevFillColors = {};

  Set<HexCoord> _appearedCoords = const {};
  Set<HexCoord> _changedCoords = const {};
  Map<HexCoord, Color> _clearedColors = const {};
  Map<HexCoord, HexCoord> _slideFrom = const {};

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _captureSnapshot();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant HexBoardWidget<TCell> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationRevision != oldWidget.animationRevision) {
      _computeTransitionDiffs();
      _captureSnapshot();
      if (_appearedCoords.isNotEmpty ||
          _changedCoords.isNotEmpty ||
          _clearedColors.isNotEmpty ||
          _slideFrom.isNotEmpty) {
        _animController.forward(from: 0.0);
      }
    }
  }

  void _captureSnapshot() {
    final nextContents = <HexCoord, TCell?>{};
    final nextFills = <HexCoord, Color>{};
    for (final coord in widget.board.shape.coordinates) {
      final cell = widget.board.getCell(coord);
      if (cell == null) continue;
      nextContents[coord] = cell.content;
      if (cell.content != null) {
        nextFills[coord] = widget.cellBuilder(cell).fillColor;
      }
    }
    _prevContents = nextContents;
    _prevFillColors = nextFills;
  }

  void _computeTransitionDiffs() {
    final appeared = <HexCoord>{};
    final changed = <HexCoord>{};
    final cleared = <HexCoord, Color>{};

    for (final coord in widget.board.shape.coordinates) {
      final prev = _prevContents[coord];
      final curr = widget.board.getCell(coord)?.content;
      if (prev == null && curr != null) {
        appeared.add(coord);
      } else if (prev != null && curr == null) {
        cleared[coord] =
            _prevFillColors[coord] ?? AppPalette.electricCyan;
      } else if (prev != null && curr != null && prev != curr) {
        changed.add(coord);
      }
    }

    final slideMap = <HexCoord, HexCoord>{};
    final dir = widget.slideDirection;
    if (dir != null) {
      final reverseDir = _oppositeDirection(dir);
      for (final edgeCoord in widget.board.shape.coordinates) {
        // Start from each boundary cell in the slide direction and trace backwards.
        if (widget.board.shape.contains(HexGeometry.step(edgeCoord, dir))) {
          continue;
        }
        final ray = <HexCoord>[];
        var cursor = edgeCoord;
        while (widget.board.shape.contains(cursor)) {
          ray.add(cursor);
          cursor = HexGeometry.step(cursor, reverseDir);
        }

        final oldOccupied = [
          for (final c in ray)
            if (_prevContents[c] != null) c,
        ];
        final newOccupied = [
          for (final c in ray)
            if (widget.board.getContent(c) != null) c,
        ];

        final count = math.min(oldOccupied.length, newOccupied.length);
        for (var i = 0; i < count; i++) {
          if (oldOccupied[i] != newOccupied[i]) {
            slideMap[newOccupied[i]] = oldOccupied[i];
          }
        }
      }
    }

    _appearedCoords = appeared;
    _changedCoords = changed;
    _clearedColors = cleared;
    _slideFrom = slideMap;
  }

  static HexDirection _oppositeDirection(HexDirection dir) => switch (dir) {
        HexDirection.e => HexDirection.w,
        HexDirection.se => HexDirection.nw,
        HexDirection.sw => HexDirection.ne,
        HexDirection.w => HexDirection.e,
        HexDirection.nw => HexDirection.se,
        HexDirection.ne => HexDirection.sw,
      };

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
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, _) => CustomPaint(
                size: size,
                painter: _HexBoardPainter<TCell>(
                  board: widget.board,
                  cellBuilder: widget.cellBuilder,
                  ghostPreview: widget.ghostPreview,
                  animationProgress: _animController.value,
                  hasSlide: widget.slideDirection != null,
                  appearedCoords: _appearedCoords,
                  changedCoords: _changedCoords,
                  clearedColors: _clearedColors,
                  slideFrom: _slideFrom,
                ),
              ),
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
    required this.animationProgress,
    required this.hasSlide,
    required this.appearedCoords,
    required this.changedCoords,
    required this.clearedColors,
    required this.slideFrom,
    this.ghostPreview,
  });

  final HexBoard<TCell> board;
  final HexCellBuilder<TCell> cellBuilder;
  final HexGhostPreview? ghostPreview;
  final double animationProgress;
  final bool hasSlide;
  final Set<HexCoord> appearedCoords;
  final Set<HexCoord> changedCoords;
  final Map<HexCoord, Color> clearedColors;
  final Map<HexCoord, HexCoord> slideFrom;

  @override
  void paint(Canvas canvas, Size size) {
    final hexSize = HexLayoutMath.fitHexSize(board.shape, size);
    final origin = HexLayoutMath.boardOrigin(board.shape, size, hexSize);
    final drawRadius = hexSize * 0.92;
    final animating = animationProgress < 0.999;

    // Pass 1: Draw all base socket cells (empty sockets underneath sliding tiles).
    for (final coord in board.shape.coordinates) {
      final cell = board.getCell(coord);
      if (cell == null) continue;
      final center = HexLayoutMath.axialToPixel(coord, hexSize, origin);

      if (cell.content == null || animating) {
        final emptyVisual = cell.content == null
            ? cellBuilder(cell)
            : const HexCellVisual(
                fillColor: AppPalette.emptyHexFill,
                borderColor: AppPalette.emptyHexBorder,
              );
        final path = HexLayoutMath.hexPath(center, drawRadius);
        canvas.drawPath(
          path,
          Paint()
            ..color = emptyVisual.fillColor
            ..style = PaintingStyle.fill,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = emptyVisual.borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }

    // Pass 2: Draw clear-burst rings & radial sparks for cleared cells.
    if (animating && clearedColors.isNotEmpty) {
      _paintClearedBursts(canvas, hexSize, origin, drawRadius);
    }

    // Pass 3: Draw occupied cells with slide/pop interpolation and faceted gloss.
    for (final coord in board.shape.coordinates) {
      final cell = board.getCell(coord);
      if (cell == null || cell.content == null) continue;

      final visual = cellBuilder(cell);
      final destCenter = HexLayoutMath.axialToPixel(coord, hexSize, origin);
      var drawCenter = destCenter;
      var scale = 1.0;

      if (animating) {
        final sourceCoord = slideFrom[coord];
        if (sourceCoord != null) {
          final startCenter =
              HexLayoutMath.axialToPixel(sourceCoord, hexSize, origin);
          final slideT = Curves.easeOutCubic.transform(
            (animationProgress * 1.15).clamp(0.0, 1.0),
          );
          drawCenter = Offset.lerp(startCenter, destCenter, slideT) ?? destCenter;
        }

        if (changedCoords.contains(coord)) {
          scale = 1.0 + 0.16 * math.sin(animationProgress * math.pi);
        } else if (appearedCoords.contains(coord) && sourceCoord == null) {
          if (hasSlide) {
            final delayedT =
                ((animationProgress - 0.42) / 0.58).clamp(0.0, 1.0);
            if (delayedT <= 0) {
              continue;
            }
            scale = Curves.easeOutBack.transform(delayedT);
          } else {
            scale = 0.62 +
                0.38 * Curves.easeOutBack.transform(animationProgress);
          }
        }
      }

      _paintOccupiedCell(
        canvas: canvas,
        center: drawCenter,
        radius: (drawRadius * scale).clamp(4.0, drawRadius * 1.25),
        visual: visual,
      );

      if (animating && changedCoords.contains(coord)) {
        _paintMergeShockwave(canvas, drawCenter, drawRadius, visual.fillColor);
      }
    }

    // Pass 4: Draw variant-agnostic ghost placement preview.
    final preview = ghostPreview;
    if (preview != null) {
      _paintGhostPreview(canvas, hexSize, origin, drawRadius, preview);
    }
  }

  void _paintClearedBursts(
    Canvas canvas,
    double hexSize,
    Offset origin,
    double drawRadius,
  ) {
    final t = Curves.easeOutCubic.transform(animationProgress);
    final fade = (1.0 - animationProgress).clamp(0.0, 1.0);

    clearedColors.forEach((coord, baseColor) {
      final center = HexLayoutMath.axialToPixel(coord, hexSize, origin);
      final ringPath =
          HexLayoutMath.hexPath(center, drawRadius * (0.9 + t * 0.45));

      canvas.drawPath(
        ringPath,
        Paint()
          ..color = baseColor.withValues(alpha: fade * 0.42)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        ringPath,
        Paint()
          ..color = AppPalette.softWhite.withValues(alpha: fade * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      // Six crisp neon sparks radiating from each vertex.
      final sparkPaint = Paint()
        ..color = AppPalette.neonYellow.withValues(alpha: fade * 0.9);
      for (var i = 0; i < 6; i++) {
        final angle = (60 * i - 30) * math.pi / 180;
        final dist = drawRadius * (0.65 + t * 0.85);
        final sparkCenter = Offset(
          center.dx + dist * math.cos(angle),
          center.dy + dist * math.sin(angle),
        );
        canvas.drawCircle(sparkCenter, (drawRadius * 0.1).clamp(1.8, 3.6), sparkPaint);
      }
    });
  }

  void _paintMergeShockwave(
    Canvas canvas,
    Offset center,
    double drawRadius,
    Color baseColor,
  ) {
    final fade = (1.0 - animationProgress).clamp(0.0, 1.0);
    final waveRadius = drawRadius * (1.0 + animationProgress * 0.38);
    final wavePath = HexLayoutMath.hexPath(center, waveRadius);
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = AppPalette.electricCyan.withValues(alpha: fade * 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = baseColor.withValues(alpha: fade * 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  void _paintOccupiedCell({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required HexCellVisual visual,
  }) {
    final path = HexLayoutMath.hexPath(center, radius);

    if (visual.glowColor != null) {
      final glowPaint = Paint()
        ..color = visual.glowColor!.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
      canvas.drawPath(path, glowPaint);
    }

    final stackColors = visual.stackColors;
    if (visual.glowColor != null && stackColors == null) {
      // Glossy faceted arcade gem fill + subtle inner bevel rim.
      final bounds = Rect.fromCircle(center: center, radius: radius);
      final topTint =
          Color.lerp(visual.fillColor, AppPalette.softWhite, 0.22) ??
              visual.fillColor;
      final bottomShade =
          Color.lerp(visual.fillColor, AppPalette.deepNavy, 0.22) ??
              visual.fillColor;
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [topTint, visual.fillColor, bottomShade],
          ).createShader(bounds),
      );
      canvas.drawPath(
        HexLayoutMath.hexPath(center, radius * 0.76),
        Paint()
          ..color = AppPalette.softWhite.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..color = visual.fillColor
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = visual.borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = visual.glowColor != null ? 1.8 : 1.5,
    );

    var labelCenter = center;
    if (stackColors != null && stackColors.isNotEmpty) {
      final visibleCount = stackColors.length.clamp(1, 7);
      final startIndex = stackColors.length - visibleCount;
      final stepY = (radius * 0.12).clamp(2.0, 4.5);
      final sliceRadius = radius * 0.78;
      final baseY = center.dy + (visibleCount - 1) * stepY * 0.45;
      final sliceBorder = Paint()
        ..color = AppPalette.deepNavy.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;

      for (var i = 0; i < visibleCount; i++) {
        final sliceCenter = Offset(center.dx, baseY - i * stepY);
        final slicePath = HexLayoutMath.hexPath(sliceCenter, sliceRadius);
        final sliceFill = Paint()
          ..color = stackColors[startIndex + i]
          ..style = PaintingStyle.fill;
        canvas.drawPath(slicePath, sliceFill);
        canvas.drawPath(slicePath, sliceBorder);
        labelCenter = sliceCenter;
      }
    }

    final label = visual.label;
    if (label != null && label.isNotEmpty) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: visual.textColor,
            fontWeight: FontWeight.bold,
            fontSize: (radius * 0.56).clamp(10, 22),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        labelCenter - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  void _paintGhostPreview(
    Canvas canvas,
    double hexSize,
    Offset origin,
    double drawRadius,
    HexGhostPreview preview,
  ) {
    final fillColor = preview.isValid
        ? preview.color.withValues(alpha: 0.45)
        : AppPalette.invalidGhost.withValues(alpha: 0.35);
    final strokeColor = preview.isValid
        ? AppPalette.electricCyan
        : AppPalette.invalidGhost;
    final ghostFill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final ghostBorder = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = preview.isValid ? 2.4 : 2.2;

    for (final coord in preview.cells) {
      if (!board.contains(coord)) continue;
      final center = HexLayoutMath.axialToPixel(coord, hexSize, origin);
      final path = HexLayoutMath.hexPath(center, drawRadius);
      canvas.drawPath(path, ghostFill);
      canvas.drawPath(path, ghostBorder);

      if (preview.isValid) {
        final innerPath = HexLayoutMath.hexPath(center, drawRadius * 0.52);
        final innerPaint = Paint()
          ..color = AppPalette.softWhite.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        canvas.drawPath(innerPath, innerPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HexBoardPainter<TCell> oldDelegate) => true;
}
