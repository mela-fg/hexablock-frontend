import 'package:flutter_test/flutter_test.dart';

import 'api/app_ui_api_tests.dart';
import 'mothers/widget_ui_mother.dart';

void main() {
  group('HexLayoutMath (Pointy-Top Projection & Gesture Math)', () {
    test('should_map_swipe_vectors_to_six_hex_directions_when_using_hex_layout_math', () {
      // Given
      final api = HexLayoutMathApiTest();
      api.given_board_canvas(
        shape: WidgetUiMother.hexagonShape(radius: 2),
        canvasSize: WidgetUiMother.squareCanvas(300),
      );

      // When
      api.when_hit_testing_center_and_mapping_swipes(
        directionalDeltas: WidgetUiMother.sixDirectionSwipeDeltas(),
        shortDelta: WidgetUiMother.shortSwipeDelta(),
      );

      // Then
      api.then_center_hit_and_six_directions_match(WidgetUiMother.origin());
    });

    test('should_round_pixels_and_snap_piece_origin_when_using_hex_layout_math', () {
      // Given
      final api = HexLayoutMathApiTest();
      api.given_board_canvas(
        shape: WidgetUiMother.hexagonShape(radius: 4),
        canvasSize: WidgetUiMother.squareCanvas(360),
      );
      api.given_piece_offsets_and_sample_points(
        pieceOffsets: WidgetUiMother.twoCellHorizontalOffsets(),
        targetAxial: WidgetUiMother.coord(2, -1),
        jitter: WidgetUiMother.nearPointOffset(),
      );

      // When
      api.when_rounding_pixels_and_snapping_piece_origins(
        outOfBoundsPoint: WidgetUiMother.farOutOfBoundsOffset(),
      );

      // Then
      api.then_pixel_rounding_and_piece_snapping_match(
        expectedRounded: WidgetUiMother.coord(2, -1),
        expectedSnapped: WidgetUiMother.origin(),
      );
    });
  });
}
