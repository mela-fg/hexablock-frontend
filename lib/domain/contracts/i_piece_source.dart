/// Abstraction over random or level-defined piece/stack/tile providers.
abstract interface class IPieceSource<TPiece> {
  List<TPiece> nextBatch();
  bool hasRemaining();
}
