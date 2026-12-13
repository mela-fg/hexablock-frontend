import 'dart:async';

import '../../application/ports/i_audio_service.dart';
import 'audio_players_driver.dart';

/// Layer 4 [IAudioService] adapter translating domain events and UI actions into
/// synthesized Synthwave SFX and looping background music via [IAudioDriver].
final class AudioPlayerAdapter implements IAudioService {
  AudioPlayerAdapter({
    IAudioDriver? driver,
    double bgmVolume = 0.28,
    double sfxVolume = 0.78,
    Duration bgmFadeInDuration = const Duration(milliseconds: 1800),
  })  : _driver = driver ?? AudioPlayersDriver(),
        _bgmVolume = bgmVolume,
        _sfxVolume = sfxVolume,
        _bgmFadeInDuration = bgmFadeInDuration;

  /// Looping background music asset path relative to Flutter's `assets/` root.
  static const String bgmAssetPath = 'audio/bgm_synthwave.wav';

  /// Maps canonical [AudioEffectIds] to WAV asset paths under `assets/audio/`.
  static const Map<String, String> effectAssetPaths = {
    AudioEffectIds.uiClick: 'audio/ui_click.wav',
    AudioEffectIds.pieceSelect: 'audio/piece_select.wav',
    AudioEffectIds.movePlaced: 'audio/move_place.wav',
    AudioEffectIds.rotate: 'audio/rotate.wav',
    AudioEffectIds.undo: 'audio/undo.wav',
    AudioEffectIds.redo: 'audio/redo.wav',
    AudioEffectIds.pause: 'audio/pause.wav',
    AudioEffectIds.resume: 'audio/resume.wav',
    AudioEffectIds.lineCleared: 'audio/line_clear.wav',
    AudioEffectIds.stackMerged: 'audio/stack_merge.wav',
    AudioEffectIds.tileMerged: 'audio/tile_merge.wav',
    AudioEffectIds.levelCompleted: 'audio/level_win.wav',
    AudioEffectIds.gameOver: 'audio/game_over.wav',
    AudioEffectIds.moveRejected: 'audio/move_rejected.wav',
  };

  final IAudioDriver _driver;
  final double _bgmVolume;
  final double _sfxVolume;
  final Duration _bgmFadeInDuration;

  Timer? _fadeTimer;
  bool _muted = false;
  bool _musicRequested = false;
  bool _musicPlaying = false;
  bool _bgmStartedOnce = false;
  bool _startingBgm = false;

  @override
  bool get isMuted => _muted;

  @override
  bool get isMusicPlaying => _musicPlaying;

  @override
  Future<void> playEffect(String effectId) async {
    if (_muted) {
      return;
    }
    final assetPath =
        effectAssetPaths[effectId] ?? effectAssetPaths[AudioEffectIds.uiClick]!;
    await _driver.playSfx(assetPath, volume: _sfxVolume);

    // Retry BGM on the user's gesture if earlier autoplay was blocked (e.g. Web).
    if (_musicRequested && !_musicPlaying) {
      await _ensureBgmStarted();
    }
  }

  @override
  Future<void> startMusic() async {
    _musicRequested = true;
    if (_muted || _musicPlaying) {
      return;
    }
    await _ensureBgmStarted();
  }

  @override
  Future<void> stopMusic() async {
    _cancelFade();
    _musicRequested = false;
    _musicPlaying = false;
    _bgmStartedOnce = false;
    await _driver.stopBgm();
  }

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_muted) {
      _cancelFade();
      if (_musicPlaying || _bgmStartedOnce) {
        await _driver.setBgmVolume(0.0);
        await _driver.pauseBgm();
      }
      _musicPlaying = false;
      return;
    }

    await _driver.setBgmVolume(_bgmVolume);
    if (_musicRequested && !_musicPlaying) {
      await _ensureBgmStarted();
    }
  }

  Future<void> _ensureBgmStarted() async {
    if (_startingBgm) {
      return;
    }
    _startingBgm = true;
    try {
      if (_bgmStartedOnce) {
        final resumed = await _driver.resumeBgm();
        if (resumed) {
          await _driver.setBgmVolume(_bgmVolume);
          _musicPlaying = true;
          return;
        }
      }

      final initialVolume =
          _bgmFadeInDuration > Duration.zero ? 0.01 : _bgmVolume;
      final started = await _driver.playBgm(bgmAssetPath, volume: initialVolume);
      if (started) {
        _bgmStartedOnce = true;
        _musicPlaying = true;
        if (_bgmFadeInDuration > Duration.zero) {
          _startFadeIn();
        }
      }
    } finally {
      _startingBgm = false;
    }
  }

  void _startFadeIn() {
    _cancelFade();
    const startVolume = 0.01;
    final totalSteps = (_bgmFadeInDuration.inMilliseconds / 100).round().clamp(4, 18);
    final stepMicros =
        (_bgmFadeInDuration.inMicroseconds / totalSteps).round().clamp(1000, 1000000);
    var step = 1;
    _fadeTimer = Timer.periodic(Duration(microseconds: stepMicros), (timer) {
      if (_muted || !_musicPlaying) {
        _cancelFade();
        return;
      }
      final progress = step / totalSteps;
      final eased = progress * progress;
      final volume = startVolume + (_bgmVolume - startVolume) * eased;
      _driver.setBgmVolume(volume);
      if (step >= totalSteps) {
        _cancelFade();
      } else {
        step++;
      }
    });
  }

  void _cancelFade() {
    _fadeTimer?.cancel();
    _fadeTimer = null;
  }

  /// Releases underlying audio resources when the Riverpod provider disposes.
  Future<void> dispose() async {
    _cancelFade();
    await _driver.dispose();
  }
}
