import "package:cloud_firestore/cloud_firestore.dart";
import "../models/address.dart";
import "../models/payment_preference.dart";
import "../models/support_request.dart";

class UserService {
  final FirebaseFirestore _db;
  UserService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  // Addresses
  Stream<List<Address>> watchAddresses(String uid) {
    return _db.collection("users").doc(uid).collection("addresses").snapshots().map(
          (s) {
            final list = s.docs.map((d) => Address.fromMap(d.id, d.data())).toList();
            list.sort((a, b) => a.label.compareTo(b.label));
            return list;
          },
        );
  }

  Future<void> saveAddress(String uid, Address address) async {
    final col = _db.collection("users").doc(uid).collection("addresses");
    if (address.isDefault) {
      final existing = await col.where("isDefault", isEqualTo: true).get();
      for (final doc in existing.docs) {
        await doc.reference.update({"isDefault": false});
      }
    }
    if (address.id.isEmpty) {
      await col.add(address.toMap());
    } else {
      await col.doc(address.id).set(address.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deleteAddress(String uid, String addressId) async {
    await _db.collection("users").doc(uid).collection("addresses").doc(addressId).delete();
  }

  // Payment preferences (safe display info only)
  Stream<List<PaymentPreference>> watchPaymentMethods(String uid) {
    return _db.collection("users").doc(uid).collection("paymentMethods").snapshots().map(
          (s) {
            final list = s.docs.map((d) => PaymentPreference.fromMap(d.id, d.data())).toList();
            list.sort((a, b) => a.label.compareTo(b.label));
            return list;
          },
        );
  }

  Future<void> savePaymentMethod(String uid, PaymentPreference method) async {
    final col = _db.collection("users").doc(uid).collection("paymentMethods");
    if (method.isDefault) {
      final existing = await col.where("isDefault", isEqualTo: true).get();
      for (final doc in existing.docs) {
        await doc.reference.update({"isDefault": false});
      }
    }
    if (method.id.isEmpty) {
      await col.add(method.toMap());
    } else {
      await col.doc(method.id).set(method.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deletePaymentMethod(String uid, String id) async {
    await _db.collection("users").doc(uid).collection("paymentMethods").doc(id).delete();
  }

  // Support
  Future<void> submitSupportRequest({
    required String userId,
    required String userName,
    required String email,
    required String subject,
    required String message,
  }) async {
    await _db.collection("support_requests").add({
      "userId": userId,
      "userName": userName,
      "email": email,
      "subject": subject.trim(),
      "message": message.trim(),
      "status": "Open",
      "adminResponse": "",
      "createdAt": FieldValue.serverTimestamp(),
      "updatedAt": FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SupportRequest>> watchMySupportRequests(String uid) {
    return _db
        .collection("support_requests")
        .where("userId", isEqualTo: uid)
        .snapshots()
        .map((s) {
          final list = s.docs.map(SupportRequest.fromDoc).toList();
          list.sort((a, b) => (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970)));
          return list;
        });
  }
}
