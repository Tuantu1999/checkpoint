import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/services/local_store.dart';
import '../../../core/services/notification_service.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/domain/attendance_day_record.dart';
import '../../location/data/location_service.dart';
import '../../location/domain/location_models.dart';
import '../../settings/data/settings_repository.dart';

class AttendanceActionResult {
  final AttendanceDayRecord record;
  final GpsCaptureResult gps;
  const AttendanceActionResult({required this.record, required this.gps});
}

/// Orchestrates a tap-triggered attendance action:
/// 1) capture GPS (only when action is tapped)
/// 2) record event via repository (which validates state machine)
/// 3) manage Out warning notifications
class AttendanceActionService {
  final AttendanceRepository attendanceRepo;
  final LocationService locationService;
  final SettingsRepository settingsRepo;
  final LocalStore store;

  AttendanceActionService({
    required this.attendanceRepo,
    required this.locationService,
    required this.settingsRepo,
    required this.store,
  });

  Future<AttendanceActionResult> perform({
    required AttendanceEventType type,
    String? note,
    String? manualOverrideReason,
  }) async {
    final now = DateTime.now();
    final office = await settingsRepo.getOfficeConfig();
    final notifPrefs = await settingsRepo.getNotificationPrefs();

    // GPS is captured ONLY here, after explicit user tap.
    final gps = await locationService.captureCurrentLocation(office: office);

    // We still record the event even if GPS is not verified, but we keep the status.
    // This matches "display verification result" and allows manual override flows later.
    // For strict corporate policy you could block; here we record with status.
    final record = await attendanceRepo.recordEvent(
      date: now,
      type: type,
      timestamp: now,
      location: gps.point,
      distanceToOfficeMeters: gps.distanceToOfficeMeters,
      gpsStatus: gps.status,
      note: note,
      manualOverrideReason: manualOverrideReason,
    );

    await _handleNotifications(type: type, now: now, enable20: notifPrefs.outWarning20, enable30: notifPrefs.outWarning30);
    return AttendanceActionResult(record: record, gps: gps);
  }

  Future<void> _handleNotifications({
    required AttendanceEventType type,
    required DateTime now,
    required bool enable20,
    required bool enable30,
  }) async {
    if (type == AttendanceEventType.out) {
      await store.setString(AppConstants.keyActiveOut, now.toIso8601String());
      await NotificationService.instance.scheduleOutWarnings(now, enable20: enable20, enable30: enable30);
    } else if (type == AttendanceEventType.inEvent || type == AttendanceEventType.checkOut) {
      await store.remove(AppConstants.keyActiveOut);
      await NotificationService.instance.cancelOutWarnings();
    }
  }

  Future<void> reconcileOnResume() async {
    final raw = await store.getString(AppConstants.keyActiveOut);
    if (raw == null) {
      await NotificationService.instance.cancelOutWarnings();
      return;
    }
    final outAt = DateTime.tryParse(raw);
    if (outAt == null) {
      await store.remove(AppConstants.keyActiveOut);
      await NotificationService.instance.cancelOutWarnings();
      return;
    }
    // If the stored out is not today or seems stale, clear it.
    final now = DateTime.now();
    if (outAt.year != now.year || outAt.month != now.month || outAt.day != now.day) {
      await store.remove(AppConstants.keyActiveOut);
      await NotificationService.instance.cancelOutWarnings();
      return;
    }
    final prefs = await settingsRepo.getNotificationPrefs();
    await NotificationService.instance.reconcileActiveOut(activeOutAt: outAt, enable20: prefs.outWarning20, enable30: prefs.outWarning30);
  }
}
