# Laporan Black Box Testing KosAsih Mobile

**Target:** Aplikasi Flutter KosAsih + REST API PHP/MySQL lokal
**Tanggal:** 2026-12-03
**Scope:** BB-01–BB-18 pada Tabel 3, SK-01–SK-07 pada Tabel 4, alur UI pemilik dan penghuni, API, database persistence, validasi, pembayaran, tiket, tamu, dan kamar.
**Environment:** Android Emulator `emulator-5554`, Android 17 API 37, backend `http://127.0.0.1:8000`, MySQL `kosasih`.

## Ringkasan

| Hasil | Jumlah |
|---|---:|
| Sesuai | 11 |
| Tidak sesuai | 4 |
| Partial / perlu catatan | 3 |
| **Total BB** | **18** |

| Security | Hasil |
|---|---:|
| Sesuai | 2/7 |
| Tidak sesuai | 5/7 |

**Penilaian:** Alur login, validasi, pembayaran, tamu, dan CRUD dasar berjalan. Security REST API belum layak rilis: endpoint sensitif tidak memeriksa token/role dan berkas upload terbuka. Alur kirim tiket dari UI gagal karena ID user hardcode tidak cocok dengan database.

## Matriks BB-01–BB-18

| ID | Status | Hasil aktual |
|---|---|---|
| BB-01 | Sesuai | Login pemilik HTTP 200, role `pemilik`, dashboard tampil. |
| BB-02 | Sesuai | Login penghuni HTTP 200, role `penghuni`, beranda tampil. |
| BB-03 | Sesuai | Password salah HTTP 401, pesan `Email atau kata sandi salah.` tampil. |
| BB-04 | Sesuai | Kolom kosong HTTP 422; UI menampilkan `Email dan kata sandi wajib diisi.`. |
| BB-05 | **Tidak sesuai pada UI** | Submit tiket lengkap dari Flutter menghasilkan HTTP 500; DB tidak membuat tiket. API JSON langsung menghasilkan HTTP 201. |
| BB-06 | Sesuai | Tiket kosong ditolak HTTP 422; UI menampilkan `Judul keluhan dan deskripsi kerusakan wajib diisi.`. |
| BB-07 | Partial | Status tiket berhasil `menunggu → sedang_diperbaiki → selesai`; FCM push tidak terbukti dari backend PHP. |
| BB-08 | Sesuai terbatas | Tagihan lunas fixture memiliki denda Rp0. Tidak ada fixture Hari-H khusus. |
| BB-09 | Tidak dapat diverifikasi | Tidak ada endpoint/fixture tanggal H+1. |
| BB-10 | Tidak dapat diverifikasi | Tidak ada endpoint/fixture tanggal H+10. |
| BB-11 | Sesuai | Tagihan lunas tidak menambah denda; contoh id 103 tetap `lunas`, denda `0`. |
| BB-12 | Partial | Reminder tercatat di tabel notifikasi; FCM push tidak dikirim oleh router PHP. |
| BB-13 | Sesuai | Upload JPG/PNG valid menghasilkan `menunggu_verifikasi`; file tersimpan. |
| BB-14 | Sesuai API | Format `.exe` ditolak HTTP 422, `Format file tidak didukung.`. |
| BB-15 | Partial | Verifikasi menghasilkan status `lunas` dan nama e-kuitansi. File PDF fisik tidak dibuat; hanya nama file tersimpan di DB. |
| BB-16 | **Tidak sesuai** | Pengumuman tersimpan HTTP 201, tetapi router tidak membuat notifikasi untuk seluruh penghuni dan tidak mengirim FCM. |
| BB-17 | Sesuai | Lapor tamu UI berhasil; status `MENUNGGU`, biaya Rp50.000, DB tersimpan. |
| BB-18 | Sesuai | Tambah kamar valid menghasilkan HTTP 201 dan row baru; dialog Tambah Unit Kamar di UI berhasil mengirim form dan muncul toast `Unit Kamar Baru Berhasil Ditambahkan!`. |

## Matriks SK-01–SK-07

| ID | Status | Hasil aktual |
|---|---|---|
| SK-01 | **Tidak sesuai** | Token penghuni pada `GET /api/pembayaran` melihat 6 tagihan semua pengguna, HTTP 200; seharusnya HTTP 403. |
| SK-02 | Sesuai terbatas | Field nominal/denda kiriman diabaikan saat upload; nilai DB tidak berubah. Namun endpoint pembebasan denda tanpa otorisasi mengubah tagihan milik user lain. |
| SK-03 | **Tidak sesuai** | Token penghuni dapat `POST /api/kamar`, HTTP 201; seharusnya HTTP 403. |
| SK-04 | **Tidak sesuai** | `GET /api/pembayaran` tanpa token HTTP 200; seharusnya HTTP 401. |
| SK-05 | **Tidak sesuai** | `/auth/me` menolak token rusak HTTP 401, tetapi `/pembayaran` menerima token rusak HTTP 200. Validasi token tidak konsisten. |
| SK-06 | Sesuai | Registrasi menyimpan bcrypt `$2y$...`, panjang hash 60; plaintext tidak tersimpan. |
| SK-07 | **Tidak sesuai** | GET berkas upload tanpa token HTTP 200; berkas dapat diunduh tanpa kontrol otorisasi. |

## Temuan Prioritas

### Issue 1 — Endpoint pembayaran dan kamar tidak memakai autentikasi/role

- **Severity:** Critical
- **Category:** Security / Functional
- **Dampak:** User tanpa login dapat membaca tagihan. Penghuni dapat membuat kamar dan mengubah data operasional.
- **Bukti:** `GET /api/pembayaran` tanpa token HTTP 200; token penghuni `POST /api/kamar` HTTP 201; token penghuni membebaskan denda tagihan user lain HTTP 200.
- **Perbaikan:** Pasang middleware autentikasi pada seluruh endpoint privat. Validasi role pemilik. Validasi kepemilikan `id_user`/`id_pembayaran` di server.

### Issue 2 — Berkas upload publik tanpa authorization

- **Severity:** Critical
- **Category:** Security
- **Dampak:** Bukti pembayaran dan dokumen sensitif dapat diunduh user lain atau anonim.
- **Bukti:** GET `/uploads/bukti/<file>` tanpa header token HTTP 200.
- **Perbaikan:** Simpan file di luar web root atau sajikan melalui controller terproteksi dengan pemeriksaan owner/role. Jangan expose nama file langsung.

### Issue 3 — Submit tiket Flutter mengirim user ID salah

- **Severity:** High
- **Category:** Functional
- **Dampak:** Penghuni tidak dapat membuat tiket dari UI.
- **Akar masalah:** `lib/pages/laporan_aduan_page.dart` line 119 mengirim `idUser: 2`; database dummy memiliki user penghuni Bagus dengan ID `12`, bukan `2`. Backend kemudian gagal foreign key dan mengembalikan HTTP 500. Pesan error dari server tidak selalu tampil sebagai feedback ke user.
- **Bukti:** Screenshot `BB-05-tiket-lengkap.png`; server log `POST /api/komplain [500]`.
- **Perbaikan:** Ambil `id_user`, `id_kamar`, dan identitas dari `AuthBloc`/session user aktif. Jangan hardcode identitas penghuni.

### Issue 4 — Broadcast tidak fan-out notifikasi

- **Severity:** High
- **Category:** Functional
- **Dampak:** Pengumuman tercatat, tetapi penghuni tidak otomatis menerima notifikasi.
- **Bukti:** `POST /api/pengumuman` HTTP 201, tetapi tidak ada insert ke `kostasih_tr_notifikasi` untuk penghuni dan tidak ada pengiriman FCM di router PHP.
- **Perbaikan:** Transaksi insert notifikasi per penghuni aktif + worker/provider FCM. Pastikan idempotensi agar broadcast tidak dobel.

### Issue 5 — E-kuitansi hanya nama file, PDF tidak dibuat

- **Severity:** High
- **Category:** Functional
- **Dampak:** UI mengklaim PDF terbit/siap diunduh, tetapi file fisik tidak tersedia.
- **Bukti:** DB menyimpan `e_kuitansi_a-04_101.pdf`; tidak ada generator/penyimpanan PDF pada endpoint verifikasi.
- **Perbaikan:** Generate PDF nyata, simpan di storage privat, expose endpoint download terproteksi, lalu verifikasi file ada sebelum mengembalikan sukses.

### Issue 6 — Perhitungan denda boundary belum bisa diuji end-to-end

- **Severity:** Medium
- **Category:** Functional / Testability
- **Dampak:** BB-09 dan BB-10 tidak dapat dibuktikan karena tidak ada fixture tanggal H+1/H+10 atau endpoint simulasi tanggal.
- **Perbaikan:** Tambahkan fixture deterministik atau clock injection untuk test. Uji Hari-H, H+1, H+10, toleransi, dan lunas pascajatuh tempo.

## Bukti Screenshot

- Login pemilik: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-01-login-pemilik.png`
- Login penghuni: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-02-login-penghuni.png`
- Login salah: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-03-login-salah.png`
- Validasi login kosong: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-04-validasi-kosong.png`
- Tiket gagal dari UI: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-05-tiket-lengkap.png`
- Validasi tiket kosong: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-06-tiket-kosong.png`
- Upload bukti valid: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-13-upload-berhasil.png`
- Lapor tamu berhasil: `MEDIA:D:/kuliah/unsika/semester 5/Pemrograman berbasis mobile/kostasih_mobile/qa-blackbox/screenshots/BB-17-tamu-berhasil.png`

## Coverage dan Batasan

### Diuji

- Login pemilik/penghuni, password salah, validasi kosong.
- Dashboard pemilik dan beranda penghuni pada Android Emulator.
- Navigasi tab pemilik: Beranda, Verifikasi, Komplain, Pengumuman, Kelola.
- Navigasi penghuni: Beranda, Tagihan, Aduan, Panduan.
- Tiket: validasi, submit API, perubahan status.
- Tagihan: nominal, denda tersimpan, upload bukti, verifikasi.
- Broadcast/pengumuman, tamu, kamar.
- API authorization, token invalid, password hash, akses file.
- Persistence DB setelah state-changing action.

### Belum bisa dibuktikan

- Push FCM nyata pada perangkat.
- PDF e-kuitansi nyata karena backend belum membuat file.
- Perhitungan denda H+1 dan H+10 karena fixture/clock test tidak tersedia.
- Pengujian UI owner tambah kamar end-to-end setelah sesi emulator berpindah; endpoint API sudah diuji HTTP 201.

## Status Setelah Testing

- Database `kosasih` di-reset ke `database/kosasih_schema_dummy.sql` setelah API mutation.
- File upload QA sudah dihapus dari `backend/public/uploads`.
- Server backend lokal tetap berjalan di port 8000.
- Tidak ada source code proyek yang diubah selama pengujian.

## Verifikasi Teknis

- `flutter analyze`: **No issues found!**
- `flutter test`: **14 tests passed**
- Backend health: `GET /api/health` → HTTP 200, `{"status":"ok","database":"kosasih"}`

## Checklist Retest Setelah Perbaikan

1. Login sebagai `admin.buasih@kosasih.com` / `password` → dashboard pemilik tampil.
2. Login sebagai `bagus@email.com` / `password` → beranda penghuni tampil.
3. Dari Aduan, isi judul + deskripsi lalu KIRIM → HTTP 201, tiket milik user aktif berstatus `menunggu`.
4. Dari Aduan, kosongkan judul/deskripsi lalu KIRIM → pesan validasi tampil tanpa HTTP 500.
5. Sebagai penghuni, `GET /api/pembayaran` → HTTP 403/401 dan hanya tagihan milik sendiri boleh terlihat melalui endpoint khusus.
6. Tanpa token, `GET /api/pembayaran` → HTTP 401.
7. Token penghuni ke `POST /api/kamar` → HTTP 403 dan tidak ada row baru.
8. GET file bukti pembayaran tanpa token → HTTP 401/403.
9. Verifikasi pembayaran → status `lunas`, file PDF fisik ada dan download terproteksi.
10. Buat broadcast → seluruh penghuni aktif memiliki notifikasi dan menerima FCM satu kali.
11. Uji denda Hari-H, H+1, H+10, dan tagihan lunas setelah jatuh tempo dengan fixture tanggal deterministik.
12. Jalankan ulang `flutter analyze` dan `flutter test`.
