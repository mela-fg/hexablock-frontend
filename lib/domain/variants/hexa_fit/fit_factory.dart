import '../../board/hex_board.dart';
import '../../commands/undo_policies.dart';
import '../../contracts/i_game_factory.dart';
import '../../contracts/i_game_rules.dart';
import '../../contracts/i_piece_source.dart';
import '../../contracts/i_progress_model.dart';
import '../../contracts/i_random_seeded.dart';
import '../../contracts/i_scoring_policy.dart';
import '../../contracts/i_undo_policy.dart';
import '../../levels/level_definition.dart';
import '../../pieces/piece_id.dart';
import '../../pieces/poly_hex_piece.dart';
import 'fit_level_catalog.dart';
import 'fit_move.dart';
import 'fit_piece_source.dart';
import 'fit_progress_model.dart';
import 'fit_rules.dart';
import 'fit_scoring_policy.dart';
import 'fit_state.dart';

/// Abstract Factory instantiating the Hexa Fit variant on the shared engine (`FR-017`–`FR-023`).
final class FitFactory
    implements IGameFactory<PieceId, FitMove, FitState, PolyHexPiece> {
  const FitFactory();

  @override
  HexBoard<PieceId> createBoard({
    LevelDefinition<PolyHexPiece>? level,
    IRandomSeeded? rng,
  }) {
    final activeLevel = level ?? FitLevelCatalog.defaultLevel();
    return HexBoard<PieceId>.empty(activeLevel.shape);
  }

  @override
  IPieceSource<PolyHexPiece> createPieceSource({
    LevelDefinition<PolyHexPiece>? level,
    IRandomSeeded? rng,
  }) {
    final activeLevel = level ?? FitLevelCatalog.defaultLevel();
    return FitPieceSource(pieces: activeLevel.pieces);
  }

  @override
  IGameRules<PieceId, FitMove, FitState> createRules(
    IPieceSource<PolyHexPiece> source,
  ) {
    return const FitRules();
  }

  @override
  IScoringPolicy<FitState> createScoringPolicy() => const FitScoringPolicy();

  @override
  IProgressModel<FitState> createProgressModel() => const FitProgressModel();

  @override
  IUndoPolicy createUndoPolicy() => const UnlimitedUndoPolicy();

  @override
  FitState createInitialState({
    LevelDefinition<PolyHexPiece>? level,
    IPieceSource<PolyHexPiece>? source,
  }) {
    final activeLevel = level ?? FitLevelCatalog.defaultLevel();
    final activeSource = source ?? createPieceSource(level: activeLevel);
    final pieces = activeSource.nextBatch();
    final parMoves = (activeLevel.goals['parMoves'] as int?) ?? pieces.length;
    final parSeconds = (activeLevel.goals['parSeconds'] as int?) ?? 60;

    return FitState(
      levelId: activeLevel.levelId,
      moveCount: 0,
      elapsedSeconds: 0,
      remainingPieces: pieces,
      parMoves: parMoves,
      parSeconds: parSeconds,
    );
  }
}
