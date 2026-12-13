import '../../geometry/board_shape.dart';
import '../../geometry/hex_coord.dart';
import '../../levels/level_builder.dart';
import '../../levels/level_definition.dart';
import '../../pieces/hex_color.dart';
import 'color_stack.dart';

/// Starting stack placed on a Hexa Sort level's initial board.
final class SortInitialPlacement {
  const SortInitialPlacement({
    required this.coord,
    required this.layers,
  });

  final HexCoord coord;
  final List<HexColor> layers;

  ColorStack toStack() => ColorStack(layers);

  Map<String, Object> toJson() => {
        'q': coord.q,
        'r': coord.r,
        'layers': [for (final color in layers) color.name],
      };

  static SortInitialPlacement fromJson(Map<String, dynamic> json) {
    final q = json['q'] as int;
    final r = json['r'] as int;
    final rawLayers = (json['layers'] as List<dynamic>).cast<String>();
    return SortInitialPlacement(
      coord: HexCoord(q, r),
      layers: [for (final name in rawLayers) HexColor.values.byName(name)],
    );
  }
}

final class _SortLevelBlueprint {
  const _SortLevelBlueprint({
    required this.levelId,
    required this.titleEn,
    required this.titleEs,
    required this.targetGoals,
    required this.parMoves,
    required this.colors,
    required this.maxStackHeight,
    required this.maxColorsPerStack,
    required this.seed,
    this.initialBoard = const [],
    this.openingPieces = const [],
  });

  final String levelId;
  final String titleEn;
  final String titleEs;
  final int targetGoals;
  final int parMoves;
  final List<HexColor> colors;
  final int maxStackHeight;
  final int maxColorsPerStack;
  final int seed;
  final List<SortInitialPlacement> initialBoard;
  final List<List<HexColor>> openingPieces;
}

/// Pure-Dart catalog of 12 balanced Hexa Sort levels (`FR-024`–`FR-029`, `NFR-008`)
/// built on the canonical radius-2 hexagon (19 cells, `C-006`) plus a lossless
/// JSON codec for external level configs.
abstract final class SortLevelCatalog {
  static const String gameId = 'hexa-sort';
  static const int defaultBoardRadius = 2;
  static const int defaultClearThreshold = 10;

  static final List<_SortLevelBlueprint> _blueprints = [
    const _SortLevelBlueprint(
      levelId: 'sort-01',
      titleEn: 'Neon Triad',
      titleEs: 'Tríada Neón',
      targetGoals: 2,
      parMoves: 8,
      colors: [HexColor.teal, HexColor.red, HexColor.amber],
      maxStackHeight: 4,
      maxColorsPerStack: 2,
      seed: 1001,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, 0),
          layers: [
            HexColor.teal,
            HexColor.teal,
            HexColor.teal,
            HexColor.teal,
            HexColor.teal,
            HexColor.teal,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, -1),
          layers: [
            HexColor.red,
            HexColor.red,
            HexColor.red,
            HexColor.red,
            HexColor.red,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(-2, 1),
          layers: [
            HexColor.amber,
            HexColor.amber,
            HexColor.amber,
            HexColor.amber,
          ],
        ),
      ],
      openingPieces: [
        [HexColor.teal, HexColor.teal, HexColor.teal, HexColor.teal],
        [HexColor.red, HexColor.red, HexColor.red, HexColor.red, HexColor.red],
        [HexColor.amber, HexColor.amber, HexColor.teal, HexColor.teal],
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-02',
      titleEn: 'Cascade Spark',
      titleEs: 'Chispa en Cascada',
      targetGoals: 3,
      parMoves: 12,
      colors: [HexColor.teal, HexColor.purple, HexColor.red],
      maxStackHeight: 4,
      maxColorsPerStack: 2,
      seed: 1002,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(-1, 0),
          layers: [
            HexColor.purple,
            HexColor.purple,
            HexColor.purple,
            HexColor.purple,
            HexColor.purple,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(1, 0),
          layers: [
            HexColor.teal,
            HexColor.teal,
            HexColor.teal,
            HexColor.teal,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, -2),
          layers: [HexColor.red, HexColor.red, HexColor.red, HexColor.red],
        ),
      ],
      openingPieces: [
        [HexColor.purple, HexColor.purple, HexColor.teal, HexColor.teal],
        [HexColor.red, HexColor.red, HexColor.purple, HexColor.purple],
        [HexColor.teal, HexColor.teal, HexColor.teal, HexColor.teal],
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-03',
      titleEn: 'Prism Ring',
      titleEs: 'Anillo Prisma',
      targetGoals: 3,
      parMoves: 15,
      colors: [HexColor.teal, HexColor.red, HexColor.amber, HexColor.blue],
      maxStackHeight: 5,
      maxColorsPerStack: 2,
      seed: 1003,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, -1),
          layers: [HexColor.blue, HexColor.blue, HexColor.blue, HexColor.blue],
        ),
        SortInitialPlacement(
          coord: HexCoord(1, 1),
          layers: [HexColor.red, HexColor.red, HexColor.red, HexColor.red],
        ),
        SortInitialPlacement(
          coord: HexCoord(-1, 1),
          layers: [
            HexColor.amber,
            HexColor.amber,
            HexColor.amber,
            HexColor.amber,
          ],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-04',
      titleEn: 'Cyber Stacks',
      titleEs: 'Pilas Ciber',
      targetGoals: 4,
      parMoves: 18,
      colors: [HexColor.red, HexColor.blue, HexColor.green, HexColor.amber],
      maxStackHeight: 5,
      maxColorsPerStack: 2,
      seed: 1004,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, 0),
          layers: [
            HexColor.green,
            HexColor.green,
            HexColor.green,
            HexColor.green,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, 0),
          layers: [HexColor.blue, HexColor.blue, HexColor.blue],
        ),
        SortInitialPlacement(
          coord: HexCoord(-2, 0),
          layers: [HexColor.red, HexColor.red, HexColor.red],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-05',
      titleEn: 'Laser Chain',
      titleEs: 'Cadena Láser',
      targetGoals: 5,
      parMoves: 22,
      colors: [HexColor.purple, HexColor.teal, HexColor.red, HexColor.green],
      maxStackHeight: 5,
      maxColorsPerStack: 2,
      seed: 1005,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(1, -1),
          layers: [
            HexColor.purple,
            HexColor.purple,
            HexColor.purple,
            HexColor.purple,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(-1, 1),
          layers: [HexColor.teal, HexColor.teal, HexColor.teal],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, 2),
          layers: [HexColor.green, HexColor.green, HexColor.green],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-06',
      titleEn: 'Synth Spectrum',
      titleEs: 'Espectro Synth',
      targetGoals: 5,
      parMoves: 24,
      colors: [
        HexColor.red,
        HexColor.blue,
        HexColor.green,
        HexColor.amber,
        HexColor.purple,
      ],
      maxStackHeight: 5,
      maxColorsPerStack: 2,
      seed: 1006,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, -2),
          layers: [HexColor.amber, HexColor.amber, HexColor.amber],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, -2),
          layers: [HexColor.purple, HexColor.purple, HexColor.purple],
        ),
        SortInitialPlacement(
          coord: HexCoord(-2, 2),
          layers: [HexColor.blue, HexColor.blue, HexColor.blue],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-07',
      titleEn: 'Arcade Towers',
      titleEs: 'Torres Arcade',
      targetGoals: 6,
      parMoves: 28,
      colors: [
        HexColor.teal,
        HexColor.red,
        HexColor.amber,
        HexColor.purple,
        HexColor.blue,
      ],
      maxStackHeight: 5,
      maxColorsPerStack: 3,
      seed: 1007,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, 0),
          layers: [HexColor.red, HexColor.red, HexColor.teal, HexColor.teal],
        ),
        SortInitialPlacement(
          coord: HexCoord(-2, 1),
          layers: [HexColor.blue, HexColor.blue, HexColor.amber, HexColor.amber],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, -1),
          layers: [
            HexColor.amber,
            HexColor.amber,
            HexColor.purple,
            HexColor.purple,
          ],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-08',
      titleEn: 'Chroma Surge',
      titleEs: 'Oleada Croma',
      targetGoals: 7,
      parMoves: 32,
      colors: [
        HexColor.teal,
        HexColor.green,
        HexColor.amber,
        HexColor.red,
        HexColor.purple,
      ],
      maxStackHeight: 6,
      maxColorsPerStack: 3,
      seed: 1008,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(-1, -1),
          layers: [HexColor.green, HexColor.green, HexColor.red, HexColor.red],
        ),
        SortInitialPlacement(
          coord: HexCoord(1, -1),
          layers: [
            HexColor.purple,
            HexColor.purple,
            HexColor.teal,
            HexColor.teal,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, 1),
          layers: [HexColor.red, HexColor.amber, HexColor.amber, HexColor.amber],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-09',
      titleEn: 'Hexa Spectrum',
      titleEs: 'Espectro Hexa',
      targetGoals: 7,
      parMoves: 34,
      colors: HexColor.values,
      maxStackHeight: 5,
      maxColorsPerStack: 3,
      seed: 1009,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, -2),
          layers: [HexColor.teal, HexColor.teal, HexColor.teal],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, 2),
          layers: [HexColor.red, HexColor.red, HexColor.red],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-10',
      titleEn: 'Overdrive Sort',
      titleEs: 'Orden Overdrive',
      targetGoals: 8,
      parMoves: 38,
      colors: HexColor.values,
      maxStackHeight: 6,
      maxColorsPerStack: 3,
      seed: 1010,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(-2, 0),
          layers: [HexColor.blue, HexColor.blue, HexColor.green, HexColor.green],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, 0),
          layers: [
            HexColor.amber,
            HexColor.amber,
            HexColor.purple,
            HexColor.purple,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, 0),
          layers: [HexColor.red, HexColor.red, HexColor.teal, HexColor.teal],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-11',
      titleEn: 'Pulse Matrix',
      titleEs: 'Matriz de Pulso',
      targetGoals: 10,
      parMoves: 44,
      colors: HexColor.values,
      maxStackHeight: 6,
      maxColorsPerStack: 3,
      seed: 1011,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(-1, 0),
          layers: [HexColor.purple, HexColor.teal, HexColor.teal],
        ),
        SortInitialPlacement(
          coord: HexCoord(1, 0),
          layers: [HexColor.green, HexColor.red, HexColor.red],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, -2),
          layers: [HexColor.blue, HexColor.amber, HexColor.amber],
        ),
        SortInitialPlacement(
          coord: HexCoord(0, 2),
          layers: [HexColor.amber, HexColor.blue, HexColor.blue],
        ),
      ],
    ),
    const _SortLevelBlueprint(
      levelId: 'sort-12',
      titleEn: 'Neon Zenith',
      titleEs: 'Cénit Neón',
      targetGoals: 12,
      parMoves: 52,
      colors: HexColor.values,
      maxStackHeight: 6,
      maxColorsPerStack: 3,
      seed: 1012,
      initialBoard: [
        SortInitialPlacement(
          coord: HexCoord(0, 0),
          layers: [HexColor.red, HexColor.blue, HexColor.teal, HexColor.teal],
        ),
        SortInitialPlacement(
          coord: HexCoord(-2, 2),
          layers: [HexColor.teal, HexColor.amber, HexColor.red, HexColor.red],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, -2),
          layers: [
            HexColor.purple,
            HexColor.green,
            HexColor.amber,
            HexColor.amber,
          ],
        ),
        SortInitialPlacement(
          coord: HexCoord(2, 0),
          layers: [HexColor.amber, HexColor.red, HexColor.green, HexColor.green],
        ),
      ],
    ),
  ];

  /// Returns all 12 built-in Hexa Sort levels constructed via [LevelBuilder].
  static List<LevelDefinition<ColorStack>> allLevels() {
    return List<LevelDefinition<ColorStack>>.unmodifiable(
      _blueprints.map(_buildLevel),
    );
  }

  /// Returns the default first Hexa Sort level (`sort-01`).
  static LevelDefinition<ColorStack> defaultLevel() =>
      _buildLevel(_blueprints.first);

  /// Finds a built-in level by [levelId], throwing [StateError] if absent.
  static LevelDefinition<ColorStack> byId(String levelId) {
    for (final bp in _blueprints) {
      if (bp.levelId == levelId) {
        return _buildLevel(bp);
      }
    }
    throw StateError('Unknown Hexa Sort level: "$levelId".');
  }

  /// Extracts typed [SortInitialPlacement]s from [level.goals].
  static List<SortInitialPlacement> initialBoardOf(
    LevelDefinition<ColorStack> level,
  ) {
    final raw = level.goals['initialBoard'];
    if (raw is! List) {
      return const [];
    }
    final placements = <SortInitialPlacement>[];
    for (final entry in raw) {
      if (entry is SortInitialPlacement) {
        placements.add(entry);
      } else if (entry is Map) {
        placements.add(
          SortInitialPlacement.fromJson(Map<String, dynamic>.from(entry)),
        );
      }
    }
    return placements;
  }

  /// Extracts the active [HexColor] palette from [level.goals].
  static List<HexColor> colorsOf(LevelDefinition<ColorStack> level) {
    final raw = level.goals['colors'];
    if (raw is! List || raw.isEmpty) {
      return const [HexColor.teal, HexColor.red, HexColor.amber];
    }
    final result = <HexColor>[];
    for (final item in raw) {
      if (item is HexColor) {
        result.add(item);
      } else if (item is String) {
        result.add(HexColor.values.byName(item));
      }
    }
    return result.isEmpty
        ? const [HexColor.teal, HexColor.red, HexColor.amber]
        : result;
  }

  /// Serializes a [LevelDefinition<ColorStack>] to a JSON-compatible map (`NFR-008`).
  static Map<String, dynamic> toJson(LevelDefinition<ColorStack> level) {
    final coords = level.shape.coordinates.toList()
      ..sort((a, b) => a.q != b.q ? a.q.compareTo(b.q) : a.r.compareTo(b.r));

    return {
      'gameId': level.gameId,
      'levelId': level.levelId,
      'shape': [
        for (final coord in coords) {'q': coord.q, 'r': coord.r},
      ],
      'pieces': [
        for (final stack in level.pieces)
          {
            'layers': [for (final color in stack.layers) color.name],
          },
      ],
      'goals': {
        'titleEn': level.goals['titleEn'] ?? level.levelId,
        'titleEs': level.goals['titleEs'] ?? level.levelId,
        'targetGoals': level.goals['targetGoals'] ?? 3,
        'parMoves': level.goals['parMoves'] ?? 12,
        'clearThreshold':
            level.goals['clearThreshold'] ?? defaultClearThreshold,
        'maxStackHeight': level.goals['maxStackHeight'] ?? 5,
        'maxColorsPerStack': level.goals['maxColorsPerStack'] ?? 2,
        'seed': level.goals['seed'] ?? 1001,
        'colors': [for (final color in colorsOf(level)) color.name],
        'initialBoard': [
          for (final placement in initialBoardOf(level)) placement.toJson(),
        ],
      },
    };
  }

  /// Parses an external JSON level config into a [LevelDefinition<ColorStack>]
  /// via [LevelBuilder] (`NFR-008`).
  static LevelDefinition<ColorStack> fromJson(Map<String, dynamic> json) {
    final rawShape = json['shape'] as List<dynamic>?;
    final shape = (rawShape == null || rawShape.isEmpty)
        ? BoardShape.hexagon(defaultBoardRadius)
        : BoardShape([
            for (final item in rawShape)
              HexCoord(
                (item as Map<String, dynamic>)['q'] as int,
                item['r'] as int,
              ),
          ]);

    final rawPieces = (json['pieces'] as List<dynamic>? ?? const []);
    final pieces = <ColorStack>[
      for (final rawStack in rawPieces)
        ColorStack([
          for (final name in ((rawStack as Map<String, dynamic>)['layers']
                  as List<dynamic>)
              .cast<String>())
            HexColor.values.byName(name),
        ]),
    ];

    final rawGoals =
        Map<String, dynamic>.from(json['goals'] as Map? ?? const {});
    final rawColors = rawGoals['colors'] as List<dynamic>?;
    final rawInitialBoard = rawGoals['initialBoard'] as List<dynamic>?;

    final goals = <String, Object>{
      if (rawGoals['titleEn'] != null) 'titleEn': rawGoals['titleEn'] as String,
      if (rawGoals['titleEs'] != null) 'titleEs': rawGoals['titleEs'] as String,
      'targetGoals': (rawGoals['targetGoals'] as int?) ?? 3,
      'parMoves': (rawGoals['parMoves'] as int?) ?? 12,
      'clearThreshold':
          (rawGoals['clearThreshold'] as int?) ?? defaultClearThreshold,
      'maxStackHeight': (rawGoals['maxStackHeight'] as int?) ?? 5,
      'maxColorsPerStack': (rawGoals['maxColorsPerStack'] as int?) ?? 2,
      if (rawGoals['seed'] != null) 'seed': rawGoals['seed'] as int,
      if (rawColors != null)
        'colors': List<String>.unmodifiable(rawColors.cast<String>()),
      if (rawInitialBoard != null)
        'initialBoard': List<Map<String, Object>>.unmodifiable([
          for (final entry in rawInitialBoard)
            SortInitialPlacement.fromJson(
              Map<String, dynamic>.from(entry as Map),
            ).toJson(),
        ]),
    };

    final builder = LevelBuilder<ColorStack>()
      ..setGameId((json['gameId'] as String?) ?? gameId)
      ..setLevelId(json['levelId'] as String)
      ..setShape(shape)
      ..setPieces(pieces)
      ..setGoals(goals);

    return builder.build();
  }

  static LevelDefinition<ColorStack> _buildLevel(_SortLevelBlueprint bp) {
    final builder = LevelBuilder<ColorStack>()
      ..setGameId(gameId)
      ..setLevelId(bp.levelId)
      ..setShape(BoardShape.hexagon(defaultBoardRadius))
      ..setPieces([for (final layers in bp.openingPieces) ColorStack(layers)])
      ..setGoals({
        'titleEn': bp.titleEn,
        'titleEs': bp.titleEs,
        'targetGoals': bp.targetGoals,
        'parMoves': bp.parMoves,
        'clearThreshold': defaultClearThreshold,
        'maxStackHeight': bp.maxStackHeight,
        'maxColorsPerStack': bp.maxColorsPerStack,
        'seed': bp.seed,
        'colors': List<String>.unmodifiable([
          for (final color in bp.colors) color.name,
        ]),
        'initialBoard': List<Map<String, Object>>.unmodifiable([
          for (final placement in bp.initialBoard) placement.toJson(),
        ]),
      });

    return builder.build();
  }
}
