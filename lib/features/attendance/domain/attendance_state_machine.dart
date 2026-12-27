import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import 'attendance_day_record.dart';

class AttendanceStateMachine {
  const AttendanceStateMachine();

  /// Returns allowed next actions from current status.
  List<AttendanceEventType> allowedActions(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.notCheckedIn:
        return const [AttendanceEventType.checkIn];
      case AttendanceStatus.working:
        return const [AttendanceEventType.out, AttendanceEventType.checkOut];
      case AttendanceStatus.out:
        return const [AttendanceEventType.inEvent];
      case AttendanceStatus.checkedOut:
        return const [];
    }
  }

  bool canPerform(AttendanceStatus status, AttendanceEventType action) {
    return allowedActions(status).contains(action);
  }

  void validate(AttendanceDayRecord record, AttendanceEventType action) {
    final status = record.status;

    if (action == AttendanceEventType.checkIn && record.checkIn != null) {
      throw const ValidationException('You have already checked in today.');
    }
    if (action == AttendanceEventType.out && status != AttendanceStatus.working) {
      throw const ValidationException('You can only go Out while Working.');
    }
    if (action == AttendanceEventType.inEvent && status != AttendanceStatus.out) {
      throw const ValidationException('You can only check In when there is an open Out session.');
    }
    if (action == AttendanceEventType.checkOut) {
      if (status == AttendanceStatus.notCheckedIn) {
        throw const ValidationException('You must Check-in before Check-out.');
      }
      if (status == AttendanceStatus.out || record.hasOpenOut) {
        throw const ValidationException('Please check In before Checking out.');
      }
      if (status == AttendanceStatus.checkedOut) {
        throw const ValidationException('You have already checked out today.');
      }
    }
    if (status == AttendanceStatus.checkedOut) {
      throw const ValidationException('Attendance is already completed for today.');
    }

    if (!canPerform(status, action)) {
      throw ValidationException('Action ${action.label} is not allowed in status ${status.label}.');
    }
  }

  AttendanceStatus statusAfter(AttendanceStatus current, AttendanceEventType action) {
    switch (action) {
      case AttendanceEventType.checkIn:
        return AttendanceStatus.working;
      case AttendanceEventType.out:
        return AttendanceStatus.out;
      case AttendanceEventType.inEvent:
        return AttendanceStatus.working;
      case AttendanceEventType.checkOut:
        return AttendanceStatus.checkedOut;
    }
  }
}
