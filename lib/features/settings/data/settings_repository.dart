import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_strings.dart';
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
  Future<List<SalaryConfig>> getSalaryConfigs();
  Future<SalaryConfig> getSalaryConfigFor({required int year, required int month});
  Future<SalaryConfig> getSalaryConfig(); // effective for current month
  Future<void> saveSalaryConfig(SalaryConfig config);
  Future<void> deleteSalaryConfig(String id);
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
    final l10n = AppStrings.current;
    return OfficeLocationConfig(
      name: l10n.t('office_default_name'),
      address: l10n.t('office_default_address'),
      latitude: AppConstants.defaultOfficeLat,
      longitude: AppConstants.defaultOfficeLng,
      geofenceRadiusMeters: AppConstants.defaultGeofenceRadiusMeters,
      accuracyThresholdMeters: AppConstants.defaultGpsAccuracyThresholdMeters,
    );
  }

  @override
  Future<void> saveOfficeConfig(OfficeLocationConfig config) => store.writeJson(AppConstants.keyOfficeConfig, config.toJson());

  Future<List<SalaryConfig>> _loadSalaryConfigs() async {
    final raw = await store.readJson(AppConstants.keySalaryConfig);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => SalaryConfig.fromJson(e.cast<String, dynamic>()))
          .toList();
    }
    // Migrate legacy single-config storage into an unbounded baseline config.
    if (raw is Map) {
      final legacy = SalaryConfig.fromJson(raw.cast<String, dynamic>());
      return [SalaryConfig(id: 'default', effectiveFrom: 0, effectiveTo: null, note: legacy.note, monthlySalary: legacy.monthlySalary, salaryType: legacy.salaryType, workingDaysPerWeek: legacy.workingDaysPerWeek, workingWeekdays: legacy.workingWeekdays, workingHoursPerDay: legacy.workingHoursPerDay, startTime: legacy.startTime, endTime: legacy.endTime, breakMinutes: legacy.breakMinutes, allowanceTransport: legacy.allowanceTransport, allowanceMeal: legacy.allowanceMeal, allowanceOther: legacy.allowanceOther, bonus: legacy.bonus, overtimeMultiplierWeekday: legacy.overtimeMultiplierWeekday, overtimeMultiplierSaturday: legacy.overtimeMultiplierSaturday, overtimeMultiplierSunday: legacy.overtimeMultiplierSunday, overtimeMultiplierHoliday: legacy.overtimeMultiplierHoliday, lateDeductionPerMinute: legacy.lateDeductionPerMinute, earlyLeaveDeductionPerMinute: legacy.earlyLeaveDeductionPerMinute)];
    }
    return [SalaryConfig.defaultConfig];
  }

  @override
  Future<List<SalaryConfig>> getSalaryConfigs() async {
    final configs = await _loadSalaryConfigs();
    configs.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    return configs;
  }

  @override
  Future<SalaryConfig> getSalaryConfigFor({required int year, required int month}) async {
    return SalaryConfig.resolveFor(await _loadSalaryConfigs(), year, month);
  }

  @override
  Future<SalaryConfig> getSalaryConfig() async {
    final now = DateTime.now();
    return getSalaryConfigFor(year: now.year, month: now.month);
  }

  @override
  Future<void> saveSalaryConfig(SalaryConfig config) async {
    if (config.effectiveTo != null && config.effectiveTo! < config.effectiveFrom) {
      throw ValidationException(AppStrings.current.t('config_range_invalid'));
    }
    final configs = await _loadSalaryConfigs();
    // The unbounded baseline (from any earlier month, no end) is a fallback
    // that any dated config supersedes, so it never conflicts with them.
    bool isBaseline(SalaryConfig c) => c.effectiveFrom == 0 && c.effectiveTo == null;
    for (final existing in configs) {
      if (existing.id == config.id) continue;
      if (isBaseline(existing) || isBaseline(config)) continue;
      if (existing.overlaps(config)) {
        throw ValidationException(AppStrings.current.t('config_range_overlap'));
      }
    }
    final idx = configs.indexWhere((c) => c.id == config.id);
    if (idx >= 0) {
      configs[idx] = config;
    } else {
      configs.add(config);
    }
    configs.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    await store.writeJson(AppConstants.keySalaryConfig, configs.map((c) => c.toJson()).toList());
  }

  @override
  Future<void> deleteSalaryConfig(String id) async {
    final configs = await _loadSalaryConfigs();
    configs.removeWhere((c) => c.id == id);
    await store.writeJson(AppConstants.keySalaryConfig, configs.map((c) => c.toJson()).toList());
  }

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
