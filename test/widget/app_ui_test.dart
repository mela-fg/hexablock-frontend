import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/config/providers.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/place_piece_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';
import 'package:hexablock_frontend/main.dart';
import 'package:hexablock_frontend/presentation/viewmodels/game_view_model.dart';
import 'package:hexablock_frontend/presentation/widgets/hex_board_widget.dart';
import 'package:hexablock_frontend/presentation/widgets/hex_layout_math.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('HexaBlock UI & Reusable Board Widget', () {
    test('should_map_swipe_vectors_to_six_hex_directions_when_using_hex_layout_math', () {
      // Arrange
      final shape = BoardShape.hexagon(2);
      const canvasSize = Size(300, 300);

      // Act
      final hitCenter = HexLayoutMath.hitTest(
        shape,
        canvasSize,
        const Offset(150, 150),
      );
      final east = HexLayoutMath.deltaToDirection(const Offset(40, 0));
      final southEast = HexLayoutMath.deltaToDirection(const Offset(20, 35));
      final southWest = HexLayoutMath.deltaToDirection(const Offset(-20, 35));
      final west = HexLayoutMath.deltaToDirection(const Offset(-40, 0));
      final northWest = HexLayoutMath.deltaToDirection(const Offset(-20, -35));
      final northEast = HexLayoutMath.deltaToDirection(const Offset(20, -35));
      final tooShort = HexLayoutMath.deltaToDirection(const Offset(3, 4));

      // Assert
      expect(hitCenter, const HexCoord(0, 0));
      expect(east, HexDirection.e);
      expect(southEast, HexDirection.se);
      expect(southWest, HexDirection.sw);
      expect(west, HexDirection.w);
      expect(northWest, HexDirection.nw);
      expect(northEast, HexDirection.ne);
      expect(tooShort, isNull);
    });

    testWidgets('should_render_four_variants_and_settings_when_home_screen_loads', (
      tester,
    ) async {
      // Arrange & Act
      await tester.pumpWidget(const ProviderScope(child: HexaBlockApp()));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('HexaBlock Suite'), findsOneWidget);
      expect(find.text('Hexa Lines'), findsOneWidget);
      expect(find.text('Hexa Fit'), findsOneWidget);
      expect(find.text('Hexa Sort'), findsOneWidget);
      expect(find.text('Hexa Merge'), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);
    });

    testWidgets('should_switch_language_between_english_and_spanish_when_toggling_in_settings', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(const ProviderScope(child: HexaBlockApp()));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ES'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Ajustes'), findsOneWidget);
      expect(find.text('Idioma'), findsOneWidget);
      expect(find.text('Silenciar sonido'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Cuatro juegos, un solo motor'), findsOneWidget);
    });

    testWidgets('should_place_piece_and_update_score_when_playing_hexa_lines_screen', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            linesViewModelProvider.overrideWith((ref) {
              final vm = GameViewModel<HexColor, PlacePieceMove, LinesState,
                  PolyHexPiece>(
                gameId: 'hexa-lines',
                factory: const LinesFactory(),
                progressRepository: ref.watch(progressRepositoryProvider),
                audioService: ref.watch(audioServiceProvider),
                decorateUseCase: ref.watch(useCaseDecoratorProvider),
                initialSeed: 101,
              );
              vm.start();
              return vm;
            }),
          ],
          child: const HexaBlockApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Hexa Lines'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(HexBoardWidget<HexColor>));
      await tester.pumpAndSettle();

      // Assert: placing a piece at center (0,0) increases score above 0.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HexBoardWidget<HexColor>)),
      );
      final linesState = container.read(linesViewModelProvider);
      expect(linesState.session?.state.score, greaterThan(0));
      expect(linesState.session?.state.tray, hasLength(2));
    });

    testWidgets('should_slide_and_undo_once_when_playing_hexa_merge_screen', (
      tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mergeViewModelProvider.overrideWith((ref) {
              final vm = GameViewModel<MergeTile, SlideMove, MergeState,
                  MergeTile>(
                gameId: 'hexa-merge',
                factory: const MergeFactory(seed: 42),
                progressRepository: ref.watch(progressRepositoryProvider),
                audioService: ref.watch(audioServiceProvider),
                decorateUseCase: ref.watch(useCaseDecoratorProvider),
                initialSeed: 42,
              );
              vm.start();
              return vm;
            }),
          ],
          child: const HexaBlockApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hexa Merge'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(HexBoardWidget<MergeTile>)),
      );
      expect(container.read(mergeViewModelProvider).canUndo, isFalse);

      // Act: tap directional buttons until a valid slide executes, then undo.
      for (final label in ['E', 'W', 'SE', 'NW', 'SW', 'NE']) {
        await tester.tap(find.widgetWithText(OutlinedButton, label));
        await tester.pumpAndSettle();
        if (container.read(mergeViewModelProvider).canUndo) {
          break;
        }
      }
      expect(container.read(mergeViewModelProvider).canUndo, isTrue);

      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      // Assert
      expect(container.read(mergeViewModelProvider).canUndo, isFalse);
    });

    test('should_round_pixels_and_snap_piece_origin_when_using_hex_layout_math', () {
      // Arrange
      final shape = BoardShape.hexagon(4);
      const canvasSize = Size(360, 360);
      final hexSize = HexLayoutMath.fitHexSize(shape, canvasSize);
      final origin = HexLayoutMath.boardOrigin(shape, canvasSize, hexSize);
      const multiOffsets = [HexCoord(0, 0), HexCoord(1, 0)];
      final nearPoint =
          HexLayoutMath.axialToPixel(const HexCoord(2, -1), hexSize, origin) +
              const Offset(3, -2);
      final pieceCenterAtOrigin =
          HexLayoutMath.axialToPixel(const HexCoord(0, 0), hexSize, origin) +
              HexLayoutMath.pieceUnitCenter(multiOffsets) * hexSize;

      // Act
      final rounded = HexLayoutMath.pixelToAxial(nearPoint, hexSize, origin);
      final snapped = HexLayoutMath.snapPieceOrigin(
        shape,
        canvasSize,
        pieceCenterAtOrigin,
        multiOffsets,
      );
      final outOfBounds = HexLayoutMath.snapPieceOrigin(
        shape,
        canvasSize,
        const Offset(-500, -500),
        multiOffsets,
      );

      // Assert
      expect(rounded, const HexCoord(2, -1));
      expect(snapped, const HexCoord(0, 0));
      expect(outOfBounds, isNull);
    });

    testWidgets(
      'should_place_piece_with_live_ghost_preview_when_dragging_on_hexa_lines_screen',
      (tester) async {
        // Arrange
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              linesViewModelProvider.overrideWith((ref) {
                final vm = GameViewModel<HexColor, PlacePieceMove, LinesState,
                    PolyHexPiece>(
                  gameId: 'hexa-lines',
                  factory: const LinesFactory(),
                  progressRepository: ref.watch(progressRepositoryProvider),
                  audioService: ref.watch(audioServiceProvider),
                  decorateUseCase: ref.watch(useCaseDecoratorProvider),
                  initialSeed: 101,
                );
                vm.start();
                return vm;
              }),
            ],
            child: const HexaBlockApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hexa Lines'));
        await tester.pumpAndSettle();

        final firstDraggable = find.byType(Draggable<PolyHexPiece>).first;
        final boardFinder = find.byType(HexBoardWidget<HexColor>);
        final dragStart = tester.getCenter(firstDraggable);
        final dropTarget =
            tester.getCenter(boardFinder) + const Offset(0, 40);

        // Act: drag over board center and check live ghost preview before drop.
        final gesture = await tester.startGesture(dragStart);
        await tester.pump();
        await gesture.moveTo(dropTarget);
        await tester.pump();

        final boardDuringDrag =
            tester.widget<HexBoardWidget<HexColor>>(boardFinder);

        // Assert: valid ghost preview is visible during hover.
        expect(boardDuringDrag.ghostPreview, isNotNull);
        expect(boardDuringDrag.ghostPreview!.isValid, isTrue);
        expect(boardDuringDrag.ghostPreview!.cells, isNotEmpty);

        // Act: release to place piece.
        await gesture.up();
        await tester.pumpAndSettle();

        // Assert: ghost clears and move commits to engine.
        final boardAfterDrop =
            tester.widget<HexBoardWidget<HexColor>>(boardFinder);
        final container = ProviderScope.containerOf(
          tester.element(boardFinder),
        );
        final linesState = container.read(linesViewModelProvider);
        expect(boardAfterDrop.ghostPreview, isNull);
        expect(linesState.session?.state.score, greaterThan(0));
        expect(linesState.session?.state.tray, hasLength(2));
      },
    );
  });
}
