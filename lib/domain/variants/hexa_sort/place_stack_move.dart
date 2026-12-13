import '../../geometry/hex_coord.dart';
import 'color_stack.dart';

/// Move placing a [ColorStack] from the Hexa Sort tray onto an empty cell (`FR-024`).
final class PlaceStackMove {
  const PlaceStackMove({
    required this.stack,
    required this.target,
    this.trayIndex,
  });

  final ColorStack stack;
  final HexCoord target;

  /// Optional zero-based slot index inside [SortState.tray] used to disambiguate
  /// identical stacks in the same tray.
  final int? trayIndex;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlaceStackMove &&
          other.stack == stack &&
          other.target == target &&
          other.trayIndex == trayIndex;

  @override
  int get hashCode => Object.hash(stack, target, trayIndex);

  @override
  String toString() =>
      'PlaceStackMove(stack: $stack, target: $target, trayIndex: $trayIndex)';
}
