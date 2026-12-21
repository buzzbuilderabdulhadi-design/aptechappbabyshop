import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:babyshophub/models/cart_item.dart';
import 'package:babyshophub/screens/cart/cart_screen.dart';
import 'package:babyshophub/screens/checkout/checkout_screen.dart';
import 'package:babyshophub/services/cart_service.dart';
import 'package:babyshophub/services/user_service.dart';
import 'package:babyshophub/services/auth_service.dart';
import 'package:babyshophub/services/order_service.dart';

CartItem _item() => CartItem.fromMap('p1', {
      'productId': 'p1',
      'name': 'Baby Toy',
      'brand': 'Brand',
      'imageUrl': '',
      'price': 12.5,
      'quantity': 2,
      'stock': 5,
    });

void main() {
  testWidgets('Cart shows sign-in, empty and loaded states', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CartScreen(authService: AuthService(auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore()), cartService: CartService(firestore: FakeFirebaseFirestore()))));
    expect(find.text('Sign in required'), findsOneWidget);

    final emptyDb = FakeFirebaseFirestore();
    await tester.pumpWidget(MaterialApp(home: CartScreen(userId: 'u1', cartService: CartService(firestore: emptyDb))));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);

    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('u1').collection('cartItems').doc('p1').set(_item().toMap());
    await tester.pumpWidget(MaterialApp(home: CartScreen(userId: 'u1', cartService: CartService(firestore: db))));
    await tester.pumpAndSettle();
    expect(find.text('Baby Toy'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text(r'$25.00'), findsWidgets);
    expect(find.text('Proceed to checkout'), findsOneWidget);
  });

  testWidgets('Cart shows error state for invalid data', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('u1').collection('cartItems').doc('bad').set({
      'productId': 'bad',
      'name': 'Bad',
      'brand': 'Brand',
      'imageUrl': '',
      'price': 'invalid',
      'quantity': 1,
      'stock': 5,
    });
    await tester.pumpWidget(MaterialApp(home: CartScreen(userId: 'u1', cartService: CartService(firestore: db))));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load cart"), findsOneWidget);
  });

  testWidgets('Checkout shows sign-in, empty cart and disabled order button', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CheckoutScreen(authService: AuthService(auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore()), cartService: CartService(firestore: FakeFirebaseFirestore()), userService: UserService(firestore: FakeFirebaseFirestore()), orderService: OrderService(firestore: FakeFirebaseFirestore()))));
    expect(find.text('Sign in required'), findsOneWidget);

    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(MaterialApp(home: CheckoutScreen(
      userId: 'u1',
      cartService: CartService(firestore: db),
      userService: UserService(firestore: db),
      orderService: OrderService(firestore: db),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('No saved address. Add one to continue.'), findsOneWidget);
    expect(find.text('Your cart is empty.'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('placeOrderBtn')), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    final button = tester.widget<ElevatedButton>(find.byKey(const Key('placeOrderBtn')));
    expect(button.onPressed, isNull);
  });

  testWidgets('Checkout shows address validation requirement with items', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('u1').collection('cartItems').doc('p1').set(_item().toMap());
    await tester.pumpWidget(MaterialApp(home: CheckoutScreen(
      userId: 'u1',
      cartService: CartService(firestore: db),
      userService: UserService(firestore: db),
      orderService: OrderService(firestore: db),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Baby Toy x2'), findsOneWidget);
    expect(find.text('No saved address. Add one to continue.'), findsOneWidget);
    expect(find.text('Note: Payment is simulated for this project. Do not enter real card details.'), findsOneWidget);
  });
}
