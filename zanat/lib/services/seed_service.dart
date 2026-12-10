import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/booking.dart';
import '../models/day_schedule.dart';
import 'mock_data.dart';

class SeedService {
  SeedService._();

  static Future<void> ensureSeeded() async {
    try {
      final db = FirebaseFirestore.instance;
      final existing = await db.collection('shops').limit(1).get();
      if (existing.docs.isNotEmpty) return;

      final batch = db.batch();
      for (final s in MockData.seedShops) {
        batch.set(db.collection('shops').doc(s.id), {
          ...s.toMap(),
          'schedule': _schedule(s.id).map((d) => d.toMap()).toList(),
        });
      }
      for (final s in MockData.seedServices) {
        batch.set(db.collection('services').doc(s.id), s.toMap());
      }
      for (final r in MockData.seedReviews) {
        batch.set(db.collection('reviews').doc(r.id), {
          ...r.toMap(),
          'bookingId': '',
        });
      }
      for (final b in _demoBookings()) {
        batch.set(db.collection('bookings').doc(b.id), b.toMap());
      }
      await batch.commit();
      debugPrint('Demo podaci su ubačeni u Firestore.');
    } catch (e) {
      debugPrint('Seed preskočen: $e');
    }
  }

  static List<DaySchedule> _schedule(String shopId) {
    final days = DaySchedule.defaults();
    if (shopId == 's1') {
      for (var i = 0; i < 5; i++) {
        days[i].openMin = 9 * 60;
        days[i].closeMin = 19 * 60;
      }
      days[5].openMin = 10 * 60;
      days[5].closeMin = 15 * 60;
    }
    return days;
  }

  /// Termini drugih "klijenata" kod radnje s1, da vlasnik ima šta da vidi.
  static List<Booking> _demoBookings() {
    final shop = MockData.seedShops.firstWhere((s) => s.id == 's1');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime at(int dayOffset, int h, int m) =>
        today.add(Duration(days: dayOffset, hours: h, minutes: m));

    Booking mk(
      String id,
      String uid,
      String name,
      String serviceId,
      DateTime dt,
      BookingStatus status,
    ) {
      final svc = MockData.seedServices.firstWhere((s) => s.id == serviceId);
      return Booking(
        id: id,
        userId: uid,
        customerName: name,
        shopId: shop.id,
        shopName: shop.name,
        shopImageUrl: shop.imageUrl,
        shopAddress: shop.address,
        category: shop.category,
        serviceId: svc.id,
        serviceName: svc.name,
        dateTime: dt,
        durationMinutes: svc.durationMinutes,
        price: svc.price,
        code: 'ZAN-DEMO-${id.split('_').last}',
        status: status,
      );
    }

    return [
      mk(
        'seed_1',
        'u_jelena',
        'Jelena Marković',
        'sv1',
        at(0, 9, 0),
        BookingStatus.upcoming,
      ),
      mk(
        'seed_2',
        'u_nikola',
        'Nikola Savić',
        'sv3',
        at(0, 10, 30),
        BookingStatus.pending,
      ),
      mk(
        'seed_3',
        'u_ivana',
        'Ivana Ilić',
        'sv2',
        at(0, 13, 0),
        BookingStatus.upcoming,
      ),
      mk(
        'seed_4',
        'u_petar',
        'Petar Đorđević',
        'sv4',
        at(1, 11, 0),
        BookingStatus.pending,
      ),
      mk(
        'seed_5',
        'u_milica',
        'Milica Jovanović',
        'sv1',
        at(-2, 15, 0),
        BookingStatus.completed,
      ),
    ];
  }
}
