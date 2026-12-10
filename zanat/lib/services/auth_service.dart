import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;

  static Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Pravi nalog u Authentication i dokument u kolekciji users (ključ je uid).
  static Future<void> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(
          newUserDoc(uid: uid, fullName: fullName, email: email, phone: phone),
        );
  }

  static Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  static Future<void> signOut() => _auth.signOut();

  static Map<String, dynamic> newUserDoc({
    required String uid,
    required String fullName,
    required String email,
    String phone = '',
  }) => {
    'userId': uid,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'role': 'user',
    'favoriteShopIds': <String>[],
    'pushEnabled': true,
    'bookingReminders': true,
    'newsAndOffers': false,
    'createdAt': Timestamp.now(),
  };

  static String friendlyError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'E-mail adresa nije ispravna.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Pogrešan e-mail ili lozinka.';
        case 'user-disabled':
          return 'Ovaj nalog je onemogućen.';
        case 'email-already-in-use':
          return 'Nalog sa ovim e-mailom već postoji.';
        case 'weak-password':
          return 'Lozinka je preslaba.';
        case 'network-request-failed':
          return 'Nema internet konekcije.';
        case 'too-many-requests':
          return 'Previše pokušaja. Probaj ponovo kasnije.';
      }
      return e.message ?? 'Došlo je do greške.';
    }
    if (e is FirebaseException) return e.message ?? 'Greška u bazi podataka.';
    return e.toString();
  }
}
