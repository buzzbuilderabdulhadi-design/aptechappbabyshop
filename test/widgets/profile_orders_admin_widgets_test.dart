import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:babyshophub/models/app_user.dart';
import 'package:babyshophub/screens/admin/admin_home_screen.dart';
import 'package:babyshophub/screens/orders/order_detail_screen.dart';
import 'package:babyshophub/screens/orders/orders_screen.dart';
import 'package:babyshophub/screens/profile/profile_screen.dart';
import 'package:babyshophub/services/auth_service.dart';
import 'package:babyshophub/services/order_service.dart';

Map<String, dynamic> _orderMap() => {
      'userId': 'u1',
      'userName': 'Jane Doe',
      'userEmail': 'jane@example.com',
      'items': [
        {'productId': 'p1', 'name': 'Baby Toy', 'imageUrl': '', 'price': 12.5, 'quantity': 2},
      ],
      'subtotal': 25.0,
      'total': 25.0,
      'status': 'Delivered',
      'deliveryAddress': {'label': 'Home', 'line1': '1 Main St', 'city': 'NYC'},
      'paymentMethod': 'Cash on Delivery',
      'createdAt': Timestamp.fromDate(DateTime(2024, 1, 2, 10, 30)),
    };

void main() {
  testWidgets('Profile shows user data and menu actions', (tester) async {
    final auth = AuthService(auth: MockFirebaseAuth(), firestore: FakeFirebaseFirestore());
    const user = AppUser(id: 'u1', name: 'Jane Doe', email: 'jane@example.com', role: 'user');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProfileScreen(user: user, authService: auth))));
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('jane@example.com'), findsOneWidget);
    expect(find.text('JD'), findsOneWidget);
    expect(find.text('Delivery addresses'), findsOneWidget);
    expect(find.text('Payment methods'), findsOneWidget);
    expect(find.text('Customer support'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('Order history shows empty and loaded states', (tester) async {
    final emptyDb = FakeFirebaseFirestore();
    await tester.pumpWidget(MaterialApp(home: OrdersScreen(userId: 'u1', orderService: OrderService(firestore: emptyDb))));
    await tester.pumpAndSettle();
    expect(find.text('No orders yet'), findsOneWidget);

    final db = FakeFirebaseFirestore();
    await db.collection('orders').doc('ord_12345678').set(_orderMap());
    await tester.pumpWidget(MaterialApp(home: OrdersScreen(userId: 'u1', orderService: OrderService(firestore: db))));
    await tester.pumpAndSettle();
    expect(find.textContaining('Order #ORD_1234'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.textContaining('item(s)'), findsOneWidget);
  });

  testWidgets('Order tracking shows timeline', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('orders').doc('ord_12345678').set(_orderMap());
    await tester.pumpWidget(MaterialApp(home: OrderDetailScreen(orderId: 'ord_12345678', orderService: OrderService(firestore: db))));
    await tester.pumpAndSettle();
    expect(find.text('Order details'), findsOneWidget);
    expect(find.text('Order status'), findsOneWidget);
    expect(find.text('Order #ord_12345678'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Payment & total'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Payment & total'), findsOneWidget);
  });

  testWidgets('Admin navigation exposes management sections', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdminHomeScreen()));
    expect(find.text('Admin Panel'), findsNWidgets(2));
    expect(find.text('Product management'), findsOneWidget);
    expect(find.text('User management'), findsOneWidget);
    expect(find.text('Order management'), findsOneWidget);
    expect(find.text('Support inquiries'), findsOneWidget);
    expect(find.textContaining('Admin access must be enforced'), findsOneWidget);
  });
}
