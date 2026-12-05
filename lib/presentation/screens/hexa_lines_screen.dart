import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/engine/game_status.dart';
import '../../domain/pieces/hex_color.dart';
import '../../domain/pieces/piece_id.dart';
import '../../domain/variants/hexa_lines/lines_state.dart';
import '../../domain/variants/hexa_lines/place_piece_move.dart';
import '../../l10n/app_strings.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/hex_board_widget.dart';
import '../widgets/piece_preview_widget.dart';

/// Playable Hexa Lines screen built on [HexBoardWidget] and [GameViewModel].
final class HexaLinesScreen extends ConsumerStatefulWidget {
  const HexaLinesScreen({super.key});

  @override
  ConsumerState<HexaLinesScreen> createState() => _HexaLinesScreenState();
}

class _HexaLinesScreenState extends ConsumerState<HexaLinesScreen> {
  PieceId? _selectedPieceId;
  bool _endDialogShown = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final viewState = ref.watch(linesViewModelProvider);
    final vm = ref.read(linesViewModelProvider.notifier);

    ref.listen(linesViewModelProvider, (previous, next) {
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
            _selectedPieceId = null;
            vm.start();
          },
        );
      }
    });

    final board = viewState.board;
    final LinesState? gameState = viewState.session?.state;
    if (viewState.isLoading || board == null || gameState == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.hexaLinesTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final tray = gameState.tray;
    final effectiveSelection =
        tray.any((p) => p.id == _selectedPieceId) ? _selectedPieceId : tray.firstOrNull?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.hexaLinesTitle),
        actions: [
          IconButton(
            tooltip: strings.restart,
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _endDialogShown = false;
              _selectedPieceId = null;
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
                GameHudChip(label: strings.combo, value: '${gameState.combo}'),
                GameHudChip(label: strings.streak, value: '${gameState.streak}'),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: HexBoardWidget<HexColor>(
                board: board,
                cellBuilder: (cell) {
                  final color = cell.content;
                  return HexCellVisual(
                    fillColor: color == null
                        ? const Color(0xFFE8EEF5)
                        : hexColorToMaterial(color),
                    borderColor: const Color(0xFF9FB0C4),
                  );
                },
                onCellTap: effectiveSelection == null
                    ? null
                    : (coord) => vm.submitMove(
                          PlacePieceMove(
                            pieceId: effectiveSelection,
                            target: coord,
                          ),
                        ),
              ),
            ),
            Text(
              viewState.errorMessage ?? strings.trayHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: viewState.errorMessage != null
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final piece in tray)
                  PiecePreviewWidget(
                    piece: piece,
                    selected: piece.id == effectiveSelection,
                    onTap: () => setState(() => _selectedPieceId = piece.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
