# KosAsih Backend REST API (PHP 8.3 + MySQL)

Backend REST API ringan untuk menghubungkan aplikasi Flutter **KosAsih** ke database MySQL `kosasih`.

## Prasyarat
- PHP 8.1+ dengan ekstensi `pdo_mysql` aktif (sudah tersedia di Laragon/XAMPP).
- MySQL `kosasih` sudah di-import dari `database/kosasih_schema_dummy.sql`.

## Menjalankan Server Lokal
Dari root folder project `KosAsih`:

```powershell
php -S 0.0.0.0:8000 -t backend/public
```

Konfigurasi default koneksi database (bisa diubah lewat environment variable `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASS`, `JWT_SECRET`):
- Host: `127.0.0.1:3306`
- Database: `kosasih`
- User: `root` (tanpa password)

## Uji Cepat
```powershell
curl http://127.0.0.1:8000/api/health
```

> Untuk Emulator Android, URL ke localhost laptop adalah `http://10.0.2.2:8000/api` (sudah menjadi default di `lib/core/constants/app_constants.dart`).

## Autentikasi & Otorisasi
- Semua endpoint selain `GET /api/health`, `POST /api/auth/login`, `POST /api/auth/register`, dan `POST /api/auth/reset-password` wajib mengirim header `Authorization: Bearer <token>`.
- Token tanpa hak / kedaluwarsa menghasilkan `401`; peran yang tidak berhak menghasilkan `403`.
- Penghuni hanya dapat membaca tagihan, komplain, tamu, dan notifikasi miliknya; `id_user` tiket/tamu diambil dari token, bukan dari body.
- Bukti bayar, foto komplain, dan e-kuitansi disimpan di `backend/storage/uploads/` (di luar web root) dan dilayani `GET /api/berkas/{bukti|komplain|kuitansi}/{nama}` dengan cek kepemilikan.

## Penjadwal Harian (Denda & Pengingat)
`backend/bin/scheduler.php` menghitung denda keterlambatan dan mencatat pengingat H-7, H-3, serta Hari-H.

```powershell
php backend/bin/scheduler.php
php backend/bin/scheduler.php --date=2026-10-23   # simulasi tanggal untuk pengujian
```

Denda dibekukan untuk tagihan berstatus `menunggu_verifikasi`, `lunas`, `ditolak`, atau yang dendanya sudah dibebaskan. Pengingat tidak pernah dobel untuk judul yang sama.

Daftarkan ke Windows Task Scheduler (jalankan tiap hari 00:05):

```powershell
schtasks /Create /SC DAILY /ST 00:05 /TN "KosAsih Scheduler" /TR "\"D:\INFORMATIC\laragon\bin\php\php-8.5.10-Win32-vs17-x64\php.exe\" \"D:\kuliah\unsika\semester 5\Pemrograman berbasis mobile\kostasih_mobile\backend\bin\scheduler.php\"" /F
```

Di Linux/macOS, tambahkan ke crontab:

```cron
5 0 * * * php /path/ke/backend/bin/scheduler.php >> /path/ke/backend/storage/scheduler.log 2>&1
```
