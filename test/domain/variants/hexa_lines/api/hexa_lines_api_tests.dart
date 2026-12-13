// ignore_for_file: non_constant_identifier_names

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/commands/undo_policies.dart';
import 'package:hexablock_frontend/domain/engine/game_engine.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/seeded_random.dart';
import 'package:hexablock_frontend/domain/events/game_event_bus.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';
import 'package:hexablock_frontend/domain/geometry/hex_axis.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_rules.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_scoring_policy.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/place_piece_move.dart';

import '../../../doubles/fake_domain_doubles.dart';
import '../../../doubles/fake_variant_doubles.dart';
import '../mothers/hexa_lines_mother.dart';

/// Test API for Hexa Lines domain rules, pieces, scoring, and factory wiring.
final class HexaLinesApiTest {
  PolyHexPiece? _piece;
  PolyHexPiece? _rotatedOnce;
  PolyHexPiece? _rotatedFull;

  final GameEventBus _bus = GameEventBus();
  final RecordingGameEventListener _listener = RecordingGameEventListener();
  late GameEngine<HexColor, PlacePieceMove, LinesState> _engine;
  final List<MoveResult<LinesState>> _results = [];
  final List<int> _observedStreaks = [];

  StartedGame<HexColor, PlacePieceMove, LinesState>? _startedA;
  StartedGame<HexColor, PlacePieceMove, LinesState>? _startedB;

  void given_poly_hex_piece(PolyHexPiece piece) {
    _piece = piece;
  }

  void given_lines_engine({
    required List<List<PolyHexPiece>> trayBatches,
    HexBoard<HexColor>? board,
    Map<HexCoord, HexColor> occupiedCells = const {},
  }) {
    final activeBoard = board ?? HexaLinesMother.emptyBoard(radius: 4);
    occupiedCells.forEach((coord, color) {
      activeBoard.setContent(coord, color);
    });
    final source = FixedLinesPieceSource(trayBatches);
    _bus.subscribe(_listener);
    _engine = GameEngine<HexColor, PlacePieceMove, LinesState>(
      board: activeBoard,
      rules: LinesRules(pieceSource: source),
      scoringPolicy: const LinesScoringPolicy(),
      eventPublisher: _bus,
      initialState: LinesState(
        score: 0,
        combo: 0,
        streak: 0,
        lastPlacedCells: 0,
        tray: source.nextBatch(),
      ),
    );
  }

  void given_lines_factory() {}

  Future<void> given_started_seeded_lines_session({required int seed}) async {
    final startUseCase =
        StartGameUseCase<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
      factory: const LinesFactory(),
      rng: SeededRandom(seed),
    );
    _startedA = await startUseCase.execute(HexaLinesMother.startRequest());
  }

  void when_rotating_piece_one_and_six_steps() {
    _rotatedOnce = _piece!.rotate(1);
    _rotatedFull = _piece!.rotate(6);
  }

  void when_processing_move(PlacePieceMove move) {
    final result = _engine.processMove(move);
    _results.add(result);
    _observedStreaks.add(_engine.session.state.streak);
  }

  void when_processing_moves(List<PlacePieceMove> moves) {
    for (final move in moves) {
      when_processing_move(move);
    }
  }

  Future<void> when_starting_two_sessions_with_seed(int seed) async {
    final startA =
        StartGameUseCase<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
      factory: const LinesFactory(),
    );
    final startB =
        StartGameUseCase<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
      factory: const LinesFactory(),
    );
    _startedA = await startA.execute(HexaLinesMother.startRequest(seed: seed));
    _startedB = await startB.execute(HexaLinesMother.startRequest(seed: seed));
  }

  Future<void> when_applying_first_tray_piece_at_origin() async {
    final started = _startedA!;
    final applyMove = ApplyMoveUseCase<HexColor, PlacePieceMove, LinesState>(
      engine: started.engine,
      history: started.history,
    );
    final firstPiece = started.engine.session.state.tray.first;
    final result = await applyMove.execute(
      PlacePieceMove(pieceId: firstPiece.id, target: HexaLinesMother.origin()),
    );
    _results.add(result);
  }

  void then_rotated_offsets_match_60_degrees_and_full_turn(
    List<HexCoord> expectedSingleStepOffsets,
  ) {
    expect(_rotatedOnce?.offsets, expectedSingleStepOffsets);
    expect(_rotatedFull?.offsets, _piece?.offsets);
  }

  void then_piece_is_placed_and_scored({
    required Map<HexCoord, HexColor> expectedCells,
    required int expectedScore,
    required List<String> expectedRemainingTrayIds,
  }) {
    expect(_results.last.accepted, isTrue);
    expectedCells.forEach((coord, color) {
      expect(_engine.board.getContent(coord), color);
    });
    expect(_engine.session.state.score, expectedScore);
    expect(
      _engine.session.state.tray.map((p) => p.id).toList(),
      expectedRemainingTrayIds.map(PieceId.new).toList(),
    );
  }

  void then_all_moves_are_rejected_and_cell_stays_empty(
    HexCoord untouchedCoord,
  ) {
    expect(_results, isNotEmpty);
    for (final result in _results) {
      expect(result.accepted, isFalse);
    }
    expect(_engine.board.getCell(untouchedCoord)!.isEmpty, isTrue);
  }

  void then_three_intersecting_lines_clear_with_quadratic_combo({
    required HexCoord center,
    required int expectedCombo,
    required int expectedStreak,
    required int expectedScore,
  }) {
    expect(_results.last.accepted, isTrue);
    expect(_engine.session.state.combo, expectedCombo);
    expect(_engine.session.state.streak, expectedStreak);
    expect(_engine.session.state.score, expectedScore);
    for (final axis in HexAxis.values) {
      for (final coord in _engine.board.getAxisLine(center, axis)) {
        expect(_engine.board.getCell(coord)!.isEmpty, isTrue);
      }
    }
    expect(
      _listener.received.where((e) => e.type == GameEventType.lineCleared),
      hasLength(1),
    );
  }

  void then_observed_streaks_are(List<int> expectedStreaks) {
    expect(_observedStreaks, expectedStreaks);
  }

  void then_tray_refills_with_ids(List<String> expectedIds) {
    expect(
      _engine.session.state.tray.map((p) => p.id.value).toList(),
      expectedIds,
    );
  }

  void then_game_finishes_as_lost_with_game_over_event() {
    expect(_results.last.accepted, isTrue);
    expect(_engine.session.status, GameStatus.lost);
    expect(_engine.session.canMove, isFalse);
    expect(
      _results.last.events.any((e) => e.type == GameEventType.gameOver),
      isTrue,
    );
  }

  void then_seeded_sessions_match({
    required int expectedCellCount,
    required int expectedTraySize,
  }) {
    expect(_startedA!.engine.board.cellCount, expectedCellCount);
    expect(_startedA!.engine.session.state.tray, hasLength(expectedTraySize));
    expect(
      _startedA!.engine.session.state.tray.map((p) => p.offsets).toList(),
      _startedB!.engine.session.state.tray.map((p) => p.offsets).toList(),
    );
    expect(
      _startedA!.engine.session.state.tray.map((p) => p.color).toList(),
      _startedB!.engine.session.state.tray.map((p) => p.color).toList(),
    );
  }

  void then_undo_is_disabled_under_no_undo_policy() {
    expect(_results.last.accepted, isTrue);
    expect(_startedA!.history.canUndo, isFalse);
    expect(_startedA!.history.undoDepth, 0);
    expect(const LinesFactory().createUndoPolicy(), isA<NoUndoPolicy>());
  }
}
