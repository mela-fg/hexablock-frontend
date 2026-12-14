import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../domain/board/hex_board.dart';
import '../../domain/engine/game_status.dart';
import '../../domain/geometry/board_shape.dart';
import '../../domain/geometry/hex_coord.dart';
import '../../domain/pieces/hex_color.dart';
import '../../domain/pieces/piece_id.dart';
import '../../domain/pieces/poly_hex_piece.dart';
import '../../domain/variants/hexa_lines/lines_state.dart';
import '../../domain/variants/hexa_lines/place_piece_move.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';
import '../widgets/game_dialogs.dart';
import '../widgets/hex_board_widget.dart';
import '../widgets/hex_layout_math.dart';
import '../widgets/piece_preview_widget.dart';

/// Playable Hexa Lines screen built on [HexBoardWidget] and [GameViewModel]
/// with drag-and-drop tray pieces, live ghost snapping, and tap fallback.
final class HexaLinesScreen extends ConsumerStatefulWidget {
  const HexaLinesScreen({super.key});

  @override
  ConsumerState<HexaLinesScreen> createState() => _HexaLinesScreenState();
}

class _HexaLinesScreenState extends ConsumerState<HexaLinesScreen> {
  static const double _feedbackSize = 104;
  static const Offset _touchLiftOffset = Offset(0, -40);

  final GlobalKey _boardKey = GlobalKey();
  PieceId? _selectedPieceId;
  PolyHexPiece? _draggingPiece;
  HexCoord? _hoverOrigin;
  bool _endDialogShown = false;
  String? _calloutText;
  Color _calloutAccent = AppPalette.electricCyan;
  int _calloutId = 0;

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
    HexBoard<HexColor> board,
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

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final viewState = ref.watch(linesViewModelProvider);
    final vm = ref.read(linesViewModelProvider.notifier);

    ref.listen(linesViewModelProvider, (previous, next) {
      final nextState = next.session?.state;
      if (next.revision != previous?.revision &&
          nextState != null &&
          nextState.combo > 0) {
        setState(() {
          _calloutText = nextState.streak > 1
              ? 'STREAK x${nextState.streak} · COMBO x${nextState.combo}!'
              : 'COMBO x${nextState.combo}!';
          _calloutAccent = nextState.streak > 1
              ? AppPalette.neonYellow
              : AppPalette.electricCyan;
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
          score: next.session?.state.score ?? 0,
          onRetry: () {
            ref
                .read(audioServiceProvider)
                .playEffect(AudioEffectIds.uiClick);
            _endDialogShown = false;
            _selectedPieceId = null;
            _draggingPiece = null;
            _hoverOrigin = null;
            vm.start();
          },
        );
      }
    });

    final board = viewState.board;
    final session = viewState.session;
    final LinesState? gameState = session?.state;
    if (viewState.isLoading || board == null || gameState == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.hexaLinesTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isPaused = session!.status == GameStatus.paused;
    final tray = gameState.tray;
    final effectiveSelection =
        tray.any((p) => p.id == _selectedPieceId) ? _selectedPieceId : tray.firstOrNull?.id;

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
        title: Text(strings.hexaLinesTitle),
        actions: [
          IconButton(
            tooltip: isPaused ? strings.resume : strings.pause,
            icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause),
            onPressed: session.status.isTerminal
                ? null
                : () {
                    if (!isPaused) {
                      _clearDragPreview();
                    }
                    isPaused ? vm.resume() : vm.pause();
                  },
          ),
          IconButton(
            tooltip: strings.restart,
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref
                  .read(audioServiceProvider)
                  .playEffect(AudioEffectIds.uiClick);
              _endDialogShown = false;
              _selectedPieceId = null;
              _draggingPiece = null;
              _hoverOrigin = null;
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
                  accentColor: AppPalette.hotPink,
                ),
                GameHudChip(
                  label: strings.best,
                  value: '${viewState.bestScore}',
                  accentColor: AppPalette.neonYellow,
                ),
                GameHudChip(
                  label: strings.combo,
                  value: '${gameState.combo}',
                  accentColor: AppPalette.electricCyan,
                ),
                GameHudChip(
                  label: strings.streak,
                  value: '${gameState.streak}',
                  accentColor: AppPalette.laserPurple,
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
                          PlacePieceMove(
                            pieceId: details.data.id,
                            target: anchor,
                          ),
                        );
                      }
                    },
                    builder: (context, _, _) {
                      return ArcadeBoardFrame(
                        accentColor: AppPalette.hotPink,
                        child: HexBoardWidget<HexColor>(
                          key: _boardKey,
                          board: board,
                          animationRevision: viewState.revision,
                          ghostPreview: ghostPreview,
                          cellBuilder: (cell) {
                            final color = cell.content;
                            if (color == null) {
                              return const HexCellVisual(
                                fillColor: AppPalette.emptyHexFill,
                                borderColor: AppPalette.emptyHexBorder,
                              );
                            }
                            final fill = hexColorToMaterial(color);
                            return HexCellVisual(
                              fillColor: fill,
                              borderColor:
                                  AppPalette.softWhite.withValues(alpha: 0.72),
                              glowColor: fill,
                            );
                          },
                          onCellTap: (isPaused || effectiveSelection == null)
                              ? null
                              : (coord) => vm.submitMove(
                                    PlacePieceMove(
                                      pieceId: effectiveSelection,
                                      target: coord,
                                    ),
                                  ),
                        ),
                      );
                    },
                  ),
                  ArcadeCalloutOverlay(
                    calloutId: _calloutId,
                    text: _calloutText,
                    accentColor: _calloutAccent,
                  ),
                  if (isPaused)
                    Positioned.fill(
                      child: GamePauseOverlay(
                        strings: strings,
                        accentColor: AppPalette.hotPink,
                        onResume: () => vm.resume(),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              viewState.errorMessage ?? strings.trayHint,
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
                for (final piece in tray)
                  Draggable<PolyHexPiece>(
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
                    onDragStarted: () {
                      ref
                          .read(audioServiceProvider)
                          .playEffect(AudioEffectIds.pieceSelect);
                      setState(() {
                        _selectedPieceId = piece.id;
                        _draggingPiece = piece;
                        _hoverOrigin = null;
                      });
                    },
                    onDragEnd: (_) => _clearDragPreview(),
                    onDraggableCanceled: (_, _) => _clearDragPreview(),
                    child: PiecePreviewWidget(
                      piece: piece,
                      selected: piece.id == effectiveSelection,
                      onTap: isPaused
                          ? null
                          : () {
                              ref
                                  .read(audioServiceProvider)
                                  .playEffect(AudioEffectIds.pieceSelect);
                              setState(() => _selectedPieceId = piece.id);
                            },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
    );
  }
}
