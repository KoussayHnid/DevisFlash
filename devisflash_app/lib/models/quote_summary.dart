class QuoteSummary {
  const QuoteSummary({
    required this.pendingTotal,
    required this.signedTotal,
    required this.paidTotal,
    required this.pendingCount,
    required this.signedCount,
    required this.paidCount,
  });

  final double pendingTotal;
  final double signedTotal;
  final double paidTotal;
  final int pendingCount;
  final int signedCount;
  final int paidCount;

  factory QuoteSummary.fromJson(Map<String, dynamic> json) => QuoteSummary(
        pendingTotal: (json['pendingTotal'] as num).toDouble(),
        signedTotal: (json['signedTotal'] as num).toDouble(),
        paidTotal: (json['paidTotal'] as num).toDouble(),
        pendingCount: json['pendingCount'] as int,
        signedCount: json['signedCount'] as int,
        paidCount: json['paidCount'] as int,
      );
}
