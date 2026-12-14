// ignore_for_file: non_constant_identifier_names

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/infrastructure/audio/audio_player_adapter.dart';
import 'package:hexablock_frontend/infrastructure/audio/audio_players_driver.dart';

import '../mothers/audio_mother.dart';

/// Test API for [AudioPlayerAdapter].
final class AudioPlayerAdapterApiTest {
  late FakeAudioDriver _driver;
  late AudioPlayerAdapter _adapter;

  void given_audio_adapter({
    bool blockPlayBgm = false,
    bool failResumeBgm = false,
    Duration bgmFadeInDuration = Duration.zero,
  }) {
    final bundle = AudioMother.createAdapter(
      blockPlayBgm: blockPlayBgm,
      failResumeBgm: failResumeBgm,
      bgmFadeInDuration: bgmFadeInDuration,
    );
    _driver = bundle.driver;
    _adapter = bundle.adapter;
  }

  void given_unblocked_autoplay_after_initial_block() {
    _driver.blockPlayBgm = false;
  }

  Future<void> when_playing_all_canonical_effects() async {
    for (final effectId in AudioMother.allCanonicalEffectIds) {
      await _adapter.playEffect(effectId);
    }
  }

  Future<void> when_playing_effect(String effectId) async {
    await _adapter.playEffect(effectId);
  }

  Future<void> when_starting_music() async {
    await _adapter.startMusic();
  }

  Future<void> when_setting_muted(bool muted) async {
    await _adapter.setMuted(muted);
  }

  Future<void> when_stopping_and_disposing() async {
    await _adapter.stopMusic();
    await _adapter.dispose();
  }

  void then_every_canonical_effect_played_distinct_wav_asset() {
    expect(
      _driver.sfxCalls,
      hasLength(AudioMother.allCanonicalEffectIds.length),
    );
    final playedPaths = [for (final call in _driver.sfxCalls) call.assetPath];
    expect(
      playedPaths.toSet(),
      hasLength(AudioMother.allCanonicalEffectIds.length),
    );
    for (final effectId in AudioMother.allCanonicalEffectIds) {
      expect(
        playedPaths,
        contains(AudioPlayerAdapter.effectAssetPaths[effectId]),
      );
    }
  }

  void then_sfx_calls_count_is(int expected) {
    expect(_driver.sfxCalls, hasLength(expected));
  }

  void then_last_sfx_asset_is(String assetPath) {
    expect(_driver.sfxCalls, isNotEmpty);
    expect(_driver.sfxCalls.last.assetPath, assetPath);
  }

  void then_bgm_playing_is(bool expected) {
    expect(_adapter.isMusicPlaying, expected);
  }

  void then_muted_is(bool expected) {
    expect(_adapter.isMuted, expected);
  }

  void then_bgm_play_calls_is(int expected) {
    expect(_driver.bgmPlayCalls, hasLength(expected));
  }

  void then_bgm_paused_and_resumed({
    required int pauses,
    required int resumes,
  }) {
    expect(_driver.pauseCount, pauses);
    expect(_driver.resumeCount, resumes);
  }

  Future<void> when_waiting_for_bgm_fade(Duration duration) async {
    await Future<void>.delayed(duration);
  }

  void then_bgm_ramped_to_target_volume(double targetVolume) {
    expect(_driver.bgmPlayCalls, isNotEmpty);
    expect(_driver.bgmPlayCalls.first.volume, lessThan(targetVolume));
    expect(_driver.bgmVolumes, isNotEmpty);
    expect(_driver.bgmVolumes.last, closeTo(targetVolume, 0.001));
  }

  void then_stopped_and_disposed() {
    expect(_driver.stopCount, 1);
    expect(_driver.disposeCount, 1);
    expect(_adapter.isMusicPlaying, isFalse);
  }

  void then_android_audio_contexts_avoid_sfx_focus_stealing() {
    expect(
      AudioPlayersDriver.bgmAudioContext.android.audioFocus,
      AndroidAudioFocus.gain,
    );
    expect(
      AudioPlayersDriver.bgmAudioContext.android.usageType,
      AndroidUsageType.game,
    );
    expect(
      AudioPlayersDriver.sfxAudioContext.android.audioFocus,
      AndroidAudioFocus.none,
    );
    expect(
      AudioPlayersDriver.sfxAudioContext.android.usageType,
      AndroidUsageType.game,
    );
  }
}
