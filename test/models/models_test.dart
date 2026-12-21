import 'package:flutter_test/flutter_test.dart';
import 'package:babyshophub/models/app_user.dart';
import 'package:babyshophub/models/product.dart';
import 'package:babyshophub/models/cart_item.dart';
import 'package:babyshophub/models/order_model.dart';
import 'package:babyshophub/models/address.dart';
import 'package:babyshophub/models/review.dart';

void main() {
  group('AppUser', () {
    test('fromMap/toMap and admin role', () {
      final user = AppUser.fromMap('u1', {
        'name': 'Jane Doe',
        'email': 'jane@example.com',
        'role': 'admin',
        'phone': '123',
      });
      expect(user.id, 'u1');
      expect(user.name, 'Jane Doe');
      expect(user.isAdmin, true);
      final map = user.toMap();
      expect(map['name'], 'Jane Doe');
      expect(map['role'], 'admin');
      expect(map['phone'], '123');
    });

    test('defaults to non-admin', () {
      final user = AppUser.fromMap('u2', {'name': 'A', 'email': 'a@b.com'});
      expect(user.isAdmin, false);
      expect(user.role, 'user');
    });
  });

  group('Product', () {
    test('maps and stock flag', () {
      final p = Product.fromMapTest({
        'id': 'p1',
        'name': 'Diaper',
        'brand': 'BrandA',
        'description': 'desc',
        'category': 'Diapers',
        'imageUrl': '',
        'price': 9.99,
        'stock': 3,
        'averageRating': 4.5,
        'reviewCount': 2,
        'sellerId': 's1',
        'sellerName': 'Seller',
        'featured': true,
        'isPopular': false,
      });
      expect(p.inStock, true);
      expect(p.price, 9.99);
      expect(p.toMap()['name'], 'Diaper');
    });
  });

  group('CartItem', () {
    test('line total and map', () {
      final item = CartItem.fromMap('p1', {
        'productId': 'p1',
        'name': 'Toy',
        'brand': 'B',
        'imageUrl': '',
        'price': 5.5,
        'quantity': 2,
        'stock': 10,
      });
      expect(item.lineTotal, 11.0);
      expect(item.toMap()['quantity'], 2);
    });
  });

  group('OrderModel/OrderItem', () {
    test('calculates item totals', () {
      final item = OrderItem.fromMap({
        'productId': 'p1',
        'name': 'Toy',
        'imageUrl': '',
        'price': 3.0,
        'quantity': 4,
      });
      expect(item.lineTotal, 12.0);
    });
  });

  group('Address', () {
    test('summary and default', () {
      final a = Address.fromMap('a1', {
        'label': 'Home',
        'line1': '1 Main St',
        'line2': '',
        'city': 'NYC',
        'state': 'NY',
        'postalCode': '10001',
        'phone': '555',
        'isDefault': true,
      });
      expect(a.isDefault, true);
      expect(a.summary.contains('1 Main St'), true);
      expect(a.toMap()['city'], 'NYC');
    });
  });

  group('Review', () {
    test('product review maps', () {
      final r = ProductReview.fromMapTest({
        'id': 'u1',
        'productId': 'p1',
        'userId': 'u1',
        'userName': 'Jane',
        'rating': 5,
        'comment': 'Great',
      });
      expect(r.rating, 5.0);
      expect(r.comment, 'Great');
    });
  });
}
