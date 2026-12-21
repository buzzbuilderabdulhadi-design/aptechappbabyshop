import "package:cloud_firestore/cloud_firestore.dart";

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

class ProductReview {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final double rating;
  final String comment;
  final DateTime? createdAt;

  const ProductReview({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory ProductReview.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ProductReview.fromMap(doc.id, data);
  }

  factory ProductReview.fromMap(String id, Map<String, dynamic> data) {
    return ProductReview(
      id: id,
      productId: (data["productId"] ?? "") as String,
      userId: (data["userId"] ?? "") as String,
      userName: (data["userName"] ?? "Customer") as String,
      rating: ((data["rating"] ?? 0.0) as num).toDouble(),
      comment: (data["comment"] ?? "") as String,
      createdAt: _readDate(data["createdAt"]),
    );
  }

  factory ProductReview.fromMapTest(Map<String, dynamic> data) => ProductReview.fromMap((data['id'] ?? '') as String, data);
}

class SellerRating {
  final String id;
  final String sellerId;
  final String userId;
  final String userName;
  final double rating;
  final String comment;
  final DateTime? createdAt;

  const SellerRating({
    required this.id,
    required this.sellerId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  factory SellerRating.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return SellerRating(
      id: doc.id,
      sellerId: (data["sellerId"] ?? "") as String,
      userId: (data["userId"] ?? "") as String,
      userName: (data["userName"] ?? "Customer") as String,
      rating: ((data["rating"] ?? 0.0) as num).toDouble(),
      comment: (data["comment"] ?? "") as String,
      createdAt: _readDate(data["createdAt"]),
    );
  }
}
