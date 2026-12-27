enum AttendanceStatus {
  notCheckedIn,
  working,
  out,
  checkedOut;

  String get label {
    switch (this) {
      case AttendanceStatus.notCheckedIn:
        return 'Not Checked In';
      case AttendanceStatus.working:
        return 'Working';
      case AttendanceStatus.out:
        return 'Out';
      case AttendanceStatus.checkedOut:
        return 'Checked Out';
    }
  }
}

enum AttendanceEventType {
  checkIn,
  out,
  inEvent,
  checkOut;

  String get label {
    switch (this) {
      case AttendanceEventType.checkIn:
        return 'Check-in';
      case AttendanceEventType.out:
        return 'Out';
      case AttendanceEventType.inEvent:
        return 'In';
      case AttendanceEventType.checkOut:
        return 'Check-out';
    }
  }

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

  String get label {
    switch (this) {
      case GpsVerificationStatus.verified:
        return 'Verified';
      case GpsVerificationStatus.outsideGeofence:
        return 'Outside Geofence';
      case GpsVerificationStatus.lowAccuracy:
        return 'Low Accuracy';
      case GpsVerificationStatus.permissionDenied:
        return 'Permission Denied';
      case GpsVerificationStatus.manualOverride:
        return 'Manual Override';
      case GpsVerificationStatus.unverified:
        return 'Unverified';
      case GpsVerificationStatus.gpsDisabled:
        return 'GPS Disabled';
      case GpsVerificationStatus.timeout:
        return 'Timeout';
    }
  }

  bool get isOk => this == GpsVerificationStatus.verified || this == GpsVerificationStatus.manualOverride;
}

enum LeaveType {
  paidFull,
  paidHalfMorning,
  paidHalfAfternoon,
  unpaidFull,
  unpaidHalf;

  String get label {
    switch (this) {
      case LeaveType.paidFull:
        return 'Paid Leave (Full Day)';
      case LeaveType.paidHalfMorning:
        return 'Paid Leave (Half - Morning)';
      case LeaveType.paidHalfAfternoon:
        return 'Paid Leave (Half - Afternoon)';
      case LeaveType.unpaidFull:
        return 'Unpaid Leave (Full Day)';
      case LeaveType.unpaidHalf:
        return 'Unpaid Leave (Half Day)';
    }
  }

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

enum LockStatus { open, locked }
