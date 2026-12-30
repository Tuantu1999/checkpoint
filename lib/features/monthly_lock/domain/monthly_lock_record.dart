import '../../../core/l10n/app_strings.dart';

class MonthlyLockAuditEntry {
  final String action; // LOCK / UNLOCK
  final DateTime at;
  final String? reason;
  final String actor;

  const MonthlyLockAuditEntry({required this.action, required this.at, this.reason, required this.actor});

  Map<String, dynamic> toJson() => {
        'action': action,
        'at': at.toIso8601String(),
        'reason': reason,
        'actor': actor,
      };

  factory MonthlyLockAuditEntry.fromJson(Map<String, dynamic> json) => MonthlyLockAuditEntry(
        action: json['action'] as String,
        at: DateTime.parse(json['at'] as String),
        reason: json['reason'] as String?,
        actor: json['actor'] as String? ?? AppStrings.current.t('user'),
      );
}

class MonthlyLockRecord {
  final int year;
  final int month;
  final bool isLocked;
  final DateTime? lockedAt;
  final String? lockedBy;
  final Map<String, dynamic>? snapshot;
  final List<MonthlyLockAuditEntry> audit;

  const MonthlyLockRecord({
    required this.year,
    required this.month,
    required this.isLocked,
    this.lockedAt,
    this.lockedBy,
    this.snapshot,
    this.audit = const [],
  });

  MonthlyLockRecord copyWith({
    bool? isLocked,
    DateTime? lockedAt,
    String? lockedBy,
    Map<String, dynamic>? snapshot,
    List<MonthlyLockAuditEntry>? audit,
  }) {
    return MonthlyLockRecord(
      year: year,
      month: month,
      isLocked: isLocked ?? this.isLocked,
      lockedAt: lockedAt ?? this.lockedAt,
      lockedBy: lockedBy ?? this.lockedBy,
      snapshot: snapshot ?? this.snapshot,
      audit: audit ?? this.audit,
    );
  }

  Map<String, dynamic> toJson() => {
        'year': year,
        'month': month,
        'isLocked': isLocked,
        'lockedAt': lockedAt?.toIso8601String(),
        'lockedBy': lockedBy,
        'snapshot': snapshot,
        'audit': audit.map((e) => e.toJson()).toList(),
      };

  factory MonthlyLockRecord.fromJson(Map<String, dynamic> json) => MonthlyLockRecord(
        year: (json['year'] as num).toInt(),
        month: (json['month'] as num).toInt(),
        isLocked: json['isLocked'] as bool? ?? false,
        lockedAt: json['lockedAt'] == null ? null : DateTime.parse(json['lockedAt'] as String),
        lockedBy: json['lockedBy'] as String?,
        snapshot: (json['snapshot'] as Map?)?.cast<String, dynamic>(),
        audit: (json['audit'] as List<dynamic>? ?? [])
            .map((e) => MonthlyLockAuditEntry.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );

  static MonthlyLockRecord open(int year, int month) => MonthlyLockRecord(year: year, month: month, isLocked: false);
}
