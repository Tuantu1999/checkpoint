import '../../../core/constants/enums.dart';
import '../../location/domain/location_models.dart';

class AttendanceEvent {
  final String id;
  final AttendanceEventType type;
  final DateTime timestamp;
  final GeoPoint? location;
  final double? distanceToOfficeMeters;
  final GpsVerificationStatus gpsStatus;
  final String? note;
  final String? manualOverrideReason;

  const AttendanceEvent({
    required this.id,
    required this.type,
    required this.timestamp,
    this.location,
    this.distanceToOfficeMeters,
    required this.gpsStatus,
    this.note,
    this.manualOverrideReason,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'timestamp': timestamp.toIso8601String(),
        'location': location?.toJson(),
        'distanceToOfficeMeters': distanceToOfficeMeters,
        'gpsStatus': gpsStatus.name,
        'note': note,
        'manualOverrideReason': manualOverrideReason,
      };

  factory AttendanceEvent.fromJson(Map<String, dynamic> json) => AttendanceEvent(
        id: json['id'] as String,
        type: AttendanceEventType.values.firstWhere((e) => e.name == json['type']),
        timestamp: DateTime.parse(json['timestamp'] as String),
        location: json['location'] == null
            ? null
            : GeoPoint.fromJson((json['location'] as Map).cast<String, dynamic>()),
        distanceToOfficeMeters: (json['distanceToOfficeMeters'] as num?)?.toDouble(),
        gpsStatus: GpsVerificationStatus.values.firstWhere((e) => e.name == json['gpsStatus']),
        note: json['note'] as String?,
        manualOverrideReason: json['manualOverrideReason'] as String?,
      );
}

class OutSession {
  final DateTime outAt;
  final DateTime? inAt;

  const OutSession({required this.outAt, this.inAt});

  bool get isOpen => inAt == null;

  Duration get duration => (inAt ?? DateTime.now()).difference(outAt);
}
