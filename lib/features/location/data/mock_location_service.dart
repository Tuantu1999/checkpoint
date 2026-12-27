import '../../../core/constants/enums.dart';
import '../../../core/utils/geo_utils.dart';
import '../domain/location_models.dart';
import 'location_service.dart';

class MockLocationService implements LocationService {
  MockGpsMode mode;
  MockLocationService({this.mode = MockGpsMode.insideGeofence});

  @override
  Future<GpsCaptureResult> captureCurrentLocation({required OfficeLocationConfig office}) async {
    // Simulate the tap-to-capture delay.
    await Future<void>.delayed(const Duration(milliseconds: 900));

    switch (mode) {
      case MockGpsMode.permissionDenied:
        return const GpsCaptureResult(
          status: GpsVerificationStatus.permissionDenied,
          message: 'Location permission denied (simulated).',
          isMocked: true,
        );
      case MockGpsMode.gpsDisabled:
        return const GpsCaptureResult(
          status: GpsVerificationStatus.gpsDisabled,
          message: 'GPS is disabled (simulated).',
          isMocked: true,
        );
      case MockGpsMode.timeout:
        return const GpsCaptureResult(
          status: GpsVerificationStatus.timeout,
          message: 'Location request timed out (simulated).',
          isMocked: true,
        );
      case MockGpsMode.lowAccuracy:
        final point = GeoPoint(latitude: office.latitude + 0.0001, longitude: office.longitude, accuracyMeters: 120);
        final distance = GeoUtils.distanceMeters(
          lat1: point.latitude, lon1: point.longitude, lat2: office.latitude, lon2: office.longitude);
        return GpsCaptureResult(
          status: GpsVerificationStatus.lowAccuracy,
          point: point,
          distanceToOfficeMeters: distance,
          message: 'GPS accuracy is low (simulated 120m).',
          isMocked: true,
        );
      case MockGpsMode.outsideGeofence:
        // ~500m away
        final point = GeoPoint(latitude: office.latitude + 0.0045, longitude: office.longitude + 0.001, accuracyMeters: 15);
        final distance = GeoUtils.distanceMeters(
          lat1: point.latitude, lon1: point.longitude, lat2: office.latitude, lon2: office.longitude);
        return GpsCaptureResult(
          status: GpsVerificationStatus.outsideGeofence,
          point: point,
          distanceToOfficeMeters: distance,
          message: 'Outside office geofence (simulated).',
          isMocked: true,
        );
      case MockGpsMode.insideGeofence:
        final point = GeoPoint(latitude: office.latitude + 0.0001, longitude: office.longitude - 0.0001, accuracyMeters: 12);
        final distance = GeoUtils.distanceMeters(
          lat1: point.latitude, lon1: point.longitude, lat2: office.latitude, lon2: office.longitude);
        return GpsCaptureResult(
          status: GpsVerificationStatus.verified,
          point: point,
          distanceToOfficeMeters: distance,
          message: 'Location verified (simulated).',
          isMocked: true,
        );
    }
  }
}
