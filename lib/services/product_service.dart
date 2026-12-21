import "package:cloud_firestore/cloud_firestore.dart";
import "../models/product.dart";
import "../models/review.dart";
import "firebase_service.dart";

class ProductService {
  final FirebaseFirestore _db;
  ProductService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseService.instance.db;

  Stream<List<Product>> watchProducts({String? category, String? search}) {
    Query<Map<String, dynamic>> query = _db.collection("products");
    if (category != null && category.isNotEmpty && category != "All") {
      query = query.where("category", isEqualTo: category);
    }
    return query.snapshots().map((snap) {
      var list = snap.docs.map(Product.fromDoc).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
      if (search != null && search.trim().isNotEmpty) {
        final q = search.toLowerCase().trim();
        list = list.where((p) {
          return p.name.toLowerCase().contains(q) ||
              p.brand.toLowerCase().contains(q) ||
              p.category.toLowerCase().contains(q);
        }).toList();
      }
      return list;
    });
  }

  Stream<List<Product>> watchFeatured() {
    return _db
        .collection("products")
        .where("featured", isEqualTo: true)
        .snapshots()
        .map((s) {
          final list = s.docs.map(Product.fromDoc).toList();
          list.sort((a, b) => (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
          return list.take(10).toList();
        });
  }

  Stream<List<Product>> watchPopular() {
    return _db
        .collection("products")
        .where("isPopular", isEqualTo: true)
        .snapshots()
        .map((s) {
          final list = s.docs.map(Product.fromDoc).toList();
          list.sort((a, b) => b.averageRating.compareTo(a.averageRating));
          return list.take(10).toList();
        });
  }

  Stream<Product?> watchProduct(String id) {
    return _db.collection("products").doc(id).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Product.fromDoc(doc);
    });
  }

  Future<Product?> getProduct(String id) async {
    final doc = await _db.collection("products").doc(id).get();
    if (!doc.exists) return null;
    return Product.fromDoc(doc);
  }

  Stream<List<ProductReview>> watchProductReviews(String productId) {
    return _db
        .collection("products")
        .doc(productId)
        .collection("reviews")
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map((s) => s.docs.map(ProductReview.fromDoc).toList());
  }

  Future<ProductReview?> getUserReview(String productId, String userId) async {
    final doc = await _db.collection("products").doc(productId).collection("reviews").doc(userId).get();
    if (!doc.exists) return null;
    return ProductReview.fromDoc(doc);
  }

  /// Writes/updates the user's review document only.
  /// Aggregated rating/count are recalculated by a trusted Cloud Function trigger.
  Future<void> submitReview({
    required String productId,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) throw Exception("Rating must be between 1 and 5.");
    final trimmed = comment.trim();
    if (trimmed.length < 3) throw Exception("Review comment is too short.");
    if (trimmed.length > 1000) throw Exception("Review comment is too long.");

    final productRef = _db.collection("products").doc(productId);
    final reviewRef = productRef.collection("reviews").doc(userId);
    final productSnap = await productRef.get();
    if (!productSnap.exists) throw Exception("Product not found.");

    final existing = await reviewRef.get();
    await reviewRef.set({
      "productId": productId,
      "userId": userId,
      "userName": userName,
      "rating": rating,
      "comment": trimmed,
      "createdAt": existing.exists ? (existing.data()?["createdAt"] ?? FieldValue.serverTimestamp()) : FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<Map<String, dynamic>?> watchSeller(String sellerId) {
    if (sellerId.isEmpty) return Stream<Map<String, dynamic>?>.value(null);
    return _db.collection("sellers").doc(sellerId).snapshots().map((d) => d.data());
  }

  Stream<List<SellerRating>> watchSellerRatings(String sellerId) {
    if (sellerId.isEmpty) return Stream<List<SellerRating>>.value(const []);
    return _db
        .collection("sellers")
        .doc(sellerId)
        .collection("ratings")
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map((s) => s.docs.map(SellerRating.fromDoc).toList());
  }

  /// Writes/updates the user's seller rating document only.
  /// Aggregated rating/count are recalculated by a trusted Cloud Function trigger.
  Future<void> submitSellerRating({
    required String sellerId,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    if (sellerId.isEmpty) throw Exception("Seller information is missing.");
    if (rating < 1 || rating > 5) throw Exception("Rating must be between 1 and 5.");
    final trimmed = comment.trim();
    if (trimmed.length > 1000) throw Exception("Comment is too long.");

    final sellerRef = _db.collection("sellers").doc(sellerId);
    final ratingRef = sellerRef.collection("ratings").doc(userId);
    final sellerSnap = await sellerRef.get();
    if (!sellerSnap.exists) {
      // Sellers are admin-managed; do not create from client.
      throw Exception("Seller record not found.");
    }
    final existing = await ratingRef.get();
    await ratingRef.set({
      "sellerId": sellerId,
      "userId": userId,
      "userName": userName,
      "rating": rating,
      "comment": trimmed,
      "createdAt": existing.exists ? (existing.data()?["createdAt"] ?? FieldValue.serverTimestamp()) : FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
