import 'package:flutter/material.dart';
import 'package:zanat/models/shop.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/search_filters.dart';
import '../navigation/app_routes.dart';
import '../services/catalog_store.dart';
import '../widgets/shop_card.dart';
import 'shop_map_screen.dart';

class SearchResultsScreen extends StatelessWidget {
  final SearchFilters filters;
  const SearchResultsScreen({super.key, required this.filters});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CatalogStore.instance,
      builder: (context, _) {
        final results = filters.apply(
          CatalogStore.instance.shops,
          services: CatalogStore.instance.services,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(filters.category?.label ?? 'Rezultati pretrage'),
            actions: [
              if (results.any((s) => s.hasLocation))
                IconButton(
                  tooltip: 'Prikaži na mapi',
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.shopMap,
                    arguments: ShopMapArgs(results),
                  ),
                ),
            ],
          ),
          body: results.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 36,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Nema rezultata',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Probaj da promeniš ili ukloniš neke filtere.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        '${results.length} ${pluralize(results.length, 'rezultat', 'rezultata', 'rezultata')}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    for (final s in results) ...[
                      ShopCard(
                        shop: s,
                        horizontal: true,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.shopDetails,
                          arguments: s,
                        ),
                      ),
                      const SizedBox(height: 13),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
