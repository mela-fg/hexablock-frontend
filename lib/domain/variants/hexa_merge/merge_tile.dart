import '../../contracts/i_mergeable.dart';

/// Immutable power-of-two tile for Hexa Merge implementing [IMergeable].
final class MergeTile implements IMergeable<MergeTile> {
  MergeTile(this.value) {
    if (value < 2) {
      throw ArgumentError.value(value, 'value', 'Must be at least 2.');
    }
  }

  final int value;

  @override
  bool canMergeWith(MergeTile other) => value == other.value;

  @override
  MergeTile mergeWith(MergeTile other) {
    if (!canMergeWith(other)) {
      throw ArgumentError(
        'Cannot merge tiles with different values ($value vs ${other.value}).',
      );
    }
    return MergeTile(value * 2);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is MergeTile && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'MergeTile($value)';
}
