import '../../contracts/i_piece_source.dart';
import '../../contracts/i_random_seeded.dart';
import '../../engine/seeded_random.dart';
import '../../pieces/hex_color.dart';
import 'color_stack.dart';

/// Generates 3-stack trays for Hexa Sort using predefined opening stacks
/// followed by deterministic seeded stack generation (`FR-024`, `NFR-005`).
final class SortPieceSource implements IPieceSource<ColorStack> {
  SortPieceSource({
    IRandomSeeded? rng,
    List<ColorStack> predefinedStacks = const [],
    List<HexColor> palette = const [
      HexColor.teal,
      HexColor.red,
      HexColor.amber,
    ],
    this.batchSize = 3,
    this.minStackHeight = 2,
    this.maxStackHeight = 5,
    this.maxColorsPerStack = 2,
    this.finite = false,
  })  : _rng = rng ?? SeededRandom(DateTime.now().microsecondsSinceEpoch),
        _queue = List<ColorStack>.of(predefinedStacks),
        _palette = List<HexColor>.unmodifiable(
          palette.isEmpty ? HexColor.values : palette,
        ) {
    if (batchSize <= 0) {
      throw ArgumentError.value(batchSize, 'batchSize', 'Must be positive.');
    }
    if (minStackHeight <= 0 || maxStackHeight < minStackHeight) {
      throw ArgumentError(
        'Invalid stack height bounds: min=$minStackHeight, max=$maxStackHeight.',
      );
    }
    if (maxColorsPerStack <= 0) {
      throw ArgumentError.value(
        maxColorsPerStack,
        'maxColorsPerStack',
        'Must be positive.',
      );
    }
  }

  final IRandomSeeded _rng;
  final List<ColorStack> _queue;
  final List<HexColor> _palette;
  final int batchSize;
  final int minStackHeight;
  final int maxStackHeight;
  final int maxColorsPerStack;
  final bool finite;
  int _cursor = 0;

  @override
  bool hasRemaining() => !finite || _cursor < _queue.length;

  @override
  List<ColorStack> nextBatch() {
    final batch = <ColorStack>[];
    for (var i = 0; i < batchSize; i++) {
      if (_cursor < _queue.length) {
        batch.add(_queue[_cursor++]);
      } else if (!finite) {
        batch.add(_generateRandomStack());
      } else {
        break;
      }
    }
    return List<ColorStack>.unmodifiable(batch);
  }

  ColorStack _generateRandomStack() {
    final effectiveMaxBands =
        maxColorsPerStack < _palette.length ? maxColorsPerStack : _palette.length;
    final bandCount = 1 + _rng.nextInt(effectiveMaxBands);
    final totalHeight = minStackHeight +
        _rng.nextInt(maxStackHeight - minStackHeight + 1);
    final effectiveBands = bandCount > totalHeight ? totalHeight : bandCount;

    final layers = <HexColor>[];
    var remainingHeight = totalHeight;
    HexColor? previousColor;

    for (var band = 0; band < effectiveBands; band++) {
      final bandsLeftAfter = effectiveBands - band - 1;
      final maxForBand = remainingHeight - bandsLeftAfter;
      final bandSize = bandsLeftAfter == 0
          ? remainingHeight
          : 1 + _rng.nextInt(maxForBand);

      final color = _pickDistinctColor(previousColor);
      previousColor = color;
      for (var t = 0; t < bandSize; t++) {
        layers.add(color);
      }
      remainingHeight -= bandSize;
    }

    return ColorStack(layers);
  }

  HexColor _pickDistinctColor(HexColor? exclude) {
    if (_palette.length == 1 || exclude == null) {
      return _palette[_rng.nextInt(_palette.length)];
    }
    final candidates = _palette.where((c) => c != exclude).toList();
    return candidates[_rng.nextInt(candidates.length)];
  }
}
