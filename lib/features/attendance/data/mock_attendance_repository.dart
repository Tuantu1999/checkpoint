import 'dart:math';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/local_store.dart';
import '../../location/domain/location_models.dart';
import '../domain/attendance_day_record.dart';
import '../domain/attendance_event.dart';
import '../domain/attendance_state_machine.dart';
import 'attendance_repository.dart';

class MockAttendanceRepository implements AttendanceRepository {
  final LocalStore store;
  final AttendanceStateMachine stateMachine;
  MockAttendanceRepository(this.store, this.stateMachine);

  static const _storageKey = AppConstants.keyAttendanceEvents;

  Future<Map<String, dynamic>> _loadAll() async {
    final raw = await store.readJson(_storageKey);
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return raw.cast<String, dynamic>();
    // Seed demo data on first load.
    final seeded = _seedDemoData();
    await store.writeJson(_storageKey, seeded);
    return seeded;
  }

  Future<void> _saveAll(Map<String, dynamic> data) => store.writeJson(_storageKey, data);

  String _key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<AttendanceDayRecord> getDay(DateTime date) async {
    final all = await _loadAll();
    final k = _key(date);
    final raw = all[k];
    if (raw is Map) {
      return AttendanceDayRecord.fromJson(raw.cast<String, dynamic>());
    }
    return AttendanceDayRecord.empty(date);
  }

  @override
  Future<List<AttendanceDayRecord>> getMonth(int year, int month) async {
    final all = await _loadAll();
    final result = <AttendanceDayRecord>[];
    final daysInMonth = DateTime(year, month + 1, 0).day;
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final raw = all[_key(date)];
      if (raw is Map) {
        result.add(AttendanceDayRecord.fromJson(raw.cast<String, dynamic>()));
      } else {
        result.add(AttendanceDayRecord.empty(date));
      }
    }
    return result;
  }

  @override
  Future<AttendanceDayRecord> recordEvent({
    required DateTime date,
    required AttendanceEventType type,
    required DateTime timestamp,
    GeoPoint? location,
    double? distanceToOfficeMeters,
    required GpsVerificationStatus gpsStatus,
    String? note,
    String? manualOverrideReason,
  }) async {
    final all = await _loadAll();
    final k = _key(date);
    final existing = await getDay(date);
    stateMachine.validate(existing, type);

    final event = AttendanceEvent(
      id: 'evt_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(9999)}',
      type: type,
      timestamp: timestamp,
      location: location,
      distanceToOfficeMeters: distanceToOfficeMeters,
      gpsStatus: gpsStatus,
      note: note,
      manualOverrideReason: manualOverrideReason,
    );

    final updated = AttendanceDayRecord(
      date: DateTime(date.year, date.month, date.day),
      events: [...existing.events, event],
    );
    all[k] = updated.toJson();
    await _saveAll(all);
    return updated;
  }

  @override
  Future<void> addManualCorrection({
    required DateTime date,
    required AttendanceEventType type,
    required DateTime timestamp,
    required String reason,
  }) async {
    final all = await _loadAll();
    final k = _key(date);
    final existing = await getDay(date);
    // Manual correction: record as manual override (no GPS). Still append event.
    final event = AttendanceEvent(
      id: 'evt_manual_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      timestamp: timestamp,
      gpsStatus: GpsVerificationStatus.manualOverride,
      manualOverrideReason: reason,
      note: AppStrings.current.t('repo_manual_correction'),
    );
    final updated = AttendanceDayRecord(
      date: DateTime(date.year, date.month, date.day),
      events: [...existing.events, event],
    );
    all[k] = updated.toJson();
    await _saveAll(all);
  }

  @override
  Future<void> updateEvent({
    required DateTime date,
    required String eventId,
    required DateTime timestamp,
    required String reason,
  }) async {
    final all = await _loadAll();
    final k = _key(date);
    final existing = await getDay(date);
    final l10n = AppStrings.current;
    final idx = existing.events.indexWhere((e) => e.id == eventId);
    if (idx < 0) throw NotFoundException(l10n.t('repo_event_not_found'));
    final original = existing.events[idx];
    // Only check-in/check-out can be edited (Out/In remain as-is).
    if (original.type != AttendanceEventType.checkIn && original.type != AttendanceEventType.checkOut) {
      throw ValidationException(l10n.t('repo_only_checkin_checkout_editable'));
    }
    final updatedEvent = AttendanceEvent(
      id: original.id,
      type: original.type,
      timestamp: timestamp,
      location: original.location,
      distanceToOfficeMeters: original.distanceToOfficeMeters,
      gpsStatus: original.gpsStatus,
      note: original.note ?? l10n.t('repo_edited'),
      manualOverrideReason: reason,
    );
    final events = [...existing.events]..[idx] = updatedEvent;
    final updated = AttendanceDayRecord(date: DateTime(date.year, date.month, date.day), events: events);
    all[k] = updated.toJson();
    await _saveAll(all);
  }

  @override
  Future<void> deleteEvent({required DateTime date, required String eventId}) async {
    final all = await _loadAll();
    final k = _key(date);
    final existing = await getDay(date);
    final remaining = existing.events.where((e) => e.id != eventId).toList();
    if (remaining.length == existing.events.length) {
      throw NotFoundException(AppStrings.current.t('repo_event_not_found'));
    }
    final updated = AttendanceDayRecord(date: DateTime(date.year, date.month, date.day), events: remaining);
    all[k] = updated.toJson();
    await _saveAll(all);
  }

  @override
  Future<void> resetDemoData() async {
    final seeded = _seedDemoData();
    await store.writeJson(_storageKey, seeded);
  }

  Map<String, dynamic> _seedDemoData() {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month, 1);
    final result = <String, dynamic>{};

    void addDay(int day, {required String checkIn, String? checkOut, List<List<String>> outs = const [], GpsVerificationStatus gps = GpsVerificationStatus.verified}) {
      final date = DateTime(month.year, month.month, day);
      if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) return;
      if (date.isAfter(DateTime(now.year, now.month, now.day))) return;
      final events = <Map<String, dynamic>>[];
      DateTime t(String hm) {
        final parts = hm.split(':');
        return DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
      }
      Map<String, dynamic> evt(String type, DateTime ts) => {
            'id': 'seed_${_key(date)}_$type${ts.hour}${ts.minute}',
            'type': type,
            'timestamp': ts.toIso8601String(),
            'location': {'latitude': 10.776889, 'longitude': 106.700806, 'accuracyMeters': 12.0},
            'distanceToOfficeMeters': 18.0,
            'gpsStatus': gps.name,
            'note': null,
            'manualOverrideReason': null,
          };
      events.add(evt('checkIn', t(checkIn)));
      for (final pair in outs) {
        events.add(evt('out', t(pair[0])));
        events.add(evt('inEvent', t(pair[1])));
      }
      if (checkOut != null) {
        events.add(evt('checkOut', t(checkOut)));
      }
      result[_key(date)] = {
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'events': events,
      };
    }

    // Seed a realistic month (relative to current month)
    addDay(1, checkIn: '08:25', checkOut: '17:35');
    addDay(2, checkIn: '08:40', checkOut: '17:30', outs: [['12:00', '12:40']]);
    addDay(3, checkIn: '08:30', checkOut: '17:45', outs: [['10:15', '10:25']]);
    addDay(4, checkIn: '09:05', checkOut: '17:30'); // late
    addDay(5, checkIn: '08:20', checkOut: '16:50'); // early leave
    addDay(8, checkIn: '08:28', checkOut: '18:30'); // overtime
    addDay(9, checkIn: '08:35', checkOut: '17:30', outs: [['14:00', '14:35']]); // long out
    addDay(10, checkIn: '08:30', checkOut: '17:30');
    addDay(11, checkIn: '08:45', checkOut: '17:20');
    addDay(12, checkIn: '08:15', checkOut: '17:40');
    // 15th: missing checkout (only if in past)
    addDay(15, checkIn: '08:30', checkOut: null);
    addDay(16, checkIn: '08:32', checkOut: '17:32', outs: [['15:00', '15:10'], ['16:00', '16:08']]);
    // Today: checked in, maybe working (only if weekday)
    final today = DateTime(now.year, now.month, now.day);
    if (today.weekday != DateTime.saturday && today.weekday != DateTime.sunday) {
      final k = _key(today);
      // Only seed today if not already seeded above
      result.putIfAbsent(k, () {
        final checkIn = DateTime(today.year, today.month, today.day, 8, 28);
        return {
          'date': today.toIso8601String(),
          'events': [
            {
              'id': 'seed_today_checkin',
              'type': 'checkIn',
              'timestamp': checkIn.toIso8601String(),
              'location': {'latitude': 10.776889, 'longitude': 106.700806, 'accuracyMeters': 10.0},
              'distanceToOfficeMeters': 12.0,
              'gpsStatus': 'verified',
              'note': null,
              'manualOverrideReason': null,
            }
          ],
        };
      });
    }

    return result;
  }
}
