import '../../board/hex_board.dart';
import '../../contracts/i_game_rules.dart';
import '../../contracts/i_piece_source.dart';
import '../../engine/game_status.dart';
import '../../engine/rule_resolution.dart';
import '../../events/game_event.dart';
import '../../events/game_event_type.dart';
import '../../geometry/hex_axis.dart';
import '../../geometry/hex_coord.dart';
import '../../pieces/hex_color.dart';
import '../../pieces/piece_id.dart';
import '../../pieces/poly_hex_piece.dart';
import 'lines_state.dart';
import 'place_piece_move.dart';

/// Hexa Lines rules: 3-axis full-line clearing, combo/streak tracking, no undo.
final class LinesRules
    implements IGameRules<HexColor, PlacePieceMove, LinesState> {
  LinesRules({required IPieceSource<PolyHexPiece> pieceSource})
      : _pieceSource = pieceSource;

  final IPieceSource<PolyHexPiece> _pieceSource;

  @override
  bool isValid(
    HexBoard<HexColor> board,
    PlacePieceMove move,
    LinesState state,
  ) {
    final piece = _findTrayPiece(state.tray, move.pieceId);
    if (piece == null) {
      return false;
    }
    return _canPlaceAt(board, piece, move.target);
  }

  @override
  LinesState apply(
    HexBoard<HexColor> board,
    PlacePieceMove move,
    LinesState state,
  ) {
    final piece = _findTrayPiece(state.tray, move.pieceId);
    if (piece == null || !_canPlaceAt(board, piece, move.target)) {
      throw StateError('Cannot apply invalid move for ${move.pieceId}.');
    }

    for (final coord in piece.occupiedCoords(move.target)) {
      board.setContent(coord, piece.color);
    }

    final remainingTray = [
      for (final candidate in state.tray)
        if (candidate.id != move.pieceId) candidate,
    ];
    final nextTray =
        remainingTray.isEmpty ? _pieceSource.nextBatch() : remainingTray;

    return state.copyWith(
      tray: nextTray,
      combo: 0,
      lastPlacedCells: piece.cellCount,
    );
  }

  @override
  RuleResolution<LinesState> resolve(
    HexBoard<HexColor> board,
    LinesState state,
  ) {
    final checkedAxes = <(HexAxis, int)>{};
    final cellsToClear = <HexCoord>{};
    var completedLines = 0;

    // Collect all full lines across all 3 axes before clearing any cell so
    // intersecting multi-axis completions all register in the same turn.
    for (final coord in board.shape.coordinates) {
      for (final axis in HexAxis.values) {
        final key = (axis, _axisValue(coord, axis));
        if (!checkedAxes.add(key)) {
          continue;
        }
        final line = board.getAxisLine(coord, axis);
        final isFull = line.every(
          (cellCoord) => !(board.getCell(cellCoord)?.isEmpty ?? true),
        );
        if (isFull) {
          completedLines++;
          cellsToClear.addAll(line);
        }
      }
    }

    for (final coord in cellsToClear) {
      board.setContent(coord, null);
    }

    final nextStreak = completedLines > 0 ? state.streak + 1 : 0;
    final nextState = state.copyWith(
      combo: completedLines,
      streak: nextStreak,
    );
    final events = completedLines > 0
        ? [
            GameEvent(
              type: GameEventType.lineCleared,
              details: {
                'lines': completedLines,
                'clearedCells': cellsToClear.length,
                'streak': nextStreak,
              },
            ),
          ]
        : const <GameEvent>[];

    return RuleResolution<LinesState>(
      nextState: nextState,
      events: events,
      clearedCount: completedLines,
    );
  }

  @override
  GameStatus evaluateEnd(HexBoard<HexColor> board, LinesState state) {
    for (final piece in state.tray) {
      for (final origin in board.shape.coordinates) {
        if (_canPlaceAt(board, piece, origin)) {
          return GameStatus.playing;
        }
      }
    }
    return GameStatus.lost;
  }

  PolyHexPiece? _findTrayPiece(List<PolyHexPiece> tray, PieceId pieceId) {
    for (final piece in tray) {
      if (piece.id == pieceId) {
        return piece;
      }
    }
    return null;
  }

  bool _canPlaceAt(
    HexBoard<HexColor> board,
    PolyHexPiece piece,
    HexCoord origin,
  ) {
    for (final coord in piece.occupiedCoords(origin)) {
      if (!board.contains(coord)) {
        return false;
      }
      final cell = board.getCell(coord);
      if (cell == null || !cell.isEmpty) {
        return false;
      }
    }
    return true;
  }

  int _axisValue(HexCoord coord, HexAxis axis) => switch (axis) {
        HexAxis.q => coord.q,
        HexAxis.r => coord.r,
        HexAxis.s => coord.s,
      };
}
