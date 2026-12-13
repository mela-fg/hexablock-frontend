import '../board/hex_board.dart';
import '../levels/level_definition.dart';
import 'i_game_rules.dart';
import 'i_piece_source.dart';
import 'i_progress_model.dart';
import 'i_random_seeded.dart';
import 'i_scoring_policy.dart';
import 'i_undo_policy.dart';

/// Abstract Factory contract producing a coherent family of variant components.
abstract interface class IGameFactory<TCell, TMove, TState extends Object, TPiece> {
  HexBoard<TCell> createBoard({
    LevelDefinition<TPiece>? level,
    IRandomSeeded? rng,
  });

  IPieceSource<TPiece> createPieceSource({
    LevelDefinition<TPiece>? level,
    IRandomSeeded? rng,
  });

  IGameRules<TCell, TMove, TState> createRules(IPieceSource<TPiece> source);

  IScoringPolicy<TState> createScoringPolicy();

  IProgressModel<TState> createProgressModel();

  IUndoPolicy createUndoPolicy();

  TState createInitialState({
    LevelDefinition<TPiece>? level,
    IPieceSource<TPiece>? source,
  });
}
