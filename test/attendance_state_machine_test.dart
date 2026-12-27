import 'package:flutter_test/flutter_test.dart';
import 'package:checkpoint_app/core/constants/enums.dart';
import 'package:checkpoint_app/features/attendance/domain/attendance_day_record.dart';
import 'package:checkpoint_app/features/attendance/domain/attendance_event.dart';
import 'package:checkpoint_app/features/attendance/domain/attendance_state_machine.dart';

void main() {
  const sm = AttendanceStateMachine();

  AttendanceDayRecord recordWith(List<AttendanceEventType> types) {
    final now = DateTime(2026, 4, 10, 8, 0);
    return AttendanceDayRecord(
      date: now,
      events: [
        for (int i = 0; i < types.length; i++)
          AttendanceEvent(
            id: 'e$i',
            type: types[i],
            timestamp: now.add(Duration(minutes: i * 10)),
            gpsStatus: GpsVerificationStatus.verified,
          ),
      ],
    );
  }

  test('initial state allows only check-in', () {
    final r = AttendanceDayRecord.empty(DateTime(2026, 4, 10));
    expect(sm.allowedActions(r.status), [AttendanceEventType.checkIn]);
  });

  test('after check-in allows out and check-out', () {
    final r = recordWith([AttendanceEventType.checkIn]);
    expect(r.status, AttendanceStatus.working);
    expect(sm.allowedActions(r.status), containsAll([AttendanceEventType.out, AttendanceEventType.checkOut]));
  });

  test('cannot out twice consecutively', () {
    final r = recordWith([AttendanceEventType.checkIn, AttendanceEventType.out]);
    expect(r.status, AttendanceStatus.out);
    expect(() => sm.validate(r, AttendanceEventType.out), throwsA(anything));
  });

  test('can go in after out then out again', () {
    final r = recordWith([AttendanceEventType.checkIn, AttendanceEventType.out, AttendanceEventType.inEvent]);
    expect(r.status, AttendanceStatus.working);
    expect(sm.canPerform(r.status, AttendanceEventType.out), true);
  });

  test('cannot check out while out is open', () {
    final r = recordWith([AttendanceEventType.checkIn, AttendanceEventType.out]);
    expect(() => sm.validate(r, AttendanceEventType.checkOut), throwsA(anything));
  });

  test('cannot perform actions after checkout', () {
    final r = recordWith([AttendanceEventType.checkIn, AttendanceEventType.checkOut]);
    expect(r.status, AttendanceStatus.checkedOut);
    expect(sm.allowedActions(r.status), isEmpty);
    expect(() => sm.validate(r, AttendanceEventType.checkIn), throwsA(anything));
  });
}
