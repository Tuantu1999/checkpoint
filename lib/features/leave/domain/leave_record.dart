import '../../../core/constants/enums.dart';

class LeaveRecord {
  final String id;
  final DateTime date;
  final LeaveType type;
  final String? reason;

  const LeaveRecord({
    required this.id,
    required this.date,
    required this.type,
    this.reason,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': DateTime(date.year, date.month, date.day).toIso8601String(),
        'type': type.name,
        'reason': reason,
      };

  factory LeaveRecord.fromJson(Map<String, dynamic> json) => LeaveRecord(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        type: LeaveType.values.firstWhere((e) => e.name == json['type']),
        reason: json['reason'] as String?,
      );
}
