import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/config/providers.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/lines_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/place_piece_move.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_factory.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_state.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';
import 'package:hexablock_frontend/presentation/viewmodels/game_view_model.dart';

import '../../application/doubles/in_memory_application_doubles.dart';

/// Isolated per-test container bundle holding fresh in-memory fakes so widget
/// tests never touch `SharedPreferences`, `SystemSound`, or console logging.
final class IsolatedAppProviders {
  IsolatedAppProviders({
    required this.progressRepository,
    required this.sessionStore,
    required this.authGateway,
    required this.progressSyncGateway,
    required this.leaderboardGateway,
    required this.audioService,
    required this.logger,
    required this.overrides,
  });

  final InMemoryProgressRepository progressRepository;
  final InMemorySessionStore sessionStore;
  final FakeAuthGateway authGateway;
  final FakeProgressSyncGateway progressSyncGateway;
  final FakeLeaderboardGateway leaderboardGateway;
  final FakeAudioService audioService;
  final InMemoryLogger logger;
  final List<Override> overrides;
}

/// Object Mother encapsulating deterministic presentation & widget fixtures.
abstract final class WidgetUiMother {
  static HexCoord origin() => const HexCoord(0, 0);

  static HexCoord coord(int q, int r) => HexCoord(q, r);

  static BoardShape hexagonShape({int radius = 2}) =>
      BoardShape.hexagon(radius);

  static Size squareCanvas(double side) => Size(side, side);

  static List<HexCoord> twoCellHorizontalOffsets() => const [
        HexCoord(0, 0),
        HexCoord(1, 0),
      ];

  static Map<String, Offset> sixDirectionSwipeDeltas() => const {
        'e': Offset(40, 0),
        'se': Offset(20, 35),
        'sw': Offset(-20, 35),
        'w': Offset(-40, 0),
        'nw': Offset(-20, -35),
        'ne': Offset(20, -35),
      };

  static Offset shortSwipeDelta() => const Offset(3, 4);

  static Offset nearPointOffset() => const Offset(3, -2);

  static Offset farOutOfBoundsOffset() => const Offset(-500, -500);

  static List<String> directionPadLabels() =>
      const ['E', 'W', 'SE', 'NW', 'SW', 'NE'];

  /// Builds fresh per-test Riverpod overrides completely isolated from shared
  /// platform channels (`SharedPreferences`, `SystemSound`, `ConsoleLogger`).
  static IsolatedAppProviders isolatedProviders({
    int linesSeed = 101,
    int mergeSeed = 42,
    List<LeaderboardEntry> seededLeaderboard = const [],
  }) {
    final progressRepository = InMemoryProgressRepository();
    final sessionStore = InMemorySessionStore();
    final authGateway = FakeAuthGateway();
    final progressSyncGateway = FakeProgressSyncGateway();
    final leaderboardGateway = FakeLeaderboardGateway()
      ..seededEntries.addAll(seededLeaderboard);
    final audioService = FakeAudioService();
    final logger = InMemoryLogger();

    final overrides = <Override>[
      ambientAnimationsProvider.overrideWithValue(false),
      loggerProvider.overrideWithValue(logger),
      progressRepositoryProvider.overrideWithValue(progressRepository),
      levelCacheStoreProvider.overrideWithValue(InMemoryLevelCacheStore()),
      levelCatalogRefreshProvider.overrideWith((_) async {}),
      sessionStoreProvider.overrideWithValue(sessionStore),
      authGatewayProvider.overrideWithValue(authGateway),
      progressSyncGatewayProvider.overrideWithValue(progressSyncGateway),
      leaderboardGatewayProvider.overrideWithValue(leaderboardGateway),
      audioServiceProvider.overrideWith((ref) {
        final isMuted = ref.watch(audioMutedProvider);
        audioService.setMuted(isMuted);
        return audioService;
      }),
      linesViewModelProvider.overrideWith((ref) {
        final vm = GameViewModel<HexColor, PlacePieceMove, LinesState,
            PolyHexPiece>(
          gameId: 'hexa-lines',
          factory: const LinesFactory(),
          progressRepository: ref.watch(progressRepositoryProvider),
          audioService: ref.watch(audioServiceProvider),
          decorateUseCase: ref.watch(useCaseDecoratorProvider),
          syncProgressUseCase: ref.watch(syncProgressUseCaseProvider),
          submitScoreUseCase: ref.watch(submitScoreUseCaseProvider),
          getAuthSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
          initialSeed: linesSeed,
        );
        vm.start();
        return vm;
      }),
      mergeViewModelProvider.overrideWith((ref) {
        final vm =
            GameViewModel<MergeTile, SlideMove, MergeState, MergeTile>(
          gameId: 'hexa-merge',
          factory: MergeFactory(seed: mergeSeed),
          progressRepository: ref.watch(progressRepositoryProvider),
          audioService: ref.watch(audioServiceProvider),
          decorateUseCase: ref.watch(useCaseDecoratorProvider),
          syncProgressUseCase: ref.watch(syncProgressUseCaseProvider),
          submitScoreUseCase: ref.watch(submitScoreUseCaseProvider),
          getAuthSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
          initialSeed: mergeSeed,
        );
        vm.start();
        return vm;
      }),
    ];

    return IsolatedAppProviders(
      progressRepository: progressRepository,
      sessionStore: sessionStore,
      authGateway: authGateway,
      progressSyncGateway: progressSyncGateway,
      leaderboardGateway: leaderboardGateway,
      audioService: audioService,
      logger: logger,
      overrides: overrides,
    );
  }

  static const accountEmail = 'private@hexablock.test';
  static const accountUsername = 'neon_player';

  static AuthSession accountSession({required bool legacy}) => AuthSession(
        userId: 'account-uuid',
        email: accountEmail,
        username: legacy ? null : accountUsername,
        accessToken: 'test-token',
      );

  static List<LeaderboardEntry> sampleLeaderboardEntries() => const [
        LeaderboardEntry(
          rank: 1,
          userId: 'u-lines-1',
          username: 'synth_master',
          gameId: 'hexa-lines',
          score: 4200,
        ),
        LeaderboardEntry(
          rank: 1,
          userId: 'u-fit-1',
          username: 'hex_architect',
          gameId: 'hexa-fit',
          levelId: 'fit-01',
          score: 1850,
        ),
      ];
}
