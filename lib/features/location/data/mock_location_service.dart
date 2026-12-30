import '../../../core/constants/enums.dart';
import '../../../core/l10n/app_strings.dart';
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

    final l10n = AppStrings.current;
    switch (mode) {
      case MockGpsMode.permissionDenied:
        return GpsCaptureResult(
          status: GpsVerificationStatus.permissionDenied,
          message: l10n.t('gps_mock_permission_denied'),
          isMocked: true,
        );
      case MockGpsMode.gpsDisabled:
        return GpsCaptureResult(
          status: GpsVerificationStatus.gpsDisabled,
          message: l10n.t('gps_mock_disabled'),
          isMocked: true,
        );
      case MockGpsMode.timeout:
        return GpsCaptureResult(
          status: GpsVerificationStatus.timeout,
          message: l10n.t('gps_mock_timeout'),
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
          message: l10n.t('gps_mock_low_accuracy'),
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
          message: l10n.t('gps_mock_outside_geofence'),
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
          message: l10n.t('gps_mock_verified'),
          isMocked: true,
        );
    }
  }
}
