# Laporan Black Box Testing & Status Perbaikan KosAsih

**Tanggal uji awal:** 2026-12-03
**Tanggal perbaikan:** 2026-12-04
**Lingkungan:** Android Emulator (API 37), backend PHP 8.5 + MySQL `kosasih`, Flutter `develop`

## 1. Hasil Uji Awal (baseline)

| Kelompok | Sesuai | Tidak sesuai |
|---|---:|---:|
| BB-01–BB-18 (fungsional) | 11 | 4 (BB-05, BB-09, BB-10, BB-16) |
| SK-01–SK-07 (keamanan API) | 2 | 5 |

Temuan utama: endpoint tanpa autentikasi, berkas bukti bayar terbuka, tiket aduan gagal karena `id_user` hardcode, broadcast tanpa fan-out notifikasi, e-kuitansi tanpa PDF, dan denda tidak dihitung server.

## 2. Perbaikan yang Sudah Dikerjakan

| Temuan | Perbaikan | Commit |
|---|---|---|
| Tiket aduan HTTP 500 | Identitas diambil dari `AuthBloc` sesi aktif, bukan `idUser: 2` | `21f1b06` |
| Chat WA tidak membuka WhatsApp | `url_launcher` + skema `whatsapp://` dengan fallback `https://wa.me` | `4254f84` |
| SK-01/SK-03/SK-04/SK-05 | Gate JWT untuk semua endpoint non-publik; `401` tanpa token, `403` peran salah | `6d14a4c` |
| SK-02 (manipulasi denda) | Endpoint bebas denda/verifikasi hanya untuk pemilik | `6d14a4c` |
| SK-07 (berkas terbuka) | Upload dipindah ke `backend/storage`, disajikan `/api/berkas/...` dengan cek kepemilikan | `6d14a4c` |
| BB-16 broadcast tanpa notifikasi | Insert notifikasi transaksional untuk seluruh penghuni aktif | `89f24f0` |
| BB-15 e-kuitansi tanpa PDF | Generator PDF nyata + wajib ada sebelum respons sukses | `aac4d0f` |
| BB-08–BB-12 denda & pengingat | `backend/bin/scheduler.php`: denda harian, pembekuan, pengingat H-7/H-3/Hari-H | `e843500` |

## 3. Verifikasi Setelah Perbaikan

- **SK-01–SK-07:** 16/16 pemeriksaan sesuai (401 tanpa token, 403 lintas peran, isolasi data per penghuni, berkas terproteksi, password bcrypt).
- **BB-05:** tiket tersimpan (id 18, `id_user` 12, status `menunggu`).
- **BB-08:** Hari-H → denda Rp0.
- **BB-09:** H+1 → Rp20.000 (1 hari).
- **BB-10:** H+10 → Rp200.000 (10 hari).
- **BB-11:** tagihan lunas / menunggu verifikasi tidak ditambah denda.
- **BB-12:** pengingat H-7, H-3, Hari-H tercatat dan idempoten (tidak dobel saat dijalankan ulang).
- **BB-15:** PDF 1 halaman terbit; unduh 200 untuk pemilik tagihan, 403 penghuni lain, 401 tanpa token.
- **BB-16:** 7 notifikasi untuk 7 penghuni aktif dari satu siaran.
- **UI:** login penghuni (Beranda/Tagihan/Aduan) dan pemilik (Dashboard/Verifikasi/Kelola) normal dengan auth aktif.
- `flutter test`: 14 passed. `flutter analyze`: 5 info lama, tanpa error.

## 4. Yang Belum Selesai

- Push FCM nyata (butuh kredensial Firebase server); notifikasi saat ini hanya tercatat di tabel.
- Re-run penuh 25 skenario di build final untuk memperbarui Tabel 3 dan Tabel 4 naskah JATISI.
- 5 peringatan `info` analyzer (`unnecessary_import`, `unnecessary_underscores`).

## 5. Berkas Bukti

Screenshot ada di `qa-blackbox/screenshots/` (login, dashboard, aduan, tagihan, kelola kamar, pindah kamar, chat WA, verifikasi bayar).
