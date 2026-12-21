class Address {
  final String id;
  final String label;
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String postalCode;
  final String phone;
  final bool isDefault;

  const Address({
    required this.id,
    required this.label,
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.phone,
    required this.isDefault,
  });

  String get summary {
    final parts = [line1, if (line2.trim().isNotEmpty) line2, city, state, postalCode];
    return parts.where((p) => p.trim().isNotEmpty).join(", ");
  }

  factory Address.fromMap(String id, Map<String, dynamic> data) {
    return Address(
      id: id,
      label: (data["label"] ?? "Home") as String,
      line1: (data["line1"] ?? "") as String,
      line2: (data["line2"] ?? "") as String,
      city: (data["city"] ?? "") as String,
      state: (data["state"] ?? "") as String,
      postalCode: (data["postalCode"] ?? "") as String,
      phone: (data["phone"] ?? "") as String,
      isDefault: (data["isDefault"] ?? false) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "label": label,
      "line1": line1,
      "line2": line2,
      "city": city,
      "state": state,
      "postalCode": postalCode,
      "phone": phone,
      "isDefault": isDefault,
    };
  }

  Address copyWith({String? id, bool? isDefault}) {
    return Address(
      id: id ?? this.id,
      label: label,
      line1: line1,
      line2: line2,
      city: city,
      state: state,
      postalCode: postalCode,
      phone: phone,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
