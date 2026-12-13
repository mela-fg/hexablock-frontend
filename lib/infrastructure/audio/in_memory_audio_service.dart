import 'package:flutter/services.dart';

import '../../application/ports/i_audio_service.dart';

/// Lightweight [IAudioService] adapter honoring mute state via system feedback.
final class InMemoryAudioService implements IAudioService {
  bool _muted = false;
  bool _musicRequested = false;
  bool _musicPlaying = false;
  final List<String> playedEffects = [];

  @override
  bool get isMuted => _muted;

  @override
  bool get isMusicPlaying => _musicPlaying;

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_muted) {
      _musicPlaying = false;
    } else if (_musicRequested) {
      _musicPlaying = true;
    }
  }

  @override
  Future<void> startMusic() async {
    _musicRequested = true;
    if (!_muted) {
      _musicPlaying = true;
    }
  }

  @override
  Future<void> stopMusic() async {
    _musicRequested = false;
    _musicPlaying = false;
  }

  @override
  Future<void> playEffect(String effectId) async {
    if (_muted) {
      return;
    }
    playedEffects.add(effectId);
    await SystemSound.play(SystemSoundType.click);
  }
}
