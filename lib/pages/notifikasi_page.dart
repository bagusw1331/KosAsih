import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/notifikasi_model.dart';
import '../data/repositories/notifikasi_repository.dart';
import '../data/repositories/repository_exception.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../widgets/kosasih_header.dart';
import 'lapor_tamu_page.dart';
import 'papan_pengumuman_page.dart';
import 'rincian_tagihan_page.dart';
import 'riwayat_tiket_page.dart';

/// Riwayat notifikasi pengguna (penghuni maupun pemilik).
class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({super.key, this.isPenghuni});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/notifikasi';

  /// `null` = deteksi otomatis dari AuthBloc.
  final bool? isPenghuni;

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  final NotifikasiRepository _repository = NotifikasiRepository();

  List<NotifikasiModel> _items = const <NotifikasiModel>[];
  bool _loading = true;
  String? _error;
  bool _isPenghuni = true;

  @override
  void initState() {
    super.initState();
    _resolveRole();
    _muatNotifikasi();
  }

  void _resolveRole() {
    if (widget.isPenghuni != null) {
      _isPenghuni = widget.isPenghuni!;
      return;
    }
    try {
      final state = context.read<AuthBloc>().state;
      if (state is AuthSuccess) {
        _isPenghuni = state.user.role != 'pemilik';
      }
    } catch (_) {
      // Halaman tetap bisa dirender tanpa AuthBloc (mis. widget test).
    }
  }

  Future<void> _muatNotifikasi() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repository.fetchDaftarNotifikasi();
      if (!mounted) return;
      setState(() {
        _items = data;
        _loading = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat notifikasi: $e';
        _loading = false;
      });
    }
  }

  Future<void> _bukaNotifikasi(NotifikasiModel item) async {
    if (!item.sudahDibaca) {
      setState(() {
        _items = _items
            .map(
              (e) => e.idNotifikasi == item.idNotifikasi
                  ? NotifikasiModel(
                      idNotifikasi: e.idNotifikasi,
                      idUserTujuan: e.idUserTujuan,
                      judul: e.judul,
                      pesan: e.pesan,
                      tipe: e.tipe,
                      targetId: e.targetId,
                      sudahDibaca: true,
                      createdAt: e.createdAt,
                    )
                  : e,
            )
            .toList();
      });
      try {
        await _repository.tandaiSudahDibaca(item.idNotifikasi);
      } on RepositoryException {
        // Tandai baca gagal tidak menghalangi navigasi.
      }
    }
    if (!mounted) return;

    switch (item.tipe) {
      case 'pembayaran':
      case 'denda':
        Navigator.of(context).pushNamed(RincianTagihanPage.routeName);
        break;
      case 'komplain':
        Navigator.of(context).pushNamed(RiwayatTiketPage.routeName);
        break;
      case 'pengumuman':
        Navigator.of(context).pushNamed(PapanPengumumanPage.routeName);
        break;
      case 'tamu':
        Navigator.of(context).pushNamed(LaporTamuPage.routeName);
        break;
      default:
        break;
    }
  }

  IconData _ikon(String tipe) {
    switch (tipe) {
      case 'pembayaran':
        return Icons.payments_outlined;
      case 'komplain':
        return Icons.build_outlined;
      case 'pengumuman':
        return Icons.campaign_outlined;
      case 'denda':
        return Icons.warning_amber_outlined;
      case 'tamu':
        return Icons.person_add_alt_outlined;
      default:
        return Icons.notifications_none;
    }
  }

  String _waktu(DateTime? waktu) {
    if (waktu == null) return '';
    final selisih = DateTime.now().difference(waktu);
    if (selisih.inMinutes < 1) return 'Baru saja';
    if (selisih.inHours < 1) return '${selisih.inMinutes} menit lalu';
    if (selisih.inDays < 1) return '${selisih.inHours} jam lalu';
    if (selisih.inDays < 7) return '${selisih.inDays} hari lalu';
    return '${waktu.day}/${waktu.month}/${waktu.year}';
  }

  @override
  Widget build(BuildContext context) {
    final int belumDibaca = _items.where((e) => !e.sudahDibaca).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: KosAsihHeader(
        isPenghuni: _isPenghuni,
        badgeCount: belumDibaca,
        onNotificationTap: _muatNotifikasi,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Notifikasi',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  if (belumDibaca > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$belumDibaca baru',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.cloud_off, size: 40, color: Color(0xFF94A3B8)),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _muatNotifikasi,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada notifikasi.',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muatNotifikasi,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int index) {
          final item = _items[index];
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _bukaNotifikasi(item),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _ikon(item.tipe),
                        size: 20,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  item.judul,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: item.sudahDibaca
                                        ? FontWeight.w600
                                        : FontWeight.bold,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              if (!item.sudahDibaca)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(left: 6),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF1D4ED8),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.pesan,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _waktu(item.createdAt),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFF94A3B8),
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
        },
      ),
    );
  }
}
