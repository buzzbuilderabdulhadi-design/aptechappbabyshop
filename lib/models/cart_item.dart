class CartItem {
  final String id; // productId
  final String productId;
  final String name;
  final String brand;
  final String imageUrl;
  final double price;
  final int quantity;
  final int stock;

  const CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.price,
    required this.quantity,
    required this.stock,
  });

  double get lineTotal => price * quantity;

  factory CartItem.fromMap(String id, Map<String, dynamic> data) {
    return CartItem(
      id: id,
      productId: (data["productId"] ?? id) as String,
      name: (data["name"] ?? "") as String,
      brand: (data["brand"] ?? "") as String,
      imageUrl: (data["imageUrl"] ?? "") as String,
      price: ((data["price"] ?? 0.0) as num).toDouble(),
      quantity: (data["quantity"] ?? 1) as int,
      stock: (data["stock"] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "productId": productId,
      "name": name,
      "brand": brand,
      "imageUrl": imageUrl,
      "price": price,
      "quantity": quantity,
      "stock": stock,
      "updatedAt": DateTime.now().toIso8601String(),
    };
  }
}
