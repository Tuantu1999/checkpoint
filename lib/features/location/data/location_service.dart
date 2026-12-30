import '../domain/location_models.dart';

abstract class LocationService {
  Future<GpsCaptureResult> captureCurrentLocation({
    required OfficeLocationConfig office,
  });
}
