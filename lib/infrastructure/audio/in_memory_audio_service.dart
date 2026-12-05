import 'package:flutter/services.dart';

import '../../application/ports/i_audio_service.dart';

/// Lightweight [IAudioService] adapter honoring mute state via system feedback.
final class InMemoryAudioService implements IAudioService {
  bool _muted = false;
  final List<String> playedEffects = [];

  @override
  bool get isMuted => _muted;

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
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
