import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/panduan_model.dart';
import '../data/models/pengaturan_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/billing_bloc/billing_bloc.dart';
import '../logic/billing_bloc/billing_event.dart';
import '../logic/billing_bloc/billing_state.dart';
import '../widgets/kosasih_bottom_nav.dart';
import '../widgets/kosasih_header.dart';
import 'lapor_tamu_page.dart';
import 'papan_pengumuman_page.dart';

/// Halaman Panduan & Tata Tertib Kos (dapat diakses penghuni dan pemilik).
class PanduanKosPage extends StatefulWidget {
  const PanduanKosPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/panduan-kos';

  @override
  State<PanduanKosPage> createState() => _PanduanKosPageState();
}

class _PanduanKosPageState extends State<PanduanKosPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
    final billingBloc = context.read<BillingBloc>();
    if (billingBloc.state is BillingInitial) {
      billingBloc.add(const BillingRequested());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _categoryIcon(String kategori) {
    final lower = kategori.toLowerCase();
    if (lower.contains('wifi') || lower.contains('jaringan')) {
      return Icons.wifi;
    }
    if (lower.contains('kebersihan') || lower.contains('sampah')) {
      return Icons.cleaning_services;
    }
    if (lower.contains('pembayaran')) {
      return Icons.account_balance_wallet;
    }
    return Icons.gavel;
  }

  Color _categoryBg(String kategori) {
    final lower = kategori.toLowerCase();
    if (lower.contains('wifi')) return const Color(0xFFDCFCE7);
    if (lower.contains('kebersihan')) return const Color(0xFFFEF3C7);
    return const Color(0xFFEEF4FF);
  }

  Color _categoryColor(String kategori) {
    final lower = kategori.toLowerCase();
    if (lower.contains('wifi')) return const Color(0xFF15803D);
    if (lower.contains('kebersihan')) return const Color(0xFFB45309);
    return const Color(0xFF1545C7);
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final billingState = context.watch<BillingBloc>().state;
    final bool isPemilik =
        authState is AuthSuccess && authState.user.isPemilik;

    final PengaturanModel pengaturan = billingState is BillingLoaded
        ? billingState.pengaturan
        : const PengaturanModel(
            idPengaturan: 1,
            namaKos: 'KosAsih Residence',
            namaPemilik: 'Bu Asih',
            emailPemilik: 'admin.buasih@kosasih.com',
            noWaPemilik: '+62 811-9234-8899',
            namaBank: 'Bank BCA',
            nomorRekening: '1234567890',
            atasNamaRekening: 'PT KosAsih Sejahtera Utama',
            nmidQris: 'ID10260639281928',
          );

    final List<PanduanModel> allGuides = billingState is BillingLoaded
        ? billingState.panduanList
        : const <PanduanModel>[];

    final categories = <String>[
      'Semua',
      ...{for (final g in allGuides) g.kategoriPanduan},
    ];

    final query = _searchController.text.trim().toLowerCase();
    final filtered = allGuides.where((g) {
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          g.kategoriPanduan == _selectedCategory;
      final matchesQuery =
          query.isEmpty ||
          g.judulPanduan.toLowerCase().contains(query) ||
          g.isiPanduan.toLowerCase().contains(query) ||
          g.kategoriPanduan.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: KosAsihHeader(
        isPenghuni: !isPemilik,
        onNotificationTap: isPemilik
            ? () => Navigator.of(context).pushNamed(
                PapanPengumumanPage.routeName,
              )
            : null,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Aturan & Panduan Kos',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  icon: const Icon(Icons.refresh, color: Color(0xFF1545C7)),
                  onPressed: () => context.read<BillingBloc>().add(
                    const BillingRequested(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Kartu Informasi Kos & Pembayaran Resmi
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2358E0), Color(0xFF1545C7)],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x331545C7),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          pengaturan.namaKos,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Tgl ${pengaturan.tglJatuhTempoBulanan} / Bln',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Pengelola: ${pengaturan.namaPemilik} (${pengaturan.noWaPemilik})',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rekening: ${pengaturan.namaBank} ${pengaturan.nomorRekening} a.n. ${pengaturan.atasNamaRekening}',
                    style: const TextStyle(fontSize: 12, color: Colors.white),
                  ),
                  if (pengaturan.nmidQris != null &&
                      pengaturan.nmidQris!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'NMID QRIS: ${pengaturan.nmidQris}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Kolom Cari
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari aturan, password WiFi, atau jadwal...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF9CA3AF),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF6B7280),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Filter Kategori
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final selected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF374151),
                      ),
                    ),
                    selected: selected,
                    selectedColor: const Color(0xFF1545C7),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? const Color(0xFF1545C7)
                          : const Color(0xFFE5E7EB),
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            if (billingState is BillingLoading && allGuides.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'Belum ada panduan yang sesuai dengan pencarian.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                  ),
                ),
              )
            else
              ...filtered.map(
                (guide) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _categoryBg(guide.kategoriPanduan),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _categoryIcon(guide.kategoriPanduan),
                          size: 20,
                          color: _categoryColor(guide.kategoriPanduan),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _categoryBg(guide.kategoriPanduan),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                guide.kategoriPanduan.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: _categoryColor(guide.kategoriPanduan),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              guide.judulPanduan,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              guide.isiPanduan,
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: Color(0xFF4B5563),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (!isPemilik) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context)
                      .pushNamed(LaporTamuPage.routeName),
                  icon: const Icon(Icons.badge_outlined, size: 18),
                  label: const Text(
                    'Buka Form Lapor Tamu / Izin',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEEF4FF),
                    foregroundColor: const Color(0xFF1545C7),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: isPemilik
          ? const PemilikBottomNav(currentIndex: 4)
          : const PenghuniBottomNav(currentIndex: 3),
    );
  }
}
