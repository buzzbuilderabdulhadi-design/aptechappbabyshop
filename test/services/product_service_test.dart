import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:babyshophub/services/product_service.dart';

void main() {
  group('ProductService reviews', () {
    test('submitReview creates review doc and validates input', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('products').doc('p1').set({
        'name': 'Toy', 'brand': 'B', 'category': 'Toys', 'imageUrl': '', 'price': 10.0, 'stock': 5,
        'averageRating': 0.0, 'reviewCount': 0, 'sellerId': 's1', 'sellerName': 'Seller', 'featured': false, 'isPopular': false,
      });
      final service = ProductService(firestore: db);

      await service.submitReview(productId: 'p1', userId: 'u1', userName: 'Jane', rating: 5, comment: 'Great product');
      final review = await db.collection('products').doc('p1').collection('reviews').doc('u1').get();
      expect(review.exists, true);
      expect(review.data()?['rating'], 5);
      expect(review.data()?['userId'], 'u1');

      // update same review (no duplicate doc)
      await service.submitReview(productId: 'p1', userId: 'u1', userName: 'Jane', rating: 4, comment: 'Updated comment');
      final reviews = await db.collection('products').doc('p1').collection('reviews').get();
      expect(reviews.docs.length, 1);
      expect(reviews.docs.first.data()['rating'], 4);
    });

    test('submitReview rejects invalid rating/comment', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('products').doc('p1').set({'name': 'Toy', 'brand': 'B', 'category': 'Toys', 'imageUrl': '', 'price': 10.0, 'stock': 5, 'averageRating': 0.0, 'reviewCount': 0, 'sellerId': 's1', 'sellerName': 'Seller', 'featured': false, 'isPopular': false});
      final service = ProductService(firestore: db);

      await expectLater(
        service.submitReview(productId: 'p1', userId: 'u1', userName: 'Jane', rating: 0, comment: 'Bad'),
        throwsA(isA<Exception>()),
      );
      await expectLater(
        service.submitReview(productId: 'p1', userId: 'u1', userName: 'Jane', rating: 5, comment: 'Hi'),
        throwsA(isA<Exception>()),
      );
    });

    test('submitSellerRating requires existing seller and valid rating', () async {
      final db = FakeFirebaseFirestore();
      final service = ProductService(firestore: db);
      await expectLater(
        service.submitSellerRating(sellerId: 's1', userId: 'u1', userName: 'Jane', rating: 5, comment: 'Nice'),
        throwsA(isA<Exception>()),
      );

      await db.collection('sellers').doc('s1').set({'name': 'Seller', 'averageRating': 0.0, 'ratingCount': 0});
      await service.submitSellerRating(sellerId: 's1', userId: 'u1', userName: 'Jane', rating: 5, comment: 'Nice');
      final ratingDoc = await db.collection('sellers').doc('s1').collection('ratings').doc('u1').get();
      expect(ratingDoc.exists, true);
      expect(ratingDoc.data()?['rating'], 5);
    });
  });
}
