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
  HexDirection? _lastSlideDirection;
  String? _calloutText;
  int _calloutId = 0;

  void _submitSlide(dynamic vm, HexDirection dir) {
    setState(() => _lastSlideDirection = dir);
    vm.submitMove(SlideMove(dir));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final viewState = ref.watch(mergeViewModelProvider);
    final vm = ref.read(mergeViewModelProvider.notifier);

    ref.listen(mergeViewModelProvider, (previous, next) {
      final prevScore = previous?.session?.state.score ?? 0;
      final nextScore = next.session?.state.score ?? 0;
      if (next.revision != previous?.revision && nextScore > prevScore) {
        setState(() {
          _calloutText = 'MERGE +${nextScore - prevScore}!';
          _calloutId++;
        });
      }
      final status = next.session?.status;
      if (status != null && status.isTerminal && !_endDialogShown) {
        _endDialogShown = true;
        showGameEndDialog(
          context: context,
          strings: strings,
          won: status == GameStatus.won,
          score: nextScore,
          onRetry: () {
            ref
                .read(audioServiceProvider)
                .playEffect(AudioEffectIds.uiClick);
            _endDialogShown = false;
            _lastSlideDirection = null;
            _calloutText = null;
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
                  ArcadeBoardFrame(
                    accentColor: AppPalette.laserPurple,
                    child: HexBoardWidget<MergeTile>(
                      board: board,
                      animationRevision: viewState.revision,
                      slideDirection: _lastSlideDirection,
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
                          : (dir) => _submitSlide(vm, dir),
                    ),
                  ),
                  ArcadeCalloutOverlay(
                    calloutId: _calloutId,
                    text: _calloutText,
                    accentColor: AppPalette.neonYellow,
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
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CompassRow(
                  left: HexDirection.nw,
                  right: HexDirection.ne,
                  disabled: isPaused,
                  onTap: (dir) => _submitSlide(vm, dir),
                ),
                const SizedBox(height: 6),
                _CompassRow(
                  left: HexDirection.w,
                  right: HexDirection.e,
                  wide: true,
                  disabled: isPaused,
                  onTap: (dir) => _submitSlide(vm, dir),
                ),
                const SizedBox(height: 6),
                _CompassRow(
                  left: HexDirection.sw,
                  right: HexDirection.se,
                  disabled: isPaused,
                  onTap: (dir) => _submitSlide(vm, dir),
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

final class _CompassRow extends StatelessWidget {
  const _CompassRow({
    required this.left,
    required this.right,
    required this.disabled,
    required this.onTap,
    this.wide = false,
  });

  final HexDirection left;
  final HexDirection right;
  final bool disabled;
  final ValueChanged<HexDirection> onTap;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CompassDirectionButton(
          direction: left,
          disabled: disabled,
          onTap: () => onTap(left),
        ),
        SizedBox(width: wide ? 44 : 12),
        _CompassDirectionButton(
          direction: right,
          disabled: disabled,
          onTap: () => onTap(right),
        ),
      ],
    );
  }
}

final class _CompassDirectionButton extends StatelessWidget {
  const _CompassDirectionButton({
    required this.direction,
    required this.disabled,
    required this.onTap,
  });

  final HexDirection direction;
  final bool disabled;
  final VoidCallback onTap;

  IconData _icon() => switch (direction) {
        HexDirection.e => Icons.arrow_forward_rounded,
        HexDirection.w => Icons.arrow_back_rounded,
        HexDirection.ne => Icons.north_east_rounded,
        HexDirection.nw => Icons.north_west_rounded,
        HexDirection.se => Icons.south_east_rounded,
        HexDirection.sw => Icons.south_west_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: disabled ? null : onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        side: BorderSide(
          color: AppPalette.laserPurple.withValues(alpha: 0.72),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(), size: 16, color: AppPalette.electricCyan),
          const SizedBox(width: 5),
          Text(direction.name.toUpperCase()),
        ],
      ),
    );
  }
}
