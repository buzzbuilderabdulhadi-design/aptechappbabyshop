import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:babyshophub/models/product.dart';
import 'package:babyshophub/models/cart_item.dart';
import 'package:babyshophub/services/cart_service.dart';

Product sampleProduct({int stock = 5, double price = 10.0, String id = 'p1'}) {
  return Product(
    id: id,
    name: 'Baby Toy',
    brand: 'Brand',
    description: 'Desc',
    category: 'Toys',
    imageUrl: '',
    price: price,
    stock: stock,
    averageRating: 0,
    reviewCount: 0,
    sellerId: 's1',
    sellerName: 'Seller',
    featured: false,
    isPopular: false,
  );
}

void main() {
  group('CartService', () {
    test('addToCart adds item and respects stock limit', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('products').doc('p1').set({
        'name': 'Baby Toy', 'brand': 'Brand', 'imageUrl': '', 'price': 10.0, 'stock': 2,
      });
      final service = CartService(firestore: db);
      await service.addToCart(uid: 'u1', product: sampleProduct(stock: 2), quantity: 1);
      var snap = await db.collection('users').doc('u1').collection('cartItems').doc('p1').get();
      expect(snap.data()?['quantity'], 1);

      await service.addToCart(uid: 'u1', product: sampleProduct(stock: 2), quantity: 1);
      snap = await db.collection('users').doc('u1').collection('cartItems').doc('p1').get();
      expect(snap.data()?['quantity'], 2);

      await expectLater(
        service.addToCart(uid: 'u1', product: sampleProduct(stock: 2), quantity: 1),
        throwsA(isA<Exception>()),
      );
    });

    test('addToCart fails for out of stock', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('products').doc('p1').set({'name': 'Baby Toy', 'brand': 'Brand', 'imageUrl': '', 'price': 10.0, 'stock': 0});
      final service = CartService(firestore: db);
      await expectLater(
        service.addToCart(uid: 'u1', product: sampleProduct(stock: 0), quantity: 1),
        throwsA(isA<Exception>()),
      );
    });

    test('updateQuantity removes when zero and caps at stock', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('products').doc('p1').set({'name': 'Baby Toy', 'brand': 'Brand', 'imageUrl': '', 'price': 10.0, 'stock': 3});
      final service = CartService(firestore: db);
      final item = CartItem.fromMap('p1', {
        'productId': 'p1', 'name': 'Baby Toy', 'brand': 'Brand', 'imageUrl': '', 'price': 10.0, 'quantity': 1, 'stock': 3,
      });
      await db.collection('users').doc('u1').collection('cartItems').doc('p1').set(item.toMap());

      await expectLater(
        service.updateQuantity(uid: 'u1', item: item, newQuantity: 5),
        throwsA(isA<Exception>()),
      );

      await service.updateQuantity(uid: 'u1', item: item, newQuantity: 0);
      final snap = await db.collection('users').doc('u1').collection('cartItems').doc('p1').get();
      expect(snap.exists, false);
    });

    test('clearCart removes all items', () async {
      final db = FakeFirebaseFirestore();
      final service = CartService(firestore: db);
      await db.collection('users').doc('u1').collection('cartItems').doc('p1').set({'productId': 'p1', 'name': 'A', 'brand': 'B', 'imageUrl': '', 'price': 1.0, 'quantity': 1, 'stock': 5});
      await db.collection('users').doc('u1').collection('cartItems').doc('p2').set({'productId': 'p2', 'name': 'B', 'brand': 'B', 'imageUrl': '', 'price': 1.0, 'quantity': 1, 'stock': 5});
      await service.clearCart('u1');
      final snap = await db.collection('users').doc('u1').collection('cartItems').get();
      expect(snap.docs.isEmpty, true);
    });
  });
}
