/// Represents the lifecycle of a game session.
enum GameStatus {
  playing,
  paused,
  won,
  lost;

  /// A finished game cannot receive new moves.
  bool get isTerminal =>
      this == GameStatus.won || this == GameStatus.lost;
}
