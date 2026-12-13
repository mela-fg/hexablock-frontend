import '../../contracts/i_piece_source.dart';
import '../../pieces/poly_hex_piece.dart';

/// Fixed-set piece source for Hexa Fit levels (`FR-017`).
final class FitPieceSource implements IPieceSource<PolyHexPiece> {
  FitPieceSource({required List<PolyHexPiece> pieces})
      : _pieces = List<PolyHexPiece>.unmodifiable(pieces);

  final List<PolyHexPiece> _pieces;
  bool _consumed = false;

  @override
  List<PolyHexPiece> nextBatch() {
    if (_consumed) {
      return const [];
    }
    _consumed = true;
    return _pieces;
  }

  @override
  bool hasRemaining() => !_consumed && _pieces.isNotEmpty;
}
