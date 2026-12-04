import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/utils/formatters.dart';
import '../data/models/kamar_model.dart';
import '../data/models/komplain_model.dart';
import '../data/models/pembayaran_model.dart';
import '../data/models/pengaturan_model.dart';
import '../data/models/tamu_model.dart';
import '../data/models/user_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_event.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/billing_bloc/billing_bloc.dart';
import '../logic/billing_bloc/billing_event.dart';
import '../logic/billing_bloc/billing_state.dart';
import '../logic/payment_verify_bloc/payment_verify_bloc.dart';
import '../logic/payment_verify_bloc/payment_verify_event.dart';
import '../logic/payment_verify_bloc/payment_verify_state.dart';
import '../logic/room_tenant_bloc/room_tenant_bloc.dart';
import '../logic/room_tenant_bloc/room_tenant_event.dart';
import '../logic/room_tenant_bloc/room_tenant_state.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_bloc.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_event.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_state.dart';
import '../widgets/kosasih_bottom_nav.dart';
import '../widgets/kosasih_header.dart';
import 'aturan_denda_page.dart';
import 'data_penghuni_page.dart';
import 'kelola_kamar_page.dart';
import 'login_page.dart';
import 'panduan_kos_page.dart';

void main() => runApp(
  const MaterialApp(debugShowCheckedModeBanner: false, home: MenuKelolaPage()),
);

class MenuKelolaPage extends StatefulWidget {
  const MenuKelolaPage({super.key});

  /// Nama route, dipakai oleh `main.dart`.
  static const String routeName = '/menu-kelola';

  @override
  State<MenuKelolaPage> createState() => _MenuKelolaPageState();
}

class _MenuKelolaPageState extends State<MenuKelolaPage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  bool _isEditingProfile = false;

  @override
  void initState() {
    super.initState();
    final roomBloc = context.read<RoomTenantBloc>();
    if (roomBloc.state is RoomTenantInitial) {
      roomBloc.add(const RoomTenantRequested());
    }
    final billingBloc = context.read<BillingBloc>();
    if (billingBloc.state is BillingInitial) {
      billingBloc.add(const BillingRequested());
    }
    final payBloc = context.read<PaymentVerifyBloc>();
    if (payBloc.state is PaymentVerifyInitial) {
      payBloc.add(const PaymentVerificationRequested());
    }
    final ticketBloc = context.read<TicketFcmBloc>();
    if (ticketBloc.state is TicketFcmInitial) {
      ticketBloc.add(const TicketRequested());
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _waCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'BA';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _startEditProfile({
    required String currentName,
    required String currentWa,
  }) {
    _namaCtrl.text = currentName;
    _waCtrl.text = currentWa;
    setState(() => _isEditingProfile = true);
  }

  void _saveProfile(UserModel? user) {
    if (!(_profileFormKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthProfileUpdateRequested(
        namaUser: _namaCtrl.text.trim(),
        noWa: _waCtrl.text.trim(),
        pekerjaan: user?.pekerjaan ?? 'Pemilik Kos',
        kontakDarurat: user?.kontakDarurat ?? '',
      ),
    );
  }

  void _showInfoDialog({
    required String title,
    required List<String> lines,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: lines
              .map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(line, style: const TextStyle(fontSize: 13)),
                ),
              )
              .toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final roomState = context.watch<RoomTenantBloc>().state;
    final billingState = context.watch<BillingBloc>().state;
    final payState = context.watch<PaymentVerifyBloc>().state;
    final ticketState = context.watch<TicketFcmBloc>().state;

    final bool isAuthLoading = authState is AuthLoading;
    final user = (authState is AuthSuccess && authState.user.isPemilik)
        ? authState.user
        : null;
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

    final String namaPemilik =
        (user != null && user.namaUser.trim().isNotEmpty)
            ? user.namaUser.trim()
            : pengaturan.namaPemilik;
    final String emailPemilik =
        (user != null && user.email.trim().isNotEmpty)
            ? user.email.trim()
            : pengaturan.emailPemilik;
    final String noWaPemilik =
        (user != null && user.noWa.trim().isNotEmpty)
            ? user.noWa.trim()
            : pengaturan.noWaPemilik;

    final List<KamarModel> rooms =
        roomState is RoomTenantLoaded ? roomState.rooms : const <KamarModel>[];
    final List<UserModel> tenants = roomState is RoomTenantLoaded
        ? roomState.tenants
        : const <UserModel>[];
    final List<TamuModel> guests = roomState is RoomTenantLoaded
        ? roomState.guestReports
        : const <TamuModel>[];

    final int totalKamar = rooms.isNotEmpty ? rooms.length : 18;
    final int kamarTerisi = rooms.isNotEmpty
        ? rooms.where((r) => r.statusKamar == 'terisi').length
        : 16;
    final int kamarKosong = rooms.isNotEmpty
        ? rooms.where((r) => r.statusKamar == 'siap_huni').length
        : 2;
    final int penghuniAktif = tenants.isNotEmpty
        ? tenants.where((t) => t.statusSewa != 'check_out').length
        : 16;

    final List<PembayaranModel> payments = payState is PaymentVerifyLoaded
        ? payState.daftarPembayaran
        : const <PembayaranModel>[];
    final List<KomplainModel> complaints = ticketState is TicketFcmLoaded
        ? ticketState.daftarKomplain
        : const <KomplainModel>[];

    final int pendingVerifikasi = payments.isNotEmpty
        ? payments
              .where((p) => p.statusPembayaran == 'menunggu_verifikasi')
              .length
        : 2;
    final int komplainAktif = complaints.isNotEmpty
        ? complaints.where((c) => c.statusKomplain != 'selesai').length
        : 1;
    final int notifCount = pendingVerifikasi + komplainAktif;

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthSuccess && state.message != null) {
          if (_isEditingProfile) {
            setState(() => _isEditingProfile = false);
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              backgroundColor: const Color(0xFF15803D),
            ),
          );
        } else if (state is AuthFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFB91C1C),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: KosAsihHeader(
          isPenghuni: false,
          badgeCount: notifCount,
          onNotificationTap: () => _showInfoDialog(
            title: 'Ringkasan Notifikasi',
            lines: [
              '$pendingVerifikasi bukti pembayaran menunggu verifikasi.',
              '$komplainAktif komplain fasilitas masih aktif.',
              '${guests.length} laporan tamu & izin mudik tercatat.',
            ],
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Judul & Subjudul Halaman
                const Text(
                  'Menu Kelola & Pengaturan Kos',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Pusat kendali data master KosAsih Residence',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
                const SizedBox(height: 16),

                // Kartu Profil Pemilik (Gradien Biru)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2358E0), Color(0xFF1545C7)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x401545C7),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  _initials(namaPemilik),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1545C7),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF22C55E),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        namaPemilik,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0x33FFFFFF),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Pemilik',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${pengaturan.namaKos} • $totalKamar Kamar Total',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.badge,
                                      size: 11,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        emailPemilik,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (!_isEditingProfile)
                            SizedBox(
                              height: 32,
                              child: ElevatedButton.icon(
                                onPressed: () => _startEditProfile(
                                  currentName: namaPemilik,
                                  currentWa: noWaPemilik,
                                ),
                                icon: const Icon(Icons.edit, size: 12),
                                label: const Text(
                                  'Edit Profil',
                                  style: TextStyle(fontSize: 11),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0x22FFFFFF),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side: const BorderSide(
                                      color: Color(0x44FFFFFF),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x1FFFFFFF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'Status Server Master: Realtime Aktif',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Text(
                              noWaPemilik,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Form Edit Profil Pemilik (muncul saat tombol Edit Profil diklik)
                if (_isEditingProfile) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFC7D7F8)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0F000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _profileFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.manage_accounts_outlined,
                                size: 18,
                                color: Color(0xFF1545C7),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Edit Profil Pengelola Kos',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                              Text(
                                pengaturan.namaKos,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _namaCtrl,
                            decoration: InputDecoration(
                              labelText: 'Nama Pemilik / Pengelola',
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                size: 18,
                              ),
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Nama pemilik wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _waCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Nomor WhatsApp Aktif',
                              prefixIcon: const Icon(
                                Icons.phone_android,
                                size: 18,
                              ),
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Nomor WhatsApp wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 42,
                                  child: OutlinedButton(
                                    onPressed: isAuthLoading
                                        ? null
                                        : () => setState(
                                            () => _isEditingProfile = false,
                                          ),
                                    style: OutlinedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: const Text('Batal'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 42,
                                  child: ElevatedButton(
                                    onPressed: isAuthLoading
                                        ? null
                                        : () => _saveProfile(user),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF1545C7),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: isAuthLoading
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Simpan Perubahan',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Section Master Data & Pengoperasian Kos
                const Text(
                  'MASTER DATA & PENGOPERASIAN KOS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 10),

                // Item 1: Daftar & Kelola Kamar
                _buildMenuItem(
                  icon: Icons.single_bed,
                  iconBg: const Color(0xFFDBEAFE),
                  iconColor: const Color(0xFF1545C7),
                  title: 'Daftar & Kelola Kamar',
                  subtitle:
                      '$kamarTerisi Terisi • $kamarKosong Kosong • Atur harga & fasilitas',
                  badgeText: '$totalKamar Kamar >',
                  badgeColor: const Color(0xFFEFF6FF),
                  badgeTextColor: const Color(0xFF1545C7),
                  borderColor: const Color(0xFFC7D7F8),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(KelolaKamarPage.routeName),
                ),
                const SizedBox(height: 10),

                // Item 2: Data Penghuni & Pantauan Tamu
                _buildMenuItem(
                  icon: Icons.people_alt,
                  iconBg: const Color(0xFFDBEAFE),
                  iconColor: const Color(0xFF1545C7),
                  title: 'Data Penghuni & Pantauan Tamu',
                  subtitle: guests.isEmpty
                      ? 'Kelola penyewa aktif, izin mudik & tamu'
                      : '$penghuniAktif Penghuni • ${guests.length} laporan tamu & mudik',
                  badgeText: '$penghuniAktif Orang >',
                  badgeColor: const Color(0xFFEFF6FF),
                  badgeTextColor: const Color(0xFF1545C7),
                  borderColor: const Color(0xFFC7D7F8),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(DataPenghuniPage.routeName),
                ),
                const SizedBox(height: 10),

                // Item 3: Aturan & Tarif Denda Otomatis
                _buildMenuItem(
                  icon: Icons.event_repeat,
                  iconBg: const Color(0xFFFFEDD5),
                  iconColor: const Color(0xFFEA580C),
                  title: 'Aturan & Tarif Denda Otomatis',
                  subtitle:
                      '${AppFormatters.formatRupiah(pengaturan.tarifDendaHarian)}/hari • Jatuh tempo setiap tgl ${pengaturan.tglJatuhTempoBulanan}',
                  badgeText:
                      pengaturan.dendaOtomatisAktif ? 'Aktif >' : 'Nonaktif >',
                  badgeColor: pengaturan.dendaOtomatisAktif
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFF3F4F6),
                  badgeTextColor: pengaturan.dendaOtomatisAktif
                      ? const Color(0xFF15803D)
                      : const Color(0xFF4B5563),
                  borderColor: const Color(0xFFFED7AA),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AturanDendaPage.routeName),
                ),
                const SizedBox(height: 20),

                // Section Dokumen, Panduan & Log Operasional
                Row(
                  children: const [
                    Expanded(
                      child: Text(
                        'DOKUMEN, PANDUAN & LOG OPERASIONAL',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                    Text(
                      'Master Berkas',
                      style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Item 4: Rekening Bank & Stempel E-Kwitansi
                _buildSimpleMenuItem(
                  icon: Icons.account_balance_wallet,
                  iconBg: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF1545C7),
                  title: 'Rekening Bank & Stempel E-Kwitansi',
                  subtitle:
                      '${pengaturan.namaBank} ${pengaturan.nomorRekening} a.n. ${pengaturan.atasNamaRekening}',
                  onTap: () => _showInfoDialog(
                    title: 'Rekening & QRIS Kos',
                    lines: [
                      'Bank: ${pengaturan.namaBank}',
                      'Nomor Rekening: ${pengaturan.nomorRekening}',
                      'Atas Nama: ${pengaturan.atasNamaRekening}',
                      if (pengaturan.nmidQris != null)
                        'NMID QRIS: ${pengaturan.nmidQris}',
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Item 5: Master Tata Tertib & Panduan Lingkungan
                _buildSimpleMenuItem(
                  icon: Icons.menu_book,
                  iconBg: const Color(0xFFDCFCE7),
                  iconColor: const Color(0xFF15803D),
                  title: 'Master Tata Tertib & Panduan Lingkungan',
                  subtitle: 'Jam malam, WiFi, jadwal sampah & aturan tamu',
                  onTap: () =>
                      Navigator.of(context).pushNamed(PanduanKosPage.routeName),
                ),
                const SizedBox(height: 10),

                // Item 6: Riwayat Operasional & Log Lengkap
                _buildSimpleMenuItem(
                  icon: Icons.history_edu,
                  iconBg: const Color(0xFFEFF6FF),
                  iconColor: const Color(0xFF1545C7),
                  title: 'Riwayat Operasional & Log Lengkap',
                  subtitle: 'Ringkasan pembayaran, komplain & aktivitas kos',
                  onTap: () => _showInfoDialog(
                    title: 'Log Operasional Ringkas',
                    lines: [
                      'Total pembayaran tercatat: ${payments.length}',
                      'Menunggu verifikasi: $pendingVerifikasi',
                      'Komplain fasilitas aktif: $komplainAktif',
                      'Laporan tamu & izin mudik: ${guests.length}',
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Tombol Logout
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.read<AuthBloc>().add(const AuthLogoutRequested());
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        LoginKosAsihPage.routeName,
                        (_) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFEE2E2),
                      foregroundColor: const Color(0xFFB91C1C),
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text(
                      'LOGOUT',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Footer Aplikasi
                Center(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.verified,
                            size: 14,
                            color: Color(0xFF15803D),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'KosAsih Property Management v2.4.0',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Build ID: KS-2026-OCT • Enkripsi TLS 1.3 Terlindungi',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Bottom Navigation Bar Mode Pemilik
        bottomNavigationBar: PemilikBottomNav(
          currentIndex: 4,
          verifikasiBadge: pendingVerifikasi,
          komplainBadge: komplainAktif,
        ),
      ),
    );
  }

  // Helper Widget: Item Menu dengan Badge Tambahan
  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
    required Color badgeTextColor,
    required Color borderColor,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper Widget: Item Menu Sederhana dengan Panah Arrow
  Widget _buildSimpleMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: Color(0xFF9CA3AF),
              ),
            ],
          ),
        ),
      ),
    );
  }
}