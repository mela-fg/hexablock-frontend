import '../geometry/hex_coord.dart';

/// Immutable cell; HexBoard controls replacement of cell contents.
final class Cell<TCell> {
  const Cell({required this.position, this.content});

  final HexCoord position;
  final TCell? content;

  bool get isEmpty => content == null;
}
