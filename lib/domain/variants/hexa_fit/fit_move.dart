import '../../geometry/hex_coord.dart';
import '../../pieces/piece_id.dart';

/// Actions supported by Hexa Fit moves (`FR-018`, `FR-019`, `FR-020`).
enum FitMoveAction { place, remove, rotate }

/// Typed player move for Hexa Fit: placing, removing, or rotating a piece by 60° steps.
final class FitMove {
  const FitMove({
    required this.action,
    required this.pieceId,
    this.target,
    this.rotationSteps = 0,
    this.elapsedSeconds,
  });

  const FitMove.place({
    required PieceId pieceId,
    required HexCoord target,
    int? elapsedSeconds,
  }) : this(
          action: FitMoveAction.place,
          pieceId: pieceId,
          target: target,
          rotationSteps: 0,
          elapsedSeconds: elapsedSeconds,
        );

  const FitMove.remove({
    required PieceId pieceId,
    int? elapsedSeconds,
  }) : this(
          action: FitMoveAction.remove,
          pieceId: pieceId,
          target: null,
          rotationSteps: 0,
          elapsedSeconds: elapsedSeconds,
        );

  const FitMove.rotate({
    required PieceId pieceId,
    int rotationSteps = 1,
    int? elapsedSeconds,
  }) : this(
          action: FitMoveAction.rotate,
          pieceId: pieceId,
          target: null,
          rotationSteps: rotationSteps,
          elapsedSeconds: elapsedSeconds,
        );

  final FitMoveAction action;
  final PieceId pieceId;
  final HexCoord? target;
  final int rotationSteps;
  final int? elapsedSeconds;
}
