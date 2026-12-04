import '../../contracts/i_mergeable.dart';

/// Result of sliding and merging a single hex line toward index 0.
final class LineMergeOutcome<TCell> {
  LineMergeOutcome({
    required List<TCell?> line,
    required List<TCell> mergedTiles,
    required this.changed,
  })  : line = List<TCell?>.unmodifiable(line),
        mergedTiles = List<TCell>.unmodifiable(mergedTiles);

  final List<TCell?> line;
  final List<TCell> mergedTiles;
  final bool changed;
}

/// Bounded-generic single-pass 2048-style line merger scoped to mergeable tiles.
final class TileMerger<TCell extends IMergeable<TCell>> {
  const TileMerger();

  /// Slides non-null tiles toward index 0, merging adjacent compatible pairs
  /// at most once per turn while preserving the original [line] length.
  LineMergeOutcome<TCell> slideAndMerge(List<TCell?> line) {
    final compact = <TCell>[
      for (final cell in line)
        if (cell != null) cell,
    ];

    final mergedLine = <TCell>[];
    final mergedTiles = <TCell>[];
    var index = 0;
    while (index < compact.length) {
      if (index + 1 < compact.length &&
          compact[index].canMergeWith(compact[index + 1])) {
        final merged = compact[index].mergeWith(compact[index + 1]);
        mergedLine.add(merged);
        mergedTiles.add(merged);
        index += 2;
      } else {
        mergedLine.add(compact[index]);
        index += 1;
      }
    }

    final padded = <TCell?>[
      ...mergedLine,
      for (var i = mergedLine.length; i < line.length; i++) null,
    ];

    var changed = false;
    for (var i = 0; i < line.length; i++) {
      if (line[i] != padded[i]) {
        changed = true;
        break;
      }
    }

    return LineMergeOutcome<TCell>(
      line: padded,
      mergedTiles: mergedTiles,
      changed: changed,
    );
  }
}
