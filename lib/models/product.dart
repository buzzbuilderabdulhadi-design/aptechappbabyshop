import "package:cloud_firestore/cloud_firestore.dart";

DateTime? _readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

class Product {
  final String id;
  final String name;
  final String brand;
  final String description;
  final String category;
  final String imageUrl;
  final double price;
  final int stock;
  final double averageRating;
  final int reviewCount;
  final String sellerId;
  final String sellerName;
  final bool featured;
  final bool isPopular;
  final DateTime? createdAt;

  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.price,
    required this.stock,
    required this.averageRating,
    required this.reviewCount,
    required this.sellerId,
    required this.sellerName,
    required this.featured,
    required this.isPopular,
    this.createdAt,
  });

  bool get inStock => stock > 0;

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Product.fromMap(doc.id, data);
  }

  factory Product.fromMap(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      name: (data["name"] ?? "") as String,
      brand: (data["brand"] ?? "") as String,
      description: (data["description"] ?? "") as String,
      category: (data["category"] ?? "") as String,
      imageUrl: (data["imageUrl"] ?? "") as String,
      price: (data["price"] is int) ? (data["price"] as int).toDouble() : ((data["price"] ?? 0.0) as num).toDouble(),
      stock: ((data["stock"] ?? 0) as num).toInt(),
      averageRating: ((data["averageRating"] ?? 0.0) as num).toDouble(),
      reviewCount: ((data["reviewCount"] ?? 0) as num).toInt(),
      sellerId: (data["sellerId"] ?? "") as String,
      sellerName: (data["sellerName"] ?? "BabyShopHub Seller") as String,
      featured: (data["featured"] ?? false) as bool,
      isPopular: (data["isPopular"] ?? false) as bool,
      createdAt: _readDate(data["createdAt"]),
    );
  }

  // For tests without Firestore Timestamp dependency.
  factory Product.fromMapTest(Map<String, dynamic> data) {
    return Product.fromMap((data['id'] ?? '') as String, data);
  }

  Map<String, dynamic> toMap() {
    return {
      "name": name,
      "brand": brand,
      "description": description,
      "category": category,
      "imageUrl": imageUrl,
      "price": price,
      "stock": stock,
      "averageRating": averageRating,
      "reviewCount": reviewCount,
      "sellerId": sellerId,
      "sellerName": sellerName,
      "featured": featured,
      "isPopular": isPopular,
      "createdAt": createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      "updatedAt": FieldValue.serverTimestamp(),
    };
  }
}
