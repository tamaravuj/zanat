import 'dart:async';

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
}
