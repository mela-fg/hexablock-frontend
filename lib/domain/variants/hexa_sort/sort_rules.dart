import '../../board/hex_board.dart';
import '../../contracts/i_game_rules.dart';
import '../../contracts/i_piece_source.dart';
import '../../engine/game_status.dart';
import '../../engine/rule_resolution.dart';
import '../../events/game_event.dart';
import '../../events/game_event_type.dart';
import '../../geometry/hex_coord.dart';
import 'color_stack.dart';
import 'place_stack_move.dart';
import 'sort_state.dart';

/// Strategy implementing Hexa Sort rules (`FR-024`–`FR-029`):
/// - Place stacks from the tray into empty board cells.
/// - Identify adjacent stacks sharing the same top color and transfer tiles
///   toward the adjacent stack with the highest matching count, cascading
///   until stable.
/// - Clear stacks once they accumulate [clearThreshold] (default 10) tiles of
///   the same color, emitting [GameEventType.stackMerged] and incrementing
///   [SortState.goalsReached].
/// - Win upon reaching [SortState.targetGoals]; lose when the board is full.
final class SortRules
    implements IGameRules<ColorStack, PlaceStackMove, SortState> {
  const SortRules({
    required IPieceSource<ColorStack> pieceSource,
    this.clearThreshold = 10,
  }) : _pieceSource = pieceSource;

  final IPieceSource<ColorStack> _pieceSource;

  /// Number of contiguous same-color tiles required to clear a stack (`FR-027`).
  final int clearThreshold;

  @override
  bool isValid(
    HexBoard<ColorStack> board,
    PlaceStackMove move,
    SortState state,
  ) {
    if (move.stack.isEmpty) {
      return false;
    }
    final cell = board.getCell(move.target);
    if (cell == null || !cell.isEmpty) {
      return false;
    }
    return _resolveTrayIndex(move, state.tray) != null;
  }

  @override
  SortState apply(
    HexBoard<ColorStack> board,
    PlaceStackMove move,
    SortState state,
  ) {
    final trayIndex = _resolveTrayIndex(move, state.tray);
    if (trayIndex == null) {
      throw StateError('Stack ${move.stack} is not present in the tray.');
    }

    board.setContent(move.target, move.stack);

    final remainingTray = List<ColorStack>.of(state.tray)..removeAt(trayIndex);
    final nextTray = remainingTray.isEmpty && _pieceSource.hasRemaining()
        ? _pieceSource.nextBatch()
        : remainingTray;

    return state.copyWith(
      tray: nextTray,
      moveCount: state.moveCount + 1,
      lastClearedTiles: 0,
      lastClearedStacks: 0,
      lastCascadeSteps: 0,
      lastPlacedCoord: move.target,
    );
  }

  @override
  RuleResolution<SortState> resolve(
    HexBoard<ColorStack> board,
    SortState state,
  ) {
    final events = <GameEvent>[];
    var totalClearedStacks = 0;
    var totalClearedTiles = 0;
    var cascadeSteps = 0;

    while (true) {
      var changedInCycle = false;

      // Phase 1: Execute adjacent top-color transfers until no adjacent stacks
      // share a top color (each transfer strictly reduces total color runs by 1).
      while (true) {
        final transfer = _selectNextTransfer(board, state.lastPlacedCoord);
        if (transfer == null) {
          break;
        }
        final donorStack = board.getContent(transfer.donor);
        final recipientStack = board.getContent(transfer.recipient);
        if (donorStack == null ||
            recipientStack == null ||
            donorStack.topColor == null ||
            donorStack.topColor != recipientStack.topColor) {
          break;
        }

        final color = donorStack.topColor!;
        final transferredCount = donorStack.topCount;
        final nextDonor = donorStack.popTopGroup();
        final nextRecipient =
            recipientStack.pushTopGroup(color, transferredCount);

        board.setContent(
          transfer.donor,
          nextDonor.isEmpty ? null : nextDonor,
        );
        board.setContent(transfer.recipient, nextRecipient);

        cascadeSteps++;
        changedInCycle = true;
      }

      // Phase 2: Clear any stack whose contiguous top group reached >= clearThreshold.
      final sortedCoords = _sortedCoordinates(board);
      var clearedInPhase = false;
      for (final coord in sortedCoords) {
        final stack = board.getContent(coord);
        if (stack == null || stack.topCount < clearThreshold) {
          continue;
        }
        final clearedColor = stack.topColor!;
        final clearedCount = stack.topCount;
        final remaining = stack.popTopGroup();
        board.setContent(coord, remaining.isEmpty ? null : remaining);

        totalClearedStacks++;
        totalClearedTiles += clearedCount;
        clearedInPhase = true;
        changedInCycle = true;

        events.add(
          GameEvent(
            type: GameEventType.stackMerged,
            details: {
              'q': coord.q,
              'r': coord.r,
              'color': clearedColor.name,
              'count': clearedCount,
            },
          ),
        );
      }

      if (!changedInCycle || !clearedInPhase) {
        break;
      }
    }

    final nextState = state.copyWith(
      goalsReached: state.goalsReached + totalClearedStacks,
      lastClearedTiles: totalClearedTiles,
      lastClearedStacks: totalClearedStacks,
      lastCascadeSteps: cascadeSteps,
    );

    return RuleResolution<SortState>(
      nextState: nextState,
      events: events,
      clearedCount: totalClearedStacks,
    );
  }

  @override
  GameStatus evaluateEnd(HexBoard<ColorStack> board, SortState state) {
    if (state.goalsReached >= state.targetGoals) {
      return GameStatus.won;
    }
    if (state.tray.isEmpty) {
      return GameStatus.lost;
    }
    for (final coord in board.shape.coordinates) {
      final cell = board.getCell(coord);
      if (cell != null && cell.isEmpty) {
        return GameStatus.playing;
      }
    }
    return GameStatus.lost;
  }

  int? _resolveTrayIndex(PlaceStackMove move, List<ColorStack> tray) {
    final explicit = move.trayIndex;
    if (explicit != null) {
      if (explicit >= 0 && explicit < tray.length && tray[explicit] == move.stack) {
        return explicit;
      }
      return null;
    }
    for (var i = 0; i < tray.length; i++) {
      if (tray[i] == move.stack) {
        return i;
      }
    }
    return null;
  }

  /// Finds the next transfer `(donor -> recipient)` across the board.
  ///
  /// For every stack with matching-top-color neighbors that outrank it, its
  /// target is its highest-ranked matching neighbor (`FR-026`). Among all
  /// eligible donors, selects the lowest-ranked donor first so multi-hop chains
  /// pull leaf-first into the largest stack without stranding smaller stacks.
  _StackTransfer? _selectNextTransfer(
    HexBoard<ColorStack> board,
    HexCoord? lastPlacedCoord,
  ) {
    _StackTransfer? bestTransfer;
    ColorStack? bestDonorStack;

    final coords = _sortedCoordinates(board);
    for (final donor in coords) {
      final donorStack = board.getContent(donor);
      if (donorStack == null || donorStack.topColor == null) {
        continue;
      }

      HexCoord? bestRecipient;
      ColorStack? bestRecipientStack;
      for (final neighbor in board.getNeighbors(donor)) {
        final neighborStack = board.getContent(neighbor);
        if (neighborStack == null ||
            neighborStack.topColor != donorStack.topColor) {
          continue;
        }
        // Only transfer when neighbor outranks donor.
        if (_compareRecipientPriority(
              neighbor,
              neighborStack,
              donor,
              donorStack,
              lastPlacedCoord,
            ) <=
            0) {
          continue;
        }
        if (bestRecipient == null ||
            _compareRecipientPriority(
                  neighbor,
                  neighborStack,
                  bestRecipient,
                  bestRecipientStack!,
                  lastPlacedCoord,
                ) >
                0) {
          bestRecipient = neighbor;
          bestRecipientStack = neighborStack;
        }
      }

      if (bestRecipient == null) {
        continue;
      }

      if (bestTransfer == null ||
          _compareRecipientPriority(
                donor,
                donorStack,
                bestTransfer.donor,
                bestDonorStack!,
                lastPlacedCoord,
              ) <
              0) {
        bestTransfer = _StackTransfer(
          donor: donor,
          recipient: bestRecipient,
        );
        bestDonorStack = donorStack;
      }
    }

    return bestTransfer;
  }

  /// Returns `> 0` if `a` should receive tiles from `b` (`FR-026`):
  /// 1. Higher contiguous `topCount` of the matching color.
  /// 2. Uniform stack preferred over mixed stack (draining mixed uncovers layers).
  /// 3. Larger total stack height.
  /// 4. Existing board stack preferred over newly placed stack.
  /// 5. Deterministic axial coordinate order `(q, r)`.
  int _compareRecipientPriority(
    HexCoord aCoord,
    ColorStack a,
    HexCoord bCoord,
    ColorStack b,
    HexCoord? lastPlacedCoord,
  ) {
    final topDiff = a.topCount.compareTo(b.topCount);
    if (topDiff != 0) {
      return topDiff;
    }
    if (a.isUniform != b.isUniform) {
      return a.isUniform ? 1 : -1;
    }
    final lengthDiff = a.length.compareTo(b.length);
    if (lengthDiff != 0) {
      return lengthDiff;
    }
    final aIsNewlyPlaced = lastPlacedCoord != null && aCoord == lastPlacedCoord;
    final bIsNewlyPlaced = lastPlacedCoord != null && bCoord == lastPlacedCoord;
    if (aIsNewlyPlaced != bIsNewlyPlaced) {
      return aIsNewlyPlaced ? -1 : 1;
    }
    final qDiff = bCoord.q.compareTo(aCoord.q);
    if (qDiff != 0) {
      return qDiff;
    }
    return bCoord.r.compareTo(aCoord.r);
  }

  List<HexCoord> _sortedCoordinates(HexBoard<ColorStack> board) {
    final coords = board.shape.coordinates.toList()
      ..sort((a, b) {
        final qDiff = a.q.compareTo(b.q);
        return qDiff != 0 ? qDiff : a.r.compareTo(b.r);
      });
    return coords;
  }
}

final class _StackTransfer {
  const _StackTransfer({
    required this.donor,
    required this.recipient,
  });

  final HexCoord donor;
  final HexCoord recipient;
}
