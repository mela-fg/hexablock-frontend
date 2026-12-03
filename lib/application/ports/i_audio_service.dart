/// Output port for sound effects and background audio control.
abstract interface class IAudioService {
  Future<void> playEffect(String effectId);
  Future<void> setMuted(bool muted);
  bool get isMuted;
}
