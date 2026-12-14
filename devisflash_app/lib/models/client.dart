class Client {
  const Client({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.address,
  });

  final int id;
  final String fullName;
  final String phone;
  final String email;
  final String address;

  factory Client.fromJson(Map<String, dynamic> json) => Client(
        id: json['id'] as int,
        fullName: json['fullName'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        address: json['address'] as String? ?? '',
      );
}
