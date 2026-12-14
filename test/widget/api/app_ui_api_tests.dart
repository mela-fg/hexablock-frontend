// ignore_for_file: non_constant_identifier_names

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/application/use_cases/get_auth_session_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/submit_score_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/sync_progress_use_case.dart';
import 'package:hexablock_frontend/config/providers.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_level_catalog.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/color_stack.dart';
import 'package:hexablock_frontend/infrastructure/levels/local_fit_level_repository.dart';
import 'package:hexablock_frontend/main.dart';
import 'package:hexablock_frontend/presentation/viewmodels/game_view_model.dart';
import 'package:hexablock_frontend/presentation/widgets/hex_board_widget.dart';
import 'package:hexablock_frontend/presentation/widgets/hex_layout_math.dart';

import '../../application/doubles/in_memory_application_doubles.dart';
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
  bool _usernameVisibleInLogin = false;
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
    List<LeaderboardEntry> seededLeaderboard = const [],
  }) {
    _isolated = WidgetUiMother.isolatedProviders(
      linesSeed: linesSeed,
      mergeSeed: mergeSeed,
      seededLeaderboard: seededLeaderboard,
    );
  }

  Future<void> given_home_session({required bool legacy}) async {
    given_isolated_app_dependencies();
    await _isolated.sessionStore.saveSession(WidgetUiMother.accountSession(legacy: legacy));
  }

  void then_home_shows_account_label(String label) {
    final pill = find.byKey(const ValueKey('home-auth-pill'));
    expect(find.descendant(of: pill, matching: find.text(label)), findsOneWidget);
    expect(find.text(WidgetUiMother.accountEmail), findsNothing);
  }

  Future<void> given_launched_app({
    int linesSeed = 101,
    int mergeSeed = 42,
    List<LeaderboardEntry> seededLeaderboard = const [],
  }) async {
    given_isolated_app_dependencies(
      linesSeed: linesSeed,
      mergeSeed: mergeSeed,
      seededLeaderboard: seededLeaderboard,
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

  Future<void> given_launched_title_screen() async {
    given_isolated_app_dependencies();
    await when_launching_app(showTitleScreen: true);
  }

  Future<void> when_launching_app({bool showTitleScreen = false}) async {
    await _tester.pumpWidget(
      ProviderScope(
        overrides: _isolated.overrides,
        child: HexaBlockApp(showTitleScreen: showTitleScreen),
      ),
    );
    await _tester.pumpAndSettle();
  }

  Future<void> when_pressing_start_on_title_screen() async {
    await _tester.ensureVisible(
      find.byKey(const ValueKey('title-press-to-start')),
    );
    await _tester.tap(find.byKey(const ValueKey('title-press-to-start')));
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

  Future<void> when_registering_through_auth_screen({
    required String email,
    required String password,
  }) async {
    await _tester.tap(find.byKey(const ValueKey('home-auth-pill')));
    await _tester.pumpAndSettle();

    _usernameVisibleInLogin =
        find.byKey(const ValueKey('auth-username-field')).evaluate().isNotEmpty;
    await _tester.tap(find.byKey(const ValueKey('auth-mode-register')));
    await _tester.pumpAndSettle();

    await _tester.enterText(find.byKey(const ValueKey('auth-email-field')), email);
    await _tester.enterText(
      find.byKey(const ValueKey('auth-password-field')),
      password,
    );
    await _tester.enterText(
      find.byKey(const ValueKey('auth-username-field')),
      ' Arcade_01 ',
    );
    await _tester.ensureVisible(find.byKey(const ValueKey('auth-submit-button')));
    await _tester.tap(find.byKey(const ValueKey('auth-submit-button')));
    await _tester.pumpAndSettle();
  }

  Future<void> when_logging_out_from_auth_screen() async {
    await _tester.tap(find.byKey(const ValueKey('auth-logout-button')));
    await _tester.pumpAndSettle();
  }

  Future<void> when_opening_leaderboard_and_switching_to_variant(
    String gameId,
  ) async {
    await _tester.tap(find.byIcon(Icons.leaderboard_rounded));
    await _tester.pumpAndSettle();
    await _tester.tap(find.byKey(ValueKey('leaderboard-tab-$gameId')));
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

  Future<void> when_opening_auth_screen() async {
    await _tester.tap(find.byKey(const ValueKey('home-auth-pill')));
    await _tester.pumpAndSettle();
  }

  void then_auth_screen_shows_account_identity(String expectedLabel) {
    final session = _isolated.sessionStore.current!;
    expect(find.text('Signed in as'), findsOneWidget);
    final label = _tester.widget<Text>(find.byKey(const ValueKey('auth-identity-label')));
    expect(label.data, expectedLabel);
    expect(find.text(session.email), findsNothing);
    expect(find.text(session.userId), findsNothing);
    expect(find.byKey(const ValueKey('auth-logout-button')), findsOneWidget);
  }

  void then_auth_screen_shows_registered_username(String email) {
    expect(_usernameVisibleInLogin, isFalse);
    expect(_isolated.sessionStore.current?.username, 'arcade_01');
    expect(_isolated.sessionStore.current?.email, email);
    then_auth_screen_shows_account_identity('arcade_01');
  }

  void then_auth_screen_returned_to_guest_mode() {
    expect(find.text('Guest mode'), findsOneWidget);
    expect(_isolated.sessionStore.current, isNull);
  }

  void then_leaderboard_shows_entry({
    required String expectedUsername,
    required String expectedScoreText,
  }) {
    expect(find.text(expectedUsername), findsOneWidget);
    expect(find.text('u-fit-1'), findsNothing);
    expect(find.text(expectedScoreText), findsOneWidget);
  }

  void then_title_screen_displays_press_to_start() {
    expect(find.byKey(const ValueKey('title-press-to-start')), findsOneWidget);
    expect(find.text('PRESS TO START'), findsOneWidget);
    expect(_isolated.audioService.isMusicPlaying, isTrue);
  }

  void then_title_transitioned_to_home_and_started_music() {
    expect(find.byKey(const ValueKey('title-press-to-start')), findsNothing);
    expect(find.text('HexaBlock Suite'), findsOneWidget);
    expect(_isolated.audioService.isMusicPlaying, isTrue);
    expect(_isolated.audioService.playedEffects, contains('uiClick'));
  }
}

/// Test API verifying [GameViewModel] post-match remote sync and score
/// submission hooks (`FR-044`, `UC-053`).
final class GameViewModelSyncApiTest {
  late InMemoryProgressRepository _progressRepository;
  late InMemorySessionStore _sessionStore;
  late FakeProgressSyncGateway _syncGateway;
  late FakeLeaderboardGateway _leaderboardGateway;
  late GameViewModel<PieceId, FitMove, FitState, PolyHexPiece> _viewModel;

  Future<void> given_fit_view_model({AuthSession? activeSession}) async {
    _progressRepository = InMemoryProgressRepository();
    _sessionStore = InMemorySessionStore();
    if (activeSession != null) {
      await _sessionStore.saveSession(activeSession);
    }
    _syncGateway = FakeProgressSyncGateway();
    _leaderboardGateway = FakeLeaderboardGateway();

    _viewModel = GameViewModel<PieceId, FitMove, FitState, PolyHexPiece>(
      gameId: 'hexa-fit',
      factory: const FitFactory(),
      progressRepository: _progressRepository,
      audioService: FakeAudioService(),
      levelRepository: LocalFitLevelRepository(),
      syncProgressUseCase: SyncProgressUseCase(
        gateway: _syncGateway,
        sessionStore: _sessionStore,
      ),
      submitScoreUseCase: SubmitScoreUseCase(
        gateway: _leaderboardGateway,
        sessionStore: _sessionStore,
      ),
      getAuthSessionUseCase: GetAuthSessionUseCase(
        sessionStore: _sessionStore,
      ),
    );
    await _viewModel.start(levelId: 'fit-01');
  }

  Future<void> when_solving_fit_level_one() async {
    final solution = FitLevelCatalog.solutionFor('fit-01');
    for (final step in solution) {
      for (var r = 0; r < step.rotationToSolve; r++) {
        await _viewModel.submitMove(FitMove.rotate(pieceId: step.pieceId));
      }
      await _viewModel.submitMove(
        FitMove.place(
          pieceId: step.pieceId,
          target: step.anchor,
          elapsedSeconds: 10,
        ),
      );
    }
  }

  void then_remote_progress_and_score_were_submitted({
    required String expectedToken,
    required String expectedLevelId,
  }) {
    expect(_viewModel.state.session?.status, GameStatus.won);
    expect(_syncGateway.upsertCallCount, 1);
    expect(_syncGateway.lastAccessToken, expectedToken);
    expect(_syncGateway.remoteProgress?.completedLevels, contains(expectedLevelId));
    expect(_leaderboardGateway.lastAccessToken, expectedToken);
    expect(_leaderboardGateway.lastSubmission?.gameId, 'hexa-fit');
    expect(_leaderboardGateway.lastSubmission?.levelId, expectedLevelId);
    expect(_leaderboardGateway.lastSubmission?.score, greaterThan(0));
  }

  void then_guest_match_completed_without_remote_calls() {
    expect(_viewModel.state.session?.status, GameStatus.won);
    expect(_syncGateway.upsertCallCount, 0);
    expect(_leaderboardGateway.lastSubmission, isNull);
    expect(_progressRepository.peek('hexa-fit')?.completedLevels, contains('fit-01'));
  }
}
