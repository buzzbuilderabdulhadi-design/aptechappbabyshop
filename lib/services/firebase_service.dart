import "dart:io";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:firebase_storage/firebase_storage.dart";

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  FirebaseAuth get auth => FirebaseAuth.instance;
  FirebaseFirestore get db => FirebaseFirestore.instance;
  FirebaseStorage get storage => FirebaseStorage.instance;

  // Collection helpers
  CollectionReference<Map<String, dynamic>> get users => db.collection("users");
  CollectionReference<Map<String, dynamic>> get products => db.collection("products");
  CollectionReference<Map<String, dynamic>> get categories => db.collection("categories");
  CollectionReference<Map<String, dynamic>> get orders => db.collection("orders");
  CollectionReference<Map<String, dynamic>> get sellers => db.collection("sellers");
  CollectionReference<Map<String, dynamic>> get supportRequests => db.collection("support_requests");

  CollectionReference<Map<String, dynamic>> userCart(String uid) =>
      users.doc(uid).collection("cartItems");
  CollectionReference<Map<String, dynamic>> userAddresses(String uid) =>
      users.doc(uid).collection("addresses");
  CollectionReference<Map<String, dynamic>> userPayments(String uid) =>
      users.doc(uid).collection("paymentMethods");

  Future<String> uploadProductImage(File file, String productId) async {
    final ref = storage.ref().child("product_images/$productId.jpg");
    await ref.putFile(file, SettableMetadata(contentType: "image/jpeg"));
    return ref.getDownloadURL();
  }
}
