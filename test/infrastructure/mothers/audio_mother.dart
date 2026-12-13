import 'package:hexablock_frontend/application/ports/i_audio_service.dart';
import 'package:hexablock_frontend/infrastructure/audio/audio_player_adapter.dart';
import 'package:hexablock_frontend/infrastructure/audio/audio_players_driver.dart';

/// Recorded SFX playback call inside [FakeAudioDriver].
final class RecordedAudioCall {
  const RecordedAudioCall({required this.assetPath, required this.volume});

  final String assetPath;
  final double volume;
}

/// Isolated in-memory double for [IAudioDriver] capturing SFX and BGM lifecycle
/// transitions without invoking platform audio channels.
final class FakeAudioDriver implements IAudioDriver {
  bool blockPlayBgm = false;
  bool failResumeBgm = false;

  final List<RecordedAudioCall> sfxCalls = [];
  final List<RecordedAudioCall> bgmPlayCalls = [];
  final List<double> bgmVolumes = [];
  int pauseCount = 0;
  int resumeCount = 0;
  int stopCount = 0;
  int disposeCount = 0;

  @override
  Future<void> playSfx(String assetPath, {double volume = 1.0}) async {
    sfxCalls.add(RecordedAudioCall(assetPath: assetPath, volume: volume));
  }

  @override
  Future<bool> playBgm(String assetPath, {double volume = 1.0}) async {
    bgmPlayCalls.add(RecordedAudioCall(assetPath: assetPath, volume: volume));
    return !blockPlayBgm;
  }

  @override
  Future<void> pauseBgm() async {
    pauseCount++;
  }

  @override
  Future<bool> resumeBgm() async {
    resumeCount++;
    return !failResumeBgm;
  }

  @override
  Future<void> stopBgm() async {
    stopCount++;
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    bgmVolumes.add(volume);
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}

/// Object Mother producing isolated [AudioPlayerAdapter] test doubles and canonical inputs.
abstract final class AudioMother {
  static const List<String> allCanonicalEffectIds = [
    AudioEffectIds.titleIntro,
    AudioEffectIds.uiClick,
    AudioEffectIds.pieceSelect,
    AudioEffectIds.movePlaced,
    AudioEffectIds.rotate,
    AudioEffectIds.undo,
    AudioEffectIds.redo,
    AudioEffectIds.pause,
    AudioEffectIds.resume,
    AudioEffectIds.lineCleared,
    AudioEffectIds.stackMerged,
    AudioEffectIds.tileMerged,
    AudioEffectIds.levelCompleted,
    AudioEffectIds.gameOver,
    AudioEffectIds.moveRejected,
  ];

  static ({FakeAudioDriver driver, AudioPlayerAdapter adapter}) createAdapter({
    bool blockPlayBgm = false,
    bool failResumeBgm = false,
    double bgmVolume = 0.28,
    double sfxVolume = 0.78,
    Duration bgmFadeInDuration = Duration.zero,
  }) {
    final driver = FakeAudioDriver()
      ..blockPlayBgm = blockPlayBgm
      ..failResumeBgm = failResumeBgm;
    final adapter = AudioPlayerAdapter(
      driver: driver,
      bgmVolume: bgmVolume,
      sfxVolume: sfxVolume,
      bgmFadeInDuration: bgmFadeInDuration,
    );
    return (driver: driver, adapter: adapter);
  }
}
