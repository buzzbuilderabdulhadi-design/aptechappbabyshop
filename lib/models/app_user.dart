import "package:cloud_firestore/cloud_firestore.dart";

class AppUser {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final DateTime? createdAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.createdAt,
  });

  bool get isAdmin => role == "admin";

  factory AppUser.fromMap(String id, Map<String, dynamic> data) {
    return AppUser(
      id: id,
      name: (data["name"] ?? "") as String,
      email: (data["email"] ?? "") as String,
      role: (data["role"] ?? "user") as String,
      phone: data["phone"] as String?,
      createdAt: (data["createdAt"] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "email": email,
      "role": role,
      "phone": phone,
      "createdAt": createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      "updatedAt": FieldValue.serverTimestamp(),
    };
  }
}
