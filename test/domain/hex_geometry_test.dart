import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_axis.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/geometry/hex_geometry.dart';

void main() {
  group('HexCoord / HexGeometry', () {
    test('should_be_equal_and_derive_s_when_axial_coordinates_match', () {
      // Arrange
      const first = HexCoord(2, -1);
      const second = HexCoord(2, -1);

      // Act
      final coordSet = {first};

      // Assert
      expect(first, second);
      expect(coordSet.contains(second), isTrue);
      expect(first.s, -1);
    });

    test('should_return_six_unique_neighbors_when_querying_origin', () {
      // Arrange
      const origin = HexCoord(0, 0);

      // Act
      final neighbors = HexGeometry.neighbors(origin).toSet();

      // Assert
      expect(neighbors.length, 6);
    });

    test('should_return_to_origin_when_stepping_east_then_west', () {
      // Arrange
      const origin = HexCoord(0, 0);

      // Act
      final east = HexGeometry.step(origin, HexDirection.e);
      final back = HexGeometry.step(east, HexDirection.w);

      // Assert
      expect(east, const HexCoord(1, 0));
      expect(back, origin);
    });

    test('should_rotate_60_degrees_and_restore_when_rotated_six_steps', () {
      // Arrange
      const start = HexCoord(2, -1);

      // Act
      final rotatedOnce = HexGeometry.rotate(start, 1);
      final rotatedFull = HexGeometry.rotate(start, 6);

      // Assert
      expect(rotatedFull, start);
      expect(rotatedOnce, const HexCoord(1, 1));
    });

    test('should_compute_hex_step_distance_when_given_two_coordinates', () {
      // Arrange
      const a = HexCoord(0, 0);
      const b = HexCoord(2, -1);

      // Act
      final distance = HexGeometry.distance(a, b);

      // Assert
      expect(distance, 2);
    });

    test('should_generate_expected_cell_count_when_creating_hexagonal_shapes', () {
      // Arrange & Act
      final radiusFour = BoardShape.hexagon(4);
      final radiusTwo = BoardShape.hexagon(2);

      // Assert
      expect(radiusFour.size, 61);
      expect(radiusTwo.size, 19);
    });

    test('should_return_diameter_cells_when_querying_axis_line_through_origin', () {
      // Arrange
      final shape = BoardShape.hexagon(2);
      const origin = HexCoord(0, 0);

      // Act
      final qLine = HexGeometry.axisLine(shape, origin, HexAxis.q);
      final rLine = HexGeometry.axisLine(shape, origin, HexAxis.r);
      final sLine = HexGeometry.axisLine(shape, origin, HexAxis.s);

      // Assert
      expect(qLine.length, 5);
      expect(rLine.length, 5);
      expect(sLine.length, 5);
    });
  });
}
