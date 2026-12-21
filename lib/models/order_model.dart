import "package:cloud_firestore/cloud_firestore.dart";

class OrderItem {
  final String productId;
  final String name;
  final String imageUrl;
  final double price;
  final int quantity;

  const OrderItem({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  double get lineTotal => price * quantity;

  factory OrderItem.fromMap(Map<String, dynamic> data) {
    return OrderItem(
      productId: (data["productId"] ?? "") as String,
      name: (data["name"] ?? "") as String,
      imageUrl: (data["imageUrl"] ?? "") as String,
      price: ((data["price"] ?? 0.0) as num).toDouble(),
      quantity: (data["quantity"] ?? 1) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "productId": productId,
      "name": name,
      "imageUrl": imageUrl,
      "price": price,
      "quantity": quantity,
    };
  }
}

class OrderModel {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final List<OrderItem> items;
  final double subtotal;
  final double total;
  final String status;
  final Map<String, dynamic> deliveryAddress;
  final String paymentMethod;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.items,
    required this.subtotal,
    required this.total,
    required this.status,
    required this.deliveryAddress,
    required this.paymentMethod,
    this.createdAt,
    this.updatedAt,
  });

  factory OrderModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final items = ((data["items"] ?? []) as List)
        .map((e) => OrderItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    return OrderModel(
      id: doc.id,
      userId: (data["userId"] ?? "") as String,
      userName: (data["userName"] ?? "") as String,
      userEmail: (data["userEmail"] ?? "") as String,
      items: items,
      subtotal: ((data["subtotal"] ?? 0.0) as num).toDouble(),
      total: ((data["total"] ?? 0.0) as num).toDouble(),
      status: (data["status"] ?? "Pending") as String,
      deliveryAddress: Map<String, dynamic>.from((data["deliveryAddress"] ?? {}) as Map),
      paymentMethod: (data["paymentMethod"] ?? "") as String,
      createdAt: (data["createdAt"] as Timestamp?)?.toDate(),
      updatedAt: (data["updatedAt"] as Timestamp?)?.toDate(),
    );
  }
}
