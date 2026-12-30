class AppConstants {
  AppConstants._();

  static const String appName = 'Checkpoint';
  static const String slogan = 'Track Your Time. Own Your Value.';
  static const String demoEmail = 'demo@checkpoint.app';
  static const String demoPassword = 'Checkpoint@123';

  // GPS / Geofence defaults
  static const double defaultOfficeLat = 10.776889; // HCMC demo
  static const double defaultOfficeLng = 106.700806;
  static const double defaultGeofenceRadiusMeters = 100;
  static const double defaultGpsAccuracyThresholdMeters = 50;
  static const List<double> geofenceRadiusOptions = [50, 100, 150, 200];

  // Out warning thresholds
  static const int outWarningAmberMinutes = 20;
  static const int outWarningRedMinutes = 30;

  // Work defaults
  static const double defaultMonthlySalary = 20000000; // VND demo
  static const int defaultWorkingHoursPerDay = 8;
  static const int defaultBreakMinutes = 60;
  static const String defaultStartTime = '08:30';
  static const String defaultEndTime = '17:30';
  static const int defaultWorkingDaysPerWeek = 5;

  // Storage keys
  static const String keySession = 'session_user';
  static const String keyOnboardingSeen = 'onboarding_seen';
  static const String keyThemeMode = 'theme_mode';
  static const String keyLocale = 'locale_code';
  static const String keyOfficeConfig = 'office_config';
  static const String keyAttendanceEvents = 'attendance_events';
  static const String keyLeaveRecords = 'leave_records';
  static const String keySalaryConfig = 'salary_config';
  static const String keyScenarios = 'salary_scenarios';
  static const String keyMonthlyLocks = 'monthly_locks';
  static const String keyNotificationPrefs = 'notification_prefs';
  static const String keyActiveOut = 'active_out_session';
  static const String keyMonthlyNotes = 'monthly_notes';
}
