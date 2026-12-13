import '../../board/hex_board.dart';
import '../../contracts/i_game_rules.dart';
import '../../engine/game_status.dart';
import '../../engine/rule_resolution.dart';
import '../../geometry/hex_coord.dart';
import '../../pieces/piece_id.dart';
import '../../pieces/poly_hex_piece.dart';
import 'fit_move.dart';
import 'fit_state.dart';

/// Hexa Fit rules: exact-fit placement, 60° rotation, free removal, and full-cover victory.
final class FitRules implements IGameRules<PieceId, FitMove, FitState> {
  const FitRules();

  @override
  bool isValid(HexBoard<PieceId> board, FitMove move, FitState state) {
    return switch (move.action) {
      FitMoveAction.place => _canPlace(board, move, state),
      FitMoveAction.remove => _canRemove(board, move, state),
      FitMoveAction.rotate => _canRotate(move, state),
    };
  }

  @override
  FitState apply(HexBoard<PieceId> board, FitMove move, FitState state) {
    if (!isValid(board, move, state)) {
      throw StateError(
        'Cannot apply invalid Hexa Fit move (${move.action.name}) for ${move.pieceId}.',
      );
    }

    final nextElapsed = _resolveElapsed(state.elapsedSeconds, move.elapsedSeconds);

    return switch (move.action) {
      FitMoveAction.place => _applyPlace(board, move, state, nextElapsed),
      FitMoveAction.remove => _applyRemove(board, move, state, nextElapsed),
      FitMoveAction.rotate => _applyRotate(move, state, nextElapsed),
    };
  }

  @override
  RuleResolution<FitState> resolve(HexBoard<PieceId> board, FitState state) {
    final complete = _isBoardComplete(board);
    return RuleResolution<FitState>(
      nextState: state,
      events: const [],
      clearedCount: complete ? board.cellCount : 0,
    );
  }

  @override
  GameStatus evaluateEnd(HexBoard<PieceId> board, FitState state) {
    return _isBoardComplete(board) ? GameStatus.won : GameStatus.playing;
  }

  bool _canPlace(HexBoard<PieceId> board, FitMove move, FitState state) {
    final target = move.target;
    if (target == null) {
      return false;
    }
    final piece = _findRemaining(state.remainingPieces, move.pieceId);
    if (piece == null) {
      return false;
    }
    return _fitsOnBoard(board, piece, target);
  }

  bool _canRemove(HexBoard<PieceId> board, FitMove move, FitState state) {
    if (!state.placedPieces.containsKey(move.pieceId)) {
      return false;
    }
    for (final coord in board.shape.coordinates) {
      if (board.getContent(coord) == move.pieceId) {
        return true;
      }
    }
    return false;
  }

  bool _canRotate(FitMove move, FitState state) {
    if (move.rotationSteps % 6 == 0) {
      return false;
    }
    return _findRemaining(state.remainingPieces, move.pieceId) != null;
  }

  FitState _applyPlace(
    HexBoard<PieceId> board,
    FitMove move,
    FitState state,
    int elapsedSeconds,
  ) {
    final piece = _findRemaining(state.remainingPieces, move.pieceId)!;
    final target = move.target!;
    for (final coord in piece.occupiedCoords(target)) {
      board.setContent(coord, piece.id);
    }

    final nextRemaining = [
      for (final candidate in state.remainingPieces)
        if (candidate.id != piece.id) candidate,
    ];
    final nextPlaced = Map<PieceId, PolyHexPiece>.of(state.placedPieces)
      ..[piece.id] = piece;

    return state.copyWith(
      moveCount: state.moveCount + 1,
      elapsedSeconds: elapsedSeconds,
      remainingPieces: nextRemaining,
      placedPieces: nextPlaced,
    );
  }

  FitState _applyRemove(
    HexBoard<PieceId> board,
    FitMove move,
    FitState state,
    int elapsedSeconds,
  ) {
    final piece = state.placedPieces[move.pieceId]!;
    for (final coord in board.shape.coordinates) {
      if (board.getContent(coord) == move.pieceId) {
        board.setContent(coord, null);
      }
    }

    final nextPlaced = Map<PieceId, PolyHexPiece>.of(state.placedPieces)
      ..remove(move.pieceId);
    final nextRemaining = [...state.remainingPieces, piece];

    return state.copyWith(
      moveCount: state.moveCount + 1,
      elapsedSeconds: elapsedSeconds,
      remainingPieces: nextRemaining,
      placedPieces: nextPlaced,
    );
  }

  FitState _applyRotate(
    FitMove move,
    FitState state,
    int elapsedSeconds,
  ) {
    final nextRemaining = [
      for (final piece in state.remainingPieces)
        piece.id == move.pieceId ? piece.rotate(move.rotationSteps) : piece,
    ];

    return state.copyWith(
      elapsedSeconds: elapsedSeconds,
      remainingPieces: nextRemaining,
    );
  }

  PolyHexPiece? _findRemaining(List<PolyHexPiece> pieces, PieceId pieceId) {
    for (final piece in pieces) {
      if (piece.id == pieceId) {
        return piece;
      }
    }
    return null;
  }

  bool _fitsOnBoard(
    HexBoard<PieceId> board,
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

  bool _isBoardComplete(HexBoard<PieceId> board) {
    for (final coord in board.shape.coordinates) {
      final cell = board.getCell(coord);
      if (cell == null || cell.isEmpty) {
        return false;
      }
    }
    return true;
  }

  int _resolveElapsed(int current, int? incoming) {
    if (incoming == null || incoming < current) {
      return current;
    }
    return incoming;
  }
}
