import 'package:flutter/material.dart';

class ServiceCity {
  final String id;
  final String name;
  final String state;
  final bool isActive;
  final double latitude;
  final double longitude;

  const ServiceCity({
    required this.id,
    required this.name,
    required this.state,
    this.isActive = true,
    required this.latitude,
    required this.longitude,
  });

  String get displayName => '$name, $state';
}

class CoverageCategoryItem {
  final String id;
  final String label;
  final IconData icon;

  const CoverageCategoryItem({
    required this.id,
    required this.label,
    required this.icon,
  });
}

class CoverageHoursSlot {
  final String id;
  final String title;
  final String timeRange;
  final String frequency;

  const CoverageHoursSlot({
    required this.id,
    required this.title,
    required this.timeRange,
    this.frequency = '(Daily)',
  });

  String get formattedDisplay => '$timeRange $frequency';
}

class ServiceAreaDetails {
  final ServiceCity city;
  final bool isCurrentlyActive;
  final String activeStatusTitle;
  final String activeStatusSubtitle;
  final List<CoverageCategoryItem> categories;
  final List<CoverageHoursSlot> coverageHours;

  const ServiceAreaDetails({
    required this.city,
    this.isCurrentlyActive = true,
    this.activeStatusTitle = 'Currently Active in Your Area',
    this.activeStatusSubtitle = 'You can accept trips in this region.',
    required this.categories,
    required this.coverageHours,
  });
}

