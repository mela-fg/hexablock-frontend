import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/board/hex_board.dart';
import '../../domain/engine/game_status.dart';
import '../../domain/geometry/board_shape.dart';
import '../../domain/geometry/hex_coord.dart';
import '../../domain/pieces/piece_id.dart';
import '../../domain/pieces/poly_hex_piece.dart';
import '../../domain/variants/hexa_fit/fit_move.dart';
import '../../domain/variants/hexa_fit/fit_state.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/hex_board_widget.dart';
import '../widgets/hex_layout_math.dart';
import '../widgets/piece_preview_widget.dart';

/// Playable Hexa Fit screen built on [HexBoardWidget] and [GameViewModel]
/// (`FR-017`–`FR-023`, `FR-051`, `C-009`, `C-010`).
final class HexaFitScreen extends ConsumerStatefulWidget {
  const HexaFitScreen({
    super.key,
    required this.levelId,
    this.allLevelIds = const [],
  });

  final String levelId;
  final List<String> allLevelIds;

  @override
  ConsumerState<HexaFitScreen> createState() => _HexaFitScreenState();
}

class _HexaFitScreenState extends ConsumerState<HexaFitScreen> {
  static const double _feedbackSize = 104;
  static const Offset _touchLiftOffset = Offset(0, -40);

  final GlobalKey _boardKey = GlobalKey();
  late String _currentLevelId;
  PieceId? _selectedPieceId;
  PolyHexPiece? _draggingPiece;
  HexCoord? _hoverOrigin;
  bool _endDialogShown = false;
  int _elapsedSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _currentLevelId = widget.levelId;
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final status =
          ref.read(fitViewModelProvider(_currentLevelId)).session?.status;
      if (status == GameStatus.playing) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  void _resetLocalUi({String? nextLevelId}) {
    setState(() {
      if (nextLevelId != null) {
        _currentLevelId = nextLevelId;
      }
      _endDialogShown = false;
      _selectedPieceId = null;
      _draggingPiece = null;
      _hoverOrigin = null;
      _elapsedSeconds = 0;
    });
  }

  String? _nextLevelId() {
    final index = widget.allLevelIds.indexOf(_currentLevelId);
    if (index < 0 || index + 1 >= widget.allLevelIds.length) {
      return null;
    }
    return widget.allLevelIds[index + 1];
  }

  HexCoord? _resolveAnchor(
    BoardShape shape,
    PolyHexPiece piece,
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
      piece.offsets,
    );
  }

  bool _canPlacePiece(
    HexBoard<PieceId> board,
    PolyHexPiece piece,
    HexCoord origin,
  ) {
    for (final coord in piece.occupiedCoords(origin)) {
      final cell = board.getCell(coord);
      if (cell == null || !cell.isEmpty) {
        return false;
      }
    }
    return true;
  }

  void _clearDragPreview() {
    if (_draggingPiece == null && _hoverOrigin == null) {
      return;
    }
    setState(() {
      _draggingPiece = null;
      _hoverOrigin = null;
    });
  }

  String _formatTime(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _showFitVictoryDialog({
    required AppStrings strings,
    required FitState state,
    required VoidCallback onRetry,
    VoidCallback? onNextLevel,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.emoji_events_rounded,
          color: AppPalette.neonYellow,
          size: 40,
        ),
        title: Text(
          strings.victoryTitle,
          style: const TextStyle(
            color: AppPalette.neonYellow,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
            Text(
              '${strings.fitVictoryMessage}\n'
              '${strings.moves}: ${state.moveCount} · '
              '${strings.time}: ${_formatTime(state.elapsedSeconds)}\n'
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
          OutlinedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onRetry();
            },
            child: Text(strings.retry),
          ),
          if (onNextLevel != null)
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
    final provider = fitViewModelProvider(_currentLevelId);
    final viewState = ref.watch(provider);
    final vm = ref.read(provider.notifier);

    ref.listen(provider, (previous, next) {
      final session = next.session;
      if (session != null &&
          session.status == GameStatus.won &&
          !_endDialogShown) {
        _endDialogShown = true;
        final nextLevel = _nextLevelId();
        _showFitVictoryDialog(
          strings: strings,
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
    final FitState? gameState = session?.state;
    if (viewState.isLoading || board == null || gameState == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.hexaFitTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isPaused = session!.status == GameStatus.paused;
    final tray = gameState.remainingPieces;
    final effectiveSelection = tray.any((p) => p.id == _selectedPieceId)
        ? _selectedPieceId
        : tray.firstOrNull?.id;

    final draggingPiece = _draggingPiece;
    final hoverOrigin = _hoverOrigin;
    final HexGhostPreview? ghostPreview =
        (draggingPiece != null && hoverOrigin != null && !isPaused)
            ? HexGhostPreview(
                cells: draggingPiece.occupiedCoords(hoverOrigin).toSet(),
                isValid: _canPlacePiece(board, draggingPiece, hoverOrigin),
                color: hexColorToMaterial(draggingPiece.color),
              )
            : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('${strings.hexaFitTitle} · ${gameState.levelId}'),
        actions: [
          IconButton(
            tooltip: strings.undo,
            icon: const Icon(Icons.undo),
            onPressed:
                viewState.canUndo && !isPaused ? () => vm.undo() : null,
          ),
          IconButton(
            tooltip: strings.redo,
            icon: const Icon(Icons.redo),
            onPressed:
                viewState.canRedo && !isPaused ? () => vm.redo() : null,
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
                  label: strings.moves,
                  value: '${gameState.moveCount}',
                  accentColor: AppPalette.neonYellow,
                ),
                GameHudChip(
                  label: strings.time,
                  value: _formatTime(_elapsedSeconds),
                  accentColor: AppPalette.electricCyan,
                ),
                GameHudChip(
                  label: strings.piecesLeft,
                  value: '${tray.length}',
                  accentColor: AppPalette.hotPink,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Stack(
                children: [
                  DragTarget<PolyHexPiece>(
                    onWillAcceptWithDetails: (_) => !isPaused,
                    onMove: (details) {
                      if (isPaused) return;
                      final nextOrigin = _resolveAnchor(
                        board.shape,
                        details.data,
                        details.offset,
                      );
                      if (_draggingPiece != details.data ||
                          _hoverOrigin != nextOrigin) {
                        setState(() {
                          _draggingPiece = details.data;
                          _hoverOrigin = nextOrigin;
                        });
                      }
                    },
                    onLeave: (_) {
                      if (_hoverOrigin != null) {
                        setState(() => _hoverOrigin = null);
                      }
                    },
                    onAcceptWithDetails: (details) {
                      if (isPaused) return;
                      final anchor = _resolveAnchor(
                            board.shape,
                            details.data,
                            details.offset,
                          ) ??
                          _hoverOrigin;
                      _clearDragPreview();
                      if (anchor != null &&
                          _canPlacePiece(board, details.data, anchor)) {
                        vm.submitMove(
                          FitMove.place(
                            pieceId: details.data.id,
                            target: anchor,
                            elapsedSeconds: _elapsedSeconds,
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
                                AppPalette.neonYellow.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppPalette.neonYellow.withValues(alpha: 0.14),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: HexBoardWidget<PieceId>(
                          key: _boardKey,
                          board: board,
                          ghostPreview: ghostPreview,
                          cellBuilder: (cell) {
                            final pieceId = cell.content;
                            if (pieceId == null) {
                              return const HexCellVisual(
                                fillColor: AppPalette.emptyHexFill,
                                borderColor: AppPalette.emptyHexBorder,
                              );
                            }
                            final placed = gameState.placedPieces[pieceId];
                            final fill = placed != null
                                ? hexColorToMaterial(placed.color)
                                : AppPalette.neonYellow;
                            return HexCellVisual(
                              fillColor: fill,
                              borderColor:
                                  AppPalette.softWhite.withValues(alpha: 0.78),
                              glowColor: fill,
                            );
                          },
                          onCellTap: isPaused
                              ? null
                              : (coord) {
                                  final existingPieceId =
                                      board.getContent(coord);
                                  if (existingPieceId != null) {
                                    vm.submitMove(
                                      FitMove.remove(
                                        pieceId: existingPieceId,
                                        elapsedSeconds: _elapsedSeconds,
                                      ),
                                    );
                                    return;
                                  }
                                  if (effectiveSelection != null) {
                                    vm.submitMove(
                                      FitMove.place(
                                        pieceId: effectiveSelection,
                                        target: coord,
                                        elapsedSeconds: _elapsedSeconds,
                                      ),
                                    );
                                  }
                                },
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
                                      color: AppPalette.neonYellow,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('fit-rotate-ccw'),
                  onPressed: effectiveSelection == null || isPaused
                      ? null
                      : () => vm.submitMove(
                            FitMove.rotate(
                              pieceId: effectiveSelection,
                              rotationSteps: 5,
                              elapsedSeconds: _elapsedSeconds,
                            ),
                          ),
                  icon: const Icon(Icons.rotate_left_rounded, size: 18),
                  label: Text(strings.rotateLeft),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  key: const ValueKey('fit-rotate-cw'),
                  onPressed: effectiveSelection == null || isPaused
                      ? null
                      : () => vm.submitMove(
                            FitMove.rotate(
                              pieceId: effectiveSelection,
                              rotationSteps: 1,
                              elapsedSeconds: _elapsedSeconds,
                            ),
                          ),
                  icon: const Icon(Icons.rotate_right_rounded, size: 18),
                  label: Text(strings.rotateRight),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              viewState.errorMessage ?? strings.fitHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: viewState.errorMessage != null
                        ? Theme.of(context).colorScheme.error
                        : AppPalette.softWhite.withValues(alpha: 0.75),
                  ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 94,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tray.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final piece = tray[index];
                  return Draggable<PolyHexPiece>(
                    data: piece,
                    maxSimultaneousDrags: isPaused ? 0 : 1,
                    feedbackOffset: _touchLiftOffset,
                    dragAnchorStrategy: (_, _, _) =>
                        const Offset(_feedbackSize / 2, _feedbackSize / 2),
                    feedback: PieceDragFeedback(
                      piece: piece,
                      size: _feedbackSize,
                    ),
                    childWhenDragging: PiecePreviewWidget(
                      piece: piece,
                      dimmed: true,
                    ),
                    onDragStarted: () => setState(() {
                      _selectedPieceId = piece.id;
                      _draggingPiece = piece;
                      _hoverOrigin = null;
                    }),
                    onDragEnd: (_) => _clearDragPreview(),
                    onDraggableCanceled: (_, _) => _clearDragPreview(),
                    child: PiecePreviewWidget(
                      piece: piece,
                      selected: piece.id == effectiveSelection,
                      onTap: () => setState(() => _selectedPieceId = piece.id),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
