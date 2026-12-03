import '../geometry/board_shape.dart';
import '../geometry/hex_axis.dart';
import '../geometry/hex_coord.dart';
import '../geometry/hex_geometry.dart';
import 'cell.dart';

/// The same board implementation can hold colors, stacks, IDs or numbers.
final class HexBoard<TCell> {
  HexBoard._(this.shape, this._cells);

  factory HexBoard.empty(BoardShape shape) {
    final cells = <HexCoord, Cell<TCell>>{
      for (final coord in shape.coordinates)
        coord: Cell<TCell>(position: coord),
    };
    return HexBoard._(shape, cells);
  }

  final BoardShape shape;
  final Map<HexCoord, Cell<TCell>> _cells;

  int get cellCount => _cells.length;
  bool contains(HexCoord coord) => shape.contains(coord);

  Cell<TCell>? getCell(HexCoord coord) => _cells[coord];
  TCell? getContent(HexCoord coord) => getCell(coord)?.content;

  void setContent(HexCoord coord, TCell? value) {
    if (!contains(coord)) {
      throw ArgumentError.value(coord, 'coord', 'Not on board');
    }
    _cells[coord] = Cell<TCell>(position: coord, content: value);
  }

  List<HexCoord> getNeighbors(HexCoord coord) {
    if (!contains(coord)) {
      throw ArgumentError.value(coord, 'coord', 'Not on board');
    }
    return HexGeometry.neighbors(coord).where(contains).toList();
  }

  List<HexCoord> getAxisLine(HexCoord coord, HexAxis axis) =>
      HexGeometry.axisLine(shape, coord, axis);

   
  /// Creates an independent board with the same cell contents.
  ///
  /// Cell contents must be immutable for this copy to
  /// provide full isolation between game turns.
  HexBoard<TCell> copy() {
    return HexBoard<TCell>._(
      shape,
      Map<HexCoord, Cell<TCell>>.of(_cells),
    );
  }
   
}
