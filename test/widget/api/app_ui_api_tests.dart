// ignore_for_file: non_constant_identifier_names

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/config/providers.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/color_stack.dart';
import 'package:hexablock_frontend/main.dart';
import 'package:hexablock_frontend/presentation/widgets/hex_board_widget.dart';
import 'package:hexablock_frontend/presentation/widgets/hex_layout_math.dart';

import '../mothers/widget_ui_mother.dart';

/// Test API for pure pointy-top projection & gesture math in `HexLayoutMath`.
final class HexLayoutMathApiTest {
  late BoardShape _shape;
  late Size _canvasSize;
  late double _hexSize;
  late Offset _origin;
  List<HexCoord> _pieceOffsets = const [];
  Offset? _nearPoint;
  Offset? _pieceCenterAtOrigin;

  HexCoord? _hitCenter;
  final Map<String, HexDirection?> _mappedDirections = {};
  HexDirection? _shortSwipeDirection;
  HexCoord? _roundedCoord;
  HexCoord? _snappedOrigin;
  HexCoord? _outOfBoundsOrigin;

  void given_board_canvas({required BoardShape shape, required Size canvasSize}) {
    _shape = shape;
    _canvasSize = canvasSize;
    _hexSize = HexLayoutMath.fitHexSize(_shape, _canvasSize);
    _origin = HexLayoutMath.boardOrigin(_shape, _canvasSize, _hexSize);
  }

  void given_piece_offsets_and_sample_points({
    required List<HexCoord> pieceOffsets,
    required HexCoord targetAxial,
    required Offset jitter,
  }) {
    _pieceOffsets = pieceOffsets;
    _nearPoint =
        HexLayoutMath.axialToPixel(targetAxial, _hexSize, _origin) + jitter;
    _pieceCenterAtOrigin =
        HexLayoutMath.axialToPixel(const HexCoord(0, 0), _hexSize, _origin) +
            HexLayoutMath.pieceUnitCenter(pieceOffsets) * _hexSize;
  }

  void when_hit_testing_center_and_mapping_swipes({
    required Map<String, Offset> directionalDeltas,
    required Offset shortDelta,
  }) {
    _hitCenter = HexLayoutMath.hitTest(
      _shape,
      _canvasSize,
      Offset(_canvasSize.width / 2, _canvasSize.height / 2),
    );
    directionalDeltas.forEach((key, delta) {
      _mappedDirections[key] = HexLayoutMath.deltaToDirection(delta);
    });
    _shortSwipeDirection = HexLayoutMath.deltaToDirection(shortDelta);
  }

  void when_rounding_pixels_and_snapping_piece_origins({
    required Offset outOfBoundsPoint,
  }) {
    _roundedCoord = HexLayoutMath.pixelToAxial(_nearPoint!, _hexSize, _origin);
    _snappedOrigin = HexLayoutMath.snapPieceOrigin(
      _shape,
      _canvasSize,
      _pieceCenterAtOrigin!,
      _pieceOffsets,
    );
    _outOfBoundsOrigin = HexLayoutMath.snapPieceOrigin(
      _shape,
      _canvasSize,
      outOfBoundsPoint,
      _pieceOffsets,
    );
  }

  void then_center_hit_and_six_directions_match(HexCoord expectedCenter) {
    expect(_hitCenter, expectedCenter);
    expect(_mappedDirections['e'], HexDirection.e);
    expect(_mappedDirections['se'], HexDirection.se);
    expect(_mappedDirections['sw'], HexDirection.sw);
    expect(_mappedDirections['w'], HexDirection.w);
    expect(_mappedDirections['nw'], HexDirection.nw);
    expect(_mappedDirections['ne'], HexDirection.ne);
    expect(_shortSwipeDirection, isNull);
  }

  void then_pixel_rounding_and_piece_snapping_match({
    required HexCoord expectedRounded,
    required HexCoord expectedSnapped,
  }) {
    expect(_roundedCoord, expectedRounded);
    expect(_snappedOrigin, expectedSnapped);
    expect(_outOfBoundsOrigin, isNull);
  }
}

/// Test API encapsulating widget pumping, navigation, gestures, and UI/state
/// assertions for `HexaBlockApp` with isolated in-memory Riverpod overrides.
final class HexaBlockAppUiApiTest {
  HexaBlockAppUiApiTest(this._tester);

  final WidgetTester _tester;
  late IsolatedAppProviders _isolated;
  TestGesture? _activeDragGesture;
  HexGhostPreview? _observedDragGhost;
  bool? _initialMergeCanUndo;
  bool? _mergeCanUndoAfterSlide;
  GameStatus? _pausedStatusSnapshot;
  bool? _pauseOverlayVisibleWhilePaused;
  int? _pausedLinesTrayCount;
  int? _pausedLinesScore;
  bool? _mergeDirectionButtonsDisabledWhilePaused;

  void given_isolated_app_dependencies({
    int linesSeed = 101,
    int mergeSeed = 42,
  }) {
    _isolated = WidgetUiMother.isolatedProviders(
      linesSeed: linesSeed,
      mergeSeed: mergeSeed,
    );
  }

  Future<void> given_launched_app({
    int linesSeed = 101,
    int mergeSeed = 42,
  }) async {
    given_isolated_app_dependencies(
      linesSeed: linesSeed,
      mergeSeed: mergeSeed,
    );
    await when_launching_app();
  }

  Future<void> given_hexa_lines_screen_opened({int linesSeed = 101}) async {
    await given_launched_app(linesSeed: linesSeed);
    await when_opening_variant('Hexa Lines');
  }

  Future<void> given_hexa_merge_screen_opened({int mergeSeed = 42}) async {
    await given_launched_app(mergeSeed: mergeSeed);
    await when_opening_variant('Hexa Merge');
    final container = ProviderScope.containerOf(
      _tester.element(find.byType(HexBoardWidget<MergeTile>)),
    );
    _initialMergeCanUndo = container.read(mergeViewModelProvider).canUndo;
  }

  Future<void> given_hexa_fit_levels_screen_opened() async {
    await given_launched_app();
    await when_opening_variant('Hexa Fit');
  }

  Future<void> given_hexa_sort_levels_screen_opened() async {
    await given_launched_app();
    await when_opening_variant('Hexa Sort');
  }

  Future<void> when_launching_app() async {
    await _tester.pumpWidget(
      ProviderScope(
        overrides: _isolated.overrides,
        child: const HexaBlockApp(),
      ),
    );
    await _tester.pumpAndSettle();
  }

  Future<void> when_opening_settings_and_selecting_language(
    String languageCode,
  ) async {
    await _tester.tap(find.byIcon(Icons.settings));
    await _tester.pumpAndSettle();
    await _tester.tap(find.text(languageCode));
    await _tester.pumpAndSettle();
  }

  Future<void> when_navigating_back_to_home() async {
    await _tester.pageBack();
    await _tester.pumpAndSettle();
  }

  Future<void> when_opening_variant(String variantTitle) async {
    final target = find.text(variantTitle);
    await _tester.ensureVisible(target);
    await _tester.pumpAndSettle();
    await _tester.tap(target);
    await _tester.pumpAndSettle();
  }

  Future<void> when_tapping_hexa_lines_board_center() async {
    await _tester.tap(find.byType(HexBoardWidget<HexColor>));
    await _tester.pumpAndSettle();
  }

  Future<void> when_sliding_first_valid_direction_and_tapping_undo(
    List<String> candidateDirections,
  ) async {
    final container = ProviderScope.containerOf(
      _tester.element(find.byType(HexBoardWidget<MergeTile>)),
    );
    for (final label in candidateDirections) {
      await _tester.tap(find.widgetWithText(OutlinedButton, label));
      await _tester.pumpAndSettle();
      if (container.read(mergeViewModelProvider).canUndo) {
        break;
      }
    }
    _mergeCanUndoAfterSlide = container.read(mergeViewModelProvider).canUndo;

    await _tester.tap(find.byIcon(Icons.undo));
    await _tester.pumpAndSettle();
  }

  Future<void> when_dragging_first_tray_piece_over_board_and_dropping() async {
    final firstDraggable = find.byType(Draggable<PolyHexPiece>).first;
    final boardFinder = find.byType(HexBoardWidget<HexColor>);
    final dragStart = _tester.getCenter(firstDraggable);
    final dropTarget = _tester.getCenter(boardFinder) + const Offset(0, 40);

    _activeDragGesture = await _tester.startGesture(dragStart);
    await _tester.pump();
    await _activeDragGesture!.moveTo(dropTarget);
    await _tester.pump();

    _observedDragGhost =
        _tester.widget<HexBoardWidget<HexColor>>(boardFinder).ghostPreview;

    await _activeDragGesture!.up();
    await _tester.pumpAndSettle();
  }

  Future<void> when_opening_fit_level_and_rotating_placing_undoing_redoing(
    String levelId,
  ) async {
    await _tester.tap(find.byKey(ValueKey('fit-level-card-$levelId')));
    await _tester.pumpAndSettle();

    // Rotate selected piece +60° then back -60° so it fits at origin.
    await _tester.tap(find.byKey(const ValueKey('fit-rotate-cw')));
    await _tester.pumpAndSettle();
    await _tester.tap(find.byKey(const ValueKey('fit-rotate-ccw')));
    await _tester.pumpAndSettle();

    // Place first piece at board center.
    await _tester.tap(find.byType(HexBoardWidget<PieceId>));
    await _tester.pumpAndSettle();

    // Undo and redo via AppBar buttons.
    await _tester.tap(find.byIcon(Icons.undo));
    await _tester.pumpAndSettle();
    await _tester.tap(find.byIcon(Icons.redo));
    await _tester.pumpAndSettle();
  }

  Future<void> when_opening_sort_level_and_placing_first_stack_at(
    String levelId,
    HexCoord targetCoord,
  ) async {
    await _tester.tap(find.byKey(ValueKey('sort-level-card-$levelId')));
    await _tester.pumpAndSettle();

    final boardFinder = find.byType(HexBoardWidget<ColorStack>);
    final boardRect = _tester.getRect(boardFinder);
    final boardWidget = _tester.widget<HexBoardWidget<ColorStack>>(boardFinder);
    final hexSize = HexLayoutMath.fitHexSize(
      boardWidget.board.shape,
      boardRect.size,
    );
    final origin = HexLayoutMath.boardOrigin(
      boardWidget.board.shape,
      boardRect.size,
      hexSize,
    );
    final localTarget = HexLayoutMath.axialToPixel(
      targetCoord,
      hexSize,
      origin,
    );
    await _tester.tapAt(boardRect.topLeft + localTarget);
    await _tester.pumpAndSettle();
  }

  Future<void> when_pausing_attempting_lines_tap_and_resuming() async {
    await _tester.tap(find.byIcon(Icons.pause));
    await _tester.pumpAndSettle();

    final boardFinder = find.byType(HexBoardWidget<HexColor>);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    _pauseOverlayVisibleWhilePaused =
        find.text('Game paused').evaluate().isNotEmpty;
    _pausedStatusSnapshot = container.read(linesViewModelProvider).session?.status;

    // Attempting to tap the paused board (away from the Resume button) must be ignored.
    final boardRect = _tester.getRect(boardFinder);
    await _tester.tapAt(boardRect.topLeft + const Offset(16, 16));
    await _tester.pumpAndSettle();
    final pausedState = container.read(linesViewModelProvider).session?.state;
    _pausedLinesScore = pausedState?.score;
    _pausedLinesTrayCount = pausedState?.tray.length;

    await _tester.tap(find.text('Resume'));
    await _tester.pumpAndSettle();
    await _tester.tap(boardFinder);
    await _tester.pumpAndSettle();
  }

  Future<void> when_pausing_and_resuming_hexa_merge() async {
    await _tester.tap(find.byIcon(Icons.pause));
    await _tester.pumpAndSettle();

    final boardFinder = find.byType(HexBoardWidget<MergeTile>);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    _pauseOverlayVisibleWhilePaused =
        find.text('Game paused').evaluate().isNotEmpty;
    _pausedStatusSnapshot = container.read(mergeViewModelProvider).session?.status;
    _mergeDirectionButtonsDisabledWhilePaused = _tester
        .widgetList<OutlinedButton>(find.byType(OutlinedButton))
        .every((button) => button.onPressed == null);

    await _tester.tap(find.text('Resume'));
    await _tester.pumpAndSettle();
  }

  void then_home_screen_shows_four_variants_and_settings() {
    expect(find.text('HexaBlock Suite'), findsOneWidget);
    expect(find.text('Hexa Lines'), findsOneWidget);
    expect(find.text('Hexa Fit'), findsOneWidget);
    expect(find.text('Hexa Sort'), findsOneWidget);
    expect(find.text('Hexa Merge'), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
  }

  void then_spanish_settings_labels_are_displayed() {
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Idioma'), findsOneWidget);
    expect(find.text('Silenciar sonido'), findsOneWidget);
  }

  void then_spanish_home_subtitle_is_displayed() {
    expect(find.text('Cuatro juegos, un solo motor'), findsOneWidget);
  }

  void then_lines_piece_is_placed_with_positive_score_and_persisted_progress({
    required int expectedRemainingTrayCount,
  }) {
    final boardFinder = find.byType(HexBoardWidget<HexColor>);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    final linesState = container.read(linesViewModelProvider);
    expect(linesState.session?.state.score, greaterThan(0));
    expect(linesState.session?.state.tray, hasLength(expectedRemainingTrayCount));
    expect(
      _isolated.progressRepository.peek('hexa-lines')?.bestScore,
      linesState.session?.state.score,
    );
  }

  void then_merge_slide_enables_undo_and_single_undo_consumes_it() {
    final container = ProviderScope.containerOf(
      _tester.element(find.byType(HexBoardWidget<MergeTile>)),
    );
    expect(_initialMergeCanUndo, isFalse);
    expect(_mergeCanUndoAfterSlide, isTrue);
    expect(container.read(mergeViewModelProvider).canUndo, isFalse);
  }

  void then_ghost_preview_appeared_during_drag_and_cleared_on_commit({
    required int expectedRemainingTrayCount,
  }) {
    expect(_observedDragGhost, isNotNull);
    expect(_observedDragGhost!.isValid, isTrue);
    expect(_observedDragGhost!.cells, isNotEmpty);

    final boardFinder = find.byType(HexBoardWidget<HexColor>);
    final boardAfterDrop =
        _tester.widget<HexBoardWidget<HexColor>>(boardFinder);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    final linesState = container.read(linesViewModelProvider);

    expect(boardAfterDrop.ghostPreview, isNull);
    expect(linesState.session?.state.score, greaterThan(0));
    expect(linesState.session?.state.tray, hasLength(expectedRemainingTrayCount));
  }

  void then_fit_levels_screen_shows_unlocked_first_and_locked_second() {
    expect(find.byKey(const ValueKey('fit-level-card-fit-01')), findsOneWidget);
    expect(find.byKey(const ValueKey('fit-level-card-fit-02')), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
  }

  void then_fit_piece_is_placed_with_unlimited_undo_available(String levelId) {
    final boardFinder = find.byType(HexBoardWidget<PieceId>);
    expect(boardFinder, findsOneWidget);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    final fitState = container.read(fitViewModelProvider(levelId));
    expect(fitState.session?.state.moveCount, 1);
    expect(fitState.session?.state.remainingPieces, hasLength(2));
    expect(fitState.canUndo, isTrue);
    expect(fitState.canRedo, isFalse);
  }

  void then_sort_levels_screen_shows_unlocked_first_and_locked_second() {
    expect(find.byKey(const ValueKey('sort-level-card-sort-01')), findsOneWidget);
    expect(find.byKey(const ValueKey('sort-level-card-sort-02')), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
  }

  void then_sort_stack_merged_goal_is_reached_with_no_undo(String levelId) {
    final boardFinder = find.byType(HexBoardWidget<ColorStack>);
    expect(boardFinder, findsOneWidget);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    final sortState = container.read(sortViewModelProvider(levelId));
    expect(sortState.session?.state.goalsReached, 1);
    expect(sortState.session?.state.score, greaterThan(0));
    expect(sortState.session?.state.tray, hasLength(2));
    expect(sortState.canUndo, isFalse);
  }

  void then_lines_paused_blocked_move_and_resume_allowed_placement({
    required int expectedRemainingTrayCount,
  }) {
    expect(_pauseOverlayVisibleWhilePaused, isTrue);
    expect(_pausedStatusSnapshot, GameStatus.paused);
    expect(_pausedLinesScore, 0);
    expect(_pausedLinesTrayCount, 3);
    expect(find.text('Game paused'), findsNothing);

    final boardFinder = find.byType(HexBoardWidget<HexColor>);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    final linesState = container.read(linesViewModelProvider);
    expect(linesState.session?.status, GameStatus.playing);
    expect(linesState.session?.state.score, greaterThan(0));
    expect(linesState.session?.state.tray, hasLength(expectedRemainingTrayCount));
  }

  void then_merge_paused_disabled_controls_and_resume_restored_play() {
    expect(_pauseOverlayVisibleWhilePaused, isTrue);
    expect(_pausedStatusSnapshot, GameStatus.paused);
    expect(_mergeDirectionButtonsDisabledWhilePaused, isTrue);
    expect(find.text('Game paused'), findsNothing);

    final boardFinder = find.byType(HexBoardWidget<MergeTile>);
    final container = ProviderScope.containerOf(_tester.element(boardFinder));
    expect(container.read(mergeViewModelProvider).session?.status, GameStatus.playing);
    expect(
      _tester
          .widgetList<OutlinedButton>(find.byType(OutlinedButton))
          .every((button) => button.onPressed != null),
      isTrue,
    );
  }
}
