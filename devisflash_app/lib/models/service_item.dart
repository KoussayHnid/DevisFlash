class ServiceItem {
  const ServiceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.unitPriceHT,
    required this.defaultVatRate,
    required this.unit,
  });

  final int id;
  final String title;
  final String description;
  final double unitPriceHT;
  final double defaultVatRate;
  final String unit;

  factory ServiceItem.fromJson(Map<String, dynamic> json) => ServiceItem(
        id: json['id'] as int,
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        unitPriceHT: (json['unitPriceHT'] as num).toDouble(),
        defaultVatRate: (json['defaultVatRate'] as num).toDouble(),
        unit: json['unit'] as String? ?? '',
      );
}
