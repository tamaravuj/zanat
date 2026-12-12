import 'service_item.dart';
import 'shop.dart';

enum SortOption { recommended, topRated, mostReviewed, lowestPrice }

class SearchFilters {
  final String query;
  final ShopCategory? category;
  final int? maxPrice;
  final double minRating;
  final SortOption sort;

  const SearchFilters({
    this.query = '',
    this.category,
    this.maxPrice,
    this.minRating = 0,
    this.sort = SortOption.recommended,
  });

  /// Mala slova, bez kvačica: "Krojač" i "krojac" se poklapaju.
  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll('č', 'c')
      .replaceAll('ć', 'c')
      .replaceAll('š', 's')
      .replaceAll('ž', 'z')
      .replaceAll('đ', 'dj');

  /// Ocena prilagođena broju recenzija: radnja sa jednom ocenom 5 ne preteže
  /// radnju sa mnogo ocena 4,8. Radnje bez recenzija dobijaju neutralnu 3,5.
  static double _score(Shop s) =>
      (s.rating * s.reviewCount + 3.5 * 3) / (s.reviewCount + 3);

  List<Shop> apply(List<Shop> shops, {List<ServiceItem> services = const []}) {
    final q = _norm(query.trim());

    final result = shops.where((s) {
      if (category != null && s.category != category) return false;
      // radnje bez usluga (cena 0) ne prolaze filter cene
      if (maxPrice != null && (s.priceFrom == 0 || s.priceFrom > maxPrice!)) {
        return false;
      }
      if (s.rating < minRating) return false;
      if (q.isNotEmpty) {
        final serviceNames = services
            .where((x) => x.shopId == s.id)
            .map((x) => x.name)
            .join(' ');
        final haystack = _norm(
          '${s.name} ${s.address} ${s.district} ${s.city} '
          '${s.category.singular} ${s.category.label} $serviceNames',
        );
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    switch (sort) {
      case SortOption.recommended:
        result.sort((a, b) => _score(b).compareTo(_score(a)));
        break;
      case SortOption.topRated:
        result.sort((a, b) {
          final c = b.rating.compareTo(a.rating);
          return c != 0 ? c : b.reviewCount.compareTo(a.reviewCount);
        });
        break;
      case SortOption.mostReviewed:
        result.sort((a, b) {
          final c = b.reviewCount.compareTo(a.reviewCount);
          return c != 0 ? c : b.rating.compareTo(a.rating);
        });
        break;
      case SortOption.lowestPrice:
        result.sort((a, b) {
          // radnje bez usluga idu na kraj
          final pa = a.priceFrom == 0 ? 1 << 30 : a.priceFrom;
          final pb = b.priceFrom == 0 ? 1 << 30 : b.priceFrom;
          return pa.compareTo(pb);
        });
        break;
    }
    return result;
  }
}
