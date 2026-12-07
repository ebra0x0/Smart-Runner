/// What kind of application-level failure happened. User-facing text is chosen
/// from the kind (see `app_error_messages.dart`), never from the cause.
enum AppErrorKind { startup, unexpected }

/// Simple, extensible error representation. The technical details (`cause`,
/// `stackTrace`) are for logs only and are never shown to the user.
class AppError {
  const AppError({required this.kind, this.cause, this.stackTrace});

  final AppErrorKind kind;
  final Object? cause;
  final StackTrace? stackTrace;
}
