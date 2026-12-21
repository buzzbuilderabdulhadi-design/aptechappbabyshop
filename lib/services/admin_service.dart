import "dart:io";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:cloud_functions/cloud_functions.dart";
import "package:firebase_storage/firebase_storage.dart";
import "../models/product.dart";

class AdminService {
  final FirebaseFirestore _db;
  final FirebaseStorage? _storage;
  final FirebaseFunctions? _functions;
  AdminService({FirebaseFirestore? firestore, FirebaseStorage? storage, FirebaseFunctions? functions})
      : _db = firestore ?? FirebaseFirestore.instance,
        _storage = storage,
        _functions = functions;

  FirebaseStorage get storage => _storage ?? FirebaseStorage.instance;
  FirebaseFunctions get functions => _functions ?? FirebaseFunctions.instance;

  Stream<List<Map<String, dynamic>>> watchUsers() {
    return _db.collection("users").orderBy("createdAt", descending: true).snapshots().map(
          (s) => s.docs.map((d) => {"id": d.id, ...d.data()}).toList(),
        );
  }

  Future<void> updateUserRole(String uid, String role) async {
    final callable = functions.httpsCallable('setUserAdminRole');
    try {
      await callable.call({'uid': uid, 'admin': role == 'admin'});
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'Failed to update user role.');
    }
  }

  Future<void> updateUserDisabled(String uid, bool disabled) async {
    final callable = functions.httpsCallable('setUserDisabled');
    try {
      await callable.call({'uid': uid, 'disabled': disabled});
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'Failed to update user status.');
    }
  }

  Future<void> saveProduct({Product? existing, required Map<String, dynamic> data, File? imageFile}) async {
    final name = (data['name'] ?? '').toString().trim();
    final brand = (data['brand'] ?? '').toString().trim();
    final category = (data['category'] ?? '').toString().trim();
    final description = (data['description'] ?? '').toString().trim();
    final sellerName = (data['sellerName'] ?? '').toString().trim();
    final sellerId = (data['sellerId'] ?? '').toString().trim();
    final price = (data['price'] is num) ? (data['price'] as num).toDouble() : double.tryParse('${data['price']}') ?? -1;
    final stock = (data['stock'] is num) ? (data['stock'] as num).toInt() : int.tryParse('${data['stock']}') ?? -1;
    if (name.isEmpty || brand.isEmpty || category.isEmpty || description.isEmpty || sellerName.isEmpty || sellerId.isEmpty) {
      throw Exception('Please fill in all required product fields.');
    }
    if (price < 0) throw Exception('Price cannot be negative.');
    if (stock < 0) throw Exception('Stock cannot be negative.');

    final docRef = existing == null ? _db.collection("products").doc() : _db.collection("products").doc(existing.id);
    String imageUrl = (data["imageUrl"] ?? "") as String;
    if (imageFile != null) {
      final ext = imageFile.path.toLowerCase().endsWith('.png')
          ? 'png'
          : imageFile.path.toLowerCase().endsWith('.webp')
              ? 'webp'
              : 'jpg';
      final contentType = ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg';
      final ref = storage.ref().child("product_images/${docRef.id}.$ext");
      await ref.putFile(imageFile, SettableMetadata(contentType: contentType));
      imageUrl = await ref.getDownloadURL();
    }
    final payload = {
      ...data,
      'name': name,
      'brand': brand,
      'category': category,
      'description': description,
      'sellerName': sellerName,
      'sellerId': sellerId,
      'price': price,
      'stock': stock,
      "imageUrl": imageUrl,
      "updatedAt": FieldValue.serverTimestamp(),
      if (existing == null) "createdAt": FieldValue.serverTimestamp(),
      if (existing == null) "averageRating": 0.0,
      if (existing == null) "reviewCount": 0,
    };
    await docRef.set(payload, SetOptions(merge: true));

    // Ensure seller record exists for seller ratings.
    await _db.collection('sellers').doc(sellerId).set({
      'name': sellerName,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteProduct(String productId) async {
    await _db.collection("products").doc(productId).delete();
    for (final ext in const ['jpg', 'png', 'webp']) {
      try {
        await storage.ref().child("product_images/$productId.$ext").delete();
      } catch (_) {}
    }
  }

  Stream<List<Map<String, dynamic>>> watchSupportRequests() {
    return _db.collection("support_requests").orderBy("createdAt", descending: true).snapshots().map(
          (s) => s.docs.map((d) => {"id": d.id, ...d.data()}).toList(),
        );
  }

  Future<void> respondToSupport({
    required String requestId,
    required String response,
    required String status,
  }) async {
    const allowed = ['Open', 'In Progress', 'Resolved'];
    if (!allowed.contains(status)) throw Exception('Invalid support status.');
    final trimmed = response.trim();
    if (trimmed.isEmpty) throw Exception('Response cannot be empty.');
    await _db.collection("support_requests").doc(requestId).update({
      "adminResponse": trimmed,
      "status": status,
      "updatedAt": FieldValue.serverTimestamp(),
    });
  }
}
