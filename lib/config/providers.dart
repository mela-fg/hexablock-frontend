import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/i_use_case.dart';
import '../application/models/game_variant_descriptor.dart';
import '../application/ports/i_audio_service.dart';
import '../application/ports/i_level_repository.dart';
import '../application/ports/i_logger.dart';
import '../application/ports/i_progress_repository.dart';
import '../application/use_cases/get_progress_use_case.dart';
import '../application/use_cases/list_levels_use_case.dart';
import '../application/use_cases/select_variant_use_case.dart';
import '../domain/engine/player_progress.dart';
import '../domain/levels/level_definition.dart';
import '../domain/pieces/hex_color.dart';
import '../domain/pieces/piece_id.dart';
import '../domain/pieces/poly_hex_piece.dart';
import '../domain/variants/hexa_fit/fit_factory.dart';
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
import '../domain/variants/hexa_sort/sort_state.dart';
import '../infrastructure/aop/tracing_use_case_decorator.dart';
import '../infrastructure/audio/in_memory_audio_service.dart';
import '../infrastructure/levels/local_fit_level_repository.dart';
import '../infrastructure/levels/local_sort_level_repository.dart';
import '../infrastructure/logging/console_logger.dart';
import '../infrastructure/storage/shared_preferences_progress_adapter.dart';
import '../l10n/app_strings.dart';
import '../presentation/viewmodels/game_view_model.dart';

final appLanguageProvider = StateProvider<AppLanguage>((_) => AppLanguage.en);

final audioMutedProvider = StateProvider<bool>((_) => false);

final loggerProvider = Provider<ILogger>((_) => const ConsoleLogger());

final useCaseDecoratorProvider = Provider<UseCaseDecorator>((ref) {
  final logger = ref.watch(loggerProvider);
  IUseCase<TReq, TRes> decorate<TReq, TRes>(IUseCase<TReq, TRes> inner) =>
      TracingUseCaseDecorator<TReq, TRes>(inner: inner, logger: logger);
  return decorate;
});

final audioServiceProvider = Provider<IAudioService>((ref) {
  final service = InMemoryAudioService();
  final isMuted = ref.watch(audioMutedProvider);
  service.setMuted(isMuted);
  return service;
});

final progressRepositoryProvider = Provider<IProgressRepository>(
  (_) => SharedPreferencesProgressAdapter(),
);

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
  );
  vm.start();
  return vm;
});

final fitLevelRepositoryProvider = Provider<ILevelRepository<PolyHexPiece>>(
  (_) => LocalFitLevelRepository(),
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
  );
  vm.start(levelId: levelId);
  return vm;
});

final sortLevelRepositoryProvider = Provider<ILevelRepository<ColorStack>>(
  (_) => LocalSortLevelRepository(),
);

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
  );
  vm.start(levelId: levelId);
  return vm;
});
