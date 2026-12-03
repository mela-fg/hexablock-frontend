/// Logging port used by AOP decorators without polluting domain or application logic.
abstract interface class ILogger {
  void info(String message);
  void error(String message, [Object? error]);
}
