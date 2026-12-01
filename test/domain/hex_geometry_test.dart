import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_axis.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/geometry/hex_geometry.dart';

void main() {
  group('HexCoord / HexGeometry', () {
    test('same_axial_coordinates_have_value_equality', () {
      expect(const HexCoord(2, -1), const HexCoord(2, -1));
      expect({const HexCoord(2, -1)}.contains(const HexCoord(2, -1)), isTrue);
      expect(const HexCoord(2, -1).s, -1);
    });

    test('center_has_six_unique_neighbors', () {
      expect(HexGeometry.neighbors(const HexCoord(0, 0)).toSet().length, 6);
    });

    test('moving_east_and_back_returns_to_origin', () {
      final east = HexGeometry.step(const HexCoord(0, 0), HexDirection.e);
      expect(east, const HexCoord(1, 0));
      expect(HexGeometry.step(east, HexDirection.w), const HexCoord(0, 0));
    });

    test('six_clockwise_rotations_restore_original_coordinate', () {
      const start = HexCoord(2, -1);
      expect(HexGeometry.rotate(start, 6), start);
      expect(HexGeometry.rotate(start, 1), const HexCoord(1, 1));
    });

    test('distance_counts_hex_steps', () {
      expect(HexGeometry.distance(const HexCoord(0, 0), const HexCoord(2, -1)), 2);
    });

    test('radius_four_has_61_cells_and_radius_two_has_19', () {
      expect(BoardShape.hexagon(4).size, 61);
      expect(BoardShape.hexagon(2).size, 19);
    });

    test('an_axis_line_through_origin_has_diameter_cells', () {
      final shape = BoardShape.hexagon(2);
      expect(HexGeometry.axisLine(shape, const HexCoord(0, 0), HexAxis.q).length, 5);
      expect(HexGeometry.axisLine(shape, const HexCoord(0, 0), HexAxis.r).length, 5);
      expect(HexGeometry.axisLine(shape, const HexCoord(0, 0), HexAxis.s).length, 5);
    });
  });
}
