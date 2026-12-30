import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/enums.dart';
import '../core/l10n/app_strings.dart';
import '../core/services/local_store.dart';
import '../features/attendance/data/attendance_repository.dart';
import '../features/attendance/data/mock_attendance_repository.dart';
import '../features/attendance/data/attendance_action_service.dart';
import '../features/attendance/domain/attendance_day_record.dart';
import '../features/attendance/domain/attendance_state_machine.dart';
import '../features/authentication/data/auth_repository.dart';
import '../features/authentication/data/mock_auth_repository.dart';
import '../features/authentication/domain/app_user.dart';
import '../features/leave/data/leave_repository.dart';
import '../features/leave/domain/leave_record.dart';
import '../features/location/data/geolocator_location_service.dart';
import '../features/location/data/location_service.dart';
import '../features/location/data/mock_location_service.dart';
import '../features/location/domain/location_models.dart';
import '../features/monthly_lock/data/monthly_lock_repository.dart';
import '../features/monthly_lock/domain/monthly_lock_record.dart';
import '../features/notes/data/monthly_note_repository.dart';
import '../features/salary/domain/salary_calculator.dart';
import '../features/salary/domain/salary_config.dart';
import '../features/salary_simulator/data/salary_scenario_repository.dart';
import '../features/settings/data/settings_repository.dart';

final localStoreProvider = Provider<LocalStore>((ref) => LocalStore(LocalStore.defaultSecure));

// --- Auth ---
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository(ref.watch(localStoreProvider));
});

final authStateProvider = StateNotifierProvider<AuthController, AsyncValue<AppUser?>>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

class AuthController extends StateNotifier<AsyncValue<AppUser?>> {
  final AuthRepository repo;
  AuthController(this.repo) : super(const AsyncValue.loading()) {
    restore();
  }

  Future<void> restore() async {
    state = const AsyncValue.loading();
    try {
      final user = await repo.getCurrentUser();
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final user = await repo.login(email: email, password: password);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> register({required String name, required String email, required String password}) async {
    state = const AsyncValue.loading();
    try {
      final user = await repo.register(name: name, email: email, password: password);
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> logout() async {
    await repo.logout();
    state = const AsyncValue.data(null);
  }

  Future<void> updateProfile(AppUser user) async {
    final updated = await repo.updateProfile(user);
    state = AsyncValue.data(updated);
  }
}

// --- Settings / config ---
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) => MockSettingsRepository(ref.watch(localStoreProvider)));

final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>((ref) {
  return ThemeModeController(ref.watch(settingsRepositoryProvider));
});

class ThemeModeController extends StateNotifier<ThemeMode> {
  final SettingsRepository repo;
  ThemeModeController(this.repo) : super(ThemeMode.system) {
    _load();
  }
  Future<void> _load() async {
    final v = await repo.getThemeMode();
    state = switch (v) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system };
  }
  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final v = switch (mode) { ThemeMode.light => 'light', ThemeMode.dark => 'dark', ThemeMode.system => 'system' };
    await repo.setThemeMode(v);
  }
}

final localeProvider = StateNotifierProvider<LocaleController, Locale>((ref) {
  return LocaleController(ref.watch(localStoreProvider));
});

class LocaleController extends StateNotifier<Locale> {
  final LocalStore store;
  LocaleController(this.store) : super(const Locale('en')) {
    _load();
  }
  Future<void> _load() async {
    final code = await store.getString(AppConstants.keyLocale);
    if (code == 'vi' || code == 'en') state = Locale(code!);
    AppStrings.activeLocale = state;
  }
  Future<void> setLocale(Locale locale) async {
    state = locale;
    AppStrings.activeLocale = locale;
    await store.setString(AppConstants.keyLocale, locale.languageCode);
  }
}

final l10nProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(localeProvider));
});

final officeConfigProvider = FutureProvider<OfficeLocationConfig>((ref) async {
  return ref.watch(settingsRepositoryProvider).getOfficeConfig();
});

final salaryConfigsProvider = FutureProvider<List<SalaryConfig>>((ref) async {
  return ref.watch(settingsRepositoryProvider).getSalaryConfigs();
});

/// Effective salary configuration for the given month.
final salaryConfigProvider = FutureProvider.family<SalaryConfig, DateTime>((ref, month) async {
  return ref.watch(settingsRepositoryProvider).getSalaryConfigFor(year: month.year, month: month.month);
});

final notificationPrefsProvider = FutureProvider<NotificationPrefs>((ref) async {
  return ref.watch(settingsRepositoryProvider).getNotificationPrefs();
});

// --- Location / GPS ---
final mockGpsModeProvider = StateProvider<MockGpsMode>((ref) => MockGpsMode.insideGeofence);
/// When true, GPS is simulated (explicit mock mode). Default true for demo stability.
final useMockLocationProvider = StateProvider<bool>((ref) => true);

final locationServiceProvider = Provider<LocationService>((ref) {
  final useMock = ref.watch(useMockLocationProvider);
  if (useMock) {
    return MockLocationService(mode: ref.watch(mockGpsModeProvider));
  }
  return const GeolocatorLocationService();
});

// --- Attendance ---
final attendanceStateMachineProvider = Provider<AttendanceStateMachine>((ref) => const AttendanceStateMachine());

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return MockAttendanceRepository(ref.watch(localStoreProvider), ref.watch(attendanceStateMachineProvider));
});

final todayAttendanceProvider = FutureProvider<AttendanceDayRecord>((ref) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.getDay(DateTime.now());
});

final monthAttendanceProvider = FutureProvider.family<List<AttendanceDayRecord>, DateTime>((ref, month) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  return repo.getMonth(month.year, month.month);
});

// --- Leave ---
final leaveRepositoryProvider = Provider<LeaveRepository>((ref) => MockLeaveRepository(ref.watch(localStoreProvider)));

final monthLeavesProvider = FutureProvider.family<List<LeaveRecord>, DateTime>((ref, month) async {
  final repo = ref.watch(leaveRepositoryProvider);
  return repo.getMonth(month.year, month.month);
});

// --- Salary / Simulator ---
final salaryCalculatorProvider = Provider<SalaryCalculator>((ref) => const SalaryCalculator());
final salaryScenarioRepositoryProvider = Provider<SalaryScenarioRepository>((ref) => MockSalaryScenarioRepository(ref.watch(localStoreProvider)));

// --- Notes ---
final monthlyNoteRepositoryProvider = Provider<MonthlyNoteRepository>((ref) => MockMonthlyNoteRepository(ref.watch(localStoreProvider)));
final monthlyNoteProvider = FutureProvider.family<String, DateTime>((ref, month) async {
  return ref.watch(monthlyNoteRepositoryProvider).get(month.year, month.month);
});

// --- Monthly lock ---
final monthlyLockRepositoryProvider = Provider<MonthlyLockRepository>((ref) => MockMonthlyLockRepository(ref.watch(localStoreProvider)));
final monthlyLockProvider = FutureProvider.family<MonthlyLockRecord, DateTime>((ref, month) async {
  return ref.watch(monthlyLockRepositoryProvider).get(month.year, month.month);
});


final attendanceActionServiceProvider = Provider<AttendanceActionService>((ref) {
  return AttendanceActionService(
    attendanceRepo: ref.watch(attendanceRepositoryProvider),
    locationService: ref.watch(locationServiceProvider),
    settingsRepo: ref.watch(settingsRepositoryProvider),
    store: ref.watch(localStoreProvider),
  );
});
