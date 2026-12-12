import 'package:drift/drift.dart';
import 'package:smart_runner/core/database/app_database.dart';
import 'package:smart_runner/core/settings/distributor_codes.dart';
import 'package:smart_runner/features/settings/domain/repositories/app_settings_repository.dart';

class DriftAppSettingsRepository implements AppSettingsRepository {
  DriftAppSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  static const _distributorCodeKey = 'distributor_code';

  @override
  Future<String?> loadDistributorCode() async {
    final row =
        await (_database.select(_database.appSettings)
              ..where((setting) => setting.key.equals(_distributorCodeKey)))
            .getSingleOrNull();
    final code = normalizeDistributorCode(row?.value);
    return code;
  }

  @override
  String? normalizeDistributorCode(String? code) {
    if (code == null) return null;
    final normalized = code.trim();
    return isValidDistributorCode(normalized) ? normalized : null;
  }

  @override
  Future<void> saveDistributorCode(String code) async {
    final normalized = normalizeDistributorCode(code);
    if (normalized == null) {
      throw const InvalidDistributorCodeException();
    }

    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _distributorCodeKey,
            value: normalized,
            updatedAt: Value(DateTime.now()),
          ),
        );
  }
}

class InvalidDistributorCodeException implements Exception {
  const InvalidDistributorCodeException();

  @override
  String toString() => 'Distributor code is invalid.';
}
