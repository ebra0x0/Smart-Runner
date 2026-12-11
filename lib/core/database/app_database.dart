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
    FollowUps,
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
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createFollowUpIndexes();
      await _createAppointmentUniqueIndexIfSafe();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(followUps);
        await _createFollowUpIndexes();
        await _createAppointmentUniqueIndexIfSafe();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createFollowUpIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_followups_card_due '
      'ON follow_ups(card_id, due_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_followups_completed_due '
      'ON follow_ups(is_completed, due_at)',
    );
  }

  Future<void> _createAppointmentUniqueIndexIfSafe() async {
    final duplicates = await customSelect(
      'SELECT card_id FROM appointments '
      'GROUP BY card_id HAVING COUNT(*) > 1 LIMIT 1',
    ).get();
    if (duplicates.isEmpty) {
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS ux_appointments_card '
        'ON appointments(card_id)',
      );
    }
  }
}
