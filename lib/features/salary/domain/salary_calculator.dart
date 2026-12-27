import 'package:collection/collection.dart';
import '../../../core/constants/enums.dart';
import '../../attendance/domain/attendance_day_record.dart';
import '../../leave/domain/leave_record.dart';
import 'salary_breakdown.dart';
import 'salary_config.dart';

class SalaryCalculator {
  const SalaryCalculator();

  int scheduledWorkingDaysInMonth(int year, int month, SalaryConfig config) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    var count = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      if (config.workingWeekdays.contains(date.weekday)) count++;
    }
    return count;
  }

  bool isWorkingDay(DateTime date, SalaryConfig config) {
    return config.workingWeekdays.contains(date.weekday);
  }

  /// Computes breakdown from actual attendance records and leaves for a month.
  SalaryBreakdown computeForMonth({
    required int year,
    required int month,
    required SalaryConfig config,
    required List<AttendanceDayRecord> attendanceDays,
    required List<LeaveRecord> leaves,
    double otherDeductions = 0,
  }) {
    final scheduled = scheduledWorkingDaysInMonth(year, month, config);
    final dailyRate = scheduled == 0 ? 0.0 : config.monthlySalary / scheduled;

    final leaveByDay = <String, LeaveRecord>{};
    for (final l in leaves) {
      if (l.date.year == year && l.date.month == month) {
        leaveByDay[_key(l.date)] = l;
      }
    }

    double paidLeaveDays = 0;
    double unpaidLeaveDays = 0;
    for (final l in leaveByDay.values) {
      if (l.type.isPaid) {
        paidLeaveDays += l.type.dayValue;
      } else {
        unpaidLeaveDays += l.type.dayValue;
      }
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var actualWorkingDays = 0;
    var lateMinutes = 0;
    var earlyLeaveMinutes = 0;
    var overtimeMinutes = 0;

    for (final day in attendanceDays) {
      if (day.date.year != year || day.date.month != month) continue;
      if (!isWorkingDay(day.date, config)) continue;
      final k = _key(day.date);
      final leave = leaveByDay[k];
      if (leave != null && !leave.type.isHalfDay) {
        continue; // full-day leave, not counted as worked
      }
      final hasCheckIn = day.checkIn != null;
      final hasCheckOut = day.checkOut != null;
      if (hasCheckIn && hasCheckOut) {
        // If half-day leave, count 0.5 worked; else 1.0
        if (leave != null && leave.type.isHalfDay) {
          actualWorkingDays += 0; // represented via paid leave half; avoid double count
        } else {
          actualWorkingDays += 1;
        }

        lateMinutes += _lateMinutes(day, config);
        earlyLeaveMinutes += _earlyLeaveMinutes(day, config);
        overtimeMinutes += _overtimeMinutes(day, config);
      } else if (hasCheckIn && !hasCheckOut) {
        // Incomplete day (missing checkout). Count as worked for now only if it's today.
        final isToday = day.date.year == today.year && day.date.month == today.month && day.date.day == today.day;
        if (isToday) {
          actualWorkingDays += 1;
          lateMinutes += _lateMinutes(day, config);
        }
        // past day missing checkout is treated as missing/incomplete by insights, not counted as full worked
      }
    }

    // Missing days: scheduled days in the past (or all month if past month) with no attendance and no leave
    var missingDays = 0;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      if (!isWorkingDay(date, config)) continue;
      final isFuture = date.isAfter(today);
      if (isFuture) continue;
      final k = _key(date);
      final hasLeave = leaveByDay.containsKey(k);
      final record = attendanceDays.where((r) => _key(r.date) == k).firstOrNull;
      final hasWorked = record != null && record.checkIn != null;
      if (!hasWorked && !hasLeave) {
        missingDays += 1;
      }
    }

    final earnedBase = actualWorkingDays * dailyRate;
    final paidLeavePay = paidLeaveDays * dailyRate;
    final unpaidLeaveDeduction = (unpaidLeaveDays + missingDays) * dailyRate;
    final overtimePay = (overtimeMinutes / 60.0) * (dailyRate / config.workingHoursPerDay) * config.overtimeMultiplierWeekday;
    final lateDeduction = lateMinutes * config.lateDeductionPerMinute;
    final earlyDeduction = earlyLeaveMinutes * config.earlyLeaveDeductionPerMinute;

    final estimatedTotal = earnedBase + paidLeavePay + config.totalAllowances + config.bonus + overtimePay - lateDeduction - earlyDeduction - otherDeductions;

    return SalaryBreakdown(
      monthlySalary: config.monthlySalary,
      scheduledWorkingDays: scheduled,
      actualWorkingDays: actualWorkingDays,
      paidLeaveDays: paidLeaveDays,
      unpaidLeaveDays: unpaidLeaveDays,
      missingDays: missingDays,
      dailyRate: dailyRate,
      earnedBase: earnedBase,
      paidLeavePay: paidLeavePay,
      unpaidLeaveDeduction: unpaidLeaveDeduction,
      allowances: config.totalAllowances,
      bonus: config.bonus,
      overtimePay: overtimePay,
      lateMinutes: lateMinutes,
      earlyLeaveMinutes: earlyLeaveMinutes,
      lateDeduction: lateDeduction,
      earlyLeaveDeduction: earlyDeduction,
      otherDeductions: otherDeductions,
      estimatedTotal: estimatedTotal < 0 ? 0 : estimatedTotal,
    );
  }

  /// Pure simulation (no records). Used by Salary Simulator.
  SalaryBreakdown simulate({
    required SalaryConfig config,
    required int scheduledWorkingDays,
    required int actualWorkingDays,
    required double paidLeaveDays,
    required double unpaidLeaveDays,
    required int lateMinutes,
    required int earlyLeaveMinutes,
    required double weekdayOvertimeHours,
    required double saturdayOvertimeHours,
    required double sundayOvertimeHours,
    required double holidayOvertimeHours,
    double allowances = 0,
    double bonus = 0,
    double otherDeductions = 0,
  }) {
    final dailyRate = scheduledWorkingDays == 0 ? 0.0 : config.monthlySalary / scheduledWorkingDays;
    final hourlyRate = dailyRate / (config.workingHoursPerDay == 0 ? 8 : config.workingHoursPerDay);
    final earnedBase = actualWorkingDays * dailyRate;
    final paidLeavePay = paidLeaveDays * dailyRate;
    final missingDays = (scheduledWorkingDays - actualWorkingDays - paidLeaveDays - unpaidLeaveDays).clamp(0, 9999);
    final unpaidLeaveDeduction = (unpaidLeaveDays + missingDays) * dailyRate;
    final overtimePay = weekdayOvertimeHours * hourlyRate * config.overtimeMultiplierWeekday +
        saturdayOvertimeHours * hourlyRate * config.overtimeMultiplierSaturday +
        sundayOvertimeHours * hourlyRate * config.overtimeMultiplierSunday +
        holidayOvertimeHours * hourlyRate * config.overtimeMultiplierHoliday;
    final lateDeduction = lateMinutes * config.lateDeductionPerMinute;
    final earlyDeduction = earlyLeaveMinutes * config.earlyLeaveDeductionPerMinute;
    final total = earnedBase + paidLeavePay + allowances + bonus + overtimePay - lateDeduction - earlyDeduction - otherDeductions;

    return SalaryBreakdown(
      monthlySalary: config.monthlySalary,
      scheduledWorkingDays: scheduledWorkingDays,
      actualWorkingDays: actualWorkingDays,
      paidLeaveDays: paidLeaveDays,
      unpaidLeaveDays: unpaidLeaveDays,
      missingDays: missingDays.toInt(),
      dailyRate: dailyRate,
      earnedBase: earnedBase,
      paidLeavePay: paidLeavePay,
      unpaidLeaveDeduction: unpaidLeaveDeduction,
      allowances: allowances,
      bonus: bonus,
      overtimePay: overtimePay,
      lateMinutes: lateMinutes,
      earlyLeaveMinutes: earlyLeaveMinutes,
      lateDeduction: lateDeduction,
      earlyLeaveDeduction: earlyDeduction,
      otherDeductions: otherDeductions,
      estimatedTotal: total < 0 ? 0 : total,
    );
  }

  int _lateMinutes(AttendanceDayRecord day, SalaryConfig config) {
    final checkIn = day.checkIn;
    if (checkIn == null) return 0;
    final start = _parseTime(day.date, config.startTime);
    final diff = checkIn.timestamp.difference(start).inMinutes;
    return diff > 0 ? diff : 0;
  }

  int _earlyLeaveMinutes(AttendanceDayRecord day, SalaryConfig config) {
    final checkOut = day.checkOut;
    if (checkOut == null) return 0;
    final end = _parseTime(day.date, config.endTime);
    final diff = end.difference(checkOut.timestamp).inMinutes;
    return diff > 0 ? diff : 0;
  }

  int _overtimeMinutes(AttendanceDayRecord day, SalaryConfig config) {
    final checkOut = day.checkOut;
    if (checkOut == null) return 0;
    final end = _parseTime(day.date, config.endTime);
    final diff = checkOut.timestamp.difference(end).inMinutes;
    return diff > 0 ? diff : 0;
  }

  DateTime _parseTime(DateTime date, String hm) {
    final parts = hm.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    return DateTime(date.year, date.month, date.day, h, m);
  }

  String _key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

