
import '../board/hex_board.dart';
import 'game_status.dart';
import 'rule_resolution.dart';

/// Defines the rules of a specific game variant.
///
/// The generic engine depends on this abstraction
/// instead of concrete implementations.
abstract interface class IGameRules<
    TCell,
    TMove,
    TState extends Object> {

  /// Validates a move before applying it.
  bool isValid(
    HexBoard<TCell> board,
    TMove move,
    TState state,
  );

  /// Applies the move and returns the updated state.
  TState apply(
    HexBoard<TCell> board,
    TMove move,
    TState state,
  );

  /// Resolves effects triggered by the move.
  RuleResolution<TState> resolve(
  HexBoard<TCell> board,
  TState state,
);

  /// Evaluates the game's current status.
  GameStatus evaluateEnd(
    HexBoard<TCell> board,
    TState state,
  );
}
