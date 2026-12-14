import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/i_use_case.dart';
import '../application/models/auth_credentials.dart';
import '../application/models/auth_session.dart';
import '../application/models/game_variant_descriptor.dart';
import '../application/models/leaderboard_entry.dart';
import '../application/models/score_submission.dart';
import '../application/models/sync_result.dart';
import '../application/ports/i_audio_service.dart';
import '../application/ports/i_auth_gateway.dart';
import '../application/ports/i_leaderboard_gateway.dart';
import '../application/ports/i_level_cache_store.dart';
import '../application/ports/i_level_repository.dart';
import '../application/ports/i_logger.dart';
import '../application/ports/i_progress_repository.dart';
import '../application/ports/i_progress_sync_gateway.dart';
import '../application/ports/i_session_store.dart';
import '../application/use_cases/fetch_remote_progress_use_case.dart';
import '../application/use_cases/get_auth_session_use_case.dart';
import '../application/use_cases/get_leaderboard_use_case.dart';
import '../application/use_cases/get_progress_use_case.dart';
import '../application/use_cases/hydrate_progress_on_auth_use_case.dart';
import '../application/use_cases/list_levels_use_case.dart';
import '../application/use_cases/login_use_case.dart';
import '../application/use_cases/logout_use_case.dart';
import '../application/use_cases/refresh_levels_use_case.dart';
import '../application/use_cases/register_user_use_case.dart';
import '../application/use_cases/select_variant_use_case.dart';
import '../application/use_cases/submit_score_use_case.dart';
import '../application/use_cases/sync_progress_use_case.dart';
import '../domain/engine/player_progress.dart';
import '../domain/levels/level_definition.dart';
import '../domain/pieces/hex_color.dart';
import '../domain/pieces/piece_id.dart';
import '../domain/pieces/poly_hex_piece.dart';
import '../domain/variants/hexa_fit/fit_factory.dart';
import '../domain/variants/hexa_fit/fit_level_catalog.dart';
import '../domain/variants/hexa_fit/fit_move.dart';
import '../domain/variants/hexa_fit/fit_state.dart';
import '../domain/variants/hexa_lines/lines_factory.dart';
import '../domain/variants/hexa_lines/lines_state.dart';
import '../domain/variants/hexa_lines/place_piece_move.dart';
import '../domain/variants/hexa_merge/merge_factory.dart';
import '../domain/variants/hexa_merge/merge_state.dart';
import '../domain/variants/hexa_merge/merge_tile.dart';
import '../domain/variants/hexa_merge/slide_move.dart';
import '../domain/variants/hexa_sort/color_stack.dart';
import '../domain/variants/hexa_sort/place_stack_move.dart';
import '../domain/variants/hexa_sort/sort_factory.dart';
import '../domain/variants/hexa_sort/sort_level_catalog.dart';
import '../domain/variants/hexa_sort/sort_state.dart';
import '../infrastructure/aop/tracing_use_case_decorator.dart';
import '../infrastructure/api/auth_api_adapter.dart';
import '../infrastructure/api/leaderboard_api_adapter.dart';
import '../infrastructure/api/level_api_adapter.dart';
import '../infrastructure/api/progress_sync_api_adapter.dart';
import '../infrastructure/audio/audio_player_adapter.dart';
import '../infrastructure/levels/local_fit_level_repository.dart';
import '../infrastructure/levels/local_sort_level_repository.dart';
import '../infrastructure/logging/console_logger.dart';
import '../infrastructure/network/http_client_driver.dart';
import '../infrastructure/storage/session_local_adapter.dart';
import '../infrastructure/storage/shared_preferences_level_cache_store.dart';
import '../infrastructure/storage/shared_preferences_progress_adapter.dart';
import '../l10n/app_strings.dart';
import '../presentation/viewmodels/auth_view_model.dart';
import '../presentation/viewmodels/game_view_model.dart';

final appLanguageProvider = StateProvider<AppLanguage>((_) => AppLanguage.en);

final audioMutedProvider = StateProvider<bool>((_) => false);

/// Enables continuous 60 FPS ambient animations (disabled in isolated widget tests).
final ambientAnimationsProvider = Provider<bool>((_) => true);

final loggerProvider = Provider<ILogger>((_) => const ConsoleLogger());

final useCaseDecoratorProvider = Provider<UseCaseDecorator>((ref) {
  final logger = ref.watch(loggerProvider);
  IUseCase<TReq, TRes> decorate<TReq, TRes>(IUseCase<TReq, TRes> inner) =>
      TracingUseCaseDecorator<TReq, TRes>(inner: inner, logger: logger);
  return decorate;
});

final audioServiceProvider = Provider<IAudioService>((ref) {
  final service = AudioPlayerAdapter();
  service.setMuted(ref.read(audioMutedProvider));
  ref.listen<bool>(audioMutedProvider, (_, next) {
    service.setMuted(next);
  });
  ref.onDispose(service.dispose);
  return service;
});

final progressRepositoryProvider = Provider<IProgressRepository>(
  (_) => SharedPreferencesProgressAdapter(),
);

final apiBaseUrlProvider = Provider<String>(
  (_) => const String.fromEnvironment(
    'HEXABLOCK_API_BASE_URL',
    defaultValue: 'https://hexablock-backend-ugom.onrender.com',
  ),
);

final httpClientDriverProvider = Provider<HttpClientDriver>((ref) {
  final driver = HttpClientDriver(
    baseUrl: ref.watch(apiBaseUrlProvider),
    timeout: const Duration(seconds: 5),
  );
  ref.onDispose(driver.close);
  return driver;
});

final levelCacheStoreProvider = Provider<ILevelCacheStore>(
  (_) => SharedPreferencesLevelCacheStore(),
);

final sessionStoreProvider = Provider<ISessionStore>(
  (_) => SessionLocalAdapter(),
);

final authGatewayProvider = Provider<IAuthGateway>(
  (ref) => AuthApiAdapter(httpClient: ref.watch(httpClientDriverProvider)),
);

final progressSyncGatewayProvider = Provider<IProgressSyncGateway>(
  (ref) => ProgressSyncApiAdapter(
    httpClient: ref.watch(httpClientDriverProvider),
  ),
);

final leaderboardGatewayProvider = Provider<ILeaderboardGateway>(
  (ref) => LeaderboardApiAdapter(
    httpClient: ref.watch(httpClientDriverProvider),
  ),
);

final registerUserUseCaseProvider =
    Provider<IUseCase<RegistrationCredentials, AuthSession>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    RegisterUserUseCase(
      authGateway: ref.watch(authGatewayProvider),
      sessionStore: ref.watch(sessionStoreProvider),
    ),
  );
});

final loginUseCaseProvider =
    Provider<IUseCase<AuthCredentials, AuthSession>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    LoginUseCase(
      authGateway: ref.watch(authGatewayProvider),
      sessionStore: ref.watch(sessionStoreProvider),
    ),
  );
});

final logoutUseCaseProvider = Provider<IUseCase<NoParams, void>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(LogoutUseCase(sessionStore: ref.watch(sessionStoreProvider)));
});

final getAuthSessionUseCaseProvider =
    Provider<IUseCase<NoParams, AuthSession?>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    GetAuthSessionUseCase(sessionStore: ref.watch(sessionStoreProvider)),
  );
});

final syncProgressUseCaseProvider =
    Provider<IUseCase<PlayerProgress, SyncResult>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    SyncProgressUseCase(
      gateway: ref.watch(progressSyncGatewayProvider),
      sessionStore: ref.watch(sessionStoreProvider),
    ),
  );
});

final fetchRemoteProgressUseCaseProvider =
    Provider<IUseCase<String, PlayerProgress?>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    FetchRemoteProgressUseCase(
      gateway: ref.watch(progressSyncGatewayProvider),
      sessionStore: ref.watch(sessionStoreProvider),
    ),
  );
});

final getLeaderboardUseCaseProvider =
    Provider<IUseCase<LeaderboardQuery, List<LeaderboardEntry>>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    GetLeaderboardUseCase(gateway: ref.watch(leaderboardGatewayProvider)),
  );
});

final submitScoreUseCaseProvider =
    Provider<IUseCase<ScoreSubmission, void>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    SubmitScoreUseCase(
      gateway: ref.watch(leaderboardGatewayProvider),
      sessionStore: ref.watch(sessionStoreProvider),
    ),
  );
});

final hydrateProgressOnAuthUseCaseProvider =
    Provider<IUseCase<List<String>, void>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  return decorate(
    HydrateProgressOnAuthUseCase(
      localRepository: ref.watch(progressRepositoryProvider),
      remoteGateway: ref.watch(progressSyncGatewayProvider),
      sessionStore: ref.watch(sessionStoreProvider),
    ),
  );
});

final authViewModelProvider =
    StateNotifierProvider<AuthViewModel, AuthViewState>((ref) {
  final vm = AuthViewModel(
    getSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
    loginUseCase: ref.watch(loginUseCaseProvider),
    registerUseCase: ref.watch(registerUserUseCaseProvider),
    logoutUseCase: ref.watch(logoutUseCaseProvider),
    hydrateProgressUseCase: ref.watch(hydrateProgressOnAuthUseCaseProvider),
    onProgressHydrated: () {
      ref.invalidate(fitProgressProvider);
      ref.invalidate(sortProgressProvider);
    },
  );
  vm.loadSession();
  return vm;
});

typedef LeaderboardFilter = ({String gameId, String? levelId});

final leaderboardEntriesProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, LeaderboardFilter>((ref, filter) {
  final useCase = ref.watch(getLeaderboardUseCaseProvider);
  return useCase.execute(
    LeaderboardQuery(gameId: filter.gameId, levelId: filter.levelId),
  );
});

final availableVariantsProvider = Provider<List<GameVariantDescriptor>>(
  (_) => defaultGameVariants,
);

final selectVariantUseCaseProvider =
    Provider<IUseCase<String, GameVariantDescriptor>>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  final variants = ref.watch(availableVariantsProvider);
  return decorate(SelectVariantUseCase(variants: variants));
});

final linesViewModelProvider = StateNotifierProvider.autoDispose<
    GameViewModel<HexColor, PlacePieceMove, LinesState, PolyHexPiece>,
    GameViewState<HexColor, LinesState>>((ref) {
  final vm = GameViewModel<HexColor, PlacePieceMove, LinesState, PolyHexPiece>(
    gameId: 'hexa-lines',
    factory: const LinesFactory(),
    progressRepository: ref.watch(progressRepositoryProvider),
    audioService: ref.watch(audioServiceProvider),
    decorateUseCase: ref.watch(useCaseDecoratorProvider),
    syncProgressUseCase: ref.watch(syncProgressUseCaseProvider),
    submitScoreUseCase: ref.watch(submitScoreUseCaseProvider),
    getAuthSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
  );
  vm.start();
  return vm;
});

final mergeViewModelProvider = StateNotifierProvider.autoDispose<
    GameViewModel<MergeTile, SlideMove, MergeState, MergeTile>,
    GameViewState<MergeTile, MergeState>>((ref) {
  final vm = GameViewModel<MergeTile, SlideMove, MergeState, MergeTile>(
    gameId: 'hexa-merge',
    factory: const MergeFactory(),
    progressRepository: ref.watch(progressRepositoryProvider),
    audioService: ref.watch(audioServiceProvider),
    decorateUseCase: ref.watch(useCaseDecoratorProvider),
    syncProgressUseCase: ref.watch(syncProgressUseCaseProvider),
    submitScoreUseCase: ref.watch(submitScoreUseCaseProvider),
    getAuthSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
  );
  vm.start();
  return vm;
});

final fitLevelAdapterProvider = Provider<LevelApiAdapter<PolyHexPiece>>(
  (ref) => LevelApiAdapter<PolyHexPiece>(
    httpClient: ref.watch(httpClientDriverProvider),
    parser: FitLevelCatalog.fromJson,
    cacheStore: ref.watch(levelCacheStoreProvider),
    fallbackRepository: LocalFitLevelRepository(),
  ),
);

final fitLevelRepositoryProvider = Provider<ILevelRepository<PolyHexPiece>>(
  (ref) => ref.watch(fitLevelAdapterProvider),
);

final fitLevelsProvider = FutureProvider<List<LevelDefinition<PolyHexPiece>>>(
  (ref) {
    final decorate = ref.watch(useCaseDecoratorProvider);
    final useCase = decorate<String, List<LevelDefinition<PolyHexPiece>>>(
      ListLevelsUseCase<PolyHexPiece>(
        levels: ref.watch(fitLevelRepositoryProvider),
      ),
    );
    return useCase.execute('hexa-fit');
  },
);

final fitProgressProvider = FutureProvider.autoDispose<PlayerProgress?>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  final useCase = decorate<String, PlayerProgress?>(
    GetProgressUseCase(repository: ref.watch(progressRepositoryProvider)),
  );
  return useCase.execute('hexa-fit');
});

final fitViewModelProvider = StateNotifierProvider.autoDispose.family<
    GameViewModel<PieceId, FitMove, FitState, PolyHexPiece>,
    GameViewState<PieceId, FitState>,
    String>((ref, levelId) {
  final vm = GameViewModel<PieceId, FitMove, FitState, PolyHexPiece>(
    gameId: 'hexa-fit',
    factory: const FitFactory(),
    progressRepository: ref.watch(progressRepositoryProvider),
    audioService: ref.watch(audioServiceProvider),
    decorateUseCase: ref.watch(useCaseDecoratorProvider),
    levelRepository: ref.watch(fitLevelRepositoryProvider),
    syncProgressUseCase: ref.watch(syncProgressUseCaseProvider),
    submitScoreUseCase: ref.watch(submitScoreUseCaseProvider),
    getAuthSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
  );
  vm.start(levelId: levelId);
  return vm;
});

final sortLevelAdapterProvider = Provider<LevelApiAdapter<ColorStack>>(
  (ref) => LevelApiAdapter<ColorStack>(
    httpClient: ref.watch(httpClientDriverProvider),
    parser: SortLevelCatalog.fromJson,
    cacheStore: ref.watch(levelCacheStoreProvider),
    fallbackRepository: LocalSortLevelRepository(),
  ),
);

final sortLevelRepositoryProvider = Provider<ILevelRepository<ColorStack>>(
  (ref) => ref.watch(sortLevelAdapterProvider),
);

/// Refreshes local level definitions from the backend once on app open when
/// internet access is available; keeps lastly updated local definitions if offline.
final levelCatalogRefreshProvider = FutureProvider<void>((ref) async {
  final decorate = ref.watch(useCaseDecoratorProvider);
  final fitRefresh = decorate<String, bool>(
    RefreshLevelsUseCase(refresher: ref.watch(fitLevelAdapterProvider)),
  );
  final sortRefresh = decorate<String, bool>(
    RefreshLevelsUseCase(refresher: ref.watch(sortLevelAdapterProvider)),
  );

  final results = await Future.wait<bool>([
    fitRefresh.execute('hexa-fit'),
    sortRefresh.execute('hexa-sort'),
  ]);
  if (results[0]) {
    ref.invalidate(fitLevelsProvider);
  }
  if (results[1]) {
    ref.invalidate(sortLevelsProvider);
  }
});

final sortLevelsProvider = FutureProvider<List<LevelDefinition<ColorStack>>>(
  (ref) {
    final decorate = ref.watch(useCaseDecoratorProvider);
    final useCase = decorate<String, List<LevelDefinition<ColorStack>>>(
      ListLevelsUseCase<ColorStack>(
        levels: ref.watch(sortLevelRepositoryProvider),
      ),
    );
    return useCase.execute('hexa-sort');
  },
);

final sortProgressProvider = FutureProvider.autoDispose<PlayerProgress?>((ref) {
  final decorate = ref.watch(useCaseDecoratorProvider);
  final useCase = decorate<String, PlayerProgress?>(
    GetProgressUseCase(repository: ref.watch(progressRepositoryProvider)),
  );
  return useCase.execute('hexa-sort');
});

final sortViewModelProvider = StateNotifierProvider.autoDispose.family<
    GameViewModel<ColorStack, PlaceStackMove, SortState, ColorStack>,
    GameViewState<ColorStack, SortState>,
    String>((ref, levelId) {
  final vm = GameViewModel<ColorStack, PlaceStackMove, SortState, ColorStack>(
    gameId: 'hexa-sort',
    factory: const SortFactory(),
    progressRepository: ref.watch(progressRepositoryProvider),
    audioService: ref.watch(audioServiceProvider),
    decorateUseCase: ref.watch(useCaseDecoratorProvider),
    levelRepository: ref.watch(sortLevelRepositoryProvider),
    syncProgressUseCase: ref.watch(syncProgressUseCaseProvider),
    submitScoreUseCase: ref.watch(submitScoreUseCaseProvider),
    getAuthSessionUseCase: ref.watch(getAuthSessionUseCaseProvider),
  );
  vm.start(levelId: levelId);
  return vm;
});
