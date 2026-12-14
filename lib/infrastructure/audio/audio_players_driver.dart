import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Low-level audio playback driver abstraction wrapped by [AudioPlayerAdapter].
abstract interface class IAudioDriver {
  Future<void> playSfx(String assetPath, {double volume = 1.0});
  Future<bool> playBgm(String assetPath, {double volume = 1.0});
  Future<void> pauseBgm();
  Future<bool> resumeBgm();
  Future<void> stopBgm();
  Future<void> setBgmVolume(double volume);
  Future<void> dispose();
}

/// Layer 4 driver built on `package:audioplayers` with a pooled SFX bank and
/// a dedicated looping BGM player.
final class AudioPlayersDriver implements IAudioDriver {
  AudioPlayersDriver({int sfxPoolSize = 4})
      : _bgmPlayer = AudioPlayer(playerId: 'hexablock_bgm'),
        _sfxPool = [
          for (var i = 0; i < sfxPoolSize; i++)
            AudioPlayer(playerId: 'hexablock_sfx_$i'),
        ],
        _sfxContextConfigured = List<bool>.filled(sfxPoolSize, false);

  /// Dedicated music context so looping BGM holds game music focus on Android
  /// and mixes cleanly on iOS.
  static final AudioContext bgmAudioContext = AudioContext(
    android: AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.gain,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  /// Transient SFX context with `AndroidAudioFocus.none` so sound effects mix
  /// over the looping BGM instead of stealing focus and pausing/stopping music.
  static final AudioContext sfxAudioContext = AudioContext(
    android: AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  final AudioPlayer _bgmPlayer;
  final List<AudioPlayer> _sfxPool;
  final List<bool> _sfxContextConfigured;
  int _nextSfxIndex = 0;
  bool _bgmLoopConfigured = false;
  bool _disposed = false;

  @override
  Future<void> playSfx(String assetPath, {double volume = 1.0}) async {
    if (_disposed || _sfxPool.isEmpty) {
      return;
    }
    final sfxIndex = _nextSfxIndex;
    final player = _sfxPool[sfxIndex];
    _nextSfxIndex = (_nextSfxIndex + 1) % _sfxPool.length;
    try {
      if (!_sfxContextConfigured[sfxIndex]) {
        await player.setAudioContext(sfxAudioContext);
        _sfxContextConfigured[sfxIndex] = true;
      }
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player
          .play(AssetSource(assetPath))
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {
      // Ignore platform/codec playback errors so gameplay is never disrupted.
    }
  }

  @override
  Future<bool> playBgm(String assetPath, {double volume = 1.0}) async {
    if (_disposed) {
      return false;
    }
    try {
      if (!_bgmLoopConfigured) {
        await _bgmPlayer.setAudioContext(bgmAudioContext);
        await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
        _bgmLoopConfigured = true;
      }
      await _bgmPlayer.setVolume(volume.clamp(0.0, 1.0));
      await _bgmPlayer
          .play(AssetSource(assetPath))
          .timeout(const Duration(milliseconds: 500));
      return true;
    } catch (_) {
      // Web browsers can block autoplay before the first user gesture.
      return false;
    }
  }

  @override
  Future<void> pauseBgm() async {
    if (_disposed) {
      return;
    }
    try {
      await _bgmPlayer.pause();
    } catch (_) {}
  }

  @override
  Future<bool> resumeBgm() async {
    if (_disposed) {
      return false;
    }
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.resume();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stopBgm() async {
    if (_disposed) {
      return;
    }
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    if (_disposed) {
      return;
    }
    try {
      await _bgmPlayer.setVolume(volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    try {
      await _bgmPlayer.dispose();
    } catch (_) {}
    for (final player in _sfxPool) {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}
