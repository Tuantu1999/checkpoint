import '../../../core/constants/app_constants.dart';
import '../../../core/services/local_store.dart';
import '../../location/domain/location_models.dart';
import '../../salary/domain/salary_config.dart';

class NotificationPrefs {
  final bool outWarning20;
  final bool outWarning30;
  final bool dailyReminder;
  const NotificationPrefs({this.outWarning20 = true, this.outWarning30 = true, this.dailyReminder = false});

  NotificationPrefs copyWith({bool? outWarning20, bool? outWarning30, bool? dailyReminder}) => NotificationPrefs(
        outWarning20: outWarning20 ?? this.outWarning20,
        outWarning30: outWarning30 ?? this.outWarning30,
        dailyReminder: dailyReminder ?? this.dailyReminder,
      );

  Map<String, dynamic> toJson() => {
        'outWarning20': outWarning20,
        'outWarning30': outWarning30,
        'dailyReminder': dailyReminder,
      };
  factory NotificationPrefs.fromJson(Map<String, dynamic> json) => NotificationPrefs(
        outWarning20: json['outWarning20'] as bool? ?? true,
        outWarning30: json['outWarning30'] as bool? ?? true,
        dailyReminder: json['dailyReminder'] as bool? ?? false,
      );
}

abstract class SettingsRepository {
  Future<OfficeLocationConfig> getOfficeConfig();
  Future<void> saveOfficeConfig(OfficeLocationConfig config);
  Future<SalaryConfig> getSalaryConfig();
  Future<void> saveSalaryConfig(SalaryConfig config);
  Future<NotificationPrefs> getNotificationPrefs();
  Future<void> saveNotificationPrefs(NotificationPrefs prefs);
  Future<String> getThemeMode(); // system/light/dark
  Future<void> setThemeMode(String mode);
}

class MockSettingsRepository implements SettingsRepository {
  final LocalStore store;
  MockSettingsRepository(this.store);

  @override
  Future<OfficeLocationConfig> getOfficeConfig() async {
    final raw = await store.readJson(AppConstants.keyOfficeConfig);
    if (raw is Map) return OfficeLocationConfig.fromJson(raw.cast<String, dynamic>());
    return const OfficeLocationConfig(
      name: 'Head Office',
      address: 'District 1, Ho Chi Minh City',
      latitude: AppConstants.defaultOfficeLat,
      longitude: AppConstants.defaultOfficeLng,
      geofenceRadiusMeters: AppConstants.defaultGeofenceRadiusMeters,
      accuracyThresholdMeters: AppConstants.defaultGpsAccuracyThresholdMeters,
    );
  }

  @override
  Future<void> saveOfficeConfig(OfficeLocationConfig config) => store.writeJson(AppConstants.keyOfficeConfig, config.toJson());

  @override
  Future<SalaryConfig> getSalaryConfig() async {
    final raw = await store.readJson(AppConstants.keySalaryConfig);
    if (raw is Map) return SalaryConfig.fromJson(raw.cast<String, dynamic>());
    return SalaryConfig.defaultConfig;
  }

  @override
  Future<void> saveSalaryConfig(SalaryConfig config) => store.writeJson(AppConstants.keySalaryConfig, config.toJson());

  @override
  Future<NotificationPrefs> getNotificationPrefs() async {
    final raw = await store.readJson(AppConstants.keyNotificationPrefs);
    if (raw is Map) return NotificationPrefs.fromJson(raw.cast<String, dynamic>());
    return const NotificationPrefs();
  }

  @override
  Future<void> saveNotificationPrefs(NotificationPrefs prefs) => store.writeJson(AppConstants.keyNotificationPrefs, prefs.toJson());

  @override
  Future<String> getThemeMode() async => (await store.getString(AppConstants.keyThemeMode)) ?? 'system';

  @override
  Future<void> setThemeMode(String mode) => store.setString(AppConstants.keyThemeMode, mode);
}
