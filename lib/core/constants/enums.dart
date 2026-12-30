import '../l10n/app_strings.dart';

enum AttendanceStatus {
  notCheckedIn,
  working,
  out,
  checkedOut;

  String get label => AppStrings.current.statusLabel(name);
}

enum AttendanceEventType {
  checkIn,
  out,
  inEvent,
  checkOut;

  String get label => AppStrings.current.eventLabel(name);

  String get apiValue {
    switch (this) {
      case AttendanceEventType.checkIn:
        return 'CHECK_IN';
      case AttendanceEventType.out:
        return 'OUT';
      case AttendanceEventType.inEvent:
        return 'IN';
      case AttendanceEventType.checkOut:
        return 'CHECK_OUT';
    }
  }
}

enum GpsVerificationStatus {
  verified,
  outsideGeofence,
  lowAccuracy,
  permissionDenied,
  manualOverride,
  unverified,
  gpsDisabled,
  timeout;

  String get label => AppStrings.current.gpsLabel(name);

  bool get isOk => this == GpsVerificationStatus.verified || this == GpsVerificationStatus.manualOverride;
}

enum LeaveType {
  paidFull,
  paidHalfMorning,
  paidHalfAfternoon,
  unpaidFull,
  unpaidHalf;

  String get label => AppStrings.current.leaveLabel(name);

  bool get isPaid =>
      this == LeaveType.paidFull ||
      this == LeaveType.paidHalfMorning ||
      this == LeaveType.paidHalfAfternoon;

  bool get isHalfDay =>
      this == LeaveType.paidHalfMorning ||
      this == LeaveType.paidHalfAfternoon ||
      this == LeaveType.unpaidHalf;

  double get dayValue => isHalfDay ? 0.5 : 1.0;
}

enum SalaryType { gross, net }

enum MockGpsMode {
  insideGeofence,
  outsideGeofence,
  lowAccuracy,
  permissionDenied,
  gpsDisabled,
  timeout;

  String get label => AppStrings.current.mockGpsLabel(name);
}

enum LockStatus { open, locked }
