enum CatalogItemType {
  service,
  part;

  String get label => this == CatalogItemType.service ? 'Service' : 'Part';
}

class CatalogItem {
  final String id;
  final String name;
  final CatalogItemType type;
  final bool isPopular;
  final double minPrice;
  final double maxPrice;
  final double suggestedPrice;
  final String? suggestedBrand;
  final String? description;

  const CatalogItem({
    required this.id,
    required this.name,
    required this.type,
    this.isPopular = false,
    required this.minPrice,
    required this.maxPrice,
    required this.suggestedPrice,
    this.suggestedBrand,
    this.description,
  });

  String get priceRangeFormatted =>
      '₹${minPrice.toInt()} - ₹${maxPrice.toInt()}';
}

