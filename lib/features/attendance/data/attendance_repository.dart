import '../../../core/constants/enums.dart';
import '../../location/domain/location_models.dart';
import '../domain/attendance_day_record.dart';
import '../domain/attendance_event.dart';

abstract class AttendanceRepository {
  Future<AttendanceDayRecord> getDay(DateTime date);
  Future<List<AttendanceDayRecord>> getMonth(int year, int month);
  Future<AttendanceDayRecord> recordEvent({
    required DateTime date,
    required AttendanceEventType type,
    required DateTime timestamp,
    GeoPoint? location,
    double? distanceToOfficeMeters,
    required GpsVerificationStatus gpsStatus,
    String? note,
    String? manualOverrideReason,
  });
  Future<void> addManualCorrection({
    required DateTime date,
    required AttendanceEventType type,
    required DateTime timestamp,
    required String reason,
  });
  Future<void> updateEvent({
    required DateTime date,
    required String eventId,
    required DateTime timestamp,
    required String reason,
  });
  Future<void> deleteEvent({required DateTime date, required String eventId});
  Future<void> resetDemoData();
}
