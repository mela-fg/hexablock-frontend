import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/board/hex_board.dart';
import '../../domain/engine/game_status.dart';
import '../../domain/geometry/board_shape.dart';
import '../../domain/geometry/hex_coord.dart';
import '../../domain/variants/hexa_sort/color_stack.dart';
import '../../domain/variants/hexa_sort/place_stack_move.dart';
import '../../domain/variants/hexa_sort/sort_state.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/color_stack_widget.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/hex_board_widget.dart';
import '../widgets/hex_layout_math.dart';
import '../widgets/piece_preview_widget.dart';

final class _TrayStackPayload {
  const _TrayStackPayload({
    required this.index,
    required this.stack,
  });

  final int index;
  final ColorStack stack;
}

/// Playable Hexa Sort screen built on [HexBoardWidget] and [GameViewModel]
/// (`FR-024`–`FR-029`, `FR-051`, `C-009`, `C-010`).
final class HexaSortScreen extends ConsumerStatefulWidget {
  const HexaSortScreen({
    super.key,
    required this.levelId,
    this.allLevelIds = const [],
  });

  final String levelId;
  final List<String> allLevelIds;

  @override
  ConsumerState<HexaSortScreen> createState() => _HexaSortScreenState();
}

class _HexaSortScreenState extends ConsumerState<HexaSortScreen> {
  static const double _feedbackSize = 96;
  static const Offset _touchLiftOffset = Offset(0, -36);

  final GlobalKey _boardKey = GlobalKey();
  late String _currentLevelId;
  int _selectedTrayIndex = 0;
  _TrayStackPayload? _draggingPayload;
  HexCoord? _hoverCoord;
  bool _endDialogShown = false;

  @override
  void initState() {
    super.initState();
    _currentLevelId = widget.levelId;
  }

  void _resetLocalUi({String? nextLevelId}) {
    setState(() {
      if (nextLevelId != null) {
        _currentLevelId = nextLevelId;
      }
      _endDialogShown = false;
      _selectedTrayIndex = 0;
      _draggingPayload = null;
      _hoverCoord = null;
    });
  }

  String? _nextLevelId() {
    final index = widget.allLevelIds.indexOf(_currentLevelId);
    if (index < 0 || index + 1 >= widget.allLevelIds.length) {
      return null;
    }
    return widget.allLevelIds[index + 1];
  }

  HexCoord? _resolveHoverCoord(
    BoardShape shape,
    Offset globalFeedbackTopLeft,
  ) {
    final renderBox =
        _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return null;
    }
    final globalCenter = globalFeedbackTopLeft +
        const Offset(_feedbackSize / 2, _feedbackSize / 2);
    final localCenter = renderBox.globalToLocal(globalCenter);
    return HexLayoutMath.snapPieceOrigin(
      shape,
      renderBox.size,
      localCenter,
      const [HexCoord(0, 0)],
    );
  }

  bool _canPlaceStack(HexBoard<ColorStack> board, HexCoord coord) {
    final cell = board.getCell(coord);
    return cell != null && cell.isEmpty;
  }

  void _clearDragPreview() {
    if (_draggingPayload == null && _hoverCoord == null) {
      return;
    }
    setState(() {
      _draggingPayload = null;
      _hoverCoord = null;
    });
  }

  Future<void> _showSortEndDialog({
    required AppStrings strings,
    required bool won,
    required SortState state,
    required VoidCallback onRetry,
    VoidCallback? onNextLevel,
  }) {
    final accent = won ? AppPalette.electricCyan : AppPalette.hotPink;

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          won ? Icons.emoji_events_rounded : Icons.replay_circle_filled_rounded,
          color: accent,
          size: 40,
        ),
        title: Text(
          won ? strings.victoryTitle : strings.gameOverTitle,
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (won) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 3; i++)
                    Icon(
                      i <= state.starsEarned
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 32,
                      color: i <= state.starsEarned
                          ? AppPalette.neonYellow
                          : AppPalette.softWhite.withValues(alpha: 0.3),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            Text(
              '${won ? strings.sortVictoryMessage : strings.sortGameOverMessage}\n'
              '${strings.goals}: ${state.goalsReached} / ${state.targetGoals} · '
              '${strings.moves}: ${state.moveCount}\n'
              '${strings.score}: ${state.score}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppPalette.softWhite),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: Text(strings.backToMenu),
          ),
          if (won && onNextLevel != null)
            OutlinedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onRetry();
              },
              child: Text(strings.retry),
            )
          else
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onRetry();
              },
              child: Text(strings.retry),
            ),
          if (won && onNextLevel != null)
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onNextLevel();
              },
              child: Text(strings.nextLevel),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final provider = sortViewModelProvider(_currentLevelId);
    final viewState = ref.watch(provider);
    final vm = ref.read(provider.notifier);

    ref.listen(provider, (previous, next) {
      final session = next.session;
      if (session != null && session.status.isTerminal && !_endDialogShown) {
        _endDialogShown = true;
        final won = session.status == GameStatus.won;
        final nextLevel = won ? _nextLevelId() : null;
        _showSortEndDialog(
          strings: strings,
          won: won,
          state: session.state,
          onRetry: () {
            _resetLocalUi();
            vm.start(levelId: _currentLevelId);
          },
          onNextLevel: nextLevel == null
              ? null
              : () => _resetLocalUi(nextLevelId: nextLevel),
        );
      }
    });

    final board = viewState.board;
    final session = viewState.session;
    final SortState? gameState = session?.state;
    if (viewState.isLoading || board == null || gameState == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.hexaSortTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isPaused = session!.status == GameStatus.paused;
    final tray = gameState.tray;
    final effectiveIndex = tray.isEmpty
        ? null
        : (_selectedTrayIndex >= 0 && _selectedTrayIndex < tray.length
            ? _selectedTrayIndex
            : 0);

    final draggingPayload = _draggingPayload;
    final hoverCoord = _hoverCoord;
    final HexGhostPreview? ghostPreview =
        (draggingPayload != null && hoverCoord != null && !isPaused)
            ? HexGhostPreview(
                cells: {hoverCoord},
                isValid: _canPlaceStack(board, hoverCoord),
                color: draggingPayload.stack.topColor != null
                    ? hexColorToMaterial(draggingPayload.stack.topColor!)
                    : AppPalette.electricCyan,
              )
            : null;

    final goalProgress = gameState.targetGoals <= 0
        ? 0.0
        : (gameState.goalsReached / gameState.targetGoals).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text('${strings.hexaSortTitle} · ${gameState.levelId}'),
        actions: [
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
              _resetLocalUi();
              vm.start(levelId: _currentLevelId);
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
                GameHudChip(
                  label: strings.goals,
                  value: '${gameState.goalsReached} / ${gameState.targetGoals}',
                  accentColor: AppPalette.electricCyan,
                ),
                GameHudChip(
                  label: strings.score,
                  value: '${gameState.score}',
                  accentColor: AppPalette.hotPink,
                ),
                GameHudChip(
                  label: strings.moves,
                  value: '${gameState.moveCount}',
                  accentColor: AppPalette.neonYellow,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: goalProgress,
                minHeight: 7,
                backgroundColor: AppPalette.emptyHexFill,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppPalette.electricCyan,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Stack(
                children: [
                  DragTarget<_TrayStackPayload>(
                    onWillAcceptWithDetails: (_) => !isPaused,
                    onMove: (details) {
                      if (isPaused) return;
                      final nextCoord = _resolveHoverCoord(
                        board.shape,
                        details.offset,
                      );
                      if (_draggingPayload != details.data ||
                          _hoverCoord != nextCoord) {
                        setState(() {
                          _draggingPayload = details.data;
                          _hoverCoord = nextCoord;
                        });
                      }
                    },
                    onLeave: (_) {
                      if (_hoverCoord != null) {
                        setState(() => _hoverCoord = null);
                      }
                    },
                    onAcceptWithDetails: (details) {
                      if (isPaused) return;
                      final target =
                          _resolveHoverCoord(board.shape, details.offset) ??
                              _hoverCoord;
                      _clearDragPreview();
                      if (target != null && _canPlaceStack(board, target)) {
                        vm.submitMove(
                          PlaceStackMove(
                            stack: details.data.stack,
                            target: target,
                            trayIndex: details.data.index,
                          ),
                        );
                      }
                    },
                    builder: (context, _, _) {
                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppPalette.boardBackdrop,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                AppPalette.electricCyan.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppPalette.electricCyan
                                  .withValues(alpha: 0.14),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: HexBoardWidget<ColorStack>(
                          key: _boardKey,
                          board: board,
                          ghostPreview: ghostPreview,
                          cellBuilder: (cell) {
                            final stack = cell.content;
                            if (stack == null || stack.isEmpty) {
                              return const HexCellVisual(
                                fillColor: AppPalette.emptyHexFill,
                                borderColor: AppPalette.emptyHexBorder,
                              );
                            }
                            final topFill = hexColorToMaterial(stack.topColor!);
                            return HexCellVisual(
                              fillColor: AppPalette.surfaceCard,
                              borderColor:
                                  AppPalette.softWhite.withValues(alpha: 0.72),
                              glowColor: topFill,
                              label: '${stack.length}',
                              textColor: AppPalette.deepNavy,
                              stackColors: [
                                for (final layer in stack.layers)
                                  hexColorToMaterial(layer),
                              ],
                            );
                          },
                          onCellTap: (isPaused || effectiveIndex == null)
                              ? null
                              : (coord) => vm.submitMove(
                                    PlaceStackMove(
                                      stack: tray[effectiveIndex],
                                      target: coord,
                                      trayIndex: effectiveIndex,
                                    ),
                                  ),
                        ),
                      );
                    },
                  ),
                  if (isPaused)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppPalette.deepNavy.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                strings.pausedMessage,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      color: AppPalette.electricCyan,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () => vm.resume(),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: Text(strings.resume),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              viewState.errorMessage ?? strings.sortHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: viewState.errorMessage != null
                        ? Theme.of(context).colorScheme.error
                        : AppPalette.softWhite.withValues(alpha: 0.75),
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < tray.length; i++)
                  Draggable<_TrayStackPayload>(
                    data: _TrayStackPayload(index: i, stack: tray[i]),
                    maxSimultaneousDrags: isPaused ? 0 : 1,
                    feedbackOffset: _touchLiftOffset,
                    dragAnchorStrategy: (_, _, _) =>
                        const Offset(_feedbackSize / 2, _feedbackSize / 2),
                    feedback: ColorStackDragFeedback(
                      stack: tray[i],
                      size: _feedbackSize,
                    ),
                    childWhenDragging: ColorStackPreviewWidget(
                      stack: tray[i],
                      dimmed: true,
                    ),
                    onDragStarted: () => setState(() {
                      _selectedTrayIndex = i;
                      _draggingPayload =
                          _TrayStackPayload(index: i, stack: tray[i]);
                      _hoverCoord = null;
                    }),
                    onDragEnd: (_) => _clearDragPreview(),
                    onDraggableCanceled: (_, _) => _clearDragPreview(),
                    child: ColorStackPreviewWidget(
                      key: ValueKey('sort-tray-stack-$i'),
                      stack: tray[i],
                      selected: i == effectiveIndex,
                      onTap: () => setState(() => _selectedTrayIndex = i),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
