import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/shop.dart';
import 'catalog_store.dart';

/// Omiljene radnje: lista ID-jeva u dokumentu korisnika (favoriteShopIds).
class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();
  static final FavoritesStore instance = FavoritesStore._();

  Set<String> _ids = {};

  bool isFavorite(String shopId) => _ids.contains(shopId);

  /// Zove ga UserStore kad stigne dokument korisnika.
  void setFromRemote(List<String> ids) {
    _ids = ids.toSet();
    notifyListeners();
  }

  void clear() {
    _ids = {};
    notifyListeners();
  }

  void toggle(String shopId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);
    if (_ids.contains(shopId)) {
      _ids.remove(shopId);
      ref
          .update({
            'favoriteShopIds': FieldValue.arrayRemove([shopId]),
          })
          .catchError((Object e) => debugPrint('$e'));
    } else {
      _ids.add(shopId);
      ref
          .update({
            'favoriteShopIds': FieldValue.arrayUnion([shopId]),
          })
          .catchError((Object e) => debugPrint('$e'));
    }
    notifyListeners();
  }

  List<Shop> get shops =>
      CatalogStore.instance.shops.where((s) => _ids.contains(s.id)).toList();
}
