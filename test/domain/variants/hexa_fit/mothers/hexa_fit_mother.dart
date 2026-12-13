import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_builder.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_move.dart';

/// Object Mother encapsulating deterministic fixtures for Hexa Fit domain tests.
abstract final class HexaFitMother {
  static HexCoord origin() => const HexCoord(0, 0);

  static HexCoord coord(int q, int r) => HexCoord(q, r);

  static PieceId pieceId(String value) => PieceId(value);

  static PolyHexPiece barPiece(
    String id, {
    HexColor color = HexColor.teal,
  }) =>
      PolyHexPiece(
        id: PieceId(id),
        offsets: const [HexCoord(0, 0), HexCoord(1, 0)],
        color: color,
      );

  static PolyHexPiece singlePiece(
    String id, {
    HexColor color = HexColor.amber,
  }) =>
      PolyHexPiece(
        id: PieceId(id),
        offsets: const [HexCoord(0, 0)],
        color: color,
      );

  static BoardShape threeCellTriangleShape() => BoardShape(const [
        HexCoord(0, 0),
        HexCoord(1, 0),
        HexCoord(0, 1),
      ]);

  /// A compact 3-cell exact-fit level: one 2-cell bar + one 1-cell tile.
  static LevelDefinition<PolyHexPiece> compactTwoPieceLevel({
    String levelId = 'fit-test-01',
    int parMoves = 2,
    int parSeconds = 20,
    bool rotateBarInitially = false,
  }) {
    final bar = rotateBarInitially
        ? barPiece('p1', color: HexColor.teal).rotate(1)
        : barPiece('p1', color: HexColor.teal);
    final single = singlePiece('p2', color: HexColor.red);

    final builder = LevelBuilder<PolyHexPiece>()
      ..setGameId('hexa-fit')
      ..setLevelId(levelId)
      ..setShape(threeCellTriangleShape())
      ..setPieces([bar, single])
      ..setGoals({
        'parMoves': parMoves,
        'parSeconds': parSeconds,
      });
    return builder.build();
  }

  static FitMove placeMove(
    String id,
    HexCoord target, {
    int? elapsedSeconds,
  }) =>
      FitMove.place(
        pieceId: PieceId(id),
        target: target,
        elapsedSeconds: elapsedSeconds,
      );

  static FitMove removeMove(
    String id, {
    int? elapsedSeconds,
  }) =>
      FitMove.remove(
        pieceId: PieceId(id),
        elapsedSeconds: elapsedSeconds,
      );

  static FitMove rotateMove(
    String id, {
    int steps = 1,
    int? elapsedSeconds,
  }) =>
      FitMove.rotate(
        pieceId: PieceId(id),
        rotationSteps: steps,
        elapsedSeconds: elapsedSeconds,
      );
}
