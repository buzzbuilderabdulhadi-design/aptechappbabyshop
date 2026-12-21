import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "../core/utils.dart";
import "../models/app_user.dart";
import "firebase_service.dart";

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseService.instance.auth,
        _db = firestore ?? FirebaseService.instance.db;

  FirebaseAuth get auth => _auth;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<AppUser?> getCurrentAppUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return getUserById(user.uid);
  }

  Future<AppUser?> getUserById(String uid) async {
    final doc = await _db.collection("users").doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(doc.id, doc.data()!);
  }

  Stream<AppUser?> watchUser(String uid) {
    return _db.collection("users").doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AppUser.fromMap(doc.id, doc.data()!);
    });
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await cred.user?.updateDisplayName(name.trim());
      final appUser = AppUser(
        id: cred.user!.uid,
        name: name.trim(),
        email: email.trim(),
        role: "user",
        createdAt: DateTime.now(),
      );
      await _db.collection("users").doc(cred.user!.uid).set(appUser.toMap(), SetOptions(merge: true));
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyFirebaseError(e.code));
    }
  }

  Future<void> login({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      final user = _auth.currentUser;
      if (user != null) {
        final doc = await _db.collection("users").doc(user.uid).get();
        if (!doc.exists) {
          await _db.collection("users").doc(user.uid).set({
            "name": user.displayName ?? "BabyShopHub User",
            "email": user.email ?? email.trim(),
            "role": "user",
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
          });
        }
        final token = await user.getIdTokenResult();
        final claims = token.claims ?? {};
        final disabled = claims["disabled"] == true || (doc.data()?["disabled"] == true);
        if (disabled) {
          await _auth.signOut();
          throw Exception("This account has been disabled. Please contact support.");
        }
      }
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyFirebaseError(e.code));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyFirebaseError(e.code));
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> updateProfile({required String uid, required String name, String? phone}) async {
    await _db.collection("users").doc(uid).set({
      "name": name.trim(),
      "phone": phone?.trim(),
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final user = _auth.currentUser;
    if (user != null && user.uid == uid) {
      await user.updateDisplayName(name.trim());
    }
  }

  Future<bool> isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final token = await user.getIdTokenResult(true);
    final claims = token.claims ?? {};
    if (claims["admin"] == true) return true;
    // Fallback only for UI convenience when claims are not yet refreshed; rules require claims.
    final doc = await _db.collection("users").doc(user.uid).get();
    return doc.data()?["role"] == "admin";
  }
}
