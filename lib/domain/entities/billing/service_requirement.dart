class ServiceRequirement {
  final Set<String> selectedCategories;
  final String? additionalDetails;

  const ServiceRequirement({
    this.selectedCategories = const {},
    this.additionalDetails,
  });

  static const List<String> availableCategories = [
    'Engine oil',
    'Brakes',
    'AC & Cooling',
    'Battery & electrical',
    'Suspension',
    'Tyres & Alignment',
    'Clutch & Transmission',
    'Body Work',
    'Other (Specific)',
  ];

  ServiceRequirement copyWith({
    Set<String>? selectedCategories,
    String? additionalDetails,
  }) {
    return ServiceRequirement(
      selectedCategories: selectedCategories ?? this.selectedCategories,
      additionalDetails: additionalDetails ?? this.additionalDetails,
    );
  }
}

