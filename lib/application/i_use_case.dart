/// Generic application use-case contract shared across variants and AOP decorators.
abstract interface class IUseCase<TRequest, TResponse> {
  Future<TResponse> execute(TRequest request);
}

/// Function signature for wrapping any [IUseCase] with cross-cutting AOP decorators.
typedef UseCaseDecorator = IUseCase<TReq, TRes> Function<TReq, TRes>(
  IUseCase<TReq, TRes> inner,
);

/// Marker parameter for use cases that take no input payload.
final class NoParams {
  const NoParams();
}
