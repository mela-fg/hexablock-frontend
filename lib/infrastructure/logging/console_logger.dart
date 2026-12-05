import 'package:flutter/foundation.dart';

import '../../application/ports/i_logger.dart';

/// Layer 4 console logger implementing [ILogger] for AOP decorators.
final class ConsoleLogger implements ILogger {
  const ConsoleLogger();

  @override
  void info(String message) {
    debugPrint('[HexaBlock INFO] $message');
  }

  @override
  void error(String message, [Object? error]) {
    debugPrint('[HexaBlock ERROR] $message${error != null ? ' -> $error' : ''}');
  }
}
