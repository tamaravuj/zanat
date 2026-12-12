import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/search_filters.dart';
import '../models/shop.dart';
import '../navigation/app_routes.dart';
import '../services/catalog_store.dart';
import '../services/user_store.dart';
import '../widgets/category_card.dart';
import '../widgets/rating_badge.dart';
import '../widgets/search_field.dart';
import '../widgets/section_title.dart';
import '../widgets/shop_card.dart';
import '../widgets/user_avatar.dart';

class HomeScreen extends StatelessWidget {
  /// Prebacuje tab u donjoj navigaciji (1 = Pretraga, 4 = Profil).
  final ValueChanged<int> onTabSelected;

  const HomeScreen({super.key, required this.onTabSelected});

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Dobro jutro,';
    if (hour < 18) return 'Dobar dan,';
    return 'Dobro veče,';
  }

  void _openShop(BuildContext context, Shop shop) =>
      Navigator.pushNamed(context, AppRoutes.shopDetails, arguments: shop);

  void _openResults(BuildContext context, SearchFilters filters) =>
      Navigator.pushNamed(context, AppRoutes.searchResults, arguments: filters);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            UserStore.instance,
            CatalogStore.instance,
          ]),
          builder: (context, _) {
            final shops = CatalogStore.instance.shops;

            // Preporučeno: ocena prilagođena broju recenzija.
            final recommended = const SearchFilters()
                .apply(shops)
                .take(3)
                .toList();

            // Istaknuto: najbolje ocenjena radnja koja ima recenzije.
            final rated = shops.where((s) => s.reviewCount > 0).toList()
              ..sort((a, b) {
                final c = b.rating.compareTo(a.rating);
                return c != 0 ? c : b.reviewCount.compareTo(a.reviewCount);
              });
            final featured = rated.isEmpty ? null : rated.first;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          UserStore.instance.firstName,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => onTabSelected(4),
                      child: UserAvatar(
                        name: UserStore.instance.fullName,
                        bytes: UserStore.instance.photoBytes,
                        radius: 23,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 21),
                SearchBarButton(
                  hint: 'Šta ti je potrebno?',
                  onTap: () => onTabSelected(1),
                ),
                SectionTitle(
                  title: 'Usluge',
                  action: 'Sve kategorije',
                  onAction: () =>
                      Navigator.pushNamed(context, AppRoutes.categories),
                ),
                Row(
                  children: [
                    for (final c in ShopCategory.values) ...[
                      if (c != ShopCategory.values.first)
                        const SizedBox(width: 9),
                      Expanded(
                        child: CategoryTile(
                          category: c,
                          count: CatalogStore.instance.byCategory(c).length,
                          onTap: () =>
                              _openResults(context, SearchFilters(category: c)),
                        ),
                      ),
                    ],
                  ],
                ),
                if (shops.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 32),
                    child: Center(
                      child: Text(
                        'Trenutno nema radnji.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else ...[
                  SectionTitle(
                    title: 'Preporučeno',
                    action: 'Pogledaj sve',
                    onAction: () =>
                        _openResults(context, const SearchFilters()),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < recommended.length; i++) ...[
                          if (i > 0) const SizedBox(width: 13),
                          SizedBox(
                            width: 270,
                            child: ShopCard(
                              shop: recommended[i],
                              onTap: () => _openShop(context, recommended[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (featured != null) ...[
                  const SectionTitle(title: 'Najbolje ocenjeno'),
                  _FeaturedShopBanner(
                    shop: featured,
                    onTap: () => _openShop(context, featured),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeaturedShopBanner extends StatelessWidget {
  final Shop shop;
  final VoidCallback onTap;

  const _FeaturedShopBanner({required this.shop, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 140,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                shop.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(color: AppColors.secondary),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xEB122235), Color(0x1A122235)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ISTAKNUTO',
                      style: TextStyle(
                        color: Color(0xFFE5BD92),
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${shop.category.singular} · ${shop.district}',
                      style: const TextStyle(
                        color: Color(0xFFD9E0E5),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DefaultTextStyle.merge(
                      style: const TextStyle(color: Colors.white),
                      child: RatingBadge(
                        value: shop.rating,
                        suffix:
                            '(${shop.reviewCount} ${pluralize(shop.reviewCount, 'recenzija', 'recenzije', 'recenzija')})',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
