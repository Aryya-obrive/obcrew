enum VehicleCategory {
  car,
  bike;

  String get label => this == VehicleCategory.car ? 'Car' : 'Bike';
}

class VehicleDetails {
  final VehicleCategory category;
  final String vehicleNumber;
  final String? brand;
  final String? model;
  final String? fuelType;
  final String? year;
  final String? currentKm;

  const VehicleDetails({
    this.category = VehicleCategory.car,
    this.vehicleNumber = '',
    this.brand,
    this.model,
    this.fuelType,
    this.year,
    this.currentKm,
  });

  bool get isValid =>
      vehicleNumber.trim().isNotEmpty &&
      brand != null &&
      brand!.isNotEmpty &&
      model != null &&
      model!.isNotEmpty;

  VehicleDetails copyWith({
    VehicleCategory? category,
    String? vehicleNumber,
    String? brand,
    String? model,
    String? fuelType,
    String? year,
    String? currentKm,
  }) {
    return VehicleDetails(
      category: category ?? this.category,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      fuelType: fuelType ?? this.fuelType,
      year: year ?? this.year,
      currentKm: currentKm ?? this.currentKm,
    );
  }

  factory VehicleDetails.empty() => const VehicleDetails();
}

