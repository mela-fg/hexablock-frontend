import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../domain/engine/game_status.dart';
import '../../domain/geometry/hex_direction.dart';
import '../../domain/variants/hexa_merge/merge_state.dart';
import '../../domain/variants/hexa_merge/merge_tile.dart';
import '../../domain/variants/hexa_merge/slide_move.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/hex_board_widget.dart';

/// Playable Hexa Merge screen supporting 6-direction swipes, direction pads,
/// and 1-step undo via [GameViewModel].
final class HexaMergeScreen extends ConsumerStatefulWidget {
  const HexaMergeScreen({super.key});

  @override
  ConsumerState<HexaMergeScreen> createState() => _HexaMergeScreenState();
}

class _HexaMergeScreenState extends ConsumerState<HexaMergeScreen> {
  bool _endDialogShown = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final viewState = ref.watch(mergeViewModelProvider);
    final vm = ref.read(mergeViewModelProvider.notifier);

    ref.listen(mergeViewModelProvider, (previous, next) {
      final status = next.session?.status;
      if (status != null && status.isTerminal && !_endDialogShown) {
        _endDialogShown = true;
        showGameEndDialog(
          context: context,
          strings: strings,
          won: status == GameStatus.won,
          score: next.session?.state.score ?? 0,
          onRetry: () {
            ref
                .read(audioServiceProvider)
                .playEffect(AudioEffectIds.uiClick);
            _endDialogShown = false;
            vm.start();
          },
        );
      }
    });

    final board = viewState.board;
    final session = viewState.session;
    final MergeState? gameState = session?.state;
    if (viewState.isLoading || board == null || gameState == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.hexaMergeTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isPaused = session!.status == GameStatus.paused;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.hexaMergeTitle),
        actions: [
          IconButton(
            tooltip: strings.undo,
            icon: const Icon(Icons.undo),
            onPressed: viewState.canUndo && !isPaused ? vm.undo : null,
          ),
          IconButton(
            tooltip: isPaused ? strings.resume : strings.pause,
            icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause),
            onPressed: session.status.isTerminal
                ? null
                : () => isPaused ? vm.resume() : vm.pause(),
          ),
          IconButton(
            tooltip: strings.restart,
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref
                  .read(audioServiceProvider)
                  .playEffect(AudioEffectIds.uiClick);
              _endDialogShown = false;
              vm.start();
            },
          ),
        ],
      ),
      body: ArcadeBackdrop(
        child: Padding(
          padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                GameHudChip(
                  label: strings.score,
                  value: '${gameState.score}',
                  accentColor: AppPalette.laserPurple,
                ),
                GameHudChip(
                  label: strings.best,
                  value: '${viewState.bestScore}',
                  accentColor: AppPalette.neonYellow,
                ),
                GameHudChip(
                  label: strings.target,
                  value: '${gameState.targetValue}',
                  accentColor: AppPalette.electricCyan,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppPalette.boardBackdrop,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppPalette.laserPurple.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.laserPurple.withValues(alpha: 0.18),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: HexBoardWidget<MergeTile>(
                      board: board,
                      cellBuilder: (cell) {
                        final tile = cell.content;
                        if (tile == null) {
                          return const HexCellVisual(
                            fillColor: AppPalette.emptyHexFill,
                            borderColor: AppPalette.emptyHexBorder,
                          );
                        }
                        final fill = _tileColor(tile.value);
                        return HexCellVisual(
                          fillColor: fill,
                          borderColor:
                              AppPalette.softWhite.withValues(alpha: 0.7),
                          label: '${tile.value}',
                          textColor: _tileTextColor(tile.value),
                          glowColor: fill,
                        );
                      },
                      onSwipeDirection: isPaused
                          ? null
                          : (dir) => vm.submitMove(SlideMove(dir)),
                    ),
                  ),
                  if (isPaused)
                    Positioned.fill(
                      child: GamePauseOverlay(
                        strings: strings,
                        accentColor: AppPalette.laserPurple,
                        onResume: () => vm.resume(),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              viewState.errorMessage ?? strings.mergeHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: viewState.errorMessage != null
                        ? Theme.of(context).colorScheme.error
                        : AppPalette.softWhite.withValues(alpha: 0.75),
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final dir in HexDirection.values)
                  OutlinedButton(
                    onPressed:
                        isPaused ? null : () => vm.submitMove(SlideMove(dir)),
                    child: Text(dir.name.toUpperCase()),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }

  Color _tileColor(int value) => switch (value) {
        2 => const Color(0xFF2A2458),
        4 => AppPalette.arcadeBlue,
        8 => AppPalette.electricCyan,
        16 => AppPalette.neonMint,
        32 => AppPalette.laserPurple,
        64 => AppPalette.hotPink,
        128 => const Color(0xFFFF2E93),
        256 => AppPalette.neonYellow,
        512 => const Color(0xFFFFEE88),
        1024 => const Color(0xFFFFF4B8),
        _ => AppPalette.softWhite,
      };

  Color _tileTextColor(int value) => switch (value) {
        8 || 16 || 256 || 512 || 1024 || 2048 => AppPalette.deepNavy,
        _ => AppPalette.softWhite,
      };
}
