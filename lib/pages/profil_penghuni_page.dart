import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/user_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_event.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../widgets/kosasih_bottom_nav.dart';
import '../widgets/kosasih_header.dart';
import 'login_page.dart';

/// Halaman Profil & Akun (Tab ke-5 pada Mode Penghuni).
class ProfilPenghuniPage extends StatefulWidget {
  const ProfilPenghuniPage({super.key});

  static const String routeName = '/profil-penghuni';

  @override
  State<ProfilPenghuniPage> createState() => _ProfilPenghuniPageState();
}

class _ProfilPenghuniPageState extends State<ProfilPenghuniPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _waCtrl;
  late final TextEditingController _pekerjaanCtrl;
  late final TextEditingController _kontakDaruratCtrl;

  bool _isEditing = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController();
    _waCtrl = TextEditingController();
    _pekerjaanCtrl = TextEditingController();
    _kontakDaruratCtrl = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _syncControllersFromState(context.read<AuthBloc>().state);
      _initialized = true;
    }
  }

  void _syncControllersFromState(AuthState state) {
    final user = state is AuthSuccess ? state.user : null;
    _namaCtrl.text = user?.namaUser ?? 'Bagus Wihandono';
    _waCtrl.text = user?.noWa ?? '0812-8821-9012';
    _pekerjaanCtrl.text = user?.pekerjaan ?? '';
    _kontakDaruratCtrl.text = user?.kontakDarurat ?? '';
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _waCtrl.dispose();
    _pekerjaanCtrl.dispose();
    _kontakDaruratCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PG';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _statusSewaLabel(String status) {
    switch (status) {
      case 'terlambat_bayar':
        return 'Terlambat Bayar';
      case 'sedang_mudik':
        return 'Sedang Mudik';
      case 'check_out':
        return 'Check Out';
      default:
        return 'Sewa Aktif';
    }
  }

  void _submitSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthProfileUpdateRequested(
        namaUser: _namaCtrl.text,
        noWa: _waCtrl.text,
        pekerjaan: _pekerjaanCtrl.text,
        kontakDarurat: _kontakDaruratCtrl.text,
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Sesi login penghuni akan diakhiri dan Anda akan kembali ke halaman masuk.',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              foregroundColor: Colors.white,
            ),
            child: const Text('Ya, Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
      Navigator.of(context).pushNamedAndRemoveUntil(
        LoginKosAsihPage.routeName,
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthSuccess && state.message != null) {
          setState(() => _isEditing = false);
          _syncControllersFromState(state);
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
      builder: (context, state) {
        final bool isLoading = state is AuthLoading;
        final UserModel? user =
            (state is AuthSuccess && !state.user.isPemilik) ? state.user : null;

        final String namaPenghuni =
            (user != null && user.namaUser.trim().isNotEmpty)
                ? user.namaUser.trim()
                : _namaCtrl.text;
        final String emailPenghuni =
            (user != null && user.email.trim().isNotEmpty)
                ? user.email.trim()
                : 'bagus@email.com';
        final String noWaPenghuni =
            (user != null && user.noWa.trim().isNotEmpty)
                ? user.noWa.trim()
                : _waCtrl.text;
        final String kodeKamar =
            (user?.kodeKamar != null && user!.kodeKamar!.trim().isNotEmpty)
                ? user.kodeKamar!.trim()
                : 'A-04';
        final int lantai = user?.lantai ?? 1;
        final String statusSewa =
            _statusSewaLabel(user?.statusSewa ?? 'sewa_aktif');
        final String pekerjaan =
            (user?.pekerjaan?.trim().isNotEmpty ?? false)
                ? user!.pekerjaan!.trim()
                : 'Belum diisi';
        final String kontakDarurat =
            (user?.kontakDarurat?.trim().isNotEmpty ?? false)
                ? user!.kontakDarurat!.trim()
                : 'Belum diisi';
        final String mulaiSewa =
            (user?.tglMulaiSewa?.trim().isNotEmpty ?? false)
                ? user!.tglMulaiSewa!.trim()
                : '10 Jan 2026';

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FB),
          appBar: const KosAsihHeader(isPenghuni: true),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Profil & Pengaturan Akun',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Kelola informasi biodata penghuni KosAsih Residence',
                    style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 16),

                  // Kartu Profil Penghuni (Gradien Biru seragam dengan Pemilik)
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
                                    _initials(namaPenghuni),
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
                                          namaPenghuni,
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
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: const Text(
                                          'Penghuni',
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
                                    'KosAsih Residence • Kamar $kodeKamar (Lt. $lantai)',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.email_outlined,
                                        size: 11,
                                        color: Colors.white70,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          emailPenghuni,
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
                            if (!_isEditing)
                              SizedBox(
                                height: 32,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    _syncControllersFromState(state);
                                    setState(() => _isEditing = true);
                                  },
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
                              Expanded(
                                child: Text(
                                  'Status Hunian: $statusSewa',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Text(
                                noWaPenghuni,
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
                  const SizedBox(height: 20),

                  if (!_isEditing) ...[
                    const Text(
                      'BIODATA & INFORMASI HUNIAN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildDetailCard(
                      icon: Icons.person_outline,
                      iconBg: const Color(0xFFDBEAFE),
                      iconColor: const Color(0xFF1545C7),
                      label: 'Nama Lengkap',
                      value: namaPenghuni,
                    ),
                    const SizedBox(height: 10),
                    _buildDetailCard(
                      icon: Icons.phone_android,
                      iconBg: const Color(0xFFDCFCE7),
                      iconColor: const Color(0xFF15803D),
                      label: 'Nomor WhatsApp Aktif',
                      value: noWaPenghuni,
                    ),
                    const SizedBox(height: 10),
                    _buildDetailCard(
                      icon: Icons.work_outline,
                      iconBg: const Color(0xFFEFF6FF),
                      iconColor: const Color(0xFF1545C7),
                      label: 'Pekerjaan / Status',
                      value: pekerjaan,
                    ),
                    const SizedBox(height: 10),
                    _buildDetailCard(
                      icon: Icons.contact_phone_outlined,
                      iconBg: const Color(0xFFFFEDD5),
                      iconColor: const Color(0xFFEA580C),
                      label: 'Kontak Darurat',
                      value: kontakDarurat,
                    ),
                    const SizedBox(height: 10),
                    _buildDetailCard(
                      icon: Icons.meeting_room_outlined,
                      iconBg: const Color(0xFFEFF6FF),
                      iconColor: const Color(0xFF1545C7),
                      label: 'Kamar & Mulai Sewa',
                      value: 'Kamar $kodeKamar (Lantai $lantai) • Sejak $mulaiSewa',
                    ),
                    const SizedBox(height: 24),

                    // Tombol Edit Profil Utama
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _syncControllersFromState(state);
                          setState(() => _isEditing = true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEEF4FF),
                          foregroundColor: const Color(0xFF1545C7),
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text(
                          'EDIT PROFIL',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Tombol Logout (Identik dengan Mode Pemilik)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _confirmLogout,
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
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Edit Biodata Penghuni',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _namaCtrl,
                              decoration: _inputDecoration(
                                label: 'Nama Lengkap',
                                icon: Icons.person_outline,
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Nama lengkap wajib diisi'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _waCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: _inputDecoration(
                                label: 'Nomor WhatsApp',
                                icon: Icons.phone_android,
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Nomor WhatsApp wajib diisi'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _pekerjaanCtrl,
                              decoration: _inputDecoration(
                                label: 'Pekerjaan / Status (Opsional)',
                                icon: Icons.work_outline,
                                hint: 'Contoh: Mahasiswa / Karyawan',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _kontakDaruratCtrl,
                              decoration: _inputDecoration(
                                label: 'Kontak Darurat (Opsional)',
                                icon: Icons.contact_phone_outlined,
                                hint: 'Contoh: Ortu: 0812-3456-7890',
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 46,
                                    child: OutlinedButton(
                                      onPressed: isLoading
                                          ? null
                                          : () => setState(
                                              () => _isEditing = false,
                                            ),
                                      style: OutlinedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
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
                                    height: 46,
                                    child: ElevatedButton(
                                      onPressed: isLoading ? null : _submitSave,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF1545C7,
                                        ),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: isLoading
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text(
                                              'SIMPAN PROFIL',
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
                ],
              ),
            ),
          ),
          bottomNavigationBar: const PenghuniBottomNav(currentIndex: 4),
        );
      },
    );
  }

  Widget _buildDetailCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 18),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}