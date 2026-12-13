import 'package:hexablock_frontend/domain/contracts/i_piece_source.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';

/// Deterministic fixed-batch [IPieceSource] double for Hexa Lines tests.
final class FixedLinesPieceSource implements IPieceSource<PolyHexPiece> {
  FixedLinesPieceSource(this._batches);

  final List<List<PolyHexPiece>> _batches;
  int _index = 0;

  @override
  bool hasRemaining() => true;

  @override
  List<PolyHexPiece> nextBatch() {
    final batch = _batches[_index % _batches.length];
    _index++;
    return batch;
  }
}

/// Deterministic fixed-value [IPieceSource] double for Hexa Merge tests.
final class FixedMergeTileSource implements IPieceSource<MergeTile> {
  FixedMergeTileSource(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  bool hasRemaining() => true;

  @override
  List<MergeTile> nextBatch() {
    final value = _values[_index % _values.length];
    _index++;
    return [MergeTile(value)];
  }
}
