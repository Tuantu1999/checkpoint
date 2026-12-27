import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../../core/constants/enums.dart';
import '../../../core/utils/geo_utils.dart';
import '../domain/location_models.dart';
import 'location_service.dart';

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<GpsCaptureResult> captureCurrentLocation({required OfficeLocationConfig office}) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const GpsCaptureResult(
          status: GpsVerificationStatus.gpsDisabled,
          message: 'Device location is turned off. Please enable GPS and try again.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const GpsCaptureResult(
          status: GpsVerificationStatus.permissionDenied,
          message: 'Location permission was denied. Allow location access to verify attendance.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const GpsCaptureResult(
          status: GpsVerificationStatus.permissionDenied,
          message: 'Location permission is permanently denied. Open app settings to enable it.',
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
          message: 'GPS accuracy is low (${accuracy.toStringAsFixed(0)}m). Move to an open area and retry.',
        );
      }
      if (distance > office.geofenceRadiusMeters) {
        return GpsCaptureResult(
          status: GpsVerificationStatus.outsideGeofence,
          point: point,
          distanceToOfficeMeters: distance,
          message: 'You appear to be outside the office geofence (${distance.toStringAsFixed(0)}m away).',
        );
      }

      return GpsCaptureResult(
        status: GpsVerificationStatus.verified,
        point: point,
        distanceToOfficeMeters: distance,
        message: 'Location verified.',
      );
    } on TimeoutException {
      return const GpsCaptureResult(
        status: GpsVerificationStatus.timeout,
        message: 'Could not get your location in time. Please try again.',
      );
    } on LocationServiceDisabledException {
      return const GpsCaptureResult(
        status: GpsVerificationStatus.gpsDisabled,
        message: 'Device location is turned off. Please enable GPS and try again.',
      );
    } on PermissionDeniedException {
      return const GpsCaptureResult(
        status: GpsVerificationStatus.permissionDenied,
        message: 'Location permission was denied.',
      );
    } catch (e) {
      return GpsCaptureResult(
        status: GpsVerificationStatus.unverified,
        message: 'Failed to capture location: $e',
      );
    }
  }
}

