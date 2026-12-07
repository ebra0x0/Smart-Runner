import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/database/tables/database_tables.dart';

part 'imports_dao.g.dart';

@DriftAccessor(tables: [ImportBatches, ImportRows])
class ImportsDao extends DatabaseAccessor<AppDatabase> with _$ImportsDaoMixin {
  ImportsDao(super.db);

  Future<List<ImportBatch>> latestBatches({int limit = 20}) {
    return (select(importBatches)
          ..orderBy([(batch) => OrderingTerm.desc(batch.startedAt)])
          ..limit(limit))
        .get();
  }

  Future<List<ImportRow>> rowsForBatch(int batchId) {
    return (select(importRows)
          ..where((row) => row.batchId.equals(batchId))
          ..orderBy([(row) => OrderingTerm.asc(row.rowNumber)]))
        .get();
  }
}
