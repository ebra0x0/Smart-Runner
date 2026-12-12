abstract interface class AppSettingsRepository {
  Future<String?> loadDistributorCode();

  Future<void> saveDistributorCode(String code);

  String? normalizeDistributorCode(String? code);
}
