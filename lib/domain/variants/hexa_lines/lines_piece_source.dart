import '../../contracts/i_piece_source.dart';
import '../../contracts/i_random_seeded.dart';
import '../../engine/seeded_random.dart';
import '../../pieces/hex_color.dart';
import '../../pieces/piece_id.dart';
import '../../pieces/poly_hex_piece.dart';
import 'lines_piece_catalog.dart';

/// Generates 3-piece trays for Hexa Lines using an injectable [IRandomSeeded].
final class LinesPieceSource implements IPieceSource<PolyHexPiece> {
  LinesPieceSource({
    IRandomSeeded? rng,
    this.batchSize = 3,
  }) : _rng = rng ?? SeededRandom(DateTime.now().microsecondsSinceEpoch);

  final IRandomSeeded _rng;
  final int batchSize;
  int _sequence = 0;

  @override
  bool hasRemaining() => true;

  @override
  List<PolyHexPiece> nextBatch() {
    return List<PolyHexPiece>.unmodifiable([
      for (var i = 0; i < batchSize; i++) _nextPiece(),
    ]);
  }

  PolyHexPiece _nextPiece() {
    _sequence++;
    final template = LinesPieceCatalog
        .templates[_rng.nextInt(LinesPieceCatalog.templates.length)];
    final color = HexColor.values[_rng.nextInt(HexColor.values.length)];
    return PolyHexPiece(
      id: PieceId('lines_$_sequence'),
      offsets: template,
      color: color,
    );
  }
}
