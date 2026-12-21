class PaymentPreference {
  final String id;
  final String type; // e.g. Dummy Card, Cash on Delivery
  final String label; // e.g. Personal Card
  final String last4;
  final bool isDefault;

  const PaymentPreference({
    required this.id,
    required this.type,
    required this.label,
    required this.last4,
    required this.isDefault,
  });

  String get display {
    if (last4.isNotEmpty) return "$type •••• $last4";
    return type;
  }

  factory PaymentPreference.fromMap(String id, Map<String, dynamic> data) {
    return PaymentPreference(
      id: id,
      type: (data["type"] ?? "Cash on Delivery") as String,
      label: (data["label"] ?? "Payment method") as String,
      last4: (data["last4"] ?? "") as String,
      isDefault: (data["isDefault"] ?? false) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "type": type,
      "label": label,
      "last4": last4,
      "isDefault": isDefault,
    };
  }
}
