# HISAB — starter PWA

Starter aplikasi buku kas multi-user berbahasa laporan Arab.

## Isi paket
- `index.html`: antarmuka web responsif, login Supabase, daftar hisab, input transaksi, riwayat, preview dan cetak PDF.
- `schema.sql`: struktur database, trigger profil, dan Row Level Security.
- `manifest.webmanifest`: metadata instalasi PWA.
- `sw.js`: service worker dasar (shell cache).

## Menyiapkan backend online
1. Buat project di Supabase.
2. Buka SQL Editor dan jalankan seluruh `schema.sql`.
3. Buat user pertama melalui Authentication > Users (invite atau add user).
4. Jalankan query promosi admin di bagian akhir `schema.sql`, ganti email contoh dengan email admin.
5. Login ke aplikasi dengan akun admin.
6. Buat hisab pertama. Untuk mengundang petugas: buat akun melalui Supabase Authentication, lalu tambahkan baris `ledger_members` dengan `ledger_id`, `user_id`, dan role `petugas`.
7. Hosting folder ini pada HTTPS (mis. GitHub Pages, Netlify, atau Vercel). Buka aplikasi, masukkan Project URL dan anon/publishable key dari Supabase.

## PDF
Pada Preview laporan, pilih **Cetak / Simpan PDF**, lalu pilih **Save as PDF** pada dialog cetak Android/desktop. Laporan mencakup semua transaksi yang dapat diakses dalam hisab, dari awal sampai terbaru.

## Catatan keamanan dan tahap berikutnya
- Jangan pernah menaruh Supabase `service_role` key di browser.
- RLS wajib aktif; jangan menonaktifkannya.
- Ini adalah starter MVP, belum audit-ready. Sebelum dipakai untuk pembukuan resmi, perlu diuji dengan akun admin/petugas terpisah, aturan pengeditan, backup, dan validasi saldo.
- Saat ini semua petugas yang menjadi anggota hisab dapat menambahkan transaksi; hanya admin yang dapat menghapus transaksi. Skema awal membatasi pembuatan hisab untuk admin.
- Penambahan anggota dan pembuatan akun petugas sebaiknya dikembangkan menjadi panel manajemen pengguna pada iterasi berikutnya.
