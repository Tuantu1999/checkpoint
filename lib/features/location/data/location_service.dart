import '../domain/location_models.dart';

abstract class LocationService {
  Future<GpsCaptureResult> captureCurrentLocation({
    required OfficeLocationConfig office,
  });
}

enum MockGpsMode {
  insideGeofence,
  outsideGeofence,
  lowAccuracy,
  permissionDenied,
  gpsDisabled,
  timeout
}
