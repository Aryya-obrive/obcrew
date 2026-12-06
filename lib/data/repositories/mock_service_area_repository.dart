import 'package:flutter/material.dart';
import '../../domain/entities/service_area_models.dart';
import '../../domain/repositories/service_area_repository.dart';

class MockServiceAreaRepository implements ServiceAreaRepository {
  final List<ServiceCity> _cities = const [
    ServiceCity(
      id: 'blr',
      name: 'Bangalore',
      state: 'Karnataka',
      isActive: true,
      latitude: 12.9716,
      longitude: 77.5946,
    ),
    ServiceCity(
      id: 'bom',
      name: 'Mumbai',
      state: 'Maharashtra',
      isActive: true,
      latitude: 19.0760,
      longitude: 72.8777,
    ),
    ServiceCity(
      id: 'del',
      name: 'Delhi NCR',
      state: 'Delhi',
      isActive: true,
      latitude: 28.6139,
      longitude: 77.2090,
    ),
    ServiceCity(
      id: 'amd',
      name: 'Ahmedabad',
      state: 'Gujarat',
      isActive: true,
      latitude: 23.0225,
      longitude: 72.5714,
    ),
    ServiceCity(
      id: 'hyd',
      name: 'Hyderabad',
      state: 'Telangana',
      isActive: true,
      latitude: 17.3850,
      longitude: 78.4867,
    ),
  ];

  @override
  Future<List<ServiceCity>> getSupportedCities() async {
    return _cities;
  }

  @override
  Future<ServiceAreaDetails> getServiceAreaDetails(String cityId) async {
    final city = _cities.firstWhere(
      (c) => c.id == cityId,
      orElse: () => _cities.first,
    );

    return ServiceAreaDetails(
      city: city,
      isCurrentlyActive: true,
      activeStatusTitle: 'Currently Active in Your Area',
      activeStatusSubtitle: 'You can accept trips in this region.',
      categories: const [
        CoverageCategoryItem(
          id: 'city',
          label: 'City Area',
          icon: Icons.directions_car_filled_rounded,
        ),
        CoverageCategoryItem(
          id: 'airport',
          label: 'Airport Zones',
          icon: Icons.share_location_rounded,
        ),
        CoverageCategoryItem(
          id: 'malls',
          label: 'Shopping malls',
          icon: Icons.signal_cellular_alt_rounded,
        ),
        CoverageCategoryItem(
          id: 'hospitals',
          label: 'Hospitals',
          icon: Icons.card_giftcard_rounded,
        ),
        CoverageCategoryItem(
          id: 'railway',
          label: 'Railway Stations',
          icon: Icons.headset_mic_rounded,
        ),
      ],
      coverageHours: const [
        CoverageHoursSlot(
          id: 'h1',
          title: 'Coverage Hours',
          timeRange: '8:00 AM - 11:00 AM',
          frequency: '(Daily)',
        ),
        CoverageHoursSlot(
          id: 'h2',
          title: 'Coverage Hours',
          timeRange: '5:00 PM - 11:00 PM',
          frequency: '(Daily)',
        ),
      ],
    );
  }

  @override
  Future<bool> requestAreaExpansion({
    required String locationName,
    String? driverNotes,
  }) async {
    // Simulated success response
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }
}

