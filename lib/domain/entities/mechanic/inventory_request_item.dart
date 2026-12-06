import 'package:flutter/material.dart';

class InventoryRequestItem {
  final String id;
  final String name;
  final String subtitle;
  final String category;
  final bool isInStock;
  final int stockCount;
  final double unitPrice;
  final IconData iconData;
  final int quantity;
  final bool isSelected;

  const InventoryRequestItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.category,
    this.isInStock = true,
    this.stockCount = 10,
    required this.unitPrice,
    required this.iconData,
    this.quantity = 1,
    this.isSelected = false,
  });

  InventoryRequestItem copyWith({
    String? id,
    String? name,
    String? subtitle,
    String? category,
    bool? isInStock,
    int? stockCount,
    double? unitPrice,
    IconData? iconData,
    int? quantity,
    bool? isSelected,
  }) {
    return InventoryRequestItem(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      isInStock: isInStock ?? this.isInStock,
      stockCount: stockCount ?? this.stockCount,
      unitPrice: unitPrice ?? this.unitPrice,
      iconData: iconData ?? this.iconData,
      quantity: quantity ?? this.quantity,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  static List<InventoryRequestItem> defaultCatalog() {
    return const [
      InventoryRequestItem(
        id: 'inv_part_01',
        name: 'Brake Pads',
        subtitle: 'Genuine Part',
        category: 'Brakes',
        isInStock: true,
        stockCount: 14,
        unitPrice: 1250.0,
        iconData: Icons.disc_full_rounded,
      ),
      InventoryRequestItem(
        id: 'inv_part_02',
        name: 'Engine Oil (5W-30)',
        subtitle: 'Premium Quality',
        category: 'Fluids',
        isInStock: true,
        stockCount: 22,
        unitPrice: 1650.0,
        iconData: Icons.water_drop_rounded,
      ),
      InventoryRequestItem(
        id: 'inv_part_03',
        name: 'Air Filter',
        subtitle: 'Genuine Part',
        category: 'Filters',
        isInStock: true,
        stockCount: 18,
        unitPrice: 450.0,
        iconData: Icons.filter_alt_rounded,
      ),
      InventoryRequestItem(
        id: 'inv_part_04',
        name: 'Battery',
        subtitle: 'Long Life Battery',
        category: 'Electrical',
        isInStock: true,
        stockCount: 6,
        unitPrice: 4200.0,
        iconData: Icons.battery_charging_full_rounded,
      ),
      InventoryRequestItem(
        id: 'inv_part_05',
        name: 'Windshield Wiper',
        subtitle: 'Premium Quality',
        category: 'Wipers',
        isInStock: true,
        stockCount: 15,
        unitPrice: 380.0,
        iconData: Icons.cleaning_services_rounded,
      ),
      InventoryRequestItem(
        id: 'inv_part_06',
        name: 'Spark Plugs (Set of 4)',
        subtitle: 'OEM Iridium',
        category: 'Ignition',
        isInStock: true,
        stockCount: 8,
        unitPrice: 850.0,
        iconData: Icons.flash_on_rounded,
      ),
      InventoryRequestItem(
        id: 'inv_part_07',
        name: 'Coolant Fluid (3L)',
        subtitle: 'All-Season Protection',
        category: 'Fluids',
        isInStock: true,
        stockCount: 12,
        unitPrice: 520.0,
        iconData: Icons.ac_unit_rounded,
      ),
    ];
  }
}

