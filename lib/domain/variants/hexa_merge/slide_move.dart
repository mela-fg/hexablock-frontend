import '../../geometry/hex_direction.dart';

/// Move payload sliding all tiles along one of the 6 hexagonal directions.
final class SlideMove {
  const SlideMove(this.direction);

  final HexDirection direction;
}
