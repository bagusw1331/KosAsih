import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kostasih_mobile/data/models/user_model.dart';
import 'package:kostasih_mobile/data/repositories/pembayaran_repository.dart';
import 'package:kostasih_mobile/data/repositories/repository_exception.dart';
import 'package:kostasih_mobile/data/repositories/room_tenant_repository.dart';
import 'package:kostasih_mobile/data/services/session_storage_service.dart';
import 'package:kostasih_mobile/logic/auth_bloc/auth_bloc.dart';
import 'package:kostasih_mobile/logic/auth_bloc/auth_event.dart';
import 'package:kostasih_mobile/logic/billing_bloc/billing_bloc.dart';
import 'package:kostasih_mobile/logic/billing_bloc/billing_event.dart';
import 'package:kostasih_mobile/logic/payment_verify_bloc/payment_verify_bloc.dart';
import 'package:kostasih_mobile/logic/payment_verify_bloc/payment_verify_event.dart';
import 'package:kostasih_mobile/logic/room_tenant_bloc/room_tenant_bloc.dart';
import 'package:kostasih_mobile/logic/room_tenant_bloc/room_tenant_event.dart';
import 'package:kostasih_mobile/logic/ticket_fcm_bloc/ticket_fcm_bloc.dart';
import 'package:kostasih_mobile/logic/ticket_fcm_bloc/ticket_fcm_event.dart';
import 'package:kostasih_mobile/main.dart';
import 'package:kostasih_mobile/pages/aturan_denda_page.dart';
import 'package:kostasih_mobile/pages/beranda_penghuni_page.dart';
import 'package:kostasih_mobile/pages/komplain_fasilitas_page.dart';
import 'package:kostasih_mobile/pages/lapor_tamu_page.dart';
import 'package:kostasih_mobile/pages/menu_kelola_page.dart';
import 'package:kostasih_mobile/pages/panduan_kos_page.dart';
import 'package:kostasih_mobile/pages/papan_pengumuman_page.dart';
import 'package:kostasih_mobile/pages/pembayaran_qris_page.dart';
import 'package:kostasih_mobile/pages/pembayaran_transfer_page.dart';
import 'package:kostasih_mobile/pages/rincian_tagihan_page.dart';
import 'package:kostasih_mobile/pages/riwayat_tiket_page.dart';
import 'package:kostasih_mobile/pages/laporan_aduan_page.dart';
import 'package:kostasih_mobile/pages/notifikasi_page.dart';
import 'package:kostasih_mobile/pages/login_page_v2.dart';
import 'package:kostasih_mobile/pages/dashboard_pemilik_page.dart';
import 'package:kostasih_mobile/pages/data_penghuni_page.dart';
import 'package:kostasih_mobile/pages/kelola_kamar_page.dart';
import 'package:kostasih_mobile/pages/verifikasi_pembayaran_page.dart';

Widget _wrapWithBlocs(Widget child) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>(
        create: (_) => AuthBloc()..add(const AuthStarted()),
      ),
      BlocProvider<BillingBloc>(
        create: (_) => BillingBloc()..add(const BillingRequested()),
      ),
      BlocProvider<RoomTenantBloc>(
        create: (_) => RoomTenantBloc()..add(const RoomTenantRequested()),
      ),
      BlocProvider<PaymentVerifyBloc>(
        create: (_) =>
            PaymentVerifyBloc()..add(const PaymentVerificationRequested()),
      ),
      BlocProvider<TicketFcmBloc>(
        create: (_) => TicketFcmBloc()..add(const TicketRequested()),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

Future<void> _pumpWithBlocs(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(_wrapWithBlocs(child));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    await SessionStorageService.instance.clearSession();
  });

  tearDown(() async {
    await SessionStorageService.instance.clearSession();
  });

  testWidgets('menampilkan halaman utama KosAsih', (WidgetTester tester) async {
    await tester.pumpWidget(const KosAsihApp());

    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/home');
    await tester.pumpAndSettle();

    expect(find.text('KosAsih'), findsOneWidget);
    expect(find.text('Selamat datang di KosAsih'), findsOneWidget);
    expect(find.text('Data Kamar'), findsOneWidget);
    expect(find.text('Data Penghuni'), findsOneWidget);
    expect(find.text('Keuangan'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('halaman login bisa dibuka dan pindah ke register', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KosAsihApp());

    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator),
    );
    navigator.pushNamed('/login');
    await tester.pumpAndSettle();

    expect(find.text('MASUK'), findsOneWidget);
    expect(find.text('Daftar Sekarang'), findsOneWidget);

    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Akun Baru'), findsOneWidget);
    expect(find.text('Daftar Sebagai'), findsOneWidget);
  });

  testWidgets('login mengarah ke dashboard pemilik atau beranda penghuni', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KosAsihApp());
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/login');
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'admin.buasih@kosasih.com',
    );
    await tester.enterText(find.byType(TextField).last, 'password');
    await tester.tap(find.text('MASUK'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang, Bu Asih 👋'), findsOneWidget);
    expect(find.text('Tindakan Mendesak'), findsOneWidget);
  });

  testWidgets('beranda penghuni dan dashboard pemilik bisa dirender', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const BerandaKosAsihPage());
    expect(find.text('Halo, Bagus Wihandono 👋'), findsOneWidget);
    expect(find.text('Menu Utama Penghuni'), findsOneWidget);

    await _pumpWithBlocs(tester, const DashboardPemilikPage());
    expect(find.text('Selamat Datang, Bu Asih 👋'), findsOneWidget);
    expect(find.text('Tindakan Mendesak'), findsOneWidget);
  });

  testWidgets('data penghuni dan aturan denda bisa dirender', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const DataPenghuniPage());
    expect(find.text('Data Penghuni & Pantauan Tamu'), findsOneWidget);
    expect(find.text('Bagus Wihandono'), findsOneWidget);

    await _pumpWithBlocs(tester, const AturanDendaPage());
    expect(find.text('Aturan dan Tarif Denda'), findsOneWidget);
    expect(find.text('Dimas Anggara'), findsOneWidget);
  });

  testWidgets('menu kelola dan komplain fasilitas bisa dirender', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const MenuKelolaPage());
    expect(find.text('Menu Kelola & Pengaturan Kos'), findsOneWidget);
    expect(find.text('Daftar & Kelola Kamar'), findsOneWidget);

    await _pumpWithBlocs(tester, const KomplainFasilitasPage());
    expect(find.text('Komplain Fasilitas'), findsWidgets);
    expect(find.text('Laporan Kerusakan Masuk'), findsOneWidget);
  });

  testWidgets('papan pengumuman, laporan aduan, dan login v2 bisa dirender', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const PapanPengumumanPage());
    expect(find.text('Papan Pengumuman & Siaran Massal'), findsOneWidget);
    expect(find.text('Daftar Pengumuman Aktif'), findsOneWidget);

    await _pumpWithBlocs(tester, const LaporanAduanPage());
    expect(find.text('Laporan / Aduan'), findsOneWidget);
    expect(find.text('Buat Laporan Baru'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    expect(find.text('Masuk Sebagai'), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
  });

  testWidgets('tagihan, riwayat tiket, dan pembayaran bisa dirender', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const RincianTagihanPage());
    expect(find.text('Rincian Tagihan'), findsOneWidget);
    expect(find.text('Rp 1.290.000'), findsOneWidget);
    expect(find.text('Transfer Bank (BCA)'), findsOneWidget);

    await _pumpWithBlocs(tester, const RiwayatTiketPage());
    expect(find.text('Riwayat & Progres Tiket'), findsOneWidget);
    expect(find.text('AC Tidak Dingin & Menetes'), findsOneWidget);

    await _pumpWithBlocs(tester, const PembayaranTransferPage());
    expect(find.text('TOTAL YANG HARUS DITRANSFER'), findsOneWidget);
    expect(find.text('Transfer ke Rekening BCA'), findsOneWidget);

    await _pumpWithBlocs(tester, const PembayaranQrisPage());
    expect(find.text('PT KOSASIH SEJAHTERA UTAMA'), findsOneWidget);
    expect(find.text('Rp 1.200.000'), findsOneWidget);
  });

  testWidgets('verifikasi pembayaran dan kelola kamar bisa dirender', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const VerifikasiPembayaranPage());
    expect(find.text('Verifikasi Bukti Pembayaran'), findsOneWidget);
    expect(find.text('Bagus Wihandono'), findsOneWidget);
    expect(find.text('Raka Pratama'), findsOneWidget);

    await _pumpWithBlocs(tester, const KelolaKamarPage());
    expect(find.text('Daftar & Kelola Kamar'), findsOneWidget);
    expect(find.text('Kamar A-08'), findsOneWidget);
    expect(find.text('Kamar B-09'), findsOneWidget);
  });

  testWidgets('navbar bawah pemilik dan penghuni berpindah halaman', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KosAsihApp());
    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator),
    );

    navigator.pushReplacementNamed(DashboardPemilikPage.routeName);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Selamat Datang, Bu Asih 👋'), findsOneWidget);

    await tester.tap(find.text('Verifikasi'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi Bukti Pembayaran'), findsOneWidget);

    await tester.tap(find.text('Kelola'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Menu Kelola & Pengaturan Kos'), findsOneWidget);

    navigator.pushReplacementNamed(BerandaKosAsihPage.routeName);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Bagus Wihandono 👋'), findsOneWidget);

    await tester.tap(find.text('Tagihan'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Rincian Tagihan'), findsOneWidget);

    await tester.tap(find.text('Aduan'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Laporan / Aduan'), findsOneWidget);

    await tester.tap(find.text('Panduan'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Aturan & Panduan Kos'), findsOneWidget);
  });

  testWidgets('halaman panduan kos dan lapor tamu bisa dirender dan kirim', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const PanduanKosPage());
    expect(find.text('Aturan & Panduan Kos'), findsOneWidget);
    expect(find.text('Jam Malam & Keamanan Gerbang'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Akses WiFi KosAsih Lantai 1 & 2'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Akses WiFi KosAsih Lantai 1 & 2'), findsOneWidget);

    await _pumpWithBlocs(tester, const LaporTamuPage());
    expect(find.text('Lapor Tamu & Izin Mudik'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Budi Santoso');
    await tester.drag(find.byType(ListView), const Offset(0, -220));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Tamu: Budi Santoso'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tamu: Budi Santoso'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tamu: Rizky Ramadhan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tamu: Rizky Ramadhan'), findsOneWidget);
  });

  testWidgets('fitur lupa sandi dan pemulihan sesi tersimpan berfungsi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KosAsihApp());
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lupa Sandi?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Kata Sandi'), findsOneWidget);

    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogFields.at(0), 'bagus@email.com');
    await tester.enterText(dialogFields.at(1), '0812-8821-9012');
    await tester.enterText(dialogFields.at(2), 'passwordbaru123');

    await tester.tap(find.text('Reset Sandi'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(
      find.text('Kata sandi berhasil diperbarui. Silakan login kembali.'),
      findsOneWidget,
    );

    // Uji pemulihan sesi otomatis dari SessionStorageService
    await SessionStorageService.instance.saveSession(
      token: 'token_test_123',
      user: const UserModel(
        idUser: 1,
        namaUser: 'Bu Asih',
        email: 'admin.buasih@kosasih.com',
        noWa: '+62 811-9234-8899',
        role: 'pemilik',
      ),
    );

    await tester.pumpWidget(
      const KosAsihApp(key: ValueKey<String>('cold_restart_app')),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang, Bu Asih 👋'), findsOneWidget);
  });

  test(
    'upload bukti pembayaran mendukung upload berbasis bytes (Web)',
    () async {
      final repo = PembayaranRepository();
      final updated = await repo.uploadBuktiPembayaran(
        idPembayaran: 101,
        fileBytes: Uint8List.fromList([137, 80, 78, 71]),
        fileName: 'bukti_qris_web.png',
        metodePembayaran: 'QRIS',
      );
      expect(updated.buktiPembayaran, 'bukti_qris_web.png');
      expect(updated.statusPembayaran, 'menunggu_verifikasi');
    },
  );

  testWidgets(
    'lonceng notifikasi di beranda penghuni tetap menjaga Mode Penghuni',
    (WidgetTester tester) async {
      await tester.pumpWidget(const KosAsihApp());
      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator),
      );

      navigator.pushReplacementNamed(BerandaKosAsihPage.routeName);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.notifications_none));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Mode Penghuni'), findsOneWidget);
      expect(find.text('Mode Pemilik'), findsNothing);
      expect(find.text('Buat Baru'), findsNothing);
    },
  );

  testWidgets('halaman notifikasi menampilkan riwayat notifikasi', (
    WidgetTester tester,
  ) async {
    await _pumpWithBlocs(tester, const NotifikasiPage());

    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Pengingat Tagihan Oktober'), findsOneWidget);
    expect(find.text('Jadwal Teknisi AC'), findsOneWidget);
  });

  test('updateStatusTamu menolak status di luar daftar izin', () async {
    final repo = RoomTenantRepository();
    await expectLater(
      repo.updateStatusTamu(idTamu: 1, statusBaru: 'ngawur'),
      throwsA(isA<RepositoryException>()),
    );
  });
}
