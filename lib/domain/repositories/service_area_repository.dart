import '../entities/service_area_models.dart';

abstract class ServiceAreaRepository {
  Future<List<ServiceCity>> getSupportedCities();
  Future<ServiceAreaDetails> getServiceAreaDetails(String cityId);
  Future<bool> requestAreaExpansion({required String locationName, String? driverNotes});
}

