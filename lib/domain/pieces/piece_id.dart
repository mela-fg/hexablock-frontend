/// Typed identifier for poly-hex pieces across Hexa Lines and Hexa Fit.
final class PieceId {
  const PieceId(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is PieceId && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'PieceId($value)';
}
