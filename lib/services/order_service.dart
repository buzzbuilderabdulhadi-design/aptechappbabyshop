import "package:cloud_firestore/cloud_firestore.dart";
import "package:cloud_functions/cloud_functions.dart";
import "../models/cart_item.dart";
import "../models/order_model.dart";
import "../models/address.dart";

class OrderService {
  final FirebaseFirestore _db;
  final FirebaseFunctions? _functions;
  OrderService({FirebaseFirestore? firestore, FirebaseFunctions? functions})
      : _db = firestore ?? FirebaseFirestore.instance,
        _functions = functions;

  FirebaseFunctions get functions => _functions ?? FirebaseFunctions.instance;

  Stream<List<OrderModel>> watchUserOrders(String uid) {
    return _db
        .collection("orders")
        .where("userId", isEqualTo: uid)
        .snapshots()
        .map((s) {
          final list = s.docs.map(OrderModel.fromDoc).toList();
          list.sort((a, b) => (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
          return list;
        });
  }

  Stream<List<OrderModel>> watchAllOrders() {
    return _db
        .collection("orders")
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map((s) => s.docs.map(OrderModel.fromDoc).toList());
  }

  Stream<OrderModel?> watchOrder(String orderId) {
    return _db.collection("orders").doc(orderId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return OrderModel.fromDoc(doc);
    });
  }

  /// Places an order through a trusted Cloud Function.
  /// The function validates prices/stock server-side, creates the order atomically,
  /// decrements inventory, and clears the cart. [clientOrderId] prevents duplicates.
  Future<String> placeOrder({
    required String uid,
    required String userName,
    required String userEmail,
    required List<CartItem> items,
    required Address address,
    required String paymentMethod,
    required String clientOrderId,
  }) async {
    if (items.isEmpty) throw Exception("Your cart is empty.");
    final callable = functions.httpsCallable('placeOrder');
    try {
      final res = await callable.call({
        'clientOrderId': clientOrderId,
        'paymentMethod': paymentMethod,
        'address': address.toMap(),
        'items': items
            .map((i) => {
                  'productId': i.productId,
                  'quantity': i.quantity,
                })
            .toList(),
      });
      final data = Map<String, dynamic>.from(res.data as Map);
      return (data['orderId'] ?? clientOrderId) as String;
    } on FirebaseFunctionsException catch (e) {
      throw Exception(e.message ?? 'Failed to place order.');
    }
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    const allowed = ['Pending','Confirmed','Packed','Shipped','Out for Delivery','Delivered','Cancelled'];
    if (!allowed.contains(status)) throw Exception('Invalid order status.');
    await _db.collection("orders").doc(orderId).update({
      "status": status,
      "updatedAt": FieldValue.serverTimestamp(),
    });
  }
}
