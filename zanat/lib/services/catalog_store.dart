import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/day_schedule.dart';
import '../models/service_item.dart';
import '../models/shop.dart';
import 'review_store.dart';

/// Radnje, usluge i radno vreme iz Firestore-a (kolekcije shops i services).
/// Ocena, broj recenzija i najniža cena se računaju iz stvarnih podataka.
class CatalogStore extends ChangeNotifier {
  CatalogStore._() {
    // Kad se recenzije promene, preračunaj ocene radnji.
    ReviewStore.instance.addListener(_rebuild);
  }
  static final CatalogStore instance = CatalogStore._();

  // Rezerva da UI ne pukne ako radnja ne postoji.
  static const Shop _unknown = Shop(
    id: '',
    name: 'Nepoznata radnja',
    description: '',
    address: '',
    city: '',
    district: '',
    category: ShopCategory.krojac,
    ownerId: '',
    workingHours: '',
    imageUrl: '',
    priceFrom: 0,
  );

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  List<Shop> _raw = []; // onako kako su u bazi
  List<Shop> _shops = []; // sa izračunatim vrednostima
  List<ServiceItem> _services = [];
  final Map<String, List<DaySchedule>> _schedules = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _shopSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _serviceSub;

  List<Shop> get shops => List.unmodifiable(_shops);
  List<ServiceItem> get services => List.unmodifiable(_services);

  Shop _derive(Shop s) {
    final reviews = ReviewStore.instance.forShop(s.id);
    final count = reviews.length;
    final avg = count == 0
        ? 0.0
        : reviews.fold<int>(0, (sum, r) => sum + r.rating) / count;
    final prices = _services.where((x) => x.shopId == s.id).map((x) => x.price);
    return s.copyWith(
      rating: double.parse(avg.toStringAsFixed(1)),
      reviewCount: count,
      priceFrom: prices.isEmpty ? 0 : prices.reduce((a, b) => a < b ? a : b),
    );
  }

  void _rebuild() {
    _shops = _raw.map(_derive).toList();
    notifyListeners();
  }

  /// Resolvuje se kad stignu prvi podaci (da ekrani ne budu prazni).
  Future<void> start() async {
    await _shopSub?.cancel();
    await _serviceSub?.cancel();
    final shopsReady = Completer<void>();
    final servicesReady = Completer<void>();

    _shopSub = _db
        .collection('shops')
        .snapshots()
        .listen(
          (snap) {
            final shops = <Shop>[];
            final schedules = <String, List<DaySchedule>>{};
            for (final d in snap.docs) {
              try {
                final data = d.data();
                shops.add(Shop.fromMap(d.id, data));
                schedules[d.id] = DaySchedule.fromList(data['schedule']);
              } catch (e) {
                debugPrint('Preskačem lošu radnju ${d.id}: $e');
              }
            }
            _raw = shops;
            _schedules
              ..clear()
              ..addAll(schedules);
            _rebuild();
            if (!shopsReady.isCompleted) shopsReady.complete();
          },
          onError: (Object e) {
            debugPrint('shops listener: $e');
            if (!shopsReady.isCompleted) shopsReady.complete();
          },
        );

    _serviceSub = _db
        .collection('services')
        .snapshots()
        .listen(
          (snap) {
            final list = <ServiceItem>[];
            for (final d in snap.docs) {
              try {
                list.add(ServiceItem.fromMap(d.id, d.data()));
              } catch (e) {
                debugPrint('Preskačem lošu uslugu ${d.id}: $e');
              }
            }
            _services = list;
            _rebuild();
            if (!servicesReady.isCompleted) servicesReady.complete();
          },
          onError: (Object e) {
            debugPrint('services listener: $e');
            if (!servicesReady.isCompleted) servicesReady.complete();
          },
        );

    await Future.wait([shopsReady.future, servicesReady.future]);
  }

  Future<void> stop() async {
    await _shopSub?.cancel();
    await _serviceSub?.cancel();
    _shopSub = null;
    _serviceSub = null;
    _raw = [];
    _shops = [];
    _services = [];
    _schedules.clear();
    notifyListeners();
  }

  // ---------- čitanje ----------
  Shop? findShop(String id) {
    for (final s in _shops) {
      if (s.id == id) return s;
    }
    return null;
  }

  Shop shopById(String id) => findShop(id) ?? _unknown;

  List<Shop> byCategory(ShopCategory c) =>
      _shops.where((s) => s.category == c).toList();

  List<ServiceItem> servicesFor(String shopId) =>
      _services.where((s) => s.shopId == shopId).toList();

  /// Vraća živu listu (menja se u mestu, pa se snima sa saveSchedule).
  List<DaySchedule> scheduleFor(String shopId) =>
      _schedules.putIfAbsent(shopId, DaySchedule.defaults);

  /// Radno vreme u minutama, ili null ako radnja tog dana ne radi.
  (int, int)? hoursFor(String shopId, DateTime day) {
    final d = scheduleFor(shopId)[day.weekday - 1];
    return d.open ? (d.openMin, d.closeMin) : null;
  }

  // ---------- pisanje (koristi vlasnik) ----------
  void _run(Future<void> f) {
    f.catchError((Object e) {
      debugPrint('Firestore upis nije uspeo: $e');
    });
  }

  void updateShopInfo(
    String shopId, {
    required String name,
    required String description,
    required String address,
  }) {
    _run(
      _db.collection('shops').doc(shopId).update({
        'name': name,
        'description': description,
        'address': address,
      }),
    );
  }

  void saveSchedule(String shopId) {
    _run(
      _db.collection('shops').doc(shopId).update({
        'schedule': scheduleFor(shopId).map((d) => d.toMap()).toList(),
      }),
    );
  }

  String newServiceId() => _db.collection('services').doc().id;

  void saveService(ServiceItem s) =>
      _run(_db.collection('services').doc(s.id).set(s.toMap()));

  void deleteService(String id) =>
      _run(_db.collection('services').doc(id).delete());
}
