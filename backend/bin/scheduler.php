<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Database.php';

/**
 * Penjadwal harian KosAsih.
 *
 * Menjalankan dua tugas:
 * 1. Akumulasi denda keterlambatan untuk tagihan yang melewati jatuh tempo.
 * 2. Mencatat pengingat tagihan H-7, H-3, dan Hari-H ke tabel notifikasi.
 *
 * Denda dibekukan untuk tagihan berstatus "menunggu_verifikasi", "lunas",
 * "ditolak", atau yang dendanya sudah dibebaskan pemilik.
 *
 * Pemakaian:
 *   php backend/bin/scheduler.php
 *   php backend/bin/scheduler.php --date=2026-10-23   (simulasi tanggal)
 */

$options = getopt('', ['date::']);
$today = isset($options['date']) && $options['date'] !== false
    ? new DateTimeImmutable((string) $options['date'])
    : new DateTimeImmutable('today');
$today = $today->setTime(0, 0);

$pdo = Database::connection();
$pengaturan = $pdo->query('SELECT * FROM kostasih_md_pengaturan LIMIT 1')->fetch();
if (!$pengaturan) {
    fwrite(STDERR, "Pengaturan kos belum tersedia.\n");
    exit(1);
}

$tarif = (int) $pengaturan['tarif_denda_harian'];
$dendaAktif = (int) $pengaturan['denda_otomatis_aktif'] === 1;
$jadwalPengingat = [7, 3, 0];

$tagihan = $pdo->query(
    'SELECT p.id_pembayaran, p.id_user, p.tenggat_pembayaran, p.status_pembayaran,
            p.denda_pembayaran, p.hari_terlambat, p.denda_dibebaskan, k.nomor_kamar
     FROM kostasih_tr_pembayaran p
     JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar'
)->fetchAll();

$updateDenda = $pdo->prepare(
    'UPDATE kostasih_tr_pembayaran
     SET hari_terlambat = :hari, denda_pembayaran = :denda, status_pembayaran = :status
     WHERE id_pembayaran = :id'
);
$cekNotif = $pdo->prepare(
    'SELECT 1 FROM kostasih_tr_notifikasi
     WHERE id_user_tujuan = :uid AND tipe = "denda" AND target_id = :tid
       AND judul = :judul LIMIT 1'
);
$insNotif = $pdo->prepare(
    'INSERT INTO kostasih_tr_notifikasi (id_user_tujuan, judul, pesan, tipe, target_id)
     VALUES (:uid, :judul, :pesan, "denda", :tid)'
);

$ringkasan = ['tanggal' => $today->format('Y-m-d'), 'denda_diperbarui' => 0, 'pengingat' => 0, 'detail' => []];

foreach ($tagihan as $row) {
    $status = (string) $row['status_pembayaran'];
    $tenggat = new DateTimeImmutable((string) $row['tenggat_pembayaran']);
    // Positif = sudah melewati jatuh tempo; negatif = sisa hari menuju jatuh tempo.
    $selisih = (int) $tenggat->diff($today)->format('%r%a');

    // --- 1. Akumulasi denda -------------------------------------------------
    $dibekukan = in_array($status, ['lunas', 'menunggu_verifikasi', 'ditolak'], true)
        || (int) $row['denda_dibebaskan'] === 1;

    if (!$dibekukan && $dendaAktif) {
        $hariTerlambat = max(0, $selisih);
        $dendaBaru = $tarif * $hariTerlambat;
        $statusBaru = $hariTerlambat > 0 ? 'terlambat' : 'belum_bayar';

        if ((int) $row['hari_terlambat'] !== $hariTerlambat
            || (int) $row['denda_pembayaran'] !== $dendaBaru
            || $status !== $statusBaru) {
            $updateDenda->execute([
                'hari'   => $hariTerlambat,
                'denda'  => $dendaBaru,
                'status' => $statusBaru,
                'id'     => (int) $row['id_pembayaran'],
            ]);
            $ringkasan['denda_diperbarui']++;
            $ringkasan['detail'][] = [
                'id_pembayaran' => (int) $row['id_pembayaran'],
                'kamar'         => $row['nomor_kamar'],
                'hari_terlambat' => $hariTerlambat,
                'denda'         => $dendaBaru,
                'status'        => $statusBaru,
            ];
        }
    }

    // --- 2. Pengingat H-7 / H-3 / Hari-H -----------------------------------
    $sisaHari = -$selisih;
    if (in_array($status, ['belum_bayar', 'terlambat'], true) && in_array($sisaHari, $jadwalPengingat, true)) {
        $judul = $sisaHari === 0
            ? 'Tagihan Jatuh Tempo Hari Ini'
            : "Pengingat Tagihan H-{$sisaHari}";
        $cekNotif->execute([
            'uid'   => (int) $row['id_user'],
            'tid'   => (int) $row['id_pembayaran'],
            'judul' => $judul . ' - Kamar ' . $row['nomor_kamar'],
        ]);
        if (!$cekNotif->fetch()) {
            $insNotif->execute([
                'uid'   => (int) $row['id_user'],
                'judul' => $judul . ' - Kamar ' . $row['nomor_kamar'],
                'pesan' => 'Tagihan kamar ' . $row['nomor_kamar'] . ' jatuh tempo '
                    . $tenggat->format('d-m-Y') . '. Mohon segera lakukan pembayaran.',
                'tid'   => (int) $row['id_pembayaran'],
            ]);
            $ringkasan['pengingat']++;
        }
    }
}

echo json_encode($ringkasan, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT), PHP_EOL;
