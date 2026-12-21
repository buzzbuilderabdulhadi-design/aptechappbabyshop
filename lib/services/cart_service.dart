import "package:cloud_firestore/cloud_firestore.dart";
import "../models/cart_item.dart";
import "../models/product.dart";

class CartService {
  final FirebaseFirestore _db;
  CartService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _cartRef(String uid) =>
      _db.collection("users").doc(uid).collection("cartItems");

  Stream<List<CartItem>> watchCart(String uid) {
    return _cartRef(uid).orderBy("name").snapshots().map(
          (snap) => snap.docs.map((d) => CartItem.fromMap(d.id, d.data())).toList(),
        );
  }

  Future<void> addToCart({required String uid, required Product product, int quantity = 1}) async {
    if (quantity < 1) throw Exception("Quantity must be at least 1.");
    if (product.stock <= 0) throw Exception("This product is out of stock.");
    final ref = _cartRef(uid).doc(product.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final productSnap = await tx.get(_db.collection("products").doc(product.id));
      if (!productSnap.exists) throw Exception("This product is no longer available.");
      final latest = productSnap.data() ?? {};
      final stock = ((latest["stock"] ?? 0) as num).toInt();
      final price = ((latest["price"] ?? product.price) as num).toDouble();
      final name = (latest["name"] ?? product.name) as String;
      final brand = (latest["brand"] ?? product.brand) as String;
      final imageUrl = (latest["imageUrl"] ?? product.imageUrl) as String;
      if (stock <= 0) throw Exception("This product is out of stock.");
      final currentQty = snap.exists ? ((snap.data()?["quantity"] ?? 0) as num).toInt() : 0;
      final newQty = currentQty + quantity;
      if (newQty > stock) {
        throw Exception("Only $stock item(s) available in stock.");
      }
      tx.set(ref, {
        "productId": product.id,
        "name": name,
        "brand": brand,
        "imageUrl": imageUrl,
        "price": price,
        "quantity": newQty,
        "stock": stock,
        "updatedAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> updateQuantity({required String uid, required CartItem item, required int newQuantity}) async {
    final ref = _cartRef(uid).doc(item.id);
    if (newQuantity <= 0) {
      await ref.delete();
      return;
    }
    final productDoc = await _db.collection("products").doc(item.productId).get();
    final stock = ((productDoc.data()?["stock"] ?? item.stock) as num).toInt();
    if (stock < 0) throw Exception("Invalid stock value for this product.");
    if (newQuantity > stock) {
      throw Exception("Only $stock item(s) available in stock.");
    }
    await ref.update({"quantity": newQuantity, "stock": stock, "updatedAt": FieldValue.serverTimestamp()});
  }

  Future<void> removeItem({required String uid, required String itemId}) async {
    await _cartRef(uid).doc(itemId).delete();
  }

  Future<void> clearCart(String uid) async {
    final batch = _db.batch();
    final snap = await _cartRef(uid).get();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
