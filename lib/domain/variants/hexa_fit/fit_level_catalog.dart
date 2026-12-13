import '../../geometry/board_shape.dart';
import '../../geometry/hex_coord.dart';
import '../../levels/level_builder.dart';
import '../../levels/level_definition.dart';
import '../../pieces/hex_color.dart';
import '../../pieces/piece_id.dart';
import '../../pieces/poly_hex_piece.dart';

/// Solution placement for a single piece in a built-in Hexa Fit level.
final class FitSolutionPlacement {
  const FitSolutionPlacement({
    required this.pieceId,
    required this.anchor,
    required this.rotationToSolve,
  });

  final PieceId pieceId;
  final HexCoord anchor;

  /// Number of clockwise 60° steps needed from the tray orientation to solve.
  final int rotationToSolve;
}

final class _PieceCluster {
  const _PieceCluster({
    required this.id,
    required this.color,
    required this.coords,
    this.initialRotation = 0,
  });

  final String id;
  final HexColor color;
  final List<HexCoord> coords;
  final int initialRotation;
}

final class _LevelBlueprint {
  const _LevelBlueprint({
    required this.levelId,
    required this.titleEn,
    required this.titleEs,
    required this.parSeconds,
    required this.clusters,
  });

  final String levelId;
  final String titleEn;
  final String titleEs;
  final int parSeconds;
  final List<_PieceCluster> clusters;
}

/// Pure-Dart catalog of 15 mathematically verified solvable Hexa Fit levels
/// (`FR-017`, `NFR-008`) plus JSON codec for external level definitions.
abstract final class FitLevelCatalog {
  static const String gameId = 'hexa-fit';

  static final List<_LevelBlueprint> _blueprints = [
    const _LevelBlueprint(
      levelId: 'fit-01',
      titleEn: 'Hex Bloom',
      titleEs: 'Flor Hexagonal',
      parSeconds: 30,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.teal,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1)],
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.red,
          coords: [HexCoord(-1, 0), HexCoord(-1, 1)],
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.amber,
          coords: [HexCoord(0, -1), HexCoord(1, -1)],
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-02',
      titleEn: 'First Twist',
      titleEs: 'Primer Giro',
      parSeconds: 35,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.purple,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(1, -1)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.blue,
          coords: [HexCoord(0, -1), HexCoord(-1, 0)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.green,
          coords: [HexCoord(-1, 1), HexCoord(0, 1)],
          initialRotation: 1,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-03',
      titleEn: 'Neon Diamond',
      titleEs: 'Diamante Neón',
      parSeconds: 40,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.red,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)],
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.teal,
          coords: [HexCoord(0, 1), HexCoord(1, 1), HexCoord(0, 2)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.amber,
          coords: [HexCoord(2, 1), HexCoord(1, 2), HexCoord(2, 2)],
          initialRotation: 2,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-04',
      titleEn: 'Twin Petal',
      titleEs: 'Doble Pétalo',
      parSeconds: 45,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.blue,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.green,
          coords: [HexCoord(0, 1), HexCoord(1, 1), HexCoord(1, 2)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.purple,
          coords: [HexCoord(0, -1), HexCoord(1, -1)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.red,
          coords: [HexCoord(2, -1), HexCoord(3, -1)],
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-05',
      titleEn: 'Star Wing',
      titleEs: 'Ala Estelar',
      parSeconds: 50,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.amber,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.teal,
          coords: [HexCoord(-1, 0), HexCoord(-1, 1), HexCoord(-2, 1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.purple,
          coords: [HexCoord(0, -1), HexCoord(1, -1), HexCoord(2, -1)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.red,
          coords: [HexCoord(1, 1), HexCoord(2, 0)],
          initialRotation: 1,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-06',
      titleEn: 'Synth Ring',
      titleEs: 'Anillo Synth',
      parSeconds: 55,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.red,
          coords: [HexCoord(2, 0), HexCoord(2, -1), HexCoord(2, -2)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.blue,
          coords: [HexCoord(1, -2), HexCoord(0, -2), HexCoord(-1, -1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.green,
          coords: [HexCoord(-2, 0), HexCoord(-2, 1), HexCoord(-2, 2)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.amber,
          coords: [HexCoord(-1, 2), HexCoord(0, 2), HexCoord(1, 1)],
          initialRotation: 4,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-07',
      titleEn: 'Chevron Bridge',
      titleEs: 'Puente Chevron',
      parSeconds: 55,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.teal,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.purple,
          coords: [HexCoord(0, 1), HexCoord(1, 1), HexCoord(2, 1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.amber,
          coords: [HexCoord(-1, 1), HexCoord(-1, 2), HexCoord(0, 2)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.red,
          coords: [HexCoord(1, -1), HexCoord(2, -1), HexCoord(3, -1)],
          initialRotation: 4,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-08',
      titleEn: 'Laser Crown',
      titleEs: 'Corona Láser',
      parSeconds: 60,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.blue,
          coords: [
            HexCoord(0, 0),
            HexCoord(1, 0),
            HexCoord(2, 0),
            HexCoord(1, -1),
          ],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.green,
          coords: [HexCoord(-1, 0), HexCoord(-1, 1), HexCoord(0, 1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.red,
          coords: [HexCoord(1, 1), HexCoord(2, 1), HexCoord(3, 0)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.amber,
          coords: [HexCoord(0, -1), HexCoord(0, -2), HexCoord(1, -2)],
          initialRotation: 4,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-09',
      titleEn: 'Hourglass',
      titleEs: 'Reloj de Arena',
      parSeconds: 65,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.purple,
          coords: [HexCoord(-1, -1), HexCoord(0, -1), HexCoord(1, -1)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.teal,
          coords: [HexCoord(0, -2), HexCoord(1, -2), HexCoord(2, -2)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.amber,
          coords: [HexCoord(0, 0), HexCoord(1, 0)],
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.red,
          coords: [HexCoord(-1, 1), HexCoord(0, 1), HexCoord(1, 1)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.blue,
          coords: [HexCoord(-2, 2), HexCoord(-1, 2), HexCoord(0, 2)],
          initialRotation: 4,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-10',
      titleEn: 'Prism Delta',
      titleEs: 'Prisma Delta',
      parSeconds: 70,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.red,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.blue,
          coords: [HexCoord(2, 0), HexCoord(3, 0), HexCoord(4, 0)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.green,
          coords: [HexCoord(1, 1), HexCoord(2, 1), HexCoord(3, 1)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.amber,
          coords: [HexCoord(0, 2), HexCoord(1, 2), HexCoord(2, 2)],
          initialRotation: 4,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.purple,
          coords: [HexCoord(0, 3), HexCoord(1, 3), HexCoord(0, 4)],
          initialRotation: 5,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-11',
      titleEn: 'Arcade Grid',
      titleEs: 'Malla Arcade',
      parSeconds: 75,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.teal,
          coords: [
            HexCoord(0, 0),
            HexCoord(1, 0),
            HexCoord(2, 0),
            HexCoord(0, 1),
          ],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.red,
          coords: [HexCoord(3, 0), HexCoord(2, 1), HexCoord(3, 1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.amber,
          coords: [HexCoord(1, 1), HexCoord(0, 2), HexCoord(1, 2)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.purple,
          coords: [HexCoord(2, 2), HexCoord(3, 2), HexCoord(3, 3)],
          initialRotation: 4,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.blue,
          coords: [HexCoord(0, 3), HexCoord(1, 3), HexCoord(2, 3)],
          initialRotation: 5,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-12',
      titleEn: 'Comet Core',
      titleEs: 'Núcleo Cometa',
      parSeconds: 80,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.green,
          coords: [
            HexCoord(0, -2),
            HexCoord(1, -2),
            HexCoord(2, -2),
            HexCoord(1, -1),
          ],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.blue,
          coords: [HexCoord(-1, -1), HexCoord(0, -1), HexCoord(0, 0)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.red,
          coords: [
            HexCoord(-1, 0),
            HexCoord(-2, 1),
            HexCoord(-1, 1),
            HexCoord(-2, 2),
          ],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.amber,
          coords: [HexCoord(1, 0), HexCoord(2, -1), HexCoord(1, 1)],
          initialRotation: 4,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.purple,
          coords: [HexCoord(-1, 2), HexCoord(0, 2), HexCoord(0, 1)],
          initialRotation: 5,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-13',
      titleEn: 'Twin Core',
      titleEs: 'Núcleo Gemelo',
      parSeconds: 85,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.red,
          coords: [HexCoord(-1, -1), HexCoord(0, -1), HexCoord(1, -1)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.teal,
          coords: [HexCoord(2, -1), HexCoord(2, 0), HexCoord(1, 0)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.amber,
          coords: [HexCoord(-2, 0), HexCoord(-1, 0), HexCoord(0, 0)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.purple,
          coords: [HexCoord(-2, 1), HexCoord(-1, 1), HexCoord(0, 1)],
          initialRotation: 4,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.blue,
          coords: [HexCoord(1, 1), HexCoord(2, 1), HexCoord(1, 2)],
          initialRotation: 5,
        ),
        _PieceCluster(
          id: 'p6',
          color: HexColor.green,
          coords: [HexCoord(-2, 2), HexCoord(-1, 2), HexCoord(0, 2)],
          initialRotation: 2,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-14',
      titleEn: 'Hex Fortress',
      titleEs: 'Fortaleza Hex',
      parSeconds: 90,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.red,
          coords: [
            HexCoord(0, -2),
            HexCoord(1, -2),
            HexCoord(2, -2),
            HexCoord(2, -1),
          ],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.blue,
          coords: [HexCoord(-1, -1), HexCoord(0, -1), HexCoord(1, -1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.green,
          coords: [HexCoord(-2, 0), HexCoord(-1, 0), HexCoord(0, 0)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.amber,
          coords: [HexCoord(1, 0), HexCoord(2, 0), HexCoord(1, 1)],
          initialRotation: 4,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.purple,
          coords: [HexCoord(-2, 1), HexCoord(-1, 1), HexCoord(-2, 2)],
          initialRotation: 5,
        ),
        _PieceCluster(
          id: 'p6',
          color: HexColor.teal,
          coords: [HexCoord(0, 1), HexCoord(-1, 2), HexCoord(0, 2)],
          initialRotation: 2,
        ),
      ],
    ),
    const _LevelBlueprint(
      levelId: 'fit-15',
      titleEn: 'Synth Master',
      titleEs: 'Maestro Synth',
      parSeconds: 100,
      clusters: [
        _PieceCluster(
          id: 'p1',
          color: HexColor.purple,
          coords: [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, -1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p2',
          color: HexColor.red,
          coords: [HexCoord(0, -2), HexCoord(1, -2), HexCoord(2, -2)],
          initialRotation: 3,
        ),
        _PieceCluster(
          id: 'p3',
          color: HexColor.teal,
          coords: [HexCoord(1, -1), HexCoord(2, -1), HexCoord(2, 0)],
          initialRotation: 4,
        ),
        _PieceCluster(
          id: 'p4',
          color: HexColor.amber,
          coords: [HexCoord(-1, -1), HexCoord(-2, 0), HexCoord(-1, 0)],
          initialRotation: 5,
        ),
        _PieceCluster(
          id: 'p5',
          color: HexColor.blue,
          coords: [HexCoord(-2, 1), HexCoord(-1, 1), HexCoord(-2, 2)],
          initialRotation: 1,
        ),
        _PieceCluster(
          id: 'p6',
          color: HexColor.green,
          coords: [HexCoord(0, 1), HexCoord(1, 1)],
          initialRotation: 2,
        ),
        _PieceCluster(
          id: 'p7',
          color: HexColor.red,
          coords: [HexCoord(-1, 2), HexCoord(0, 2)],
          initialRotation: 3,
        ),
      ],
    ),
  ];

  /// Returns all 15 built-in Hexa Fit levels constructed via [LevelBuilder].
  static List<LevelDefinition<PolyHexPiece>> allLevels() {
    return List<LevelDefinition<PolyHexPiece>>.unmodifiable(
      _blueprints.map(_buildLevel),
    );
  }

  /// Returns the default (first) Hexa Fit level (`fit-01`).
  static LevelDefinition<PolyHexPiece> defaultLevel() =>
      _buildLevel(_blueprints.first);

  /// Looks up a built-in level by [levelId], throwing [StateError] if absent.
  static LevelDefinition<PolyHexPiece> byId(String levelId) {
    for (final bp in _blueprints) {
      if (bp.levelId == levelId) {
        return _buildLevel(bp);
      }
    }
    throw StateError('Unknown Hexa Fit level: $levelId.');
  }

  /// Returns the verified solution placements for a built-in [levelId].
  static List<FitSolutionPlacement> solutionFor(String levelId) {
    for (final bp in _blueprints) {
      if (bp.levelId == levelId) {
        return [
          for (final cluster in bp.clusters)
            FitSolutionPlacement(
              pieceId: PieceId('${bp.levelId}-${cluster.id}'),
              anchor: cluster.coords.first,
              rotationToSolve: (6 - (cluster.initialRotation % 6)) % 6,
            ),
        ];
      }
    }
    throw StateError('Unknown Hexa Fit level: $levelId.');
  }

  /// Parses a [LevelDefinition] from a JSON map (`NFR-008`).
  static LevelDefinition<PolyHexPiece> fromJson(Map<String, dynamic> json) {
    final rawCoords = (json['shape'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((c) => HexCoord(c['q'] as int, c['r'] as int));

    final rawPieces = (json['pieces'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((p) {
      final offsets = (p['offsets'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((o) => HexCoord(o['q'] as int, o['r'] as int));
      final colorName = p['color'] as String;
      final color = HexColor.values.firstWhere(
        (c) => c.name == colorName,
        orElse: () => HexColor.teal,
      );
      return PolyHexPiece(
        id: PieceId(p['id'] as String),
        offsets: offsets,
        color: color,
      );
    }).toList();

    final rawGoals = (json['goals'] as Map<String, dynamic>? ?? const {})
        .map((key, value) => MapEntry(key, value as Object));

    final builder = LevelBuilder<PolyHexPiece>()
      ..setGameId((json['gameId'] as String?) ?? gameId)
      ..setLevelId(json['levelId'] as String)
      ..setShape(BoardShape(rawCoords))
      ..setPieces(rawPieces)
      ..setGoals(rawGoals);
    return builder.build();
  }

  /// Serializes a [LevelDefinition] into a JSON-compatible map (`NFR-008`).
  static Map<String, Object> toJson(LevelDefinition<PolyHexPiece> level) {
    return {
      'gameId': level.gameId,
      'levelId': level.levelId,
      'shape': [
        for (final c in level.shape.coordinates) {'q': c.q, 'r': c.r},
      ],
      'pieces': [
        for (final p in level.pieces)
          {
            'id': p.id.value,
            'color': p.color.name,
            'offsets': [
              for (final o in p.offsets) {'q': o.q, 'r': o.r},
            ],
          },
      ],
      'goals': level.goals,
    };
  }

  static LevelDefinition<PolyHexPiece> _buildLevel(_LevelBlueprint bp) {
    final allCoords = <HexCoord>[];
    final pieces = <PolyHexPiece>[];

    for (final cluster in bp.clusters) {
      allCoords.addAll(cluster.coords);
      final anchor = cluster.coords.first;
      final normalizedOffsets = [
        for (final c in cluster.coords) HexCoord(c.q - anchor.q, c.r - anchor.r),
      ];
      final basePiece = PolyHexPiece(
        id: PieceId('${bp.levelId}-${cluster.id}'),
        offsets: normalizedOffsets,
        color: cluster.color,
      );
      pieces.add(
        cluster.initialRotation % 6 == 0
            ? basePiece
            : basePiece.rotate(cluster.initialRotation),
      );
    }

    final builder = LevelBuilder<PolyHexPiece>()
      ..setGameId(gameId)
      ..setLevelId(bp.levelId)
      ..setShape(BoardShape(allCoords))
      ..setPieces(pieces)
      ..setGoals({
        'parMoves': pieces.length,
        'parSeconds': bp.parSeconds,
        'titleEn': bp.titleEn,
        'titleEs': bp.titleEs,
      });

    return builder.build();
  }
}
