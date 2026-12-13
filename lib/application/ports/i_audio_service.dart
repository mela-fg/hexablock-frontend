/// Canonical sound effect identifiers across domain events and UI actions.
abstract final class AudioEffectIds {
  static const String titleIntro = 'titleIntro';
  static const String uiClick = 'uiClick';
  static const String pieceSelect = 'pieceSelect';
  static const String movePlaced = 'movePlaced';
  static const String rotate = 'rotate';
  static const String undo = 'undo';
  static const String redo = 'redo';
  static const String pause = 'pause';
  static const String resume = 'resume';
  static const String lineCleared = 'lineCleared';
  static const String stackMerged = 'stackMerged';
  static const String tileMerged = 'tileMerged';
  static const String levelCompleted = 'levelCompleted';
  static const String gameOver = 'gameOver';
  static const String moveRejected = 'moveRejected';
}

/// Output port for sound effects and background audio control.
abstract interface class IAudioService {
  Future<void> playEffect(String effectId);
  Future<void> startMusic();
  Future<void> stopMusic();
  Future<void> setMuted(bool muted);
  bool get isMuted;
  bool get isMusicPlaying;
}
