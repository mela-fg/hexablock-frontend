import '../../board/hex_board.dart';
import '../../contracts/i_game_rules.dart';
import '../../contracts/i_piece_source.dart';
import '../../contracts/i_random_seeded.dart';
import '../../contracts/i_undoable.dart';
import '../../engine/game_status.dart';
import '../../engine/rule_resolution.dart';
import '../../engine/seeded_random.dart';
import '../../events/game_event.dart';
import '../../events/game_event_type.dart';
import '../../geometry/hex_coord.dart';
import '../../geometry/hex_direction.dart';
import '../../geometry/hex_geometry.dart';
import 'merge_piece_source.dart';
import 'merge_state.dart';
import 'merge_tile.dart';
import 'slide_move.dart';
import 'tile_merger.dart';

/// Hexa Merge rules: 6-direction sliding, equal-tile merging, seeded 2/4 spawns,
/// and 1-step undo capability (`IUndoable`).
final class MergeRules
    implements IGameRules<MergeTile, SlideMove, MergeState>, IUndoable {
  MergeRules({
    required IPieceSource<MergeTile> pieceSource,
    IRandomSeeded? rng,
    TileMerger<MergeTile> merger = const TileMerger<MergeTile>(),
  })  : _pieceSource = pieceSource,
        _rng = rng ??
            (pieceSource is MergePieceSource
                ? pieceSource.rng
                : SeededRandom(0)),
        _merger = merger;

  final IPieceSource<MergeTile> _pieceSource;
  final IRandomSeeded _rng;
  final TileMerger<MergeTile> _merger;

  @override
  bool get supportsUndo => true;

  @override
  bool isValid(
    HexBoard<MergeTile> board,
    SlideMove move,
    MergeState state,
  ) {
    return _wouldAnyLineChange(board, move.direction);
  }

  @override
  MergeState apply(
    HexBoard<MergeTile> board,
    SlideMove move,
    MergeState state,
  ) {
    final lines = _extractLines(board, move.direction);
    var changed = false;
    final mergedValues = <int>[];
    var mergePoints = 0;

    for (final coords in lines) {
      final current = [for (final c in coords) board.getContent(c)];
      final outcome = _merger.slideAndMerge(current);
      if (outcome.changed) {
        changed = true;
        for (var i = 0; i < coords.length; i++) {
          board.setContent(coords[i], outcome.line[i]);
        }
      }
      for (final merged in outcome.mergedTiles) {
        mergedValues.add(merged.value);
        mergePoints += merged.value;
      }
    }

    if (!changed) {
      throw StateError('Cannot apply slide that does not modify the board.');
    }

    _spawnTile(board);

    return state.copyWith(
      lastMergePoints: mergePoints,
      lastMergedValues: mergedValues,
    );
  }

  @override
  RuleResolution<MergeState> resolve(
    HexBoard<MergeTile> board,
    MergeState state,
  ) {
    final events = state.lastMergedValues.isNotEmpty
        ? [
            GameEvent(
              type: GameEventType.tileMerged,
              details: {
                'mergedValues': state.lastMergedValues,
                'points': state.lastMergePoints,
              },
            ),
          ]
        : const <GameEvent>[];

    return RuleResolution<MergeState>(
      nextState: state,
      events: events,
      clearedCount: state.lastMergedValues.length,
    );
  }

  @override
  GameStatus evaluateEnd(HexBoard<MergeTile> board, MergeState state) {
    for (final coord in board.shape.coordinates) {
      final tile = board.getContent(coord);
      if (tile != null && tile.value >= state.targetValue) {
        return GameStatus.won;
      }
    }

    for (final direction in HexDirection.values) {
      if (_wouldAnyLineChange(board, direction)) {
        return GameStatus.playing;
      }
    }
    return GameStatus.lost;
  }

  bool _wouldAnyLineChange(HexBoard<MergeTile> board, HexDirection direction) {
    for (final coords in _extractLines(board, direction)) {
      final current = [for (final c in coords) board.getContent(c)];
      if (_merger.slideAndMerge(current).changed) {
        return true;
      }
    }
    return false;
  }

  List<List<HexCoord>> _extractLines(
    HexBoard<MergeTile> board,
    HexDirection direction,
  ) {
    final reverse = _opposite(direction);
    final heads = <HexCoord>[
      for (final coord in board.shape.coordinates)
        if (!board.contains(HexGeometry.step(coord, direction))) coord,
    ]..sort(_compareCoords);

    final lines = <List<HexCoord>>[];
    for (final head in heads) {
      final line = <HexCoord>[];
      var cursor = head;
      while (board.contains(cursor)) {
        line.add(cursor);
        cursor = HexGeometry.step(cursor, reverse);
      }
      lines.add(line);
    }
    return lines;
  }

  void _spawnTile(HexBoard<MergeTile> board) {
    if (!_pieceSource.hasRemaining()) {
      return;
    }
    final emptyCoords = <HexCoord>[
      for (final coord in board.shape.coordinates)
        if (board.getCell(coord)?.isEmpty ?? false) coord,
    ]..sort(_compareCoords);

    if (emptyCoords.isEmpty) {
      return;
    }
    final chosen = emptyCoords[_rng.nextInt(emptyCoords.length)];
    final spawned = _pieceSource.nextBatch().first;
    board.setContent(chosen, spawned);
  }

  HexDirection _opposite(HexDirection direction) => switch (direction) {
        HexDirection.e => HexDirection.w,
        HexDirection.se => HexDirection.nw,
        HexDirection.sw => HexDirection.ne,
        HexDirection.w => HexDirection.e,
        HexDirection.nw => HexDirection.se,
        HexDirection.ne => HexDirection.sw,
      };

  static int _compareCoords(HexCoord a, HexCoord b) {
    final byQ = a.q.compareTo(b.q);
    return byQ != 0 ? byQ : a.r.compareTo(b.r);
  }
}
