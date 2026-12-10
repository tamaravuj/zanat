import 'package:flutter/foundation.dart';

import '../models/day_schedule.dart';
import '../models/service_item.dart';
import '../models/shop.dart';
import 'catalog_store.dart';
import 'user_store.dart';

// Da ekrani koji importuju samo owner_store i dalje vide DaySchedule.
export '../models/day_schedule.dart';

class OwnerStore extends ChangeNotifier {
  OwnerStore._() {
    CatalogStore.instance.addListener(notifyListeners);
    UserStore.instance.addListener(notifyListeners);
  }
  static final OwnerStore instance = OwnerStore._();

  /// ID radnje vlasnika (polje shopId u njegovom dokumentu u users).
  static String get ownerShopId => UserStore.instance.shopId ?? '';

  String get ownerName => UserStore.instance.firstName;

  Shop get _shop => CatalogStore.instance.shopById(ownerShopId);

  String get shopName => _shop.name;
  String get description => _shop.description;
  String get address => _shop.address;

  List<DaySchedule> get schedule =>
      CatalogStore.instance.scheduleFor(ownerShopId);

  List<ServiceItem> get services =>
      CatalogStore.instance.servicesFor(ownerShopId);

  List<ServiceItem> servicesFor(String shopId) =>
      CatalogStore.instance.servicesFor(shopId);

  (int, int)? hoursFor(String shopId, DateTime day) =>
      CatalogStore.instance.hoursFor(shopId, day);

  /// Poziva se posle izmene rasporeda (ekran menja objekte u mestu).
  void changed() {
    CatalogStore.instance.saveSchedule(ownerShopId);
    notifyListeners();
  }

  void updateInfo({
    required String name,
    required String description,
    required String address,
  }) {
    CatalogStore.instance.updateShopInfo(
      ownerShopId,
      name: name,
      description: description,
      address: address,
    );
  }

  void addService(String name, int price, int minutes) {
    CatalogStore.instance.saveService(
      ServiceItem(
        id: CatalogStore.instance.newServiceId(),
        shopId: ownerShopId,
        name: name,
        price: price,
        durationMinutes: minutes,
      ),
    );
  }

  void updateService(ServiceItem item) =>
      CatalogStore.instance.saveService(item);

  void removeService(String id) => CatalogStore.instance.deleteService(id);
}
