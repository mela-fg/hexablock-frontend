/// Domain event categories emitted during game turns and lifecycle changes.
enum GameEventType {
  lineCleared,
  stackMerged,
  tileMerged,
  levelCompleted,
  gameOver,
  moveRejected,
}
