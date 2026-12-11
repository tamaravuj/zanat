import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../models/shop.dart';
import '../navigation/app_routes.dart';
import '../widgets/primary_button.dart';
import '../widgets/rating_badge.dart';
import '../widgets/shop_map_preview.dart';

/// Argumenti rute: radnje koje se prikazuju i (opciono) izabrana radnja.
class ShopMapArgs {
  final List<Shop> shops;
  final String? focusId;
  const ShopMapArgs(this.shops, {this.focusId});
}

class ShopMapScreen extends StatefulWidget {
  final ShopMapArgs args;
  const ShopMapScreen({super.key, required this.args});

  @override
  State<ShopMapScreen> createState() => _ShopMapScreenState();
}

class _ShopMapScreenState extends State<ShopMapScreen> {
  late final List<Shop> _shops;
  Shop? _selected;

  @override
  void initState() {
    super.initState();
    _shops = widget.args.shops.where((s) => s.hasLocation).toList();
    final focus = widget.args.focusId;
    if (focus != null) {
      for (final s in _shops) {
        if (s.id == focus) _selected = s;
      }
    }
    _selected ??= _shops.length == 1 ? _shops.first : null;
  }

  LatLng _point(Shop s) => LatLng(s.latitude!, s.longitude!);

  MapOptions _options() {
    if (_selected != null) {
      return MapOptions(initialCenter: _point(_selected!), initialZoom: 16);
    }
    if (_shops.length > 1) {
      return MapOptions(
        initialCameraFit: CameraFit.coordinates(
          coordinates: _shops.map(_point).toList(),
          padding: const EdgeInsets.all(60),
          maxZoom: 16,
        ),
      );
    }
    return const MapOptions(
      initialCenter: LatLng(44.8125, 20.4612), // centar Beograda
      initialZoom: 12,
    );
  }

  Future<void> _openDirections(Shop s) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${s.latitude},${s.longitude}',
    );
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nije moguće otvoriti navigaciju.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_shops.length == 1 ? _shops.first.name : 'Mapa radnji'),
      ),
      body: _shops.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Za ove radnje lokacija nije dostupna.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          : Stack(
              children: [
                FlutterMap(
                  options: _options(),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.zanat',
                    ),
                    MarkerLayer(
                      markers: [
                        for (final s in _shops)
                          Marker(
                            point: _point(s),
                            width: 44,
                            height: 44,
                            child: GestureDetector(
                              onTap: () => setState(() => _selected = s),
                              child: ShopMarker(
                                selected: _selected?.id == s.id,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
                if (_selected != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: _SelectedCard(
                      shop: _selected!,
                      onDetails: () => Navigator.pushNamed(
                        context,
                        AppRoutes.shopDetails,
                        arguments: _selected,
                      ),
                      onDirections: () => _openDirections(_selected!),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SelectedCard extends StatelessWidget {
  final Shop shop;
  final VoidCallback onDetails;
  final VoidCallback onDirections;
  const _SelectedCard({
    required this.shop,
    required this.onDetails,
    required this.onDirections,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              shop.category.singular.toUpperCase(),
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w700,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              shop.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                RatingBadge(value: shop.rating),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    shop.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: 'Detalji',
                    variant: AppButtonVariant.secondary,
                    onPressed: onDetails,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    label: 'Navigacija',
                    icon: Icons.directions,
                    onPressed: onDirections,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
