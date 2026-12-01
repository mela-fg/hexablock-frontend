/// Immutable axial hexagonal coordinate.
/// Cube coordinate s is derived as -q-r, so q+r+s=0.
final class HexCoord {
  const HexCoord(this.q, this.r);

  final int q;
  final int r;

  int get s => -q - r;

  HexCoord operator +(HexCoord other) => HexCoord(q + other.q, r + other.r);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HexCoord && other.q == q && other.r == r);

  @override
  int get hashCode => Object.hash(q, r);

  @override
  String toString() => 'HexCoord(q: $q, r: $r)';
}
