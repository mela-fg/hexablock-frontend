import '../../contracts/i_piece_source.dart';
import '../../contracts/i_random_seeded.dart';
import '../../engine/seeded_random.dart';
import 'merge_tile.dart';

/// Generates `MergeTile(2)` (90%) or `MergeTile(4)` (10%) using [IRandomSeeded].
final class MergePieceSource implements IPieceSource<MergeTile> {
  MergePieceSource({IRandomSeeded? rng})
      : rng = rng ?? SeededRandom(DateTime.now().microsecondsSinceEpoch);

  final IRandomSeeded rng;

  @override
  bool hasRemaining() => true;

  @override
  List<MergeTile> nextBatch() {
    final value = rng.nextInt(10) == 0 ? 4 : 2;
    return List<MergeTile>.unmodifiable([MergeTile(value)]);
  }
}
