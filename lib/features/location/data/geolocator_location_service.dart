import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../../core/constants/enums.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/geo_utils.dart';
import '../domain/location_models.dart';
import 'location_service.dart';

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<GpsCaptureResult> captureCurrentLocation({required OfficeLocationConfig office}) async {
    final l10n = AppStrings.current;
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return GpsCaptureResult(
          status: GpsVerificationStatus.gpsDisabled,
          message: l10n.t('gps_msg_location_off'),
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return GpsCaptureResult(
          status: GpsVerificationStatus.permissionDenied,
          message: l10n.t('gps_msg_permission_denied'),
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return GpsCaptureResult(
          status: GpsVerificationStatus.permissionDenied,
          message: l10n.t('gps_msg_permission_denied_forever'),
        );
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 12),
      );

      final distance = GeoUtils.distanceMeters(
        lat1: position.latitude,
        lon1: position.longitude,
        lat2: office.latitude,
        lon2: office.longitude,
      );
      final accuracy = position.accuracy;
      final point = GeoPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: accuracy,
      );

      if (accuracy > office.accuracyThresholdMeters) {
        return GpsCaptureResult(
          status: GpsVerificationStatus.lowAccuracy,
          point: point,
          distanceToOfficeMeters: distance,
          message: l10n.tf('gps_msg_low_accuracy', {'accuracy': accuracy.toStringAsFixed(0)}),
        );
      }
      if (distance > office.geofenceRadiusMeters) {
        return GpsCaptureResult(
          status: GpsVerificationStatus.outsideGeofence,
          point: point,
          distanceToOfficeMeters: distance,
          message: l10n.tf('gps_msg_outside_geofence', {'distance': distance.toStringAsFixed(0)}),
        );
      }

      return GpsCaptureResult(
        status: GpsVerificationStatus.verified,
        point: point,
        distanceToOfficeMeters: distance,
        message: l10n.t('gps_msg_verified'),
      );
    } on TimeoutException {
      return GpsCaptureResult(
        status: GpsVerificationStatus.timeout,
        message: l10n.t('gps_msg_timeout'),
      );
    } on LocationServiceDisabledException {
      return GpsCaptureResult(
        status: GpsVerificationStatus.gpsDisabled,
        message: l10n.t('gps_msg_location_off'),
      );
    } on PermissionDeniedException {
      return GpsCaptureResult(
        status: GpsVerificationStatus.permissionDenied,
        message: l10n.t('gps_msg_permission_denied_short'),
      );
    } catch (e) {
      return GpsCaptureResult(
        status: GpsVerificationStatus.unverified,
        message: l10n.tf('gps_msg_failed', {'error': '$e'}),
      );
    }
  }
}

