import 'dart:isolate';

typedef BackgroundRunner = Future<T> Function<T>(T Function() computation);

Future<T> isolateBackgroundRunner<T>(T Function() computation) =>
    Isolate.run(computation);
