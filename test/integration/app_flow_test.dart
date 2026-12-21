import "package:flutter_test/flutter_test.dart";
import "package:fake_cloud_firestore/fake_cloud_firestore.dart";
import "package:firebase_auth_mocks/firebase_auth_mocks.dart";
import "package:babyshophub/models/app_user.dart";
import "package:babyshophub/models/product.dart";
import "package:babyshophub/models/cart_item.dart";
import "package:babyshophub/models/address.dart";
import "package:babyshophub/models/payment_preference.dart";
import "package:babyshophub/services/auth_service.dart";
import "package:babyshophub/services/cart_service.dart";
import "package:babyshophub/services/order_service.dart";
import "package:babyshophub/services/user_service.dart";
import "package:babyshophub/services/product_service.dart";

class FakeOrderService extends OrderService {
  FakeOrderService() : super(firestore: FakeFirebaseFirestore());
  Map<String, dynamic>? lastPayload;
  @override
  Future<String> placeOrder({
    required String uid,
    required String userName,
    required String userEmail,
    required List<CartItem> items,
    required Address address,
    required String paymentMethod,
    required String clientOrderId,
  }) async {
    lastPayload = {
      'uid': uid,
      'userName': userName,
      'userEmail': userEmail,
      'items': items.map((e) => e.toMap()).toList(),
      'address': address.toMap(),
      'paymentMethod': paymentMethod,
      'clientOrderId': clientOrderId,
    };
    return clientOrderId;
  }
}

void main() {
  test('integration-style: auth/cart/address/payment/order payload flow (fake backend)', () async {
    final firestore = FakeFirebaseFirestore();
    final mockAuth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1', email: 'u1@test.com', displayName: 'User One'), signedIn: false);
    final auth = AuthService(auth: mockAuth, firestore: firestore);
    final cart = CartService(firestore: firestore);
    final userService = UserService(firestore: firestore);
    final productService = ProductService(firestore: firestore);
    final order = FakeOrderService();

    await auth.register(name: 'User One', email: 'u1@test.com', password: 'secret123');
    await auth.login(email: 'u1@test.com', password: 'secret123');
    final user = await auth.getCurrentAppUser();
    expect(user, isA<AppUser>());
    expect(user?.role, 'user');

    await firestore.collection('products').doc('p1').set({
      'name': 'Baby Toy', 'brand': 'Brand', 'description': 'Desc', 'category': 'Toys', 'imageUrl': '',
      'price': 12.5, 'stock': 5, 'averageRating': 0.0, 'reviewCount': 0, 'sellerId': 's1', 'sellerName': 'Seller',
      'featured': true, 'isPopular': true,
    });

    final product = Product.fromMap('p1', (await firestore.collection('products').doc('p1').get()).data()!);
    await cart.addToCart(uid: 'u1', product: product, quantity: 2);
    final cartItems = await cart.watchCart('u1').first;
    expect(cartItems.single.quantity, 2);
    expect(cartItems.single.lineTotal, 25.0);

    await userService.saveAddress('u1', const Address(id: '', label: 'Home', line1: '1 Main St', line2: '', city: 'Cebu', state: 'CEB', postalCode: '6000', phone: '09170000000', isDefault: true));
    await userService.savePaymentMethod('u1', const PaymentPreference(id: '', type: 'Dummy Card', label: 'Test Card', last4: '4242', isDefault: true));

    final addresses = await userService.watchAddresses('u1').first;
    final payments = await userService.watchPaymentMethods('u1').first;
    expect(addresses.single.isDefault, true);
    expect(payments.single.last4, '4242');

    final orderId = await order.placeOrder(
      uid: 'u1',
      userName: user!.name,
      userEmail: user.email,
      items: cartItems,
      address: addresses.single,
      paymentMethod: 'Dummy Card (${payments.single.display})',
      clientOrderId: 'ord_test_1',
    );
    expect(orderId, 'ord_test_1');
    expect(order.lastPayload?['uid'], 'u1');
    expect((order.lastPayload?['items'] as List).single['productId'], 'p1');

    // Review validation path still enforced in service
    await productService.submitReview(productId: 'p1', userId: 'u1', userName: 'User One', rating: 5, comment: 'Nice!');
    final reviewDoc = await firestore.collection('products').doc('p1').collection('reviews').doc('u1').get();
    expect(reviewDoc.exists, true);
    expect(reviewDoc.data()?['rating'], 5);
  });
}
