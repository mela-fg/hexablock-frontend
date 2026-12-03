import '../../application/i_use_case.dart';
import '../../application/ports/i_logger.dart';

/// SOLID Decorator providing AOP tracing and latency profiling across any [IUseCase].
final class TracingUseCaseDecorator<TRequest, TResponse>
    implements IUseCase<TRequest, TResponse> {
  TracingUseCaseDecorator({
    required IUseCase<TRequest, TResponse> inner,
    required ILogger logger,
  })  : _inner = inner,
        _logger = logger;

  final IUseCase<TRequest, TResponse> _inner;
  final ILogger _logger;

  @override
  Future<TResponse> execute(TRequest request) async {
    final name = _inner.runtimeType.toString();
    final watch = Stopwatch()..start();
    _logger.info('Starting $name');
    try {
      final result = await _inner.execute(request);
      watch.stop();
      _logger.info('Completed $name in ${watch.elapsedMilliseconds}ms');
      return result;
    } catch (error) {
      watch.stop();
      _logger.error(
        'Failed $name after ${watch.elapsedMilliseconds}ms',
        error,
      );
      rethrow;
    }
  }
}
