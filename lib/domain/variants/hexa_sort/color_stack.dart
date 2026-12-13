import '../../pieces/hex_color.dart';

/// Immutable vertical stack of colored hexagonal tiles (`FR-024`).
///
/// [layers] are stored bottom-to-top, so `layers.last` is the exposed top tile.
final class ColorStack {
  ColorStack(Iterable<HexColor> layers)
      : layers = List<HexColor>.unmodifiable(layers);

  /// Creates an empty stack with zero tiles.
  const ColorStack.empty() : layers = const [];

  /// Creates a uniform stack containing [count] tiles of [color].
  factory ColorStack.uniform(HexColor color, int count) {
    if (count < 0) {
      throw ArgumentError.value(count, 'count', 'Count cannot be negative.');
    }
    return ColorStack(List<HexColor>.filled(count, color));
  }

  /// Ordered tile colors from bottom (`index 0`) to top (`index length - 1`).
  final List<HexColor> layers;

  /// Total number of tiles in this stack.
  int get length => layers.length;

  /// Whether the stack contains no tiles.
  bool get isEmpty => layers.isEmpty;

  /// Whether the stack contains at least one tile.
  bool get isNotEmpty => layers.isNotEmpty;

  /// Color of the topmost tile, or `null` if the stack is empty.
  HexColor? get topColor => layers.isEmpty ? null : layers.last;

  /// Number of contiguous tiles at the top matching [topColor].
  int get topCount {
    if (layers.isEmpty) {
      return 0;
    }
    final top = layers.last;
    var count = 0;
    for (var i = layers.length - 1; i >= 0; i--) {
      if (layers[i] != top) {
        break;
      }
      count++;
    }
    return count;
  }

  /// Whether every tile in this non-empty stack shares the same color.
  bool get isUniform => layers.isNotEmpty && topCount == layers.length;

  /// Returns a new [ColorStack] with the contiguous top color group removed.
  ColorStack popTopGroup() {
    if (layers.isEmpty) {
      return const ColorStack.empty();
    }
    final remainingLength = layers.length - topCount;
    if (remainingLength == 0) {
      return const ColorStack.empty();
    }
    return ColorStack(layers.sublist(0, remainingLength));
  }

  /// Returns a new [ColorStack] with [count] tiles of [color] pushed on top.
  ColorStack pushTopGroup(HexColor color, int count) {
    if (count < 0) {
      throw ArgumentError.value(count, 'count', 'Count cannot be negative.');
    }
    if (count == 0) {
      return this;
    }
    return ColorStack([
      ...layers,
      for (var i = 0; i < count; i++) color,
    ]);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! ColorStack || other.layers.length != layers.length) {
      return false;
    }
    for (var i = 0; i < layers.length; i++) {
      if (other.layers[i] != layers[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(layers);

  @override
  String toString() =>
      'ColorStack(${layers.map((color) => color.name).join(', ')})';
}
