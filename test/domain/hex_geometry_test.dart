import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';

import 'api/domain_core_api_tests.dart';
import 'mothers/domain_core_mother.dart';

void main() {
  group('HexCoord / HexGeometry', () {
    test('should_be_equal_and_derive_s_when_axial_coordinates_match', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_coordinate_pair(
        DomainCoreMother.coord(2, -1),
        DomainCoreMother.coord(2, -1),
      );

      // When
      api.when_inserting_first_into_set();

      // Then
      api.then_coordinates_are_equal_with_derived_s(-1);
    });

    test('should_return_six_unique_neighbors_when_querying_origin', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_single_coordinate(DomainCoreMother.origin());

      // When
      api.when_querying_unique_neighbors();

      // Then
      api.then_unique_neighbor_count_is(6);
    });

    test('should_return_to_origin_when_stepping_east_then_west', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_single_coordinate(DomainCoreMother.origin());

      // When
      api.when_stepping_there_and_back(HexDirection.e, HexDirection.w);

      // Then
      api.then_step_reaches_and_returns(
        expectedIntermediate: DomainCoreMother.coord(1, 0),
        expectedReturn: DomainCoreMother.origin(),
      );
    });

    test('should_rotate_60_degrees_and_restore_when_rotated_six_steps', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_single_coordinate(DomainCoreMother.coord(2, -1));

      // When
      api.when_rotating_one_and_six_steps();

      // Then
      api.then_rotation_matches_60_degrees_and_restores_full_turn(
        DomainCoreMother.coord(1, 1),
      );
    });

    test('should_compute_hex_step_distance_when_given_two_coordinates', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_coordinate_pair(
        DomainCoreMother.origin(),
        DomainCoreMother.coord(2, -1),
      );

      // When
      api.when_computing_distance();

      // Then
      api.then_distance_is(2);
    });

    test('should_generate_expected_cell_count_when_creating_hexagonal_shapes', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_radii_inputs();

      // When
      api.when_creating_hexagonal_shapes(firstRadius: 4, secondRadius: 2);

      // Then
      api.then_shape_sizes_are(expectedFirstSize: 61, expectedSecondSize: 19);
    });

    test('should_return_diameter_cells_when_querying_axis_line_through_origin', () {
      // Given
      final api = HexGeometryApiTest();
      api.given_board_shape_and_origin(
        DomainCoreMother.hexagonShape(radius: 2),
        DomainCoreMother.origin(),
      );

      // When
      api.when_querying_all_three_axis_lines();

      // Then
      api.then_each_axis_line_has_length(5);
    });
  });
}
