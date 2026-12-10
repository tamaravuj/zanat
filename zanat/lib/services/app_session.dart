import 'booking_store.dart';
import 'catalog_store.dart';
import 'review_store.dart';
import 'seed_service.dart';
import 'user_store.dart';

class AppSession {
  AppSession._();

  static bool _started = false;

  static Future<void> start() async {
    if (_started) return;
    _started = true;
    await SeedService.ensureSeeded();
    await Future.wait([
      UserStore.instance.start(),
      CatalogStore.instance.start(),
      BookingStore.instance.start(),
      ReviewStore.instance.start(),
    ]).timeout(const Duration(seconds: 12), onTimeout: () => []);
  }

  /// Zovi PRE signOut-a, da listeneri ne dobiju "permission denied".
  static Future<void> stop() async {
    _started = false;
    await Future.wait([
      UserStore.instance.stop(),
      CatalogStore.instance.stop(),
      BookingStore.instance.stop(),
      ReviewStore.instance.stop(),
    ]);
  }
}
