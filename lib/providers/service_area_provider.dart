import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_service_area_repository.dart';
import '../domain/entities/service_area_models.dart';
import '../domain/repositories/service_area_repository.dart';

final serviceAreaRepositoryProvider = Provider<ServiceAreaRepository>((ref) {
  return MockServiceAreaRepository();
});

class ServiceAreaState {
  final List<ServiceCity> supportedCities;
  final ServiceCity? selectedCity;
  final ServiceAreaDetails? details;
  final bool isLoading;
  final bool expansionRequested;

  const ServiceAreaState({
    this.supportedCities = const [],
    this.selectedCity,
    this.details,
    this.isLoading = false,
    this.expansionRequested = false,
  });

  ServiceAreaState copyWith({
    List<ServiceCity>? supportedCities,
    ServiceCity? selectedCity,
    ServiceAreaDetails? details,
    bool? isLoading,
    bool? expansionRequested,
  }) {
    return ServiceAreaState(
      supportedCities: supportedCities ?? this.supportedCities,
      selectedCity: selectedCity ?? this.selectedCity,
      details: details ?? this.details,
      isLoading: isLoading ?? this.isLoading,
      expansionRequested: expansionRequested ?? this.expansionRequested,
    );
  }
}

class ServiceAreaNotifier extends Notifier<ServiceAreaState> {
  @override
  ServiceAreaState build() {
    init();
    return const ServiceAreaState(isLoading: true);
  }

  Future<void> init() async {
    final repo = ref.read(serviceAreaRepositoryProvider);
    final cities = await repo.getSupportedCities();
    final defaultCity = cities.isNotEmpty ? cities.first : null;
    ServiceAreaDetails? details;
    if (defaultCity != null) {
      details = await repo.getServiceAreaDetails(defaultCity.id);
    }
    state = state.copyWith(
      supportedCities: cities,
      selectedCity: defaultCity,
      details: details,
      isLoading: false,
    );
  }

  Future<void> selectCity(String cityId) async {
    state = state.copyWith(isLoading: true);
    final repo = ref.read(serviceAreaRepositoryProvider);
    final details = await repo.getServiceAreaDetails(cityId);
    state = state.copyWith(
      selectedCity: details.city,
      details: details,
      isLoading: false,
    );
  }

  Future<bool> requestExpansion({
    required String locationName,
    String? driverNotes,
  }) async {
    final repo = ref.read(serviceAreaRepositoryProvider);
    final success = await repo.requestAreaExpansion(
      locationName: locationName,
      driverNotes: driverNotes,
    );
    if (success) {
      state = state.copyWith(expansionRequested: true);
    }
    return success;
  }
}

final serviceAreaProvider =
    NotifierProvider<ServiceAreaNotifier, ServiceAreaState>(
  ServiceAreaNotifier.new,
);
