import '../../../core/constants/enums.dart';
import '../../../core/l10n/app_strings.dart';

class GeoPoint {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;

  const GeoPoint({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
      };

  factory GeoPoint.fromJson(Map<String, dynamic> json) => GeoPoint(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble(),
      );
}

class GpsCaptureResult {
  final GeoPoint? point;
  final double? distanceToOfficeMeters;
  final GpsVerificationStatus status;
  final String? message;
  final bool isMocked;

  const GpsCaptureResult({
    required this.status,
    this.point,
    this.distanceToOfficeMeters,
    this.message,
    this.isMocked = false,
  });

  bool get isVerified => status.isOk;
}

class OfficeLocationConfig {
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double geofenceRadiusMeters;
  final double accuracyThresholdMeters;

  const OfficeLocationConfig({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.geofenceRadiusMeters,
    required this.accuracyThresholdMeters,
  });

  OfficeLocationConfig copyWith({
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? geofenceRadiusMeters,
    double? accuracyThresholdMeters,
  }) {
    return OfficeLocationConfig(
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geofenceRadiusMeters: geofenceRadiusMeters ?? this.geofenceRadiusMeters,
      accuracyThresholdMeters: accuracyThresholdMeters ?? this.accuracyThresholdMeters,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'geofenceRadiusMeters': geofenceRadiusMeters,
        'accuracyThresholdMeters': accuracyThresholdMeters,
      };

  factory OfficeLocationConfig.fromJson(Map<String, dynamic> json) => OfficeLocationConfig(
        name: json['name'] as String? ?? AppStrings.current.t('office'),
        address: json['address'] as String? ?? '',
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        geofenceRadiusMeters: (json['geofenceRadiusMeters'] as num).toDouble(),
        accuracyThresholdMeters: (json['accuracyThresholdMeters'] as num).toDouble(),
      );
}
