class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.companyName,
    required this.email,
    required this.phone,
    required this.createdAt,
    this.address = '',
    this.taxId = '',
    this.currency = '€',
    this.paymentTerms =
        'Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.',
  });

  final int id;
  final String fullName;
  final String companyName;
  final String email;
  final String phone;
  final String address;
  final String taxId;
  final String currency;
  final String paymentTerms;
  final DateTime createdAt;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int,
        fullName: json['fullName'] as String,
        companyName: json['companyName'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        address: json['address'] as String? ?? '',
        taxId: json['taxId'] as String? ?? '',
        currency: json['currency'] as String? ?? '€',
        paymentTerms: json['paymentTerms'] as String? ??
            'Acompte de 30 % à la commande, solde à la fin des travaux. Devis valable 30 jours.',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'companyName': companyName,
        'email': email,
        'phone': phone,
        'address': address,
        'taxId': taxId,
        'currency': currency,
        'paymentTerms': paymentTerms,
        'createdAt': createdAt.toIso8601String(),
      };
}
