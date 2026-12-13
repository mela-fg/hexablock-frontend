import '../../contracts/i_timed.dart';
import '../../pieces/piece_id.dart';
import '../../pieces/poly_hex_piece.dart';

/// Immutable variant state for Hexa Fit (`FR-017`–`FR-023`, `ITimed`).
final class FitState implements ITimed {
  FitState({
    required this.levelId,
    required this.moveCount,
    required this.elapsedSeconds,
    required List<PolyHexPiece> remainingPieces,
    Map<PieceId, PolyHexPiece> placedPieces = const {},
    this.parMoves = 0,
    this.parSeconds = 60,
    this.starsEarned = 0,
    this.score = 0,
  })  : remainingPieces = List<PolyHexPiece>.unmodifiable(remainingPieces),
        placedPieces = Map<PieceId, PolyHexPiece>.unmodifiable(placedPieces);

  final String levelId;
  final int moveCount;

  @override
  final int elapsedSeconds;

  final List<PolyHexPiece> remainingPieces;
  final Map<PieceId, PolyHexPiece> placedPieces;
  final int parMoves;
  final int parSeconds;
  final int starsEarned;
  final int score;

  FitState copyWith({
    String? levelId,
    int? moveCount,
    int? elapsedSeconds,
    List<PolyHexPiece>? remainingPieces,
    Map<PieceId, PolyHexPiece>? placedPieces,
    int? parMoves,
    int? parSeconds,
    int? starsEarned,
    int? score,
  }) {
    return FitState(
      levelId: levelId ?? this.levelId,
      moveCount: moveCount ?? this.moveCount,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      remainingPieces: remainingPieces ?? this.remainingPieces,
      placedPieces: placedPieces ?? this.placedPieces,
      parMoves: parMoves ?? this.parMoves,
      parSeconds: parSeconds ?? this.parSeconds,
      starsEarned: starsEarned ?? this.starsEarned,
      score: score ?? this.score,
    );
  }
}
