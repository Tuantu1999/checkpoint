import 'package:flutter_test/flutter_test.dart';
import 'package:checkpoint_app/core/constants/enums.dart';

void main() {
  test('leave types map to correct day values', () {
    expect(LeaveType.paidFull.dayValue, 1.0);
    expect(LeaveType.paidHalfMorning.dayValue, 0.5);
    expect(LeaveType.paidHalfAfternoon.dayValue, 0.5);
    expect(LeaveType.unpaidFull.dayValue, 1.0);
    expect(LeaveType.unpaidHalf.dayValue, 0.5);
  });

  test('paid leave flags', () {
    expect(LeaveType.paidFull.isPaid, true);
    expect(LeaveType.paidHalfMorning.isPaid, true);
    expect(LeaveType.unpaidFull.isPaid, false);
  });

  test('GPS status ok only for verified/manual override', () {
    expect(GpsVerificationStatus.verified.isOk, true);
    expect(GpsVerificationStatus.manualOverride.isOk, true);
    expect(GpsVerificationStatus.lowAccuracy.isOk, false);
    expect(GpsVerificationStatus.outsideGeofence.isOk, false);
    expect(GpsVerificationStatus.permissionDenied.isOk, false);
  });
}
