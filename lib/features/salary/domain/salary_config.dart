import '../../../core/constants/enums.dart';

/// A salary configuration that can be applied to an optional month range.
///
/// [effectiveFrom] and [effectiveTo] use `yyyyMM` integer keys (e.g. 202601).
/// `effectiveFrom == 0` means "from any earlier month"; `effectiveTo == null`
/// means "no end date" (applies until superseded by another config).
class SalaryConfig {
  final String id;
  final int effectiveFrom;
  final int? effectiveTo;
  final String? note;
  final double monthlySalary;
  final SalaryType salaryType;
  final int workingDaysPerWeek;
  final List<int> workingWeekdays; // DateTime.monday..sunday
  final int workingHoursPerDay;
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int breakMinutes;
  final double allowanceTransport;
  final double allowanceMeal;
  final double allowanceOther;
  final double bonus;
  final double overtimeMultiplierWeekday;
  final double overtimeMultiplierSaturday;
  final double overtimeMultiplierSunday;
  final double overtimeMultiplierHoliday;
  final double lateDeductionPerMinute;
  final double earlyLeaveDeductionPerMinute;

  const SalaryConfig({
    this.id = 'default',
    this.effectiveFrom = 0,
    this.effectiveTo,
    this.note,
    required this.monthlySalary,
    required this.salaryType,
    required this.workingDaysPerWeek,
    required this.workingWeekdays,
    required this.workingHoursPerDay,
    required this.startTime,
    required this.endTime,
    required this.breakMinutes,
    this.allowanceTransport = 0,
    this.allowanceMeal = 0,
    this.allowanceOther = 0,
    this.bonus = 0,
    this.overtimeMultiplierWeekday = 1.5,
    this.overtimeMultiplierSaturday = 2.0,
    this.overtimeMultiplierSunday = 2.0,
    this.overtimeMultiplierHoliday = 3.0,
    this.lateDeductionPerMinute = 0,
    this.earlyLeaveDeductionPerMinute = 0,
  });

  static int monthKey(int year, int month) => year * 100 + month;

  bool appliesTo(int year, int month) {
    final key = monthKey(year, month);
    return key >= effectiveFrom && (effectiveTo == null || key <= effectiveTo!);
  }

  bool overlaps(SalaryConfig other) {
    final otherEnd = other.effectiveTo ?? 999999;
    final myEnd = effectiveTo ?? 999999;
    return effectiveFrom <= otherEnd && other.effectiveFrom <= myEnd;
  }

  /// Resolves the config effective for [year]/[month].
  /// When multiple configs match, the one with the latest start (then id) wins.
  /// Falls back to a base config with no bounds, or [SalaryConfig.defaultConfig].
  static SalaryConfig resolveFor(List<SalaryConfig> configs, int year, int month) {
    final matches = configs.where((c) => c.appliesTo(year, month)).toList()
      ..sort((a, b) {
        final byStart = a.effectiveFrom.compareTo(b.effectiveFrom);
        return byStart != 0 ? byStart : a.id.compareTo(b.id);
      });
    if (matches.isNotEmpty) return matches.last;
    final base = configs.where((c) => c.effectiveFrom == 0 && c.effectiveTo == null);
    if (base.isNotEmpty) return base.first;
    return configs.isEmpty ? defaultConfig : configs.first;
  }

  double get totalAllowances => allowanceTransport + allowanceMeal + allowanceOther;

  SalaryConfig copyWith({
    String? id,
    int? effectiveFrom,
    Object? effectiveTo = _sentinel,
    String? note,
    double? monthlySalary,
    SalaryType? salaryType,
    int? workingDaysPerWeek,
    List<int>? workingWeekdays,
    int? workingHoursPerDay,
    String? startTime,
    String? endTime,
    int? breakMinutes,
    double? allowanceTransport,
    double? allowanceMeal,
    double? allowanceOther,
    double? bonus,
    double? overtimeMultiplierWeekday,
    double? overtimeMultiplierSaturday,
    double? overtimeMultiplierSunday,
    double? overtimeMultiplierHoliday,
    double? lateDeductionPerMinute,
    double? earlyLeaveDeductionPerMinute,
  }) {
    return SalaryConfig(
      id: id ?? this.id,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      effectiveTo: identical(effectiveTo, _sentinel) ? this.effectiveTo : effectiveTo as int?,
      note: note ?? this.note,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      salaryType: salaryType ?? this.salaryType,
      workingDaysPerWeek: workingDaysPerWeek ?? this.workingDaysPerWeek,
      workingWeekdays: workingWeekdays ?? this.workingWeekdays,
      workingHoursPerDay: workingHoursPerDay ?? this.workingHoursPerDay,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      allowanceTransport: allowanceTransport ?? this.allowanceTransport,
      allowanceMeal: allowanceMeal ?? this.allowanceMeal,
      allowanceOther: allowanceOther ?? this.allowanceOther,
      bonus: bonus ?? this.bonus,
      overtimeMultiplierWeekday: overtimeMultiplierWeekday ?? this.overtimeMultiplierWeekday,
      overtimeMultiplierSaturday: overtimeMultiplierSaturday ?? this.overtimeMultiplierSaturday,
      overtimeMultiplierSunday: overtimeMultiplierSunday ?? this.overtimeMultiplierSunday,
      overtimeMultiplierHoliday: overtimeMultiplierHoliday ?? this.overtimeMultiplierHoliday,
      lateDeductionPerMinute: lateDeductionPerMinute ?? this.lateDeductionPerMinute,
      earlyLeaveDeductionPerMinute: earlyLeaveDeductionPerMinute ?? this.earlyLeaveDeductionPerMinute,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'effectiveFrom': effectiveFrom,
        'effectiveTo': effectiveTo,
        'note': note,
        'monthlySalary': monthlySalary,
        'salaryType': salaryType.name,
        'workingDaysPerWeek': workingDaysPerWeek,
        'workingWeekdays': workingWeekdays,
        'workingHoursPerDay': workingHoursPerDay,
        'startTime': startTime,
        'endTime': endTime,
        'breakMinutes': breakMinutes,
        'allowanceTransport': allowanceTransport,
        'allowanceMeal': allowanceMeal,
        'allowanceOther': allowanceOther,
        'bonus': bonus,
        'overtimeMultiplierWeekday': overtimeMultiplierWeekday,
        'overtimeMultiplierSaturday': overtimeMultiplierSaturday,
        'overtimeMultiplierSunday': overtimeMultiplierSunday,
        'overtimeMultiplierHoliday': overtimeMultiplierHoliday,
        'lateDeductionPerMinute': lateDeductionPerMinute,
        'earlyLeaveDeductionPerMinute': earlyLeaveDeductionPerMinute,
      };

  factory SalaryConfig.fromJson(Map<String, dynamic> json) => SalaryConfig(
        id: json['id'] as String? ?? 'cfg_${json['effectiveFrom'] ?? 0}',
        effectiveFrom: (json['effectiveFrom'] as num?)?.toInt() ?? 0,
        effectiveTo: (json['effectiveTo'] as num?)?.toInt(),
        note: json['note'] as String?,
        monthlySalary: (json['monthlySalary'] as num).toDouble(),
        salaryType: SalaryType.values.firstWhere((e) => e.name == json['salaryType'], orElse: () => SalaryType.gross),
        workingDaysPerWeek: (json['workingDaysPerWeek'] as num).toInt(),
        workingWeekdays: (json['workingWeekdays'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
        workingHoursPerDay: (json['workingHoursPerDay'] as num).toInt(),
        startTime: json['startTime'] as String,
        endTime: json['endTime'] as String,
        breakMinutes: (json['breakMinutes'] as num).toInt(),
        allowanceTransport: (json['allowanceTransport'] as num?)?.toDouble() ?? 0,
        allowanceMeal: (json['allowanceMeal'] as num?)?.toDouble() ?? 0,
        allowanceOther: (json['allowanceOther'] as num?)?.toDouble() ?? 0,
        bonus: (json['bonus'] as num?)?.toDouble() ?? 0,
        overtimeMultiplierWeekday: (json['overtimeMultiplierWeekday'] as num?)?.toDouble() ?? 1.5,
        overtimeMultiplierSaturday: (json['overtimeMultiplierSaturday'] as num?)?.toDouble() ?? 2.0,
        overtimeMultiplierSunday: (json['overtimeMultiplierSunday'] as num?)?.toDouble() ?? 2.0,
        overtimeMultiplierHoliday: (json['overtimeMultiplierHoliday'] as num?)?.toDouble() ?? 3.0,
        lateDeductionPerMinute: (json['lateDeductionPerMinute'] as num?)?.toDouble() ?? 0,
        earlyLeaveDeductionPerMinute: (json['earlyLeaveDeductionPerMinute'] as num?)?.toDouble() ?? 0,
      );

  static const defaultConfig = SalaryConfig(
    id: 'default',
    effectiveFrom: 0,
    effectiveTo: null,
    monthlySalary: 20000000,
    salaryType: SalaryType.gross,
    workingDaysPerWeek: 5,
    workingWeekdays: [DateTime.monday, DateTime.tuesday, DateTime.wednesday, DateTime.thursday, DateTime.friday],
    workingHoursPerDay: 8,
    startTime: '08:30',
    endTime: '17:30',
    breakMinutes: 60,
    allowanceTransport: 500000,
    allowanceMeal: 1000000,
    allowanceOther: 0,
    bonus: 0,
    lateDeductionPerMinute: 2000,
    earlyLeaveDeductionPerMinute: 2000,
  );
}

const Object _sentinel = Object();
