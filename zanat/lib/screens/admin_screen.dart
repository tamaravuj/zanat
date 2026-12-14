import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/category_ui.dart';
import '../core/utils/formatters.dart';
import '../models/shop.dart';
import '../services/booking_store.dart';
import '../services/mock_data.dart';
import '../services/review_store.dart';
import '../widgets/review_card.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final Set<String> _inactiveShops = {};

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin panel'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Pregled'),
              Tab(text: 'Korisnici'),
              Tab(text: 'Radnje'),
              Tab(text: 'Kategorije'),
              Tab(text: 'Recenzije'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _overview(),
            _usersTab(),
            _shopsTab(),
            _categoriesTab(),
            _reviewsTab(),
          ],
        ),
      ),
    );
  }

  // PREGLED ADMIN PANELA

  Widget _overview() {
    final shops = MockData.shops;
    final rated = shops.where((s) => s.reviewCount > 0).toList();

    final avg = rated.isEmpty
        ? 0.0
        : rated.fold<double>(0, (s, e) => s + e.rating) / rated.length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .snapshots(),
              builder: (context, snapshot) {
                final broj = snapshot.data?.docs.length ?? 0;

                return _stat(Icons.people_outline, '$broj', 'Korisnika');
              },
            ),
            _stat(
              Icons.work_outline,
              '${shops.length - _inactiveShops.length}',
              'Aktivnih radnji',
            ),
            _stat(
              Icons.calendar_month_outlined,
              '${BookingStore.instance.all.length}',
              'Rezervacija',
            ),
            _stat(
              Icons.star_border,
              rated.isEmpty ? '–' : formatRating(avg),
              'Prosečna ocena',
            ),
          ],
        ),
      ],
    );
  }

  // STATISTIKA

  Widget _stat(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppColors.secondary),
          Text(
            value,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // KORISNICI - DIREKTNO IZ FIRESTORE BAZE

  Widget _usersTab() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Greška pri učitavanju korisnika: ${snapshot.error}'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data?.docs ?? [];

        if (users.isEmpty) {
          return const Center(
            child: Text('Trenutno nema registrovanih korisnika.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final doc = users[index];
            final data = doc.data();

            final ime = (data['fullName'] as String?) ?? 'Nepoznato ime';

            final email = (data['email'] as String?) ?? 'Nema email adrese';

            final telefon = (data['phone'] as String?) ?? '';

            final role = (data['role'] as String?) ?? 'user';

            String uloga;

            if (role == 'admin') {
              uloga = 'Administrator';
            } else if (role == 'owner') {
              uloga = 'Vlasnik';
            } else {
              uloga = 'Korisnik';
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE6EDF3),
                  child: Text(
                    initials(ime),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                title: Text(
                  ime,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    '$email\n$uloga${telefon.isNotEmpty ? ' · $telefon' : ''}',
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
                isThreeLine: true,
                trailing: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.secondary,
                ),
              ),
            );
          },
        );
      },
    );
  }

  // RADNJE

  Widget _shopsTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final s in MockData.shops)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: SwitchListTile(
              title: Text(
                s.name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${s.category.singular} · ${s.district}',
                style: const TextStyle(fontSize: 10),
              ),
              secondary: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  s.imageUrl,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 40,
                    height: 40,
                    color: AppColors.secondary,
                  ),
                ),
              ),
              activeColor: AppColors.secondary,
              value: !_inactiveShops.contains(s.id),
              onChanged: (v) => setState(() {
                v ? _inactiveShops.remove(s.id) : _inactiveShops.add(s.id);
              }),
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Isključen prekidač znači deaktivirana radnja.',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  // KATEGORIJE

  Widget _categoriesTab() {
    final total = MockData.shops.length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final c in ShopCategory.values)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: c.tileColor,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(c.icon, color: c.iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            c.label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${MockData.byCategory(c).length} radnji',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: total == 0
                              ? 0
                              : MockData.byCategory(c).length / total,
                          minHeight: 5,
                          color: AppColors.secondary,
                          backgroundColor: const Color(0xFFEDF0F2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // RECENZIJE

  Widget _reviewsTab() {
    return ListenableBuilder(
      listenable: ReviewStore.instance,
      builder: (context, _) {
        final reviews = ReviewStore.instance.all.reversed.toList();

        if (reviews.isEmpty) {
          return const Center(child: Text('Nema recenzija.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: reviews.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, i) {
            final r = reviews[i];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      MockData.shopById(r.shopId).name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => ReviewStore.instance.remove(r.id),
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppColors.error,
                      ),
                      label: const Text(
                        'Ukloni',
                        style: TextStyle(fontSize: 11, color: AppColors.error),
                      ),
                    ),
                  ],
                ),
                ReviewCard(review: r),
              ],
            );
          },
        );
      },
    );
  }
}
