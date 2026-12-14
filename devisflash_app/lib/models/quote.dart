class QuoteLine {
  const QuoteLine({
    required this.id,
    required this.description,
    required this.unit,
    required this.quantity,
    required this.unitPriceHT,
    required this.vatRate,
    required this.totalHT,
    required this.totalTTC,
  });

  final int id;
  final String description;
  final String unit;
  final double quantity;
  final double unitPriceHT;
  final double vatRate;
  final double totalHT;
  final double totalTTC;

  factory QuoteLine.fromJson(Map<String, dynamic> json) => QuoteLine(
        id: json['id'] as int,
        description: json['description'] as String? ?? '',
        unit: json['unit'] as String? ?? 'unité',
        quantity: (json['quantity'] as num).toDouble(),
        unitPriceHT: (json['unitPriceHT'] as num).toDouble(),
        vatRate: (json['vatRate'] as num).toDouble(),
        totalHT: (json['totalHT'] as num).toDouble(),
        totalTTC: (json['totalTTC'] as num).toDouble(),
      );
}

class Quote {
  const Quote({
    required this.id,
    required this.reference,
    required this.publicToken,
    required this.clientId,
    required this.clientName,
    required this.status,
    required this.createdAt,
    required this.totalHT,
    required this.totalVAT,
    required this.totalTTC,
    required this.lines,
    this.signedAt,
    this.signatureBase64,
  });

  final int id;
  final String reference;
  final String publicToken;
  final int clientId;
  final String clientName;
  final String status;
  final DateTime createdAt;
  final DateTime? signedAt;
  final String? signatureBase64;
  final double totalHT;
  final double totalVAT;
  final double totalTTC;
  final List<QuoteLine> lines;

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
        id: json['id'] as int,
        reference: json['reference'] as String? ?? '',
        publicToken: json['publicToken'] as String? ?? '',
        clientId: json['clientId'] as int,
        clientName: json['clientName'] as String? ?? '',
        status: json['status'] as String? ?? 'Draft',
        createdAt: DateTime.parse(json['createdAt'] as String),
        signedAt: json['signedAt'] == null
            ? null
            : DateTime.parse(json['signedAt'] as String),
        signatureBase64: json['signatureBase64'] as String?,
        totalHT: (json['totalHT'] as num).toDouble(),
        totalVAT: (json['totalVAT'] as num).toDouble(),
        totalTTC: (json['totalTTC'] as num).toDouble(),
        lines: (json['lines'] as List<dynamic>? ?? [])
            .map((line) => QuoteLine.fromJson(line as Map<String, dynamic>))
            .toList(),
      );
}
