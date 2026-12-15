import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/formatters.dart';
import '../models/booking.dart';
import '../models/service_item.dart';
import '../models/shop.dart';
import 'catalog_store.dart';
import 'user_store.dart';

class TimeSlot {
  final DateTime time;
  final bool available;
  const TimeSlot(this.time, this.available);
}

/// Rezervacije iz kolekcije bookings (uživo).
class BookingStore extends ChangeNotifier {
  BookingStore._();
  static final BookingStore instance = BookingStore._();

  List<Booking> _bookings = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('bookings');

  Future<void> start() async {
    await _sub?.cancel();
    final ready = Completer<void>();
    _sub = _col.snapshots().listen(
      (snap) {
        final list = <Booking>[];
        for (final d in snap.docs) {
          try {
            list.add(Booking.fromMap(d.id, d.data()));
          } catch (e) {
            debugPrint('Preskačem loš termin ${d.id}: $e');
          }
        }
        _bookings = list;
        notifyListeners();
        if (!ready.isCompleted) ready.complete();
      },
      onError: (Object e) {
        debugPrint('bookings listener: $e');
        if (!ready.isCompleted) ready.complete();
      },
    );
    await ready.future;
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _bookings = [];
    notifyListeners();
  }

  List<Booking> get all => List.unmodifiable(_bookings);

  List<Booking> forUser(String uid) =>
      _bookings.where((b) => b.userId == uid).toList();

  List<Booking> forShop(String shopId) =>
      _bookings.where((b) => b.shopId == shopId).toList();

  Booking? byId(String id) {
    for (final b in _bookings) {
      if (b.id == id) return b;
    }
    return null;
  }

  String _code(DateTime dt, String id) =>
      'ZAN-${pad2(dt.year % 100)}${pad2(dt.month)}${pad2(dt.day)}-'
      '${id.substring(0, 4).toUpperCase()}';

  /// Pravi termin. Vraća se tek kad je upis u bazu potvrđen, jer server
  /// (createStripePayment) mora da vidi termin pre nego što se naplati.
  Future<Booking> create({
    required Shop shop,
    required ServiceItem service,
    required DateTime dateTime,
    String note = '',
    PaymentMethod paymentMethod = PaymentMethod.inStore,
  }) async {
    final ref = _col.doc(); // ID se dobija odmah, bez čekanja na mrežu
    final b = Booking(
      id: ref.id,
      userId: UserStore.uid,
      customerName: UserStore.instance.fullName,
      shopId: shop.id,
      shopName: shop.name,
      shopImageUrl: shop.imageUrl,
      shopAddress: shop.address,
      category: shop.category,
      serviceId: service.id,
      serviceName: service.name,
      dateTime: dateTime,
      durationMinutes: service.durationMinutes,
      price: service.price,
      note: note,
      code: _code(dateTime, ref.id),
      status: BookingStatus.upcoming,
      paymentMethod: paymentMethod,
      paymentStatus: PaymentStatus.unpaid,
    );
    _bookings.add(b);
    notifyListeners();
    try {
      await ref.set(b.toMap()).timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('Upis termina nije uspeo: $e');
      _bookings.removeWhere((x) => x.id == b.id);
      notifyListeners();
      rethrow;
    }
    return b;
  }

  /// Korisnik menja način plaćanja dok termin još nije plaćen.
  void setPaymentMethod(String id, PaymentMethod method) {
    final i = _bookings.indexWhere((b) => b.id == id);
    if (i == -1 || _bookings[i].isPaid) return;
    _bookings[i] = _bookings[i].copyWith(paymentMethod: method);
    notifyListeners();
    _col.doc(id).update({'paymentMethod': method.name}).catchError((Object e) {
      debugPrint('Promena načina plaćanja nije uspela: $e');
    });
  }

  /// Vlasnik radnje označava da je korisnik platio u radnji.
  void markPaidInStore(String id) {
    final i = _bookings.indexWhere((b) => b.id == id);
    if (i == -1 || !_bookings[i].canOwnerMarkPaid) return;
    final now = DateTime.now();
    _bookings[i] = _bookings[i].copyWith(
      paymentStatus: PaymentStatus.paid,
      paidAt: now,
    );
    notifyListeners();
    _col
        .doc(id)
        .update({
          'paymentStatus': PaymentStatus.paid.name,
          'paymentMethod': PaymentMethod.inStore.name,
          'paidAt': now.toIso8601String(),
        })
        .catchError((Object e) {
          debugPrint('Označavanje naplate nije uspelo: $e');
        });
  }

  void updateStatus(String id, BookingStatus status) {
    final i = _bookings.indexWhere((b) => b.id == id);
    if (i == -1) return;
    _bookings[i] = _bookings[i].copyWith(status: status);
    notifyListeners();
    _col.doc(id).update({'status': status.name}).catchError((Object e) {
      debugPrint('Promena statusa nije uspela: $e');
    });
  }

  bool isDayBookable(String shopId, DateTime day) =>
      CatalogStore.instance.hoursFor(shopId, day) != null;

  /// Termini na pola sata; zauzeti i prošli su označeni kao nedostupni.
  List<TimeSlot> slotsFor(Shop shop, ServiceItem service, DateTime day) {
    final hours = CatalogStore.instance.hoursFor(shop.id, day);
    if (hours == null) return [];
    final (open, close) = hours;
    final now = DateTime.now();
    final taken = _bookings
        .where(
          (b) =>
              b.shopId == shop.id && b.isActive && isSameDay(b.dateTime, day),
        )
        .toList();

    final slots = <TimeSlot>[];
    for (var m = open; m + service.durationMinutes <= close; m += 30) {
      final start = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
      final end = start.add(Duration(minutes: service.durationMinutes));
      final overlaps = taken.any(
        (b) => start.isBefore(b.endTime) && end.isAfter(b.dateTime),
      );
      slots.add(TimeSlot(start, !overlaps && start.isAfter(now)));
    }
    return slots;
  }
}
