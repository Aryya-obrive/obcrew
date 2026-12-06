import 'catalog_item.dart';

class BilledItem {
  final String id;
  final String catalogItemId;
  final String name;
  final CatalogItemType type;
  final String? description;
  final String? brand;
  final double unitPrice;
  final int quantity;
  final double discountPercent;

  const BilledItem({
    required this.id,
    required this.catalogItemId,
    required this.name,
    required this.type,
    this.description,
    this.brand,
    required this.unitPrice,
    this.quantity = 1,
    this.discountPercent = 0.0,
  });

  double get grossTotal => unitPrice * quantity;

  double get discountAmount => grossTotal * (discountPercent / 100.0);

  double get netTotal {
    final total = grossTotal - discountAmount;
    return total > 0 ? total : 0.0;
  }

  String get formattedNetTotal => '${netTotal.round()} Rs';

  BilledItem copyWith({
    String? id,
    String? catalogItemId,
    String? name,
    CatalogItemType? type,
    String? description,
    String? brand,
    double? unitPrice,
    int? quantity,
    double? discountPercent,
  }) {
    return BilledItem(
      id: id ?? this.id,
      catalogItemId: catalogItemId ?? this.catalogItemId,
      name: name ?? this.name,
      type: type ?? this.type,
      description: description ?? this.description,
      brand: brand ?? this.brand,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      discountPercent: discountPercent ?? this.discountPercent,
    );
  }
}

