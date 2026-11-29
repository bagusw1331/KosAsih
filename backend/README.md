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
