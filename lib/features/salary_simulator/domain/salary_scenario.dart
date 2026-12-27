class SalaryScenario {
  final String id;
  final String name;
  final DateTime createdAt;
  final int scheduledWorkingDays;
  final int actualWorkingDays;
  final double paidLeaveDays;
  final double unpaidLeaveDays;
  final int lateMinutes;
  final int earlyLeaveMinutes;
  final double weekdayOvertimeHours;
  final double saturdayOvertimeHours;
  final double sundayOvertimeHours;
  final double holidayOvertimeHours;
  final double allowances;
  final double bonus;
  final double otherDeductions;

  const SalaryScenario({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.scheduledWorkingDays,
    required this.actualWorkingDays,
    required this.paidLeaveDays,
    required this.unpaidLeaveDays,
    required this.lateMinutes,
    required this.earlyLeaveMinutes,
    required this.weekdayOvertimeHours,
    required this.saturdayOvertimeHours,
    required this.sundayOvertimeHours,
    required this.holidayOvertimeHours,
    required this.allowances,
    required this.bonus,
    required this.otherDeductions,
  });

  SalaryScenario copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    int? scheduledWorkingDays,
    int? actualWorkingDays,
    double? paidLeaveDays,
    double? unpaidLeaveDays,
    int? lateMinutes,
    int? earlyLeaveMinutes,
    double? weekdayOvertimeHours,
    double? saturdayOvertimeHours,
    double? sundayOvertimeHours,
    double? holidayOvertimeHours,
    double? allowances,
    double? bonus,
    double? otherDeductions,
  }) {
    return SalaryScenario(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      scheduledWorkingDays: scheduledWorkingDays ?? this.scheduledWorkingDays,
      actualWorkingDays: actualWorkingDays ?? this.actualWorkingDays,
      paidLeaveDays: paidLeaveDays ?? this.paidLeaveDays,
      unpaidLeaveDays: unpaidLeaveDays ?? this.unpaidLeaveDays,
      lateMinutes: lateMinutes ?? this.lateMinutes,
      earlyLeaveMinutes: earlyLeaveMinutes ?? this.earlyLeaveMinutes,
      weekdayOvertimeHours: weekdayOvertimeHours ?? this.weekdayOvertimeHours,
      saturdayOvertimeHours: saturdayOvertimeHours ?? this.saturdayOvertimeHours,
      sundayOvertimeHours: sundayOvertimeHours ?? this.sundayOvertimeHours,
      holidayOvertimeHours: holidayOvertimeHours ?? this.holidayOvertimeHours,
      allowances: allowances ?? this.allowances,
      bonus: bonus ?? this.bonus,
      otherDeductions: otherDeductions ?? this.otherDeductions,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'scheduledWorkingDays': scheduledWorkingDays,
        'actualWorkingDays': actualWorkingDays,
        'paidLeaveDays': paidLeaveDays,
        'unpaidLeaveDays': unpaidLeaveDays,
        'lateMinutes': lateMinutes,
        'earlyLeaveMinutes': earlyLeaveMinutes,
        'weekdayOvertimeHours': weekdayOvertimeHours,
        'saturdayOvertimeHours': saturdayOvertimeHours,
        'sundayOvertimeHours': sundayOvertimeHours,
        'holidayOvertimeHours': holidayOvertimeHours,
        'allowances': allowances,
        'bonus': bonus,
        'otherDeductions': otherDeductions,
      };

  factory SalaryScenario.fromJson(Map<String, dynamic> json) => SalaryScenario(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        scheduledWorkingDays: (json['scheduledWorkingDays'] as num).toInt(),
        actualWorkingDays: (json['actualWorkingDays'] as num).toInt(),
        paidLeaveDays: (json['paidLeaveDays'] as num).toDouble(),
        unpaidLeaveDays: (json['unpaidLeaveDays'] as num).toDouble(),
        lateMinutes: (json['lateMinutes'] as num).toInt(),
        earlyLeaveMinutes: (json['earlyLeaveMinutes'] as num).toInt(),
        weekdayOvertimeHours: (json['weekdayOvertimeHours'] as num).toDouble(),
        saturdayOvertimeHours: (json['saturdayOvertimeHours'] as num).toDouble(),
        sundayOvertimeHours: (json['sundayOvertimeHours'] as num).toDouble(),
        holidayOvertimeHours: (json['holidayOvertimeHours'] as num).toDouble(),
        allowances: (json['allowances'] as num).toDouble(),
        bonus: (json['bonus'] as num).toDouble(),
        otherDeductions: (json['otherDeductions'] as num).toDouble(),
      );
}
