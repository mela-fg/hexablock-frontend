// ignore_for_file: non_constant_identifier_names

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/redo_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/undo_move_use_case.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_builder.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_level_catalog.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_state.dart';
import 'package:hexablock_frontend/infrastructure/levels/local_fit_level_repository.dart';

/// Test API encapsulating setup, execution, and assertions for Hexa Fit domain tests.
final class HexaFitApiTest {
  StartedGame<PieceId, FitMove, FitState>? _started;
  late ApplyMoveUseCase<PieceId, FitMove, FitState> _applyMove;
  late UndoMoveUseCase<FitState> _undoMove;
  late RedoMoveUseCase<FitState> _redoMove;

  final List<MoveResult<FitState>> _results = [];
  PlayerProgress? _evaluatedProgress;
  LevelDefinition<PolyHexPiece>? _builtLevel;
  Object? _caughtError;
  List<LevelDefinition<PolyHexPiece>> _catalogLevels = const [];
  final Map<String, GameStatus> _solvedStatuses = {};
  LevelDefinition<PolyHexPiece>? _roundTrippedLevel;

  Future<void> given_started_fit_session({
    required LevelDefinition<PolyHexPiece> level,
  }) async {
    final repo = LocalFitLevelRepository(levels: [level]);
    final startUseCase = StartGameUseCase<PieceId, FitMove, FitState, PolyHexPiece>(
      factory: const FitFactory(),
      levels: repo,
    );
    _started = await startUseCase.execute(
      StartGameRequest(gameId: 'hexa-fit', levelId: level.levelId),
    );
    _applyMove = ApplyMoveUseCase<PieceId, FitMove, FitState>(
      engine: _started!.engine,
      history: _started!.history,
    );
    _undoMove = UndoMoveUseCase<FitState>(history: _started!.history);
    _redoMove = RedoMoveUseCase<FitState>(history: _started!.history);
  }

  void given_all_catalog_levels() {
    _catalogLevels = FitLevelCatalog.allLevels();
  }

  void when_building_level_with_builder({
    required String gameId,
    required String levelId,
    required BoardShape shape,
    required List<PolyHexPiece> pieces,
    required Map<String, Object> goals,
  }) {
    final builder = LevelBuilder<PolyHexPiece>()
      ..setGameId(gameId)
      ..setLevelId(levelId)
      ..setShape(shape)
      ..setPieces(pieces)
      ..setGoals(goals);
    _builtLevel = builder.build();
  }

  void when_building_incomplete_level() {
    try {
      LevelBuilder<PolyHexPiece>().build();
    } catch (e) {
      _caughtError = e;
    }
  }

  Future<void> when_applying_move(FitMove move) async {
    _results.add(await _applyMove.execute(move));
  }

  Future<void> when_applying_moves(List<FitMove> moves) async {
    for (final move in moves) {
      _results.add(await _applyMove.execute(move));
    }
  }

  Future<void> when_undoing_steps(int count) async {
    for (var i = 0; i < count; i++) {
      await _undoMove.execute(const NoParams());
    }
  }

  Future<void> when_redoing_steps(int count) async {
    for (var i = 0; i < count; i++) {
      await _redoMove.execute(const NoParams());
    }
  }

  void when_evaluating_progress() {
    _evaluatedProgress =
        _started!.progressModel.evaluateProgress(_started!.engine.session);
  }

  Future<void> when_solving_every_catalog_level() async {
    final repo = LocalFitLevelRepository(levels: _catalogLevels);
    final startUseCase = StartGameUseCase<PieceId, FitMove, FitState, PolyHexPiece>(
      factory: const FitFactory(),
      levels: repo,
    );

    for (final level in _catalogLevels) {
      final started = await startUseCase.execute(
        StartGameRequest(gameId: 'hexa-fit', levelId: level.levelId),
      );
      final apply = ApplyMoveUseCase<PieceId, FitMove, FitState>(
        engine: started.engine,
        history: started.history,
      );
      final solution = FitLevelCatalog.solutionFor(level.levelId);
      for (final step in solution) {
        if (step.rotationToSolve != 0) {
          final rot = await apply.execute(
            FitMove.rotate(
              pieceId: step.pieceId,
              rotationSteps: step.rotationToSolve,
            ),
          );
          expect(rot.accepted, isTrue, reason: 'Rotate failed on ${level.levelId}');
        }
        final placed = await apply.execute(
          FitMove.place(pieceId: step.pieceId, target: step.anchor),
        );
        expect(
          placed.accepted,
          isTrue,
          reason: 'Place ${step.pieceId} failed on ${level.levelId}',
        );
      }
      _solvedStatuses[level.levelId] = started.engine.session.status;
    }
  }

  void when_round_tripping_level_json(LevelDefinition<PolyHexPiece> level) {
    final json = FitLevelCatalog.toJson(level);
    _roundTrippedLevel = FitLevelCatalog.fromJson(json);
  }

  void then_built_level_matches({
    required String expectedGameId,
    required String expectedLevelId,
    required int expectedShapeSize,
    required int expectedPieceCount,
  }) {
    expect(_builtLevel, isNotNull);
    expect(_builtLevel!.gameId, expectedGameId);
    expect(_builtLevel!.levelId, expectedLevelId);
    expect(_builtLevel!.shape.size, expectedShapeSize);
    expect(_builtLevel!.pieces, hasLength(expectedPieceCount));
  }

  void then_state_error_is_thrown() {
    expect(_caughtError, isA<StateError>());
  }

  void then_last_move_is_accepted_and_board_holds({
    required Map<HexCoord, PieceId?> expectedCells,
    required int expectedMoveCount,
    required int expectedRemainingCount,
  }) {
    expect(_results.last.accepted, isTrue);
    final board = _started!.engine.board;
    for (final entry in expectedCells.entries) {
      expect(board.getContent(entry.key), entry.value);
    }
    expect(_started!.engine.session.state.moveCount, expectedMoveCount);
    expect(
      _started!.engine.session.state.remainingPieces,
      hasLength(expectedRemainingCount),
    );
  }

  void then_all_results_are_rejected_and_board_is_unchanged({
    required List<HexCoord> emptyCoords,
  }) {
    for (final result in _results) {
      expect(result.accepted, isFalse);
    }
    for (final coord in emptyCoords) {
      expect(_started!.engine.board.getContent(coord), isNull);
    }
  }

  void then_tray_piece_offsets_match({
    required PieceId pieceId,
    required List<HexCoord> expectedOffsets,
  }) {
    expect(_results.last.accepted, isTrue);
    final piece = _started!.engine.session.state.remainingPieces
        .firstWhere((p) => p.id == pieceId);
    expect(piece.offsets, expectedOffsets);
  }

  void then_history_state_is({
    required bool expectedCanUndo,
    required bool expectedCanRedo,
    required int expectedMoveCount,
    required int expectedRemainingCount,
  }) {
    expect(_started!.history.canUndo, expectedCanUndo);
    expect(_started!.history.canRedo, expectedCanRedo);
    expect(_started!.engine.session.state.moveCount, expectedMoveCount);
    expect(
      _started!.engine.session.state.remainingPieces,
      hasLength(expectedRemainingCount),
    );
  }

  void then_session_is_won_with_stars({
    required int expectedStars,
    required bool expectPositiveScore,
  }) {
    expect(_started!.engine.session.status, GameStatus.won);
    expect(_started!.engine.session.state.starsEarned, expectedStars);
    if (expectPositiveScore) {
      expect(_started!.engine.session.state.score, greaterThan(0));
    }
  }

  void then_progress_records_completed_level({
    required String expectedLevelId,
    required int expectedStars,
  }) {
    expect(_evaluatedProgress, isNotNull);
    expect(_evaluatedProgress!.gameId, 'hexa-fit');
    expect(_evaluatedProgress!.completedLevels, contains(expectedLevelId));
    expect(_evaluatedProgress!.starsByLevel[expectedLevelId], expectedStars);
    expect(_evaluatedProgress!.bestScore, greaterThan(0));
  }

  void then_all_catalog_levels_are_at_least_15_and_solvable() {
    expect(_catalogLevels.length, greaterThanOrEqualTo(15));
    for (final level in _catalogLevels) {
      final pieceCellSum =
          level.pieces.fold<int>(0, (sum, p) => sum + p.cellCount);
      expect(pieceCellSum, level.shape.size, reason: level.levelId);
      expect(_solvedStatuses[level.levelId], GameStatus.won, reason: level.levelId);
    }
  }

  void then_round_tripped_level_matches(LevelDefinition<PolyHexPiece> original) {
    expect(_roundTrippedLevel, isNotNull);
    expect(_roundTrippedLevel!.gameId, original.gameId);
    expect(_roundTrippedLevel!.levelId, original.levelId);
    expect(_roundTrippedLevel!.shape.coordinates, original.shape.coordinates);
    expect(_roundTrippedLevel!.pieces.length, original.pieces.length);
    for (var i = 0; i < original.pieces.length; i++) {
      expect(_roundTrippedLevel!.pieces[i].id, original.pieces[i].id);
      expect(_roundTrippedLevel!.pieces[i].color, original.pieces[i].color);
      expect(_roundTrippedLevel!.pieces[i].offsets, original.pieces[i].offsets);
    }
  }
}
