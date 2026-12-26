import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/mock_service_area_repository.dart';
import '../domain/entities/service_area_models.dart';
import '../domain/repositories/service_area_repository.dart';
import 'duty_provider.dart';
import 'profile_provider.dart';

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
    final profile = ref.watch(profileProvider);
    final isOnline = ref.watch(dutyStateProvider.select((s) => s.isOnline));
    final cityName = profile.city.trim();

    if (cityName.isEmpty) {
      const unconfiguredCity = ServiceCity(
        id: 'unconfigured',
        name: 'Not configured',
        state: 'Update city in Profile',
        isActive: false,
        latitude: 20.5937,
        longitude: 78.9629,
      );
      return const ServiceAreaState(
        supportedCities: [unconfiguredCity],
        selectedCity: unconfiguredCity,
        details: ServiceAreaDetails(
          city: unconfiguredCity,
          isCurrentlyActive: false,
          activeStatusTitle: 'No Service City Configured',
          activeStatusSubtitle:
              'Update your city in Profile Details to view your active region.',
          categories: [],
          coverageHours: [],
        ),
        isLoading: false,
      );
    }

    final activeCity = ServiceCity(
      id: cityName.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
      name: cityName,
      state: 'Registered City',
      isActive: isOnline,
      latitude: 20.5937,
      longitude: 78.9629,
    );

    return ServiceAreaState(
      supportedCities: [activeCity],
      selectedCity: activeCity,
      details: ServiceAreaDetails(
        city: activeCity,
        isCurrentlyActive: isOnline,
        activeStatusTitle: isOnline
            ? 'Active in $cityName'
            : 'Registered in $cityName (Offline)',
        activeStatusSubtitle: isOnline
            ? 'You are online and ready for dispatch in $cityName.'
            : 'Go online from Home to receive requests in $cityName.',
        categories: const [
          CoverageCategoryItem(
            id: 'local',
            label: 'Registered Zone',
            icon: Icons.location_city_rounded,
          ),
        ],
        coverageHours: const [],
      ),
      isLoading: false,
    );
  }

  Future<void> selectCity(String cityId) async {
    // Only the partner's registered city is active until multi-city API exists.
  }

  Future<bool> requestExpansion({
    required String locationName,
    String? driverNotes,
  }) async {
    state = state.copyWith(expansionRequested: true);
    return true;
  }
}

final serviceAreaProvider =
    NotifierProvider<ServiceAreaNotifier, ServiceAreaState>(
  ServiceAreaNotifier.new,
);
