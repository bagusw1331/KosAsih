import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models/komplain_model.dart';
import '../data/models/pengumuman_model.dart';
import '../logic/auth_bloc/auth_bloc.dart';
import '../logic/auth_bloc/auth_state.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_bloc.dart';
import '../logic/ticket_fcm_bloc/ticket_fcm_state.dart';
import '../pages/profil_penghuni_page.dart';

/// Header atas seragam untuk seluruh halaman Mode Pemilik dan Mode Penghuni.
///
/// Menjaga tinggi, ukuran logo, badge mode, ikon notifikasi, dan avatar
/// tetap identik saat berpindah antar menu/tab.
class KosAsihHeader extends StatelessWidget implements PreferredSizeWidget {
  const KosAsihHeader({
    super.key,
    required this.isPenghuni,
    this.badgeCount,
    this.onNotificationTap,
    this.showBackButton,
  });

  final bool isPenghuni;
  final int? badgeCount;
  final VoidCallback? onNotificationTap;
  final bool? showBackButton;

  static const double _height = 60;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  void _showPenghuniNotifications(
    BuildContext context,
    List<PengumumanModel> announcements,
    List<KomplainModel> complaints,
  ) {
    final activeUpdates = complaints
        .where(
          (c) =>
              c.statusKomplain != 'selesai' &&
              (c.catatanKomplain?.trim().isNotEmpty ?? false),
        )
        .take(2)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: Color(0xFF1545C7),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Informasi & Pengumuman Terbaru',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    Text(
                      '${announcements.length} Info',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1545C7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (announcements.isEmpty && activeUpdates.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'Belum ada informasi terbaru saat ini.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  )
                else ...[
                  ...announcements.take(3).map(
                    (a) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: a.pinPengumuman
                            ? const Color(0xFFFFEDD5)
                            : const Color(0xFFEEF4FF),
                        child: Icon(
                          a.pinPengumuman ? Icons.push_pin : Icons.campaign,
                          size: 16,
                          color: a.pinPengumuman
                              ? const Color(0xFFC2410C)
                              : const Color(0xFF1545C7),
                        ),
                      ),
                      title: Text(
                        a.judulPengumuman,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                      ),
                      subtitle: Text(
                        a.isiPengumuman,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                  ...activeUpdates.map(
                    (c) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFFDCFCE7),
                        child: Icon(
                          Icons.handyman,
                          size: 16,
                          color: Color(0xFF15803D),
                        ),
                      ),
                      title: Text(
                        'Update Aduan: ${c.judulKomplain}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111827),
                        ),
                      ),
                      subtitle: Text(
                        c.catatanKomplain ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      if (ModalRoute.of(context)?.settings.name !=
                          '/papan-pengumuman') {
                        Navigator.of(context).pushNamed(
                          '/papan-pengumuman',
                          arguments: 'penghuni',
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1545C7),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Lihat Semua Pengumuman',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool canPop = showBackButton ?? Navigator.of(context).canPop();

    List<PengumumanModel> announcements = const <PengumumanModel>[];
    List<KomplainModel> complaints = const <KomplainModel>[];
    try {
      final ticketState = context.watch<TicketFcmBloc>().state;
      if (ticketState is TicketFcmLoaded) {
        announcements = ticketState.daftarPengumuman;
        complaints = ticketState.daftarKomplain;
      }
    } catch (_) {
      // Aman jika widget dirender tanpa TicketFcmBloc di test terisolasi.
    }

    final int effectiveBadge =
        badgeCount ?? (isPenghuni ? announcements.length : 0);
    final VoidCallback? effectiveTap =
        onNotificationTap ??
        (isPenghuni
            ? () => _showPenghuniNotifications(
                context,
                announcements,
                complaints,
              )
            : null);

    return AppBar(
      toolbarHeight: _height,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: canPop,
      leading: canPop
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF111827)),
              onPressed: () => Navigator.of(context).pop(),
            )
          : null,
      titleSpacing: canPop ? 0 : 16,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF4FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.apartment,
              color: Color(0xFF1545C7),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'KosAsih',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isPenghuni
                  ? const Color(0xFFDBEAFE)
                  : const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isPenghuni ? 'Mode Penghuni' : 'Mode Pemilik',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isPenghuni
                    ? const Color(0xFF1D4ED8)
                    : const Color(0xFF15803D),
              ),
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          children: [
            IconButton(
              icon: const Icon(
                Icons.notifications_none,
                size: 24,
                color: Color(0xFF111827),
              ),
              onPressed: effectiveTap,
            ),
            if (effectiveBadge > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$effectiveBadge',
                    style: const TextStyle(
                      fontSize: 9,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16, left: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              if (isPenghuni) {
                if (ModalRoute.of(context)?.settings.name !=
                    ProfilPenghuniPage.routeName) {
                  Navigator.of(context).pushReplacement(
                    PageRouteBuilder<void>(
                      settings: const RouteSettings(
                        name: ProfilPenghuniPage.routeName,
                      ),
                      pageBuilder: (_, __, ___) => const ProfilPenghuniPage(),
                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                    ),
                  );
                }
              } else if (ModalRoute.of(context)?.settings.name !=
                  '/menu-kelola') {
                Navigator.of(context).pushNamed('/menu-kelola');
              }
            },
            child: Builder(
              builder: (context) {
                String? initials;
                try {
                  final authState = context.watch<AuthBloc>().state;
                  if (authState is AuthSuccess &&
                      authState.user.namaUser.trim().isNotEmpty) {
                    final parts = authState.user.namaUser
                        .trim()
                        .split(RegExp(r'\s+'))
                        .where((e) => e.isNotEmpty)
                        .toList();
                    initials = parts.length == 1
                        ? parts.first[0].toUpperCase()
                        : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
                  }
                } catch (_) {
                  // Aman jika widget dirender tanpa AuthBloc di test terisolasi.
                }

                return CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFF1545C7),
                  child: initials != null
                      ? Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.person, size: 18, color: Colors.white),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}