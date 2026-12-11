import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import 'auth_service.dart';
import 'favorites_store.dart';

/// Podaci prijavljenog korisnika iz dokumenta users/{uid}.
class UserStore extends ChangeNotifier {
  UserStore._();
  static final UserStore instance = UserStore._();

  /// uid trenutno prijavljenog korisnika (prazan string ako niko nije prijavljen).
  static String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  String fullName = '';
  String email = '';
  String phone = '';
  UserRole role = UserRole.user;
  String? shopId; // postavlja se ručno u konzoli za vlasnike

  bool pushEnabled = true;
  bool bookingReminders = true;
  bool newsAndOffers = false;

  /// Profilna slika: base64 u dokumentu korisnika + dekodovani bajtovi (keš).
  String photoBase64 = '';
  Uint8List? photoBytes;

  bool get isOwner => role == UserRole.owner && (shopId ?? '').isNotEmpty;
  bool get isAdmin => role == UserRole.admin;

  String get firstName {
    final t = fullName.trim();
    return t.isEmpty ? '' : t.split(RegExp(r'\s+')).first;
  }

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;

  DocumentReference<Map<String, dynamic>>? get _ref {
    if (uid.isEmpty) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  Future<void> start() async {
    final user = FirebaseAuth.instance.currentUser;
    final ref = _ref;
    if (user == null || ref == null) return;

    await _sub?.cancel();
    final ready = Completer<void>();

    _sub = ref.snapshots().listen(
      (snap) async {
        if (!snap.exists) {
          // Nalog postoji, a dokument ne (npr. prekinuta registracija): napravi ga.
          try {
            await ref.set(
              AuthService.newUserDoc(
                uid: user.uid,
                fullName:
                    user.displayName ?? (user.email ?? '').split('@').first,
                email: user.email ?? '',
              ),
            );
          } catch (e) {
            debugPrint('Kreiranje korisničkog dokumenta nije uspelo: $e');
            if (!ready.isCompleted) ready.complete();
          }
          return;
        }
        _apply(user.uid, snap.data()!);
        if (!ready.isCompleted) ready.complete();
      },
      onError: (Object e) {
        debugPrint('user listener: $e');
        if (!ready.isCompleted) ready.complete();
      },
    );

    await ready.future;
  }

  void _apply(String id, Map<String, dynamic> map) {
    final u = AppUser.fromMap(id, map);
    fullName = u.fullName;
    email = u.email;
    phone = u.phone;
    role = u.role;
    shopId = map['shopId'] as String?;
    pushEnabled = map['pushEnabled'] ?? true;
    bookingReminders = map['bookingReminders'] ?? true;
    newsAndOffers = map['newsAndOffers'] ?? false;
    final photo = (map['photoBase64'] ?? '') as String;
    if (photo != photoBase64) {
      photoBase64 = photo;
      try {
        photoBytes = photo.isEmpty ? null : base64Decode(photo);
      } catch (_) {
        photoBytes = null;
      }
    }
    FavoritesStore.instance.setFromRemote(u.favoriteShopIds);
    notifyListeners();
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    fullName = '';
    email = '';
    phone = '';
    role = UserRole.user;
    shopId = null;
    pushEnabled = true;
    bookingReminders = true;
    newsAndOffers = false;
    photoBase64 = '';
    photoBytes = null;
    FavoritesStore.instance.clear();
    notifyListeners();
  }

  void _update(Map<String, dynamic> data) {
    _ref?.update(data).catchError((Object e) => debugPrint('$e'));
  }

  void updateProfile({required String fullName, required String phone}) {
    this.fullName = fullName;
    this.phone = phone;
    notifyListeners();
    _update({'fullName': fullName, 'phone': phone});
  }

  void setPush(bool v) {
    pushEnabled = v;
    notifyListeners();
    _update({'pushEnabled': v});
  }

  void setReminders(bool v) {
    bookingReminders = v;
    notifyListeners();
    _update({'bookingReminders': v});
  }

  void setNews(bool v) {
    newsAndOffers = v;
    notifyListeners();
    _update({'newsAndOffers': v});
  }

  /// Maksimalna veličina slike (Firestore dokument sme do 1 MB).
  static const int maxPhotoBytes = 600 * 1024;

  /// Čuva sliku u dokumentu korisnika. Vraća false ako je prevelika.
  bool setPhoto(Uint8List bytes) {
    if (bytes.length > maxPhotoBytes) return false;
    photoBytes = bytes;
    photoBase64 = base64Encode(bytes);
    notifyListeners();
    _update({'photoBase64': photoBase64});
    return true;
  }

  void removePhoto() {
    photoBytes = null;
    photoBase64 = '';
    notifyListeners();
    _update({'photoBase64': ''});
  }
}
