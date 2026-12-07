/// Severity of a log record.
enum LogLevel { debug, info, warning, error }

/// Minimal logging contract used across the app.
///
/// Privacy rule: messages must be static, developer-written text. Never put
/// national IDs, phone numbers, addresses, card identifiers that can identify
/// a customer, imported rows or photo paths into a message.
abstract interface class AppLogger {
  void debug(String message);

  void info(String message);

  void warning(String message, {Object? error, StackTrace? stackTrace});

  void error(String message, {Object? error, StackTrace? stackTrace});
}
