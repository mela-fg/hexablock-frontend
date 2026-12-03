import '../board/hex_board.dart';
import '../engine/game_status.dart';
import '../engine/rule_resolution.dart';

/// Strategy contract encapsulating a game variant's validation, mutation,
/// resolution, and end-state evaluation rules.
abstract interface class IGameRules<TCell, TMove, TState extends Object> {
  bool isValid(HexBoard<TCell> board, TMove move, TState state);
  TState apply(HexBoard<TCell> board, TMove move, TState state);
  RuleResolution<TState> resolve(HexBoard<TCell> board, TState state);
  GameStatus evaluateEnd(HexBoard<TCell> board, TState state);
}
