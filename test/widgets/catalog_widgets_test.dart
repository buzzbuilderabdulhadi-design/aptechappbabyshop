import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:babyshophub/screens/home/home_screen.dart';
import 'package:babyshophub/screens/products/product_list_screen.dart';
import 'package:babyshophub/screens/products/product_detail_screen.dart';
import 'package:babyshophub/services/product_service.dart';
import 'package:babyshophub/services/auth_service.dart';
import 'package:babyshophub/services/cart_service.dart';
import 'package:babyshophub/widgets/product_card.dart';
import 'package:babyshophub/models/app_user.dart';

Map<String, dynamic> _productMap({String id = 'p1', String name = 'Baby Toy', String brand = 'Brand', double price = 12.5, double rating = 4.5}) {
  return {
    'name': name,
    'brand': brand,
    'description': 'A soft toy',
    'category': 'Toys',
    'imageUrl': '',
    'price': price,
    'stock': 5,
    'averageRating': rating,
    'reviewCount': 1,
    'sellerId': 's1',
    'sellerName': 'Seller',
    'featured': true,
    'isPopular': true,
    'createdAt': Timestamp.fromDate(DateTime(2024)),
  };
}
AppUser _user() => const AppUser(id: 'u1', name: 'Jane Doe', email: 'jane@example.com', role: 'user', createdAt: null);

void main() {
  testWidgets('ProductCard renders product and handles tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProductCard(name: 'Baby Toy', price: 'Rs. 12.50', imageUrl: '', rating: 4.5, subtitle: 'Brand', onTap: () => tapped = true))));
    expect(find.text('Baby Toy'), findsOneWidget);
    expect(find.text('Rs. 12.50'), findsOneWidget);
    expect(find.text('Brand'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    await tester.tap(find.byType(ProductCard));
    expect(tapped, true);
  });

  testWidgets('Home screen shows loading and loaded state', (tester) async {
    final loading = ProductService(firestore: FakeFirebaseFirestore());
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomeTab(user: _user(), productService: loading))));
    expect(find.text('Loading products...'), findsWidgets);

    final db = FakeFirebaseFirestore();
    await db.collection('products').doc('p1').set(_productMap());
    final loaded = ProductService(firestore: db);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomeTab(user: _user(), productService: loaded))));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Jane'), findsOneWidget);
    expect(find.text('Featured products'), findsOneWidget);
    expect(find.text('Baby Toy'), findsWidgets);
    expect(find.text('Categories'), findsOneWidget);
  });

  testWidgets('Product list shows empty, loaded, search and error states', (tester) async {
    final empty = ProductService(firestore: FakeFirebaseFirestore());
    await tester.pumpWidget(MaterialApp(home: ProductListScreen(productService: empty)));
    await tester.pumpAndSettle();
    expect(find.text('No products found'), findsOneWidget);

    final db = FakeFirebaseFirestore();
    await db.collection('products').doc('p1').set(_productMap());
    await db.collection('products').doc('p2').set(_productMap(id: 'p2', name: 'Baby Blanket', brand: 'Other'));
    final service = ProductService(firestore: db);
    await tester.pumpWidget(MaterialApp(home: ProductListScreen(productService: service)));
    await tester.pumpAndSettle();
    expect(find.text('Baby Toy'), findsOneWidget);
    expect(find.text('Baby Blanket'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Blanket');
    await tester.pumpAndSettle();
    expect(find.text('Baby Toy'), findsNothing);
    expect(find.text('Baby Blanket'), findsOneWidget);
    expect(find.text('Toys'), findsWidgets);

    final badDb = FakeFirebaseFirestore();
    await badDb.collection('products').doc('bad').set({'name': 'Bad', 'price': 'not-a-number'});
    await tester.pumpWidget(MaterialApp(home: ProductListScreen(productService: ProductService(firestore: badDb))));
    await tester.pumpAndSettle();
    expect(find.text('Could not load products'), findsOneWidget);
  });

  testWidgets('Product detail shows loading, loaded and missing states', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('products').doc('p1').set(_productMap());
    final service = ProductService(firestore: db);
    await tester.pumpWidget(MaterialApp(home: ProductDetailScreen(productId: 'p1', productService: service, authService: AuthService(auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore()), cartService: CartService(firestore: db))));

    await tester.pumpAndSettle();
    expect(find.text('Baby Toy'), findsOneWidget);
    expect(find.text('Add to Cart'), findsOneWidget);
    expect(find.text('No reviews yet. Be the first to review this product.'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: ProductDetailScreen(productId: 'missing', productService: service, authService: AuthService(auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore()), cartService: CartService(firestore: db))));
    await tester.pumpAndSettle();
    expect(find.text('Product not found'), findsOneWidget);
  });
}
