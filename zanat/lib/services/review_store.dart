import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/review.dart';

/// Recenzije iz kolekcije reviews (uživo). Pri dodavanju ažurira i ocenu radnje.
class ReviewStore extends ChangeNotifier {
  ReviewStore._();
  static final ReviewStore instance = ReviewStore._();

  List<Review> _reviews = [];
  final Set<String> _reviewedBookings = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<void> start() async {
    await _sub?.cancel();
    final ready = Completer<void>();
    _sub = _db
        .collection('reviews')
        .snapshots()
        .listen(
          (snap) {
            final list = <Review>[];
            final reviewed = <String>{};
            for (final d in snap.docs) {
              try {
                final data = d.data();
                list.add(Review.fromMap(d.id, data));
                final b = data['bookingId'];
                if (b is String && b.isNotEmpty) reviewed.add(b);
              } catch (e) {
                debugPrint('Preskačem lošu recenziju ${d.id}: $e');
              }
            }
            list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
            _reviews = list;
            _reviewedBookings
              ..clear()
              ..addAll(reviewed);
            notifyListeners();
            if (!ready.isCompleted) ready.complete();
          },
          onError: (Object e) {
            debugPrint('reviews listener: $e');
            if (!ready.isCompleted) ready.complete();
          },
        );
    await ready.future;
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _reviews = [];
    _reviewedBookings.clear();
    notifyListeners();
  }

  /// Od najstarije ka najnovijoj.
  List<Review> get all => List.unmodifiable(_reviews);

  List<Review> forShop(String shopId) =>
      _reviews.where((r) => r.shopId == shopId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Review> byUser(String uid) =>
      _reviews.where((r) => r.userId == uid).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  bool isBookingReviewed(String bookingId) =>
      _reviewedBookings.contains(bookingId);

  void add(Review review, {String? bookingId}) {
    _reviews.add(review);
    if (bookingId != null) _reviewedBookings.add(bookingId);
    notifyListeners();
    _push(review, bookingId).catchError((Object e) {
      debugPrint('Upis recenzije nije uspeo: $e');
    });
  }

  Future<void> _push(Review r, String? bookingId) async {
    final reviewRef = _db.collection('reviews').doc(r.id);
    final shopRef = _db.collection('shops').doc(r.shopId);
    // Transakcija: upis recenzije i preračun proseka radnje atomično.
    await _db.runTransaction((tx) async {
      final shopSnap = await tx.get(shopRef);
      tx.set(reviewRef, {...r.toMap(), 'bookingId': bookingId ?? ''});
      if (shopSnap.exists) {
        final data = shopSnap.data()!;
        final count = ((data['reviewCount'] ?? 0) as num).toInt();
        final rating = ((data['rating'] ?? 0) as num).toDouble();
        final newCount = count + 1;
        final newRating = (rating * count + r.rating) / newCount;
        tx.update(shopRef, {
          'reviewCount': newCount,
          'rating': double.parse(newRating.toStringAsFixed(1)),
        });
      }
    });
  }

  void remove(String id) {
    _reviews.removeWhere((r) => r.id == id);
    notifyListeners();
    _db.collection('reviews').doc(id).delete().catchError((Object e) {
      debugPrint('Brisanje recenzije nije uspelo: $e');
    });
  }
}
