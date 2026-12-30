import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_strings.dart';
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
    final l10n = AppStrings.current;

    if (action == AttendanceEventType.checkIn && record.checkIn != null) {
      throw ValidationException(l10n.t('sm_already_checked_in'));
    }
    if (action == AttendanceEventType.out && status != AttendanceStatus.working) {
      throw ValidationException(l10n.t('sm_only_out_while_working'));
    }
    if (action == AttendanceEventType.inEvent && status != AttendanceStatus.out) {
      throw ValidationException(l10n.t('sm_only_in_when_out'));
    }
    if (action == AttendanceEventType.checkOut) {
      if (status == AttendanceStatus.notCheckedIn) {
        throw ValidationException(l10n.t('sm_must_checkin_before_checkout'));
      }
      if (status == AttendanceStatus.out || record.hasOpenOut) {
        throw ValidationException(l10n.t('sm_checkin_before_checkout'));
      }
      if (status == AttendanceStatus.checkedOut) {
        throw ValidationException(l10n.t('sm_already_checked_out'));
      }
    }
    if (status == AttendanceStatus.checkedOut) {
      throw ValidationException(l10n.t('sm_already_completed'));
    }

    if (!canPerform(status, action)) {
      throw ValidationException(l10n.tf('sm_action_not_allowed', {
        'action': l10n.eventLabel(action.name),
        'status': l10n.statusLabel(status.name),
      }));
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
