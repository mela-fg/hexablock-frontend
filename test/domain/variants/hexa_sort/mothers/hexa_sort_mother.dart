import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_builder.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/color_stack.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/place_stack_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/sort_level_catalog.dart';

/// Object Mother encapsulating deterministic fixtures for Hexa Sort domain tests.
abstract final class HexaSortMother {
  static HexCoord origin() => const HexCoord(0, 0);

  static HexCoord coord(int q, int r) => HexCoord(q, r);

  static ColorStack uniformStack(HexColor color, int count) =>
      ColorStack.uniform(color, count);

  static ColorStack layeredStack(List<HexColor> layers) => ColorStack(layers);

  static PlaceStackMove placeMove(
    ColorStack stack,
    HexCoord target, {
    int? trayIndex,
  }) =>
      PlaceStackMove(
        stack: stack,
        target: target,
        trayIndex: trayIndex,
      );

  /// Compact radius-1 (7-cell) deterministic level for fast unit tests.
  static LevelDefinition<ColorStack> customLevel({
    String levelId = 'sort-test-01',
    int boardRadius = 1,
    int targetGoals = 1,
    int parMoves = 4,
    List<ColorStack> openingPieces = const [],
    List<SortInitialPlacement> initialBoard = const [],
    List<HexColor> colors = const [
      HexColor.teal,
      HexColor.red,
      HexColor.amber,
    ],
    int seed = 77,
    bool finiteSource = false,
  }) {
    final builder = LevelBuilder<ColorStack>()
      ..setGameId('hexa-sort')
      ..setLevelId(levelId)
      ..setShape(BoardShape.hexagon(boardRadius))
      ..setPieces(openingPieces)
      ..setGoals({
        'titleEn': 'Test Level',
        'titleEs': 'Nivel de Prueba',
        'targetGoals': targetGoals,
        'parMoves': parMoves,
        'clearThreshold': 10,
        'maxStackHeight': 4,
        'maxColorsPerStack': 2,
        'seed': seed,
        'finiteSource': finiteSource,
        'colors': [for (final color in colors) color.name],
        'initialBoard': [for (final item in initialBoard) item.toJson()],
      });

    return builder.build();
  }

  /// Minimal 2-cell board level where filling the last empty cell without
  /// clearing any stack triggers defeat (`FR-029`).
  static LevelDefinition<ColorStack> twoCellLossLevel() {
    final builder = LevelBuilder<ColorStack>()
      ..setGameId('hexa-sort')
      ..setLevelId('sort-loss-test')
      ..setShape(BoardShape(const [HexCoord(0, 0), HexCoord(1, 0)]))
      ..setPieces([
        ColorStack.uniform(HexColor.red, 2),
        ColorStack.uniform(HexColor.amber, 2),
        ColorStack.uniform(HexColor.green, 2),
      ])
      ..setGoals({
        'targetGoals': 2,
        'parMoves': 5,
        'colors': ['red', 'blue', 'amber'],
        'seed': 99,
        'initialBoard': [
          const SortInitialPlacement(
            coord: HexCoord(0, 0),
            layers: [HexColor.blue, HexColor.blue],
          ).toJson(),
        ],
      });

    return builder.build();
  }
}
