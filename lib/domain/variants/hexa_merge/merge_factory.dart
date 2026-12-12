import '../../board/hex_board.dart';
import '../../commands/undo_policies.dart';
import '../../contracts/i_game_factory.dart';
import '../../contracts/i_game_rules.dart';
import '../../contracts/i_piece_source.dart';
import '../../contracts/i_progress_model.dart';
import '../../contracts/i_random_seeded.dart';
import '../../contracts/i_scoring_policy.dart';
import '../../contracts/i_undo_policy.dart';
import '../../engine/seeded_random.dart';
import '../../geometry/board_shape.dart';
import '../../levels/level_definition.dart';
import 'merge_piece_source.dart';
import 'merge_progress_model.dart';
import 'merge_rules.dart';
import 'merge_scoring_policy.dart';
import 'merge_state.dart';
import 'merge_tile.dart';
import 'slide_move.dart';

/// Abstract Factory instantiating Hexa Merge on the shared generic engine.
final class MergeFactory
    implements IGameFactory<MergeTile, SlideMove, MergeState, MergeTile> {
  const MergeFactory({
    this.boardRadius = 2,
    this.targetValue = 2048,
    this.seed = 0,
    this.initialTileCount = 2,
  });

  final int boardRadius;
  final int targetValue;
  final int seed;
  final int initialTileCount;

  @override
  HexBoard<MergeTile> createBoard({
    LevelDefinition<MergeTile>? level,
    IRandomSeeded? rng,
  }) {
    final board = HexBoard<MergeTile>.empty(
      level?.shape ?? BoardShape.hexagon(boardRadius),
    );
    final activeRng = rng ?? SeededRandom(seed);
    final source = MergePieceSource(rng: activeRng);
    final sortedCoords = board.shape.coordinates.toList()
      ..sort((a, b) {
        final byQ = a.q.compareTo(b.q);
        return byQ != 0 ? byQ : a.r.compareTo(b.r);
      });

    for (var i = 0; i < initialTileCount && sortedCoords.isNotEmpty; i++) {
      final pickIndex = activeRng.nextInt(sortedCoords.length);
      final coord = sortedCoords.removeAt(pickIndex);
      board.setContent(coord, source.nextBatch().first);
    }
    return board;
  }

  @override
  IPieceSource<MergeTile> createPieceSource({
    LevelDefinition<MergeTile>? level,
    IRandomSeeded? rng,
  }) {
    return MergePieceSource(rng: rng ?? SeededRandom(seed));
  }

  @override
  IGameRules<MergeTile, SlideMove, MergeState> createRules(
    IPieceSource<MergeTile> source,
  ) {
    return MergeRules(pieceSource: source);
  }

  @override
  IScoringPolicy<MergeState> createScoringPolicy() => const MergeScoringPolicy();

  @override
  IProgressModel<MergeState> createProgressModel() => const MergeProgressModel();

  @override
  IUndoPolicy createUndoPolicy() => const SingleStepUndoPolicy();

  @override
  MergeState createInitialState({
    LevelDefinition<MergeTile>? level,
    IPieceSource<MergeTile>? source,
  }) {
    final activeSeed =
        source is MergePieceSource ? source.rng.seed : seed;
    return MergeState(
      score: 0,
      targetValue: targetValue,
      seed: activeSeed,
    );
  }
}
