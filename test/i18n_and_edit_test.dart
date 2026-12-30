import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:checkpoint_app/core/constants/enums.dart';
import 'package:checkpoint_app/core/errors/app_exception.dart';
import 'package:checkpoint_app/core/l10n/app_strings.dart';
import 'package:checkpoint_app/core/services/local_store.dart';
import 'package:checkpoint_app/features/attendance/data/mock_attendance_repository.dart';
import 'package:checkpoint_app/features/attendance/domain/attendance_state_machine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppStrings EN/VI', () {
    test('every catalog key has both English and Vietnamese values', () {
      // Brand name and shared loanwords/attendance terms are intentionally identical.
      const shared = {'app_name', 'email', 'check_in', 'check_out', 'out', 'in_', 'geofence'};
      // ignore: avoid_dynamic_calls
      final values = AppStrings.values;
      expect(values, isNotEmpty);
      for (final entry in values.entries) {
        expect(entry.value['en'], isNotNull, reason: 'Missing EN for ${entry.key}');
        expect(entry.value['vi'], isNotNull, reason: 'Missing VI for ${entry.key}');
        if (!shared.contains(entry.key)) {
          expect(entry.value['en'], isNot(entry.value['vi']), reason: 'Untranslated key ${entry.key}');
        }
      }
    });

    test('t and tf resolve localized text with placeholders', () {
      final en = AppStrings(const Locale('en'));
      final vi = AppStrings(const Locale('vi'));
      expect(en.t('home'), 'Home');
      expect(vi.t('home'), 'Trang chủ');
      expect(en.tf('currently_out', {'duration': '20m'}), 'Currently Out: 20m');
      expect(vi.tf('currently_out', {'duration': '20m'}), 'Đang Out: 20m');
      expect(vi.statusLabel('notCheckedIn'), 'Chưa check-in');
      expect(vi.eventLabel('inEvent'), 'In');
      expect(vi.gpsLabel('verified'), 'Đã xác minh');
      expect(vi.mockGpsLabel('insideGeofence'), 'Trong geofence');
    });

    test('activeLocale syncs enum labels for services without context', () {
      AppStrings.activeLocale = const Locale('vi');
      expect(AttendanceStatus.working.label, 'Đang làm việc');
      expect(MockGpsMode.outsideGeofence.label, 'Ngoài geofence');
      AppStrings.activeLocale = const Locale('en');
      expect(AttendanceStatus.working.label, 'Working');
      expect(MockGpsMode.outsideGeofence.label, 'Outside geofence');
    });
  });

  group('Check-in/Check-out edit only', () {
    test('updateEvent edits Check-in/Check-out and rejects Out/In', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = MockAttendanceRepository(
        LocalStore(const FlutterSecureStorage()),
        const AttendanceStateMachine(),
      );
      final date = DateTime(2026, 11, 17);
      final day = await repo.recordEvent(
        date: date,
        type: AttendanceEventType.checkIn,
        timestamp: DateTime(2026, 11, 17, 8, 30),
        gpsStatus: GpsVerificationStatus.verified,
      );
      final outDay = await repo.recordEvent(
        date: date,
        type: AttendanceEventType.out,
        timestamp: DateTime(2026, 11, 17, 12, 0),
        gpsStatus: GpsVerificationStatus.verified,
      );
      final inDay = await repo.recordEvent(
        date: date,
        type: AttendanceEventType.inEvent,
        timestamp: DateTime(2026, 11, 17, 12, 30),
        gpsStatus: GpsVerificationStatus.verified,
      );
      final checkOutDay = await repo.recordEvent(
        date: date,
        type: AttendanceEventType.checkOut,
        timestamp: DateTime(2026, 11, 17, 17, 30),
        gpsStatus: GpsVerificationStatus.verified,
      );

      final checkInEvent = day.events.single;
      final outEvent = outDay.events.last;
      final inEvent = inDay.events.last;
      final checkOutEvent = checkOutDay.events.last;

      await expectLater(
        repo.updateEvent(date: date, eventId: outEvent.id, timestamp: DateTime(2026, 11, 17, 12, 5), reason: 'test'),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        repo.updateEvent(date: date, eventId: inEvent.id, timestamp: DateTime(2026, 11, 17, 12, 35), reason: 'test'),
        throwsA(isA<ValidationException>()),
      );

      await repo.updateEvent(
        date: date,
        eventId: checkInEvent.id,
        timestamp: DateTime(2026, 11, 17, 8, 25),
        reason: 'Forgot to tap check-in',
      );
      await repo.updateEvent(
        date: date,
        eventId: checkOutEvent.id,
        timestamp: DateTime(2026, 11, 17, 17, 35),
        reason: 'Forgot to tap check-out',
      );

      final updated = await repo.getDay(date);
      expect(updated.checkIn!.timestamp, DateTime(2026, 11, 17, 8, 25));
      expect(updated.checkIn!.manualOverrideReason, 'Forgot to tap check-in');
      expect(updated.checkOut!.timestamp, DateTime(2026, 11, 17, 17, 35));
      expect(updated.checkOut!.manualOverrideReason, 'Forgot to tap check-out');
      expect(updated.events.firstWhere((e) => e.id == outEvent.id).timestamp, DateTime(2026, 11, 17, 12, 0));
      expect(updated.events.firstWhere((e) => e.id == inEvent.id).timestamp, DateTime(2026, 11, 17, 12, 30));
    });
  });
}
