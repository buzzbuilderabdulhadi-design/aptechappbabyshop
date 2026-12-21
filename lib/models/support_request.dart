import "package:cloud_firestore/cloud_firestore.dart";

class SupportRequest {
  final String id;
  final String userId;
  final String userName;
  final String email;
  final String subject;
  final String message;
  final String status; // Open, In Progress, Resolved
  final String adminResponse;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SupportRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.email,
    required this.subject,
    required this.message,
    required this.status,
    required this.adminResponse,
    this.createdAt,
    this.updatedAt,
  });

  factory SupportRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SupportRequest(
      id: doc.id,
      userId: (data["userId"] ?? "") as String,
      userName: (data["userName"] ?? "") as String,
      email: (data["email"] ?? "") as String,
      subject: (data["subject"] ?? "") as String,
      message: (data["message"] ?? "") as String,
      status: (data["status"] ?? "Open") as String,
      adminResponse: (data["adminResponse"] ?? "") as String,
      createdAt: (data["createdAt"] as Timestamp?)?.toDate(),
      updatedAt: (data["updatedAt"] as Timestamp?)?.toDate(),
    );
  }
}
