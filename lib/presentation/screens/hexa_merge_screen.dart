import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/engine/game_status.dart';
import '../../domain/geometry/hex_direction.dart';
import '../../domain/variants/hexa_merge/merge_state.dart';
import '../../domain/variants/hexa_merge/merge_tile.dart';
import '../../domain/variants/hexa_merge/slide_move.dart';
import '../../l10n/app_strings.dart';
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
            _endDialogShown = false;
            vm.start();
          },
        );
      }
    });

    final board = viewState.board;
    final MergeState? gameState = viewState.session?.state;
    if (viewState.isLoading || board == null || gameState == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.hexaMergeTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.hexaMergeTitle),
        actions: [
          IconButton(
            tooltip: strings.undo,
            icon: const Icon(Icons.undo),
            onPressed: viewState.canUndo ? vm.undo : null,
          ),
          IconButton(
            tooltip: strings.restart,
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _endDialogShown = false;
              vm.start();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                GameHudChip(label: strings.score, value: '${gameState.score}'),
                GameHudChip(label: strings.best, value: '${viewState.bestScore}'),
                GameHudChip(
                  label: strings.target,
                  value: '${gameState.targetValue}',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: HexBoardWidget<MergeTile>(
                board: board,
                cellBuilder: (cell) {
                  final tile = cell.content;
                  if (tile == null) {
                    return const HexCellVisual(
                      fillColor: Color(0xFFE8EEF5),
                      borderColor: Color(0xFF9FB0C4),
                    );
                  }
                  return HexCellVisual(
                    fillColor: _tileColor(tile.value),
                    borderColor: Colors.white70,
                    label: '${tile.value}',
                    textColor: tile.value <= 4 ? const Color(0xFF2B3445) : Colors.white,
                  );
                },
                onSwipeDirection: (dir) => vm.submitMove(SlideMove(dir)),
              ),
            ),
            Text(
              viewState.errorMessage ?? strings.mergeHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: viewState.errorMessage != null
                        ? Theme.of(context).colorScheme.error
                        : null,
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
                    onPressed: () => vm.submitMove(SlideMove(dir)),
                    child: Text(dir.name.toUpperCase()),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _tileColor(int value) => switch (value) {
        2 => const Color(0xFFEEE4DA),
        4 => const Color(0xFFEDE0C8),
        8 => const Color(0xFFF2B179),
        16 => const Color(0xFFF59563),
        32 => const Color(0xFFF67C5F),
        64 => const Color(0xFFF65E3B),
        128 => const Color(0xFFEDCF72),
        256 => const Color(0xFFEDCC61),
        512 => const Color(0xFFEDC850),
        1024 => const Color(0xFFEDC53F),
        _ => const Color(0xFF3C3A32),
      };
}
