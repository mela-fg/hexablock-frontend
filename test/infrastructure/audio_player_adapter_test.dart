import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/ports/i_audio_service.dart';
import 'package:hexablock_frontend/infrastructure/audio/audio_player_adapter.dart';

import 'api/audio_player_adapter_api_tests.dart';

void main() {
  group('AudioPlayerAdapter', () {
    test(
      'should_map_every_canonical_effect_id_to_wav_asset_when_playing_effects',
      () async {
        // Given
        final api = AudioPlayerAdapterApiTest();
        api.given_audio_adapter();

        // When
        await api.when_playing_all_canonical_effects();

        // Then
        api.then_every_canonical_effect_played_distinct_wav_asset();
      },
    );

    test(
      'should_start_looping_bgm_and_retry_after_autoplay_block_when_user_interacts',
      () async {
        // Given
        final api = AudioPlayerAdapterApiTest();
        api.given_audio_adapter(blockPlayBgm: true);

        // When
        await api.when_starting_music();

        // Then
        api.then_bgm_playing_is(false);
        api.then_bgm_play_calls_is(1);

        // Given
        api.given_unblocked_autoplay_after_initial_block();

        // When
        await api.when_playing_effect(AudioEffectIds.uiClick);

        // Then
        api.then_bgm_playing_is(true);
        api.then_bgm_play_calls_is(2);
      },
    );

    test(
      'should_suppress_sfx_and_pause_then_resume_bgm_when_toggling_mute',
      () async {
        // Given
        final api = AudioPlayerAdapterApiTest();
        api.given_audio_adapter();
        await api.when_starting_music();

        // When
        await api.when_setting_muted(true);
        await api.when_playing_effect(AudioEffectIds.movePlaced);

        // Then
        api.then_muted_is(true);
        api.then_bgm_playing_is(false);
        api.then_sfx_calls_count_is(0);

        // When
        await api.when_setting_muted(false);
        await api.when_playing_effect(AudioEffectIds.movePlaced);

        // Then
        api.then_muted_is(false);
        api.then_bgm_playing_is(true);
        api.then_bgm_paused_and_resumed(pauses: 1, resumes: 1);
        api.then_sfx_calls_count_is(1);
      },
    );

    test(
      'should_stop_bgm_and_dispose_driver_when_stopping_and_disposing',
      () async {
        // Given
        final api = AudioPlayerAdapterApiTest();
        api.given_audio_adapter();
        await api.when_starting_music();

        // When
        await api.when_stopping_and_disposing();

        // Then
        api.then_stopped_and_disposed();
      },
    );

    test(
      'should_fallback_to_ui_click_asset_when_effect_id_is_unknown',
      () async {
        // Given
        final api = AudioPlayerAdapterApiTest();
        api.given_audio_adapter();

        // When
        await api.when_playing_effect('unrecognizedEffect');

        // Then
        api.then_last_sfx_asset_is(
          AudioPlayerAdapter.effectAssetPaths[AudioEffectIds.uiClick]!,
        );
      },
    );

    test(
      'should_fade_in_bgm_volume_smoothly_when_starting_music_with_fade_duration',
      () async {
        // Given
        final api = AudioPlayerAdapterApiTest();
        api.given_audio_adapter(
          bgmFadeInDuration: const Duration(milliseconds: 120),
        );

        // When
        await api.when_starting_music();
        await api.when_waiting_for_bgm_fade(const Duration(milliseconds: 180));

        // Then
        api.then_bgm_ramped_to_target_volume(0.28);
        await api.when_stopping_and_disposing();
      },
    );

    test(
      'should_not_steal_android_audio_focus_when_configuring_sfx_and_bgm_contexts',
      () {
        // Given
        final api = AudioPlayerAdapterApiTest();

        // When
        api.given_audio_adapter();

        // Then
        api.then_android_audio_contexts_avoid_sfx_focus_stealing();
      },
    );
  });
}
