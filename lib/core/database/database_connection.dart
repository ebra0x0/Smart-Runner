import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

QueryExecutor openDatabaseConnection({String name = 'smart_runner'}) {
  return driftDatabase(name: name);
}
