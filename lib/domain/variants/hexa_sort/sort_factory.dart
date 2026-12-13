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
import '../../levels/level_definition.dart';
import 'color_stack.dart';
import 'place_stack_move.dart';
import 'sort_level_catalog.dart';
import 'sort_piece_source.dart';
import 'sort_progress_model.dart';
import 'sort_rules.dart';
import 'sort_scoring_policy.dart';
import 'sort_state.dart';

/// Abstract Factory instantiating the Hexa Sort variant on the shared engine (`FR-024`–`FR-029`).
final class SortFactory
    implements IGameFactory<ColorStack, PlaceStackMove, SortState, ColorStack> {
  const SortFactory({
    this.clearThreshold = SortLevelCatalog.defaultClearThreshold,
  });

  final int clearThreshold;

  @override
  HexBoard<ColorStack> createBoard({
    LevelDefinition<ColorStack>? level,
    IRandomSeeded? rng,
  }) {
    final activeLevel = level ?? SortLevelCatalog.defaultLevel();
    final board = HexBoard<ColorStack>.empty(activeLevel.shape);
    for (final placement in SortLevelCatalog.initialBoardOf(activeLevel)) {
      if (board.contains(placement.coord)) {
        board.setContent(placement.coord, placement.toStack());
      }
    }
    return board;
  }

  @override
  IPieceSource<ColorStack> createPieceSource({
    LevelDefinition<ColorStack>? level,
    IRandomSeeded? rng,
  }) {
    final activeLevel = level ?? SortLevelCatalog.defaultLevel();
    final levelSeed = activeLevel.goals['seed'] as int?;
    final effectiveRng = rng ?? (levelSeed != null ? SeededRandom(levelSeed) : null);
    final maxStackHeight = (activeLevel.goals['maxStackHeight'] as int?) ?? 5;
    final maxColorsPerStack =
        (activeLevel.goals['maxColorsPerStack'] as int?) ?? 2;
    final finite = (activeLevel.goals['finiteSource'] as bool?) ?? false;

    return SortPieceSource(
      rng: effectiveRng,
      predefinedStacks: activeLevel.pieces,
      palette: SortLevelCatalog.colorsOf(activeLevel),
      maxStackHeight: maxStackHeight,
      maxColorsPerStack: maxColorsPerStack,
      finite: finite,
    );
  }

  @override
  IGameRules<ColorStack, PlaceStackMove, SortState> createRules(
    IPieceSource<ColorStack> source,
  ) {
    return SortRules(
      pieceSource: source,
      clearThreshold: clearThreshold,
    );
  }

  @override
  IScoringPolicy<SortState> createScoringPolicy() => const SortScoringPolicy();

  @override
  IProgressModel<SortState> createProgressModel() => const SortProgressModel();

  @override
  IUndoPolicy createUndoPolicy() => const NoUndoPolicy();

  @override
  SortState createInitialState({
    LevelDefinition<ColorStack>? level,
    IPieceSource<ColorStack>? source,
  }) {
    final activeLevel = level ?? SortLevelCatalog.defaultLevel();
    final activeSource = source ?? createPieceSource(level: activeLevel);
    final targetGoals = (activeLevel.goals['targetGoals'] as int?) ?? 3;
    final parMoves = (activeLevel.goals['parMoves'] as int?) ?? 12;

    return SortState(
      levelId: activeLevel.levelId,
      goalsReached: 0,
      targetGoals: targetGoals,
      tray: activeSource.nextBatch(),
      parMoves: parMoves,
    );
  }
}
