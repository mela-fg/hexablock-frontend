import '../../board/hex_board.dart';
import '../../commands/undo_policies.dart';
import '../../contracts/i_game_factory.dart';
import '../../contracts/i_game_rules.dart';
import '../../contracts/i_piece_source.dart';
import '../../contracts/i_progress_model.dart';
import '../../contracts/i_random_seeded.dart';
import '../../contracts/i_scoring_policy.dart';
import '../../contracts/i_undo_policy.dart';
import '../../geometry/board_shape.dart';
import '../../levels/level_definition.dart';
import '../../pieces/hex_color.dart';
import '../../pieces/poly_hex_piece.dart';
import 'lines_piece_source.dart';
import 'lines_progress_model.dart';
import 'lines_rules.dart';
import 'lines_scoring_policy.dart';
import 'lines_state.dart';
import 'place_piece_move.dart';

/// Abstract Factory instantiating the Hexa Lines variant on the shared engine.
final class LinesFactory
    implements
        IGameFactory<HexColor, PlacePieceMove, LinesState, PolyHexPiece> {
  const LinesFactory({this.boardRadius = 4});

  final int boardRadius;

  @override
  HexBoard<HexColor> createBoard({
    LevelDefinition<PolyHexPiece>? level,
    IRandomSeeded? rng,
  }) {
    return HexBoard<HexColor>.empty(
      level?.shape ?? BoardShape.hexagon(boardRadius),
    );
  }

  @override
  IPieceSource<PolyHexPiece> createPieceSource({
    LevelDefinition<PolyHexPiece>? level,
    IRandomSeeded? rng,
  }) {
    return LinesPieceSource(rng: rng);
  }

  @override
  IGameRules<HexColor, PlacePieceMove, LinesState> createRules(
    IPieceSource<PolyHexPiece> source,
  ) {
    return LinesRules(pieceSource: source);
  }

  @override
  IScoringPolicy<LinesState> createScoringPolicy() => const LinesScoringPolicy();

  @override
  IProgressModel<LinesState> createProgressModel() => const LinesProgressModel();

  @override
  IUndoPolicy createUndoPolicy() => const NoUndoPolicy();

  @override
  LinesState createInitialState({
    LevelDefinition<PolyHexPiece>? level,
    IPieceSource<PolyHexPiece>? source,
  }) {
    final activeSource = source ?? createPieceSource(level: level);
    return LinesState(
      score: 0,
      combo: 0,
      streak: 0,
      lastPlacedCells: 0,
      tray: activeSource.nextBatch(),
    );
  }
}
