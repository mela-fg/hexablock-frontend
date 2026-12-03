/// Generic application use-case contract shared across variants and AOP decorators.
abstract interface class IUseCase<TRequest, TResponse> {
  Future<TResponse> execute(TRequest request);
}

/// Marker parameter for use cases that take no input payload.
final class NoParams {
  const NoParams();
}
