import '../../pieces/poly_hex_piece.dart';

/// Immutable game state for Hexa Lines (score, combo, streak, and 3-piece tray).
final class LinesState {
  LinesState({
    required this.score,
    required this.combo,
    required this.streak,
    required this.lastPlacedCells,
    required List<PolyHexPiece> tray,
  }) : tray = List<PolyHexPiece>.unmodifiable(tray);

  final int score;
  final int combo;
  final int streak;
  final int lastPlacedCells;
  final List<PolyHexPiece> tray;

  LinesState copyWith({
    int? score,
    int? combo,
    int? streak,
    int? lastPlacedCells,
    List<PolyHexPiece>? tray,
  }) {
    return LinesState(
      score: score ?? this.score,
      combo: combo ?? this.combo,
      streak: streak ?? this.streak,
      lastPlacedCells: lastPlacedCells ?? this.lastPlacedCells,
      tray: tray ?? this.tray,
    );
  }
}
