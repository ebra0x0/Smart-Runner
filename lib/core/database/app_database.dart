import 'package:smart_runner/core/database/converters/date_converters.dart';
import 'package:smart_runner/core/database/enums/database_enums.dart';
import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/daos/cards_dao.dart';
import 'package:smart_runner/core/database/daos/imports_dao.dart';
import 'package:smart_runner/core/database/database_connection.dart';
import 'package:smart_runner/core/database/tables/database_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Cards,
    ImportBatches,
    ImportRows,
    CardSourceSnapshots,
    CardPhones,
    LocalAddresses,
    Appointments,
    ContactAttempts,
    DeliveryAttempts,
    ClosingRecords,
    MessageLogs,
    NonWorkingDays,
  ],
  daos: [CardsDao, ImportsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? openDatabaseConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
