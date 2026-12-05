<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Database.php';
require_once __DIR__ . '/../src/JwtAuth.php';

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function respond(int $status, array $payload): never
{
    http_response_code($status);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function jsonBody(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return $_POST;
    }
    $decoded = json_decode($raw, true);
    return is_array($decoded) ? $decoded : $_POST;
}

/** Format angka menjadi teks Rupiah. */
function formatRupiahText(int $amount): string
{
    return 'Rp ' . number_format($amount, 0, ',', '.');
}

/** Tulis e-kuitansi PDF minimal (Helvetica, satu halaman) ke $filePath. */
function writeKuitansiPdf(string $filePath, array $lines): void
{
    $content = "BT\n/F2 14 Tf\n50 780 Td\n18 TL\n";
    foreach ($lines as $i => $line) {
        $esc = str_replace(['\\', '(', ')'], ['\\\\', '\\(', '\\)'], (string) $line);
        if ($i === 0) {
            $content .= "({$esc}) Tj\nT*\n";
            continue;
        }
        if ($i === 1) {
            $content .= "/F1 11 Tf\n";
        }
        $content .= "({$esc}) Tj\nT*\n";
    }
    $content .= "ET\n";

    $objects = [
        '<< /Type /Catalog /Pages 2 0 R >>',
        '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 5 0 R /F2 6 0 R >> >> /Contents 4 0 R >>',
        "<< /Length " . strlen($content) . " >>\nstream\n" . $content . "endstream",
        '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
        '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>',
    ];

    $pdf = "%PDF-1.4\n";
    $offsets = [];
    foreach ($objects as $i => $obj) {
        $offsets[$i + 1] = strlen($pdf);
        $pdf .= ($i + 1) . " 0 obj\n" . $obj . "\nendobj\n";
    }
    $xrefPos = strlen($pdf);
    $pdf .= "xref\n0 " . (count($objects) + 1) . "\n0000000000 65535 f \n";
    foreach ($offsets as $off) {
        $pdf .= sprintf("%010d 00000 n \n", $off);
    }
    $pdf .= "trailer\n<< /Size " . (count($objects) + 1) . " /Root 1 0 R >>\nstartxref\n{$xrefPos}\n%%EOF\n";

    $dir = dirname($filePath);
    if (!is_dir($dir)) {
        mkdir($dir, 0775, true);
    }
    file_put_contents($filePath, $pdf);
}

function saveUpload(string $field, string $subDir, array $allowedExt): ?string
{
    if (!isset($_FILES[$field]) || !is_array($_FILES[$field])) {
        return null;
    }
    $file = $_FILES[$field];
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
        return null;
    }
    $ext = strtolower(pathinfo((string) $file['name'], PATHINFO_EXTENSION));
    if (!in_array($ext, $allowedExt, true)) {
        respond(422, ['message' => 'Format file tidak didukung.']);
    }
    if ((int) $file['size'] > 5 * 1024 * 1024) {
        respond(422, ['message' => 'Ukuran file melebihi batas 5 MB.']);
    }

    $targetDir = dirname(__DIR__) . '/storage/uploads/' . $subDir;
    if (!is_dir($targetDir)) {
        mkdir($targetDir, 0775, true);
    }
    $safeName = $subDir . '_' . time() . '_' . bin2hex(random_bytes(4)) . '.' . $ext;
    $dest = $targetDir . '/' . $safeName;
    if (!move_uploaded_file((string) $file['tmp_name'], $dest)) {
        respond(500, ['message' => 'Gagal menyimpan file unggahan.']);
    }
    return $safeName;
}

$method = $_SERVER['REQUEST_METHOD'];
$uriPath = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$scriptDir = rtrim(dirname($_SERVER['SCRIPT_NAME'] ?? ''), '/\\');
if ($scriptDir !== '' && $scriptDir !== '/' && str_starts_with($uriPath, $scriptDir)) {
    $uriPath = substr($uriPath, strlen($scriptDir));
}
$path = '/' . trim($uriPath, '/');

/**
 * Mengembalikan claims JWT dari header Authorization, atau HTTP 401 bila
 * token tidak ada / tidak valid / kedaluwarsa.
 */
function authClaims(): array
{
    $token = JwtAuth::bearerToken();
    $claims = $token !== null ? JwtAuth::decode($token) : null;
    if ($claims === null) {
        respond(401, ['message' => 'Token tidak valid atau kedaluwarsa.']);
    }
    return $claims;
}

/** Menolak permintaan bila peran peminta bukan $role (HTTP 403). */
function requireRole(array $claims, string $role): void
{
    if (($claims['role'] ?? '') !== $role) {
        respond(403, ['message' => 'Akses ditolak untuk peran Anda.']);
    }
}

/** true bila peminta adalah pemilik kos. */
function isPemilik(array $claims): bool
{
    return ($claims['role'] ?? '') === 'pemilik';
}

/** true bila peminta adalah penghuni kos. */
function isPenghuni(array $claims): bool
{
    return ($claims['role'] ?? '') === 'penghuni';
}

try {
    $pdo = Database::connection();

    // --------------------------------------------------------------------
    // Gate autentikasi: seluruh endpoint di luar daftar terbuka wajib
    // menyertakan token JWT yang valid (SK-04 / SK-05).
    // --------------------------------------------------------------------
    $openPaths = [
        'GET /',
        'GET /api/health',
        'POST /api/auth/login',
        'POST /api/auth/register',
        'POST /api/auth/reset-password',
    ];
    $claims = null;
    if (!in_array("{$method} {$path}", $openPaths, true)) {
        $claims = authClaims();
    }

    // --------------------------------------------------------------------
    // Health Check
    // ------------------------------------------------------------------------
    if ($method === 'GET' && ($path === '/api/health' || $path === '/')) {
        $pdo->query('SELECT 1');
        respond(200, ['status' => 'ok', 'database' => 'kosasih']);
    }

    // ------------------------------------------------------------------------
    // Auth: Login, Register, Me
    // ------------------------------------------------------------------------
    if ($method === 'POST' && $path === '/api/auth/login') {
        $body = jsonBody();
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $password = (string) ($body['password'] ?? '');
        $fcmToken = isset($body['fcm_token']) ? trim((string) $body['fcm_token']) : null;

        if ($email === '' || $password === '') {
            respond(422, ['message' => 'Email dan kata sandi wajib diisi.']);
        }

        $stmt = $pdo->prepare(
            'SELECT u.*, h.id_kamar, k.nomor_kamar, k.lantai, h.tgl_mulai_sewa, h.tgl_selesai_sewa, h.status_sewa
             FROM kostasih_md_user u
             LEFT JOIN kostasih_tr_hunian h ON h.id_user = u.id_user AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_kamar k ON k.id_kamar = h.id_kamar
             WHERE LOWER(u.email) = :email
             ORDER BY h.id_hunian DESC
             LIMIT 1'
        );
        $stmt->execute(['email' => $email]);
        $user = $stmt->fetch();

        if (!$user || !password_verify($password, (string) $user['password_hash'])) {
            respond(401, ['message' => 'Email atau kata sandi salah.']);
        }

        if ($fcmToken !== null && $fcmToken !== '') {
            $upd = $pdo->prepare('UPDATE kostasih_md_user SET fcm_token = :token WHERE id_user = :id');
            $upd->execute(['token' => $fcmToken, 'id' => $user['id_user']]);
            $user['fcm_token'] = $fcmToken;
        }

        unset($user['password_hash']);
        $token = JwtAuth::encode([
            'sub'  => (int) $user['id_user'],
            'role' => $user['role'],
        ]);

        respond(200, ['token' => $token, 'user' => $user]);
    }

    if ($method === 'POST' && $path === '/api/auth/register') {
        $body = jsonBody();
        $nama = trim((string) ($body['nama_user'] ?? $body['nama'] ?? ''));
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $noWa = trim((string) ($body['no_wa'] ?? ''));
        $password = (string) ($body['password'] ?? '');
        $role = ($body['role'] ?? 'penghuni') === 'pemilik' ? 'pemilik' : 'penghuni';
        $kodeKamar = trim((string) ($body['kode_kamar'] ?? ''));

        if ($nama === '' || $email === '' || $password === '') {
            respond(422, ['message' => 'Nama, email, dan kata sandi wajib diisi.']);
        }
        if (strlen($password) < 8) {
            respond(422, ['message' => 'Kata sandi minimal 8 karakter.']);
        }

        $check = $pdo->prepare('SELECT id_user FROM kostasih_md_user WHERE LOWER(email) = :email');
        $check->execute(['email' => $email]);
        if ($check->fetch()) {
            respond(409, ['message' => 'Email sudah terdaftar.']);
        }

        $hash = password_hash($password, PASSWORD_BCRYPT);
        $ins = $pdo->prepare(
            'INSERT INTO kostasih_md_user (nama_user, email, password_hash, no_wa, role, status_akun)
             VALUES (:nama, :email, :hash, :wa, :role, "aktif")'
        );
        $ins->execute([
            'nama'  => $nama,
            'email' => $email,
            'hash'  => $hash,
            'wa'    => $noWa !== '' ? $noWa : '-',
            'role'  => $role,
        ]);
        $userId = (int) $pdo->lastInsertId();

        if ($role === 'penghuni' && $kodeKamar !== '') {
            $roomStmt = $pdo->prepare('SELECT id_kamar FROM kostasih_md_kamar WHERE :kode LIKE CONCAT("%", nomor_kamar, "%") LIMIT 1');
            $roomStmt->execute(['kode' => $kodeKamar]);
            $room = $roomStmt->fetch();
            if ($room) {
                $pdo->prepare(
                    'INSERT INTO kostasih_tr_hunian (id_user, id_kamar, tgl_mulai_sewa, status_sewa)
                     VALUES (:uid, :kid, CURDATE(), "sewa_aktif")'
                )->execute(['uid' => $userId, 'kid' => $room['id_kamar']]);
                $pdo->prepare('UPDATE kostasih_md_kamar SET status_kamar = "terisi" WHERE id_kamar = :kid')
                    ->execute(['kid' => (int) $room['id_kamar']]);
            }
        }

        $stmt = $pdo->prepare('SELECT id_user, nama_user, email, no_wa, role, status_akun FROM kostasih_md_user WHERE id_user = :id');
        $stmt->execute(['id' => $userId]);
        respond(201, ['user' => $stmt->fetch()]);
    }

    if ($method === 'GET' && $path === '/api/auth/me') {
        $token = JwtAuth::bearerToken();
        $claims = $token !== null ? JwtAuth::decode($token) : null;
        if ($claims === null) {
            respond(401, ['message' => 'Token tidak valid atau kedaluwarsa.']);
        }
        $stmt = $pdo->prepare(
            'SELECT u.id_user, u.nama_user, u.email, u.no_wa, u.kontak_darurat, u.pekerjaan, u.role, u.fcm_token, u.status_akun,
                    h.id_kamar, k.nomor_kamar, k.lantai, h.tgl_mulai_sewa, h.tgl_selesai_sewa, h.status_sewa
             FROM kostasih_md_user u
             LEFT JOIN kostasih_tr_hunian h ON h.id_user = u.id_user AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_kamar k ON k.id_kamar = h.id_kamar
             WHERE u.id_user = :id
             ORDER BY h.id_hunian DESC
             LIMIT 1'
        );
        $stmt->execute(['id' => (int) $claims['sub']]);
        $user = $stmt->fetch();
        if (!$user) {
            respond(404, ['message' => 'User tidak ditemukan.']);
        }
        respond(200, ['user' => $user]);
    }

    if ($method === 'PUT' && $path === '/api/auth/profile') {
        $body = jsonBody();
        $idUser = (int) $claims['sub'];
        $nama = trim((string) ($body['nama_user'] ?? ''));
        $noWa = trim((string) ($body['no_wa'] ?? ''));
        $kontak = isset($body['kontak_darurat']) && trim((string) $body['kontak_darurat']) !== ''
            ? trim((string) $body['kontak_darurat'])
            : null;
        $pekerjaan = isset($body['pekerjaan']) && trim((string) $body['pekerjaan']) !== ''
            ? trim((string) $body['pekerjaan'])
            : null;

        if ($nama === '' || $noWa === '') {
            respond(422, ['message' => 'Nama lengkap dan nomor WhatsApp wajib diisi.']);
        }

        $pdo->prepare(
            'UPDATE kostasih_md_user
             SET nama_user = :nama, no_wa = :wa, kontak_darurat = :darurat, pekerjaan = :kerja
             WHERE id_user = :id'
        )->execute([
            'nama'    => $nama,
            'wa'      => $noWa,
            'darurat' => $kontak,
            'kerja'   => $pekerjaan,
            'id'      => $idUser,
        ]);

        $stmt = $pdo->prepare(
            'SELECT u.id_user, u.nama_user, u.email, u.no_wa, u.kontak_darurat, u.pekerjaan,
                    u.role, u.fcm_token, u.status_akun,
                    h.id_kamar, k.nomor_kamar, k.lantai, h.tgl_mulai_sewa, h.tgl_selesai_sewa, h.status_sewa
             FROM kostasih_md_user u
             LEFT JOIN kostasih_tr_hunian h ON h.id_user = u.id_user AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_kamar k ON k.id_kamar = h.id_kamar
             WHERE u.id_user = :id
             ORDER BY h.id_hunian DESC
             LIMIT 1'
        );
        $stmt->execute(['id' => $idUser]);
        respond(200, ['user' => $stmt->fetch()]);
    }

    if ($method === 'POST' && $path === '/api/auth/reset-password') {
        $body = jsonBody();
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $noWa = preg_replace('/\D+/', '', (string) ($body['no_wa'] ?? '')) ?? '';
        $passwordBaru = (string) ($body['password_baru'] ?? '');

        if ($email === '' || $noWa === '' || $passwordBaru === '') {
            respond(422, ['message' => 'Email, nomor WhatsApp, dan kata sandi baru wajib diisi.']);
        }
        if (strlen($passwordBaru) < 8) {
            respond(422, ['message' => 'Kata sandi baru minimal 8 karakter.']);
        }

        $stmt = $pdo->prepare('SELECT id_user, no_wa FROM kostasih_md_user WHERE LOWER(email) = :email LIMIT 1');
        $stmt->execute(['email' => $email]);
        $user = $stmt->fetch();
        if (!$user) {
            respond(404, ['message' => 'Akun dengan email tersebut tidak ditemukan.']);
        }

        $storedDigits = preg_replace('/\D+/', '', (string) ($user['no_wa'] ?? '')) ?? '';
        $matchesPhone = $storedDigits !== '' && (
            $storedDigits === $noWa ||
            str_ends_with($storedDigits, $noWa) ||
            str_ends_with($noWa, $storedDigits)
        );
        if (!$matchesPhone) {
            respond(403, ['message' => 'Nomor WhatsApp tidak sesuai dengan akun terdaftar.']);
        }

        $hash = password_hash($passwordBaru, PASSWORD_BCRYPT);
        $pdo->prepare('UPDATE kostasih_md_user SET password_hash = :hash WHERE id_user = :id')
            ->execute(['hash' => $hash, 'id' => (int) $user['id_user']]);

        respond(200, ['message' => 'Kata sandi berhasil diperbarui. Silakan login kembali.']);
    }

    if ($method === 'POST' && $path === '/api/auth/fcm-token') {
        $body = jsonBody();
        $idUser = (int) $claims['sub'];
        $fcmToken = trim((string) ($body['fcm_token'] ?? ''));

        if ($idUser <= 0 || $fcmToken === '') {
            respond(422, ['message' => 'User dan token FCM wajib disertakan.']);
        }

        $pdo->prepare('UPDATE kostasih_md_user SET fcm_token = :fcm WHERE id_user = :id')
            ->execute(['fcm' => $fcmToken, 'id' => $idUser]);

        respond(200, ['message' => 'Token FCM perangkat berhasil disinkronkan.']);
    }

    if ($method === 'GET' && $path === '/api/notifikasi') {
        $idUser = isset($_GET['id_user']) ? (int) $_GET['id_user'] : 0;
        if (isPenghuni($claims)) {
            $idUser = (int) $claims['sub'];
        }
        if ($idUser > 0) {
            $stmt = $pdo->prepare(
                'SELECT * FROM kostasih_tr_notifikasi
                 WHERE id_user_tujuan = :uid
                 ORDER BY id_notifikasi DESC
                 LIMIT 30'
            );
            $stmt->execute(['uid' => $idUser]);
            $rows = $stmt->fetchAll();
        } else {
            $rows = $pdo->query(
                'SELECT * FROM kostasih_tr_notifikasi ORDER BY id_notifikasi DESC LIMIT 30'
            )->fetchAll();
        }
        respond(200, ['data' => $rows]);
    }

    if ($method === 'PATCH' && preg_match('#^/api/notifikasi/(\d+)/baca$#', $path, $m)) {
        $idNotif = (int) $m[1];
        $stmt = $pdo->prepare(
            'SELECT id_notifikasi, id_user_tujuan FROM kostasih_tr_notifikasi WHERE id_notifikasi = :id LIMIT 1'
        );
        $stmt->execute(['id' => $idNotif]);
        $notif = $stmt->fetch();
        if (!$notif) {
            respond(404, ['message' => 'Notifikasi tidak ditemukan.']);
        }
        if (isPenghuni($claims) && (int) $notif['id_user_tujuan'] !== (int) $claims['sub']) {
            respond(403, ['message' => 'Akses ditolak.']);
        }

        $pdo->prepare('UPDATE kostasih_tr_notifikasi SET sudah_dibaca = 1 WHERE id_notifikasi = :id')
            ->execute(['id' => $idNotif]);
        respond(200, ['message' => 'Notifikasi ditandai sudah dibaca.']);
    }

    // ------------------------------------------------------------------------
    // Pembayaran & Verifikasi
    // ------------------------------------------------------------------------
    if ($method === 'GET' && $path === '/api/pembayaran') {
        if (isPenghuni($claims)) {
            $stmt = $pdo->prepare(
                'SELECT p.*, k.nomor_kamar, k.tipe_kamar, u.nama_user
                 FROM kostasih_tr_pembayaran p
                 JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
                 JOIN kostasih_md_user u ON u.id_user = p.id_user
                 WHERE p.id_user = :uid
                 ORDER BY p.id_pembayaran DESC'
            );
            $stmt->execute(['uid' => (int) $claims['sub']]);
            respond(200, ['data' => $stmt->fetchAll()]);
        }
        $rows = $pdo->query(
            'SELECT p.*, k.nomor_kamar, k.tipe_kamar, u.nama_user
             FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             JOIN kostasih_md_user u ON u.id_user = p.id_user
             ORDER BY FIELD(p.status_pembayaran, "menunggu_verifikasi", "terlambat", "belum_bayar", "ditolak", "lunas"), p.id_pembayaran DESC'
        )->fetchAll();
        respond(200, ['data' => $rows]);
    }

    if ($method === 'POST' && preg_match('#^/api/pembayaran/(\d+)/upload-bukti$#', $path, $m)) {
        $id = (int) $m[1];
        $body = jsonBody();
        if (isPenghuni($claims)) {
            $own = $pdo->prepare('SELECT id_pembayaran FROM kostasih_tr_pembayaran WHERE id_pembayaran = :id AND id_user = :uid LIMIT 1');
            $own->execute(['id' => $id, 'uid' => (int) $claims['sub']]);
            if (!$own->fetch()) {
                respond(403, ['message' => 'Anda hanya boleh mengunggah bukti untuk tagihan milik sendiri.']);
            }
        }
        $metode = trim((string) ($body['metode_pembayaran'] ?? 'Transfer Bank BCA'));
        if (stripos($metode, 'qris') !== false) {
            $metode = 'QRIS Instan';
        } elseif (stripos($metode, 'mandiri') !== false) {
            $metode = 'Transfer Bank Mandiri';
        } else {
            $metode = 'Transfer Bank BCA';
        }

        $uploaded = saveUpload('bukti', 'bukti', ['jpg', 'jpeg', 'png', 'pdf']);
        $fileName = $uploaded ?? trim((string) ($body['bukti_pembayaran'] ?? 'bukti_transfer.jpg'));

        $upd = $pdo->prepare(
            'UPDATE kostasih_tr_pembayaran
             SET bukti_pembayaran = :bukti,
                 metode_pembayaran = :metode,
                 status_pembayaran = "menunggu_verifikasi",
                 alasan_penolakan = NULL,
                 tgl_unggah_bukti = NOW()
             WHERE id_pembayaran = :id'
        );
        $upd->execute(['bukti' => $fileName, 'metode' => $metode, 'id' => $id]);

        $stmt = $pdo->prepare(
            'SELECT p.*, k.nomor_kamar, k.tipe_kamar, u.nama_user
             FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             JOIN kostasih_md_user u ON u.id_user = p.id_user
             WHERE p.id_pembayaran = :id'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            respond(404, ['message' => 'Data pembayaran tidak ditemukan.']);
        }
        respond(200, ['data' => $row]);
    }

    if ($method === 'POST' && preg_match('#^/api/pembayaran/(\d+)/verifikasi$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $stmt = $pdo->prepare(
            'SELECT p.*, k.nomor_kamar, k.tipe_kamar, u.nama_user
             FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             JOIN kostasih_md_user u ON u.id_user = p.id_user
             WHERE p.id_pembayaran = :id'
        );
        $stmt->execute(['id' => $id]);
        $current = $stmt->fetch();
        if (!$current) {
            respond(404, ['message' => 'Data pembayaran tidak ditemukan.']);
        }

        $kamarSlug = preg_replace('/[^a-z0-9]+/', '-', strtolower((string) $current['nomor_kamar']));
        $kuitansi = 'e_kuitansi_' . $kamarSlug . '_' . $id . '.pdf';
        $kuitansiPath = dirname(__DIR__) . '/storage/uploads/kuitansi/' . $kuitansi;

        $total = (int) $current['nominal_pembayaran']
            + (int) $current['biaya_tamu_pembayaran']
            + (int) $current['denda_pembayaran'];

        writeKuitansiPdf($kuitansiPath, [
            'E-KUITANSI PEMBAYARAN SEWA KOS',
            'KosAsih Residence - Bukti pembayaran resmi',
            '',
            'No. Kuitansi   : ' . $kuitansi,
            'Kode Invoice   : ' . $current['kode_invoice'],
            'Tanggal Lunas  : ' . date('d-m-Y H:i') . ' WIB',
            'Kamar          : ' . $current['nomor_kamar'] . ' (' . $current['tipe_kamar'] . ')',
            'Penghuni       : ' . $current['nama_user'],
            'Periode        : ' . $current['periode_pembayaran'],
            '',
            'Rincian:',
            '  Sewa kamar        : ' . formatRupiahText((int) $current['nominal_pembayaran']),
            '  Biaya tamu        : ' . formatRupiahText((int) $current['biaya_tamu_pembayaran']),
            '  Denda             : ' . formatRupiahText((int) $current['denda_pembayaran']),
            '  Total dibayar     : ' . formatRupiahText($total),
            '',
            'Status         : LUNAS',
            'Diverifikasi   : ' . date('d-m-Y H:i') . ' WIB',
            '',
            'Kuitansi ini diterbitkan otomatis oleh sistem KosAsih.',
        ]);

        if (!is_file($kuitansiPath)) {
            respond(500, ['message' => 'Gagal membuat berkas e-kuitansi PDF.']);
        }

        $pdo->prepare(
            'UPDATE kostasih_tr_pembayaran
             SET status_pembayaran = "lunas",
                 kuitansi_pembayaran = :kuitansi,
                 tgl_lunas_pembayaran = NOW(),
                 alasan_penolakan = NULL,
                 diverifikasi_oleh = :verifikator
             WHERE id_pembayaran = :id'
        )->execute([
            'kuitansi'    => $kuitansi,
            'verifikator' => (int) $claims['sub'],
            'id'          => $id,
        ]);

        $pdo->prepare(
            'INSERT INTO kostasih_tr_notifikasi (id_user_tujuan, judul, pesan, tipe, target_id)
             VALUES (:uid, :judul, :pesan, "pembayaran", :tid)'
        )->execute([
            'uid'   => (int) $current['id_user'],
            'judul' => 'Pembayaran Diverifikasi (Lunas)',
            'pesan' => 'Pembayaran kamar ' . $current['nomor_kamar'] . ' telah disetujui. E-Kwitansi PDF siap diunduh.',
            'tid'   => $id,
        ]);

        $fetch = $pdo->prepare(
            'SELECT p.*, k.nomor_kamar, k.tipe_kamar, u.nama_user
             FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             JOIN kostasih_md_user u ON u.id_user = p.id_user
             WHERE p.id_pembayaran = :id'
        );
        $fetch->execute(['id' => $id]);
        respond(200, ['data' => $fetch->fetch()]);
    }

    if ($method === 'POST' && preg_match('#^/api/pembayaran/(\d+)/tolak$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $body = jsonBody();
        $alasan = trim((string) ($body['alasan_penolakan'] ?? ''));
        if ($alasan === '') {
            respond(422, ['message' => 'Alasan penolakan wajib diisi.']);
        }

        $stmt = $pdo->prepare(
            'SELECT p.*, k.nomor_kamar FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             WHERE p.id_pembayaran = :id'
        );
        $stmt->execute(['id' => $id]);
        $current = $stmt->fetch();
        if (!$current) {
            respond(404, ['message' => 'Data pembayaran tidak ditemukan.']);
        }

        $pdo->prepare(
            'UPDATE kostasih_tr_pembayaran
             SET status_pembayaran = "belum_bayar",
                 alasan_penolakan = :alasan
             WHERE id_pembayaran = :id'
        )->execute(['alasan' => $alasan, 'id' => $id]);

        $pdo->prepare(
            'INSERT INTO kostasih_tr_notifikasi (id_user_tujuan, judul, pesan, tipe, target_id)
             VALUES (:uid, :judul, :pesan, "pembayaran", :tid)'
        )->execute([
            'uid'   => (int) $current['id_user'],
            'judul' => 'Bukti Pembayaran Ditolak',
            'pesan' => 'Bukti kamar ' . $current['nomor_kamar'] . ' ditolak: ' . $alasan,
            'tid'   => $id,
        ]);

        $fetch = $pdo->prepare(
            'SELECT p.*, k.nomor_kamar, k.tipe_kamar, u.nama_user
             FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             JOIN kostasih_md_user u ON u.id_user = p.id_user
             WHERE p.id_pembayaran = :id'
        );
        $fetch->execute(['id' => $id]);
        respond(200, ['data' => $fetch->fetch()]);
    }

    if ($method === 'POST' && preg_match('#^/api/pembayaran/(\d+)/bebaskan-denda$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $pdo->prepare(
            'UPDATE kostasih_tr_pembayaran
             SET denda_pembayaran = 0,
                 hari_terlambat = 0,
                 denda_dibebaskan = 1,
                 status_pembayaran = "belum_bayar"
             WHERE id_pembayaran = :id'
        )->execute(['id' => $id]);
        respond(200, ['message' => 'Denda keterlambatan berhasil dibebaskan.']);
    }

    if ($method === 'POST' && preg_match('#^/api/pembayaran/(\d+)/ingatkan$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $stmt = $pdo->prepare(
            'SELECT p.*, k.nomor_kamar, u.nama_user FROM kostasih_tr_pembayaran p
             JOIN kostasih_md_kamar k ON k.id_kamar = p.id_kamar
             JOIN kostasih_md_user u ON u.id_user = p.id_user
             WHERE p.id_pembayaran = :id'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            respond(404, ['message' => 'Tagihan tidak ditemukan.']);
        }
        $total = (int) $row['nominal_pembayaran'] + (int) $row['biaya_tamu_pembayaran'] + (int) $row['denda_pembayaran'];
        $pdo->prepare(
            'INSERT INTO kostasih_tr_notifikasi (id_user_tujuan, judul, pesan, tipe, target_id)
             VALUES (:uid, :judul, :pesan, "denda", :tid)'
        )->execute([
            'uid'   => (int) $row['id_user'],
            'judul' => 'Pengingat Tagihan Kamar ' . $row['nomor_kamar'],
            'pesan' => 'Tagihan ' . $row['periode_pembayaran'] . ' sebesar Rp ' . number_format($total, 0, ',', '.') . ' menunggu pelunasan.',
            'tid'   => $id,
        ]);
        respond(200, ['message' => 'Pengingat tercatat dan dikirim.']);
    }

    // ------------------------------------------------------------------------
    // Komplain Fasilitas
    // ------------------------------------------------------------------------
    if ($method === 'GET' && $path === '/api/komplain') {
        if (isPenghuni($claims)) {
            $stmt = $pdo->prepare(
                'SELECT c.*, k.nomor_kamar, u.nama_user
                 FROM kostasih_tr_komplain c
                 JOIN kostasih_md_kamar k ON k.id_kamar = c.id_kamar
                 JOIN kostasih_md_user u ON u.id_user = c.id_user
                 WHERE c.id_user = :uid
                 ORDER BY c.id_komplain DESC'
            );
            $stmt->execute(['uid' => (int) $claims['sub']]);
            respond(200, ['data' => $stmt->fetchAll()]);
        }
        $rows = $pdo->query(
            'SELECT c.*, k.nomor_kamar, u.nama_user
             FROM kostasih_tr_komplain c
             JOIN kostasih_md_kamar k ON k.id_kamar = c.id_kamar
             JOIN kostasih_md_user u ON u.id_user = c.id_user
             ORDER BY c.id_komplain DESC'
        )->fetchAll();
        respond(200, ['data' => $rows]);
    }

    if ($method === 'POST' && $path === '/api/komplain') {
        $body = jsonBody();
        $idUser = isPenghuni($claims) ? (int) $claims['sub'] : (int) ($body['id_user'] ?? 12);
        $idKamar = (int) ($body['id_kamar'] ?? 4);
        $kategori = trim((string) ($body['kategori_fasilitas'] ?? 'Fasilitas Umum'));
        $prioritas = ($body['prioritas'] ?? 'Prioritas Tinggi') === 'Normal' ? 'Normal' : 'Prioritas Tinggi';
        $judul = trim((string) ($body['judul_komplain'] ?? ''));
        $deskripsi = trim((string) ($body['deskripsi_komplain'] ?? ''));

        if ($judul === '' || $deskripsi === '') {
            respond(422, ['message' => 'Judul dan deskripsi keluhan wajib diisi.']);
        }

        $uploaded = saveUpload('foto', 'komplain', ['jpg', 'jpeg', 'png']);
        $foto = $uploaded ?? ($body['foto_komplain'] ?? null);

        $ins = $pdo->prepare(
            'INSERT INTO kostasih_tr_komplain (id_user, id_kamar, kategori_fasilitas, prioritas, judul_komplain, deskripsi_komplain, foto_komplain, status_komplain)
             VALUES (:uid, :kid, :kat, :prio, :judul, :desk, :foto, "menunggu")'
        );
        $ins->execute([
            'uid'   => $idUser,
            'kid'   => $idKamar,
            'kat'   => $kategori,
            'prio'  => $prioritas,
            'judul' => $judul,
            'desk'  => $deskripsi,
            'foto'  => $foto,
        ]);
        $newId = (int) $pdo->lastInsertId();

        $stmt = $pdo->prepare(
            'SELECT c.*, k.nomor_kamar, u.nama_user
             FROM kostasih_tr_komplain c
             JOIN kostasih_md_kamar k ON k.id_kamar = c.id_kamar
             JOIN kostasih_md_user u ON u.id_user = c.id_user
             WHERE c.id_komplain = :id'
        );
        $stmt->execute(['id' => $newId]);
        respond(201, ['data' => $stmt->fetch()]);
    }

    if ($method === 'PATCH' && preg_match('#^/api/komplain/(\d+)/status$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $body = jsonBody();
        $status = (string) ($body['status_komplain'] ?? 'sedang_diperbaiki');
        if (!in_array($status, ['menunggu', 'sedang_diperbaiki', 'selesai'], true)) {
            respond(422, ['message' => 'Status komplain tidak valid.']);
        }
        $catatan = trim((string) ($body['catatan_komplain'] ?? ''));

        $pdo->prepare(
            'UPDATE kostasih_tr_komplain
             SET status_komplain = :status,
                 catatan_komplain = CASE WHEN :cat <> "" THEN :cat2 ELSE catatan_komplain END,
                 tgl_selesai = CASE WHEN :status2 = "selesai" THEN NOW() ELSE tgl_selesai END
             WHERE id_komplain = :id'
        )->execute([
            'status'  => $status,
            'cat'     => $catatan,
            'cat2'    => $catatan,
            'status2' => $status,
            'id'      => $id,
        ]);

        $stmt = $pdo->prepare(
            'SELECT c.*, k.nomor_kamar, u.nama_user
             FROM kostasih_tr_komplain c
             JOIN kostasih_md_kamar k ON k.id_kamar = c.id_kamar
             JOIN kostasih_md_user u ON u.id_user = c.id_user
             WHERE c.id_komplain = :id'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            respond(404, ['message' => 'Tiket komplain tidak ditemukan.']);
        }
        respond(200, ['data' => $row]);
    }

    // ------------------------------------------------------------------------
    // Pengumuman
    // ------------------------------------------------------------------------
    if ($method === 'GET' && $path === '/api/pengumuman') {
        $rows = $pdo->query(
            'SELECT p.*, u.nama_user AS penulis_pengumuman
             FROM kostasih_tr_pengumuman p
             JOIN kostasih_md_user u ON u.id_user = p.id_penulis
             ORDER BY p.pin_pengumuman DESC, p.tgl_pengumuman DESC'
        )->fetchAll();
        respond(200, ['data' => $rows]);
    }

    if ($method === 'POST' && $path === '/api/pengumuman') {
        requireRole($claims, 'pemilik');
        $body = jsonBody();
        $judul = trim((string) ($body['judul_pengumuman'] ?? ''));
        $isi = trim((string) ($body['isi_pengumuman'] ?? ''));
        $kategori = trim((string) ($body['kategori_pengumuman'] ?? 'Informasi Umum'));
        $pin = !empty($body['pin_pengumuman']) ? 1 : 0;

        if ($judul === '' || $isi === '') {
            respond(422, ['message' => 'Judul dan isi pengumuman wajib diisi.']);
        }

        $pdo->beginTransaction();
        try {
            $ins = $pdo->prepare(
                'INSERT INTO kostasih_tr_pengumuman (id_penulis, judul_pengumuman, isi_pengumuman, kategori_pengumuman, pin_pengumuman)
                 VALUES (:penulis, :judul, :isi, :kat, :pin)'
            );
            $ins->execute([
                'penulis' => (int) $claims['sub'],
                'judul'   => $judul,
                'isi'     => $isi,
                'kat'     => $kategori,
                'pin'     => $pin,
            ]);
            $newId = (int) $pdo->lastInsertId();

            // Siaran massal: catat notifikasi untuk seluruh penghuni aktif.
            $penghuni = $pdo->query(
                'SELECT id_user FROM kostasih_md_user
                 WHERE role = "penghuni" AND status_akun = "aktif"'
            )->fetchAll();

            $notif = $pdo->prepare(
                'INSERT INTO kostasih_tr_notifikasi (id_user_tujuan, judul, pesan, tipe, target_id)
                 VALUES (:uid, :judul, :pesan, "pengumuman", :tid)'
            );
            $ringkas = mb_strimwidth($isi, 0, 140, '…');
            foreach ($penghuni as $p) {
                $notif->execute([
                    'uid'    => (int) $p['id_user'],
                    'judul'  => 'Pengumuman Baru: ' . $judul,
                    'pesan'  => $ringkas,
                    'tid'    => $newId,
                ]);
            }

            $pdo->commit();
        } catch (Throwable $txErr) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $txErr;
        }

        $stmt = $pdo->prepare(
            'SELECT p.*, u.nama_user AS penulis_pengumuman
             FROM kostasih_tr_pengumuman p
             JOIN kostasih_md_user u ON u.id_user = p.id_penulis
             WHERE p.id_pengumuman = :id'
        );
        $stmt->execute(['id' => $newId]);
        respond(201, [
            'data'                 => $stmt->fetch(),
            'notifikasi_terkirim'  => count($penghuni),
        ]);
    }

    if ($method === 'PUT' && preg_match('#^/api/pengumuman/(\d+)$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $body = jsonBody();
        $judul = trim((string) ($body['judul_pengumuman'] ?? ''));
        $isi = trim((string) ($body['isi_pengumuman'] ?? ''));
        $kategori = trim((string) ($body['kategori_pengumuman'] ?? 'Informasi Umum'));
        $pin = !empty($body['pin_pengumuman']) ? 1 : 0;

        $pdo->prepare(
            'UPDATE kostasih_tr_pengumuman
             SET judul_pengumuman = :judul, isi_pengumuman = :isi, kategori_pengumuman = :kat, pin_pengumuman = :pin
             WHERE id_pengumuman = :id'
        )->execute(['judul' => $judul, 'isi' => $isi, 'kat' => $kategori, 'pin' => $pin, 'id' => $id]);

        $stmt = $pdo->prepare(
            'SELECT p.*, u.nama_user AS penulis_pengumuman
             FROM kostasih_tr_pengumuman p
             JOIN kostasih_md_user u ON u.id_user = p.id_penulis
             WHERE p.id_pengumuman = :id'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            respond(404, ['message' => 'Pengumuman tidak ditemukan.']);
        }
        respond(200, ['data' => $row]);
    }

    if ($method === 'DELETE' && preg_match('#^/api/pengumuman/(\d+)$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $pdo->prepare('DELETE FROM kostasih_tr_pengumuman WHERE id_pengumuman = :id')->execute(['id' => $id]);
        respond(200, ['message' => 'Pengumuman dihapus.']);
    }

    // ------------------------------------------------------------------------
    // Kamar, Penghuni & Tamu
    // ------------------------------------------------------------------------
    if ($method === 'GET' && $path === '/api/kamar') {
        $rows = $pdo->query(
            'SELECT k.*,
                    u.nama_user AS nama_penghuni,
                    DATE_FORMAT(h.tgl_selesai_sewa, "S.d %b %Y") AS tgl_selesai_sewa,
                    EXISTS(
                      SELECT 1 FROM kostasih_tr_komplain c
                      WHERE c.id_kamar = k.id_kamar AND c.status_komplain <> "selesai"
                    ) AS ada_komplain_aktif
             FROM kostasih_md_kamar k
             LEFT JOIN kostasih_tr_hunian h ON h.id_kamar = k.id_kamar AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_user u ON u.id_user = h.id_user
             ORDER BY FIELD(k.status_kamar, "siap_huni", "terisi", "perbaikan"), k.nomor_kamar ASC'
        )->fetchAll();
        respond(200, ['data' => $rows]);
    }

    if ($method === 'POST' && $path === '/api/kamar') {
        requireRole($claims, 'pemilik');
        $body = jsonBody();
        $nomor = strtoupper(trim((string) ($body['nomor_kamar'] ?? '')));
        $lantai = (int) ($body['lantai'] ?? 1);
        $tipe = trim((string) ($body['tipe_kamar'] ?? "KosAsih Residence Lt. {$lantai}"));
        $harga = (int) ($body['harga_sewa'] ?? 1200000);
        $fasilitas = is_array($body['fasilitas'] ?? null)
            ? implode(', ', $body['fasilitas'])
            : trim((string) ($body['fasilitas'] ?? 'AC, KM Dalam, Kasur Springbed, Wi-Fi'));

        if ($nomor === '') {
            respond(422, ['message' => 'Kode kamar wajib diisi.']);
        }

        $ins = $pdo->prepare(
            'INSERT INTO kostasih_md_kamar (nomor_kamar, lantai, tipe_kamar, harga_sewa, fasilitas, status_kamar, catatan_kondisi)
             VALUES (:nomor, :lantai, :tipe, :harga, :fasilitas, "siap_huni", "Siap Huni: Bersih & Kunci Tersedia di Kantor.")'
        );
        $ins->execute([
            'nomor'     => $nomor,
            'lantai'    => $lantai,
            'tipe'      => $tipe,
            'harga'     => $harga,
            'fasilitas' => $fasilitas,
        ]);
        $newId = (int) $pdo->lastInsertId();
        $stmt = $pdo->prepare('SELECT * FROM kostasih_md_kamar WHERE id_kamar = :id');
        $stmt->execute(['id' => $newId]);
        respond(201, ['data' => $stmt->fetch()]);
    }

    if ($method === 'PUT' && preg_match('#^/api/kamar/(\d+)$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $body = jsonBody();
        $nomor = strtoupper(trim((string) ($body['nomor_kamar'] ?? '')));
        $lantai = (int) ($body['lantai'] ?? 1);
        $tipe = trim((string) ($body['tipe_kamar'] ?? "KosAsih Residence Lt. {$lantai}"));
        $harga = (int) ($body['harga_sewa'] ?? 1200000);
        $fasilitas = is_array($body['fasilitas'] ?? null)
            ? implode(', ', $body['fasilitas'])
            : trim((string) ($body['fasilitas'] ?? ''));
        $statusKamar = trim((string) ($body['status_kamar'] ?? 'siap_huni'));
        $catatan = isset($body['catatan_kondisi']) && trim((string) $body['catatan_kondisi']) !== ''
            ? trim((string) $body['catatan_kondisi'])
            : null;

        if ($nomor === '') {
            respond(422, ['message' => 'Kode kamar wajib diisi.']);
        }
        if (!in_array($statusKamar, ['siap_huni', 'terisi', 'perbaikan'], true)) {
            respond(422, ['message' => 'Status kamar tidak valid.']);
        }

        $upd = $pdo->prepare(
            'UPDATE kostasih_md_kamar
             SET nomor_kamar = :nomor,
                 lantai = :lantai,
                 tipe_kamar = :tipe,
                 harga_sewa = :harga,
                 fasilitas = :fasilitas,
                 status_kamar = :status,
                 catatan_kondisi = :catatan
             WHERE id_kamar = :id'
        );
        $upd->execute([
            'nomor'     => $nomor,
            'lantai'    => $lantai,
            'tipe'      => $tipe,
            'harga'     => $harga,
            'fasilitas' => $fasilitas,
            'status'    => $statusKamar,
            'catatan'   => $catatan,
            'id'        => $id,
        ]);

        $stmt = $pdo->prepare(
            'SELECT k.*,
                    u.nama_user AS nama_penghuni,
                    DATE_FORMAT(h.tgl_selesai_sewa, "S.d %b %Y") AS tgl_selesai_sewa,
                    EXISTS(
                      SELECT 1 FROM kostasih_tr_komplain c
                      WHERE c.id_kamar = k.id_kamar AND c.status_komplain <> "selesai"
                    ) AS ada_komplain_aktif
             FROM kostasih_md_kamar k
             LEFT JOIN kostasih_tr_hunian h ON h.id_kamar = k.id_kamar AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_user u ON u.id_user = h.id_user
             WHERE k.id_kamar = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            respond(404, ['message' => 'Data kamar tidak ditemukan.']);
        }
        respond(200, ['data' => $row]);
    }

    if ($method === 'DELETE' && preg_match('#^/api/kamar/(\d+)$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $id = (int) $m[1];
        $pdo->prepare('DELETE FROM kostasih_md_kamar WHERE id_kamar = :id')->execute(['id' => $id]);
        respond(200, ['message' => 'Kamar berhasil dihapus.']);
    }

    if ($method === 'GET' && $path === '/api/penghuni') {
        requireRole($claims, 'pemilik');
        $rows = $pdo->query(
            'SELECT u.id_user, u.nama_user, u.email, u.no_wa, u.kontak_darurat, u.pekerjaan, u.role, u.status_akun,
                    h.id_kamar, k.nomor_kamar, k.lantai, h.tgl_mulai_sewa, h.tgl_selesai_sewa, h.status_sewa
             FROM kostasih_md_user u
             LEFT JOIN kostasih_tr_hunian h ON h.id_hunian = (
                SELECT MAX(h2.id_hunian)
                FROM kostasih_tr_hunian h2
                WHERE h2.id_user = u.id_user
             )
             LEFT JOIN kostasih_md_kamar k ON k.id_kamar = h.id_kamar
             WHERE u.role = "penghuni"
             ORDER BY u.id_user DESC'
        )->fetchAll();
        respond(200, ['data' => $rows]);
    }

    if ($method === 'POST' && $path === '/api/penghuni') {
        requireRole($claims, 'pemilik');
        $body = jsonBody();
        $nama = trim((string) ($body['nama_user'] ?? ''));
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $noWa = trim((string) ($body['no_wa'] ?? ''));
        $kontakDarurat = isset($body['kontak_darurat']) && trim((string) $body['kontak_darurat']) !== ''
            ? trim((string) $body['kontak_darurat'])
            : null;
        $pekerjaan = isset($body['pekerjaan']) && trim((string) $body['pekerjaan']) !== ''
            ? trim((string) $body['pekerjaan'])
            : 'Penghuni';
        $idKamar = (int) ($body['id_kamar'] ?? 0);
        $tglMulaiRaw = trim((string) ($body['tgl_mulai_sewa'] ?? ''));
        $durasiBulan = max(1, (int) ($body['durasi_bulan'] ?? 1));

        if ($nama === '' || $noWa === '' || $idKamar <= 0) {
            respond(422, ['message' => 'Nama penghuni, nomor WhatsApp, dan kamar tujuan wajib diisi.']);
        }

        $roomStmt = $pdo->prepare('SELECT id_kamar, nomor_kamar, lantai FROM kostasih_md_kamar WHERE id_kamar = :kid LIMIT 1');
        $roomStmt->execute(['kid' => $idKamar]);
        $room = $roomStmt->fetch();
        if (!$room) {
            respond(404, ['message' => 'Kamar tujuan tidak ditemukan.']);
        }

        if ($email === '') {
            $slug = preg_replace('/[^a-z0-9]/', '', strtolower($nama)) ?: 'penghuni';
            $email = $slug . '_' . time() . '@kosasih.id';
        }

        $startDt = ($tglMulaiRaw !== '' ? date_create($tglMulaiRaw) : false) ?: new DateTimeImmutable();
        $tglMulai = $startDt->format('Y-m-d');
        $tglSelesai = $startDt->modify('+' . $durasiBulan . ' months')->format('Y-m-d');

        $pdo->beginTransaction();
        try {
            $existingStmt = $pdo->prepare('SELECT id_user FROM kostasih_md_user WHERE LOWER(email) = :email LIMIT 1');
            $existingStmt->execute(['email' => $email]);
            $existingUser = $existingStmt->fetch();

            if ($existingUser) {
                $userId = (int) $existingUser['id_user'];
                $pdo->prepare(
                    'UPDATE kostasih_md_user
                     SET nama_user = :nama, no_wa = :wa, kontak_darurat = :darurat, pekerjaan = :kerja, status_akun = "aktif"
                     WHERE id_user = :uid'
                )->execute([
                    'nama'    => $nama,
                    'wa'      => $noWa,
                    'darurat' => $kontakDarurat,
                    'kerja'   => $pekerjaan,
                    'uid'     => $userId,
                ]);
            } else {
                $hash = password_hash('kosasih123', PASSWORD_BCRYPT);
                $insUser = $pdo->prepare(
                    'INSERT INTO kostasih_md_user (nama_user, email, password_hash, no_wa, kontak_darurat, pekerjaan, role, status_akun)
                     VALUES (:nama, :email, :hash, :wa, :darurat, :kerja, "penghuni", "aktif")'
                );
                $insUser->execute([
                    'nama'    => $nama,
                    'email'   => $email,
                    'hash'    => $hash,
                    'wa'      => $noWa,
                    'darurat' => $kontakDarurat,
                    'kerja'   => $pekerjaan,
                ]);
                $userId = (int) $pdo->lastInsertId();
            }

            $pdo->prepare(
                'INSERT INTO kostasih_tr_hunian (id_user, id_kamar, tgl_mulai_sewa, tgl_selesai_sewa, status_sewa)
                 VALUES (:uid, :kid, :mulai, :selesai, "sewa_aktif")'
            )->execute([
                'uid'     => $userId,
                'kid'     => $idKamar,
                'mulai'   => $tglMulai,
                'selesai' => $tglSelesai,
            ]);

            $pdo->prepare('UPDATE kostasih_md_kamar SET status_kamar = "terisi" WHERE id_kamar = :kid')
                ->execute(['kid' => $idKamar]);

            $pdo->commit();
        } catch (Throwable $txErr) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $txErr;
        }

        $fetch = $pdo->prepare(
            'SELECT u.id_user, u.nama_user, u.email, u.no_wa, u.kontak_darurat, u.pekerjaan, u.role, u.status_akun,
                    h.id_kamar, k.nomor_kamar, k.lantai, h.tgl_mulai_sewa, h.tgl_selesai_sewa, h.status_sewa
             FROM kostasih_md_user u
             LEFT JOIN kostasih_tr_hunian h ON h.id_user = u.id_user AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_kamar k ON k.id_kamar = h.id_kamar
             WHERE u.id_user = :uid
             ORDER BY h.id_hunian DESC
             LIMIT 1'
        );
        $fetch->execute(['uid' => $userId]);
        respond(201, ['data' => $fetch->fetch()]);
    }

    if ($method === 'POST' && preg_match('#^/api/penghuni/(\d+)/pindah$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $idUser = (int) $m[1];
        $body = jsonBody();
        $idKamarBaru = (int) ($body['id_kamar_baru'] ?? 0);

        if ($idKamarBaru <= 0) {
            respond(422, ['message' => 'Kamar tujuan wajib dipilih.']);
        }

        $newRoomStmt = $pdo->prepare('SELECT id_kamar, nomor_kamar, lantai FROM kostasih_md_kamar WHERE id_kamar = :kid LIMIT 1');
        $newRoomStmt->execute(['kid' => $idKamarBaru]);
        $newRoom = $newRoomStmt->fetch();
        if (!$newRoom) {
            respond(404, ['message' => 'Kamar tujuan tidak ditemukan.']);
        }

        $pdo->beginTransaction();
        try {
            $hunianStmt = $pdo->prepare(
                'SELECT id_hunian, id_kamar FROM kostasih_tr_hunian
                 WHERE id_user = :uid AND status_sewa <> "check_out"
                 ORDER BY id_hunian DESC LIMIT 1'
            );
            $hunianStmt->execute(['uid' => $idUser]);
            $activeHunian = $hunianStmt->fetch();

            if ($activeHunian) {
                $oldKamarId = (int) $activeHunian['id_kamar'];
                if ($oldKamarId !== $idKamarBaru) {
                    $pdo->prepare('UPDATE kostasih_md_kamar SET status_kamar = "siap_huni" WHERE id_kamar = :oldKid')
                        ->execute(['oldKid' => $oldKamarId]);
                }
                $pdo->prepare('UPDATE kostasih_tr_hunian SET id_kamar = :newKid WHERE id_hunian = :hid')
                    ->execute([
                        'newKid' => $idKamarBaru,
                        'hid'    => (int) $activeHunian['id_hunian'],
                    ]);
            } else {
                $pdo->prepare(
                    'INSERT INTO kostasih_tr_hunian (id_user, id_kamar, tgl_mulai_sewa, status_sewa)
                     VALUES (:uid, :newKid, CURDATE(), "sewa_aktif")'
                )->execute([
                    'uid'    => $idUser,
                    'newKid' => $idKamarBaru,
                ]);
            }

            $pdo->prepare('UPDATE kostasih_md_kamar SET status_kamar = "terisi" WHERE id_kamar = :newKid')
                ->execute(['newKid' => $idKamarBaru]);

            $pdo->commit();
        } catch (Throwable $txErr) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $txErr;
        }

        $fetch = $pdo->prepare(
            'SELECT u.id_user, u.nama_user, u.email, u.no_wa, u.kontak_darurat, u.pekerjaan, u.role, u.status_akun,
                    h.id_kamar, k.nomor_kamar, k.lantai, h.tgl_mulai_sewa, h.tgl_selesai_sewa, h.status_sewa
             FROM kostasih_md_user u
             LEFT JOIN kostasih_tr_hunian h ON h.id_user = u.id_user AND h.status_sewa <> "check_out"
             LEFT JOIN kostasih_md_kamar k ON k.id_kamar = h.id_kamar
             WHERE u.id_user = :uid
             ORDER BY h.id_hunian DESC
             LIMIT 1'
        );
        $fetch->execute(['uid' => $idUser]);
        $row = $fetch->fetch();
        if (!$row) {
            respond(404, ['message' => 'Data penghuni tidak ditemukan.']);
        }
        respond(200, ['data' => $row]);
    }

    if ($method === 'PATCH' && preg_match('#^/api/tamu/(\d+)/status$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $idTamu = (int) $m[1];
        $body = jsonBody();
        $statusBaru = trim((string) ($body['status_izin'] ?? ''));

        if (!in_array($statusBaru, ['disetujui', 'ditolak', 'selesai'], true)) {
            respond(422, ['message' => 'Status izin harus disetujui, ditolak, atau selesai.']);
        }

        $stmt = $pdo->prepare(
            'SELECT t.*, k.nomor_kamar, u.nama_user
             FROM kostasih_tr_tamu_izin t
             JOIN kostasih_md_kamar k ON k.id_kamar = t.id_kamar
             JOIN kostasih_md_user u ON u.id_user = t.id_user
             WHERE t.id_tamu = :id LIMIT 1'
        );
        $stmt->execute(['id' => $idTamu]);
        $tamu = $stmt->fetch();
        if (!$tamu) {
            respond(404, ['message' => 'Laporan tamu tidak ditemukan.']);
        }

        $statusLama = (string) $tamu['status_izin'];
        $biayaDitagihkan = 0;

        $pdo->beginTransaction();
        try {
            $pdo->prepare('UPDATE kostasih_tr_tamu_izin SET status_izin = :status WHERE id_tamu = :id')
                ->execute(['status' => $statusBaru, 'id' => $idTamu]);

            // Biaya tamu ditagihkan sekali, saat laporan pertama kali disetujui.
            if ($statusBaru === 'disetujui'
                && $statusLama !== 'disetujui'
                && (int) $tamu['biaya_tamu'] > 0) {
                $payStmt = $pdo->prepare(
                    'SELECT id_pembayaran, biaya_tamu_pembayaran
                     FROM kostasih_tr_pembayaran
                     WHERE id_user = :uid AND status_pembayaran IN ("belum_bayar", "terlambat")
                     ORDER BY id_pembayaran DESC LIMIT 1'
                );
                $payStmt->execute(['uid' => (int) $tamu['id_user']]);
                $tagihan = $payStmt->fetch();
                if ($tagihan) {
                    $pdo->prepare(
                        'UPDATE kostasih_tr_pembayaran
                         SET biaya_tamu_pembayaran = :biaya
                         WHERE id_pembayaran = :id'
                    )->execute([
                        'biaya' => (int) $tagihan['biaya_tamu_pembayaran'] + (int) $tamu['biaya_tamu'],
                        'id'    => (int) $tagihan['id_pembayaran'],
                    ]);
                    $biayaDitagihkan = (int) $tamu['biaya_tamu'];
                }
            }

            $labelStatus = $statusBaru === 'disetujui'
                ? 'disetujui'
                : ($statusBaru === 'ditolak' ? 'ditolak' : 'selesai');
            $pdo->prepare(
                'INSERT INTO kostasih_tr_notifikasi (id_user_tujuan, judul, pesan, tipe, target_id)
                 VALUES (:uid, :judul, :pesan, "tamu", :tid)'
            )->execute([
                'uid'   => (int) $tamu['id_user'],
                'judul' => 'Laporan Tamu ' . ucfirst($labelStatus),
                'pesan' => 'Laporan ' . ($tamu['jenis_laporan'] === 'tamu_menginap' ? 'tamu menginap' : 'izin mudik')
                    . ' kamar ' . $tamu['nomor_kamar'] . ' telah ' . $labelStatus . ' oleh pengelola.',
                'tid'   => $idTamu,
            ]);

            $pdo->commit();
        } catch (Throwable $txErr) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $txErr;
        }

        $stmt->execute(['id' => $idTamu]);
        respond(200, [
            'message'           => 'Status laporan tamu diperbarui.',
            'data'              => $stmt->fetch(),
            'biaya_ditagihkan'  => $biayaDitagihkan,
            'catatan'           => $biayaDitagihkan === 0 && (int) $tamu['biaya_tamu'] > 0
                ? 'Tidak ada tagihan berjalan yang bisa ditambah biaya (tagihan mungkin sudah menunggu verifikasi/lunas). Biaya tamu tetap tercatat pada laporan.'
                : null,
        ]);
    }

    if ($method === 'POST' && preg_match('#^/api/penghuni/(\d+)/checkout$#', $path, $m)) {
        requireRole($claims, 'pemilik');
        $idUser = (int) $m[1];

        $tagihanStmt = $pdo->prepare(
            'SELECT COUNT(*) AS jumlah,
                    COALESCE(SUM(nominal_pembayaran + biaya_tamu_pembayaran + denda_pembayaran), 0) AS total
             FROM kostasih_tr_pembayaran
             WHERE id_user = :uid
               AND status_pembayaran IN ("belum_bayar", "terlambat", "menunggu_verifikasi")'
        );
        $tagihanStmt->execute(['uid' => $idUser]);
        $tagihan = $tagihanStmt->fetch();
        if ((int) $tagihan['jumlah'] > 0) {
            respond(409, [
                'message' => 'Check-out ditolak: masih ada ' . (int) $tagihan['jumlah']
                    . ' tagihan belum lunas sebesar ' . formatRupiahText((int) $tagihan['total'])
                    . '. Selesaikan pembayaran atau tolak bukti bayar terlebih dahulu.',
                'tagihan_belum_lunas' => (int) $tagihan['jumlah'],
                'total_tagihan'       => (int) $tagihan['total'],
            ]);
        }

        $stmt = $pdo->prepare('SELECT id_kamar FROM kostasih_tr_hunian WHERE id_user = :uid AND status_sewa <> "check_out" LIMIT 1');
        $stmt->execute(['uid' => $idUser]);
        $hunian = $stmt->fetch();

        $pdo->prepare('UPDATE kostasih_tr_hunian SET status_sewa = "check_out", tgl_selesai_sewa = CURDATE() WHERE id_user = :uid')
            ->execute(['uid' => $idUser]);
        if ($hunian) {
            $pdo->prepare('UPDATE kostasih_md_kamar SET status_kamar = "siap_huni" WHERE id_kamar = :kid')
                ->execute(['kid' => (int) $hunian['id_kamar']]);
        }
        respond(200, ['message' => 'Penghuni berhasil check-out.']);
    }

    if ($method === 'GET' && $path === '/api/tamu') {
        if (isPenghuni($claims)) {
            $stmt = $pdo->prepare(
                'SELECT t.*, k.nomor_kamar, u.nama_user
                 FROM kostasih_tr_tamu_izin t
                 JOIN kostasih_md_kamar k ON k.id_kamar = t.id_kamar
                 JOIN kostasih_md_user u ON u.id_user = t.id_user
                 WHERE t.id_user = :uid
                 ORDER BY t.id_tamu DESC'
            );
            $stmt->execute(['uid' => (int) $claims['sub']]);
            respond(200, ['data' => $stmt->fetchAll()]);
        }
        $rows = $pdo->query(
            'SELECT t.*, k.nomor_kamar, u.nama_user
             FROM kostasih_tr_tamu_izin t
             JOIN kostasih_md_kamar k ON k.id_kamar = t.id_kamar
             JOIN kostasih_md_user u ON u.id_user = t.id_user
             ORDER BY t.id_tamu DESC'
        )->fetchAll();
        respond(200, ['data' => $rows]);
    }

    if ($method === 'POST' && $path === '/api/tamu') {
        $body = jsonBody();
        if (isPenghuni($claims)) {
            $body['id_user'] = (int) $claims['sub'];
        }
        $idUser = (int) ($body['id_user'] ?? 0);
        $idKamar = (int) ($body['id_kamar'] ?? 0);
        $jenis = trim((string) ($body['jenis_laporan'] ?? 'tamu_menginap'));
        $namaTamu = isset($body['nama_tamu']) ? trim((string) $body['nama_tamu']) : null;
        $jumlahTamu = (int) ($body['jumlah_tamu'] ?? ($jenis === 'tamu_menginap' ? 1 : 0));
        $lamaMalam = (int) ($body['lama_menginap_malam'] ?? ($jenis === 'tamu_menginap' ? 1 : 0));
        $tglMulai = trim((string) ($body['tgl_mulai'] ?? ''));
        $tglSelesai = trim((string) ($body['tgl_selesai'] ?? ''));
        $keterangan = isset($body['keterangan']) ? trim((string) $body['keterangan']) : null;

        if ($idUser <= 0 || $idKamar <= 0 || $tglMulai === '' || $tglSelesai === '') {
            respond(422, ['message' => 'Data penghuni, kamar, dan tanggal izin wajib diisi.']);
        }
        if (!in_array($jenis, ['tamu_menginap', 'izin_mudik'], true)) {
            respond(422, ['message' => 'Jenis laporan tidak valid.']);
        }
        if ($jenis === 'tamu_menginap' && ($namaTamu === null || $namaTamu === '')) {
            respond(422, ['message' => 'Nama tamu wajib diisi untuk laporan tamu menginap.']);
        }

        $biayaTamu = $jenis === 'tamu_menginap'
            ? 50000 * max(1, $jumlahTamu) * max(1, $lamaMalam)
            : 0;

        $stmt = $pdo->prepare(
            'INSERT INTO kostasih_tr_tamu_izin
               (id_user, id_kamar, jenis_laporan, nama_tamu, jumlah_tamu, lama_menginap_malam, biaya_tamu, tgl_mulai, tgl_selesai, keterangan, status_izin)
             VALUES
               (:uid, :kid, :jenis, :nama, :jml, :lama, :biaya, :mulai, :selesai, :ket, :status)'
        );
        $stmt->execute([
            'uid'     => $idUser,
            'kid'     => $idKamar,
            'jenis'   => $jenis,
            'nama'    => $jenis === 'tamu_menginap' ? $namaTamu : null,
            'jml'     => $jenis === 'tamu_menginap' ? max(1, $jumlahTamu) : 0,
            'lama'    => $jenis === 'tamu_menginap' ? max(1, $lamaMalam) : 0,
            'biaya'   => $biayaTamu,
            'mulai'   => $tglMulai,
            'selesai' => $tglSelesai,
            'ket'     => $keterangan,
            'status'  => 'menunggu',
        ]);

        $newId = (int) $pdo->lastInsertId();
        $rowStmt = $pdo->prepare(
            'SELECT t.*, k.nomor_kamar, u.nama_user
             FROM kostasih_tr_tamu_izin t
             JOIN kostasih_md_kamar k ON k.id_kamar = t.id_kamar
             JOIN kostasih_md_user u ON u.id_user = t.id_user
             WHERE t.id_tamu = :id
             LIMIT 1'
        );
        $rowStmt->execute(['id' => $newId]);
        $row = $rowStmt->fetch();

        respond(201, [
            'message' => 'Laporan tamu/izin berhasil dikirim.',
            'data'    => $row,
        ]);
    }

    // ------------------------------------------------------------------------
    // Panduan & Tata Tertib Kos
    // ------------------------------------------------------------------------
    if ($method === 'GET' && $path === '/api/panduan') {
        $rows = $pdo->query('SELECT * FROM kostasih_md_panduan ORDER BY urutan ASC, id_panduan ASC')->fetchAll();
        respond(200, ['data' => $rows]);
    }

    // ------------------------------------------------------------------------
    // Pengaturan Kos & Aturan Denda
    // ------------------------------------------------------------------------
    if ($method === 'GET' && $path === '/api/pengaturan') {
        $row = $pdo->query('SELECT * FROM kostasih_md_pengaturan LIMIT 1')->fetch();
        respond(200, ['data' => $row ?: []]);
    }

    if ($method === 'PUT' && $path === '/api/pengaturan/denda') {
        requireRole($claims, 'pemilik');
        $body = jsonBody();
        $aktif = !empty($body['denda_otomatis_aktif']) ? 1 : 0;
        $tgl = (int) ($body['tgl_jatuh_tempo_bulanan'] ?? 10);
        $tarif = (int) ($body['tarif_denda_harian'] ?? 20000);
        $toleransi = (int) ($body['batas_toleransi_hari'] ?? 1);

        $pdo->prepare(
            'UPDATE kostasih_md_pengaturan
             SET denda_otomatis_aktif = :aktif,
                 tgl_jatuh_tempo_bulanan = :tgl,
                 tarif_denda_harian = :tarif,
                 batas_toleransi_hari = :tol
             WHERE id_pengaturan = 1'
        )->execute([
            'aktif' => $aktif,
            'tgl'   => $tgl,
            'tarif' => $tarif,
            'tol'   => $toleransi,
        ]);

        $row = $pdo->query('SELECT * FROM kostasih_md_pengaturan WHERE id_pengaturan = 1')->fetch();
        respond(200, ['data' => $row]);
    }

    // --------------------------------------------------------------------
    // Berkas unggahan terproteksi: GET /api/berkas/{subdir}/{nama}
    // --------------------------------------------------------------------
    if ($method === 'GET' && preg_match('#^/api/berkas/([a-z]+)/([A-Za-z0-9._-]+)$#', $path, $m)) {
        $subDir = $m[1];
        $fileName = $m[2];
        $table = $subDir === 'bukti'
            ? 'kostasih_tr_pembayaran'
            : ($subDir === 'komplain'
                ? 'kostasih_tr_komplain'
                : ($subDir === 'kuitansi' ? 'kostasih_tr_pembayaran' : null));
        $column = match ($subDir) {
            'bukti'    => 'bukti_pembayaran',
            'komplain' => 'foto_komplain',
            'kuitansi' => 'kuitansi_pembayaran',
            default    => null,
        };
        if ($table === null || $column === null) {
            respond(404, ['message' => 'Berkas tidak ditemukan.']);
        }

        $stmt = $pdo->prepare("SELECT * FROM {$table} WHERE {$column} = :nama LIMIT 1");
        $stmt->execute(['nama' => $fileName]);
        $row = $stmt->fetch();
        if (!$row) {
            respond(404, ['message' => 'Berkas tidak ditemukan.']);
        }
        if (isPenghuni($claims) && (int) $row['id_user'] !== (int) $claims['sub']) {
            respond(403, ['message' => 'Akses berkas ditolak.']);
        }

        $filePath = dirname(__DIR__) . '/storage/uploads/' . $subDir . '/' . $fileName;
        if (!is_file($filePath)) {
            respond(404, ['message' => 'Berkas tidak ditemukan.']);
        }
        $ext = strtolower(pathinfo($filePath, PATHINFO_EXTENSION));
        $types = ['jpg' => 'image/jpeg', 'jpeg' => 'image/jpeg', 'png' => 'image/png', 'pdf' => 'application/pdf'];
        header('Content-Type: ' . ($types[$ext] ?? 'application/octet-stream'));
        header('Content-Length: ' . (string) filesize($filePath));
        readfile($filePath);
        exit;
    }

    respond(404, ['message' => "Endpoint {$method} {$path} tidak ditemukan."]);
} catch (Throwable $e) {
    respond(500, ['message' => 'Kesalahan server: ' . $e->getMessage()]);
}