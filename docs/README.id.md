# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · **Bahasa Indonesia** · [Türkçe](README.tr.md)

> Terjemahan mesin, belum ditinjau oleh penutur asli. Versi bahasa Inggris ([README.md](../README.md)) adalah versi aslinya.

**Pemandangan baru setiap kali Anda membuka laptop.**

WindowSeat memberi desktop Windows Anda wallpaper yang bergerak (video pendek yang berulang, seperti kereta yang lewat saat matahari terbenam atau salju yang turun di danau) dan menggantinya secara otomatis. Setiap wallpaper ditampilkan satu kali sebelum ada yang diulang.

> **Status: dalam pengembangan.** Belum siap dipasang. Halaman ini menjelaskan cara kerja WindowSeat nantinya.

---

## Yang Anda perlukan

- Komputer dengan **Windows 10 atau Windows 11**
- Koneksi internet **hanya saat memasang**. Setelah itu semuanya berjalan tanpa internet.

WindowSeat memakai aplikasi gratis [Lively Wallpaper](https://github.com/rocksdanister/lively) untuk memutar video. Jika Anda belum punya, installer akan mengambilnya dari sumber resmi.

## Memasang

1. Unduh **`Windowseat-Setup.exe`** dari [halaman Releases](../../../releases).
2. Klik dua kali file tersebut.
   - Jika Windows menampilkan *"Windows protected your PC"*, klik **More info**, lalu **Run anyway**. Pesan ini muncul untuk aplikasi baru yang belum banyak dikenal. Anda bisa membaca seluruh kode WindowSeat di halaman ini.
3. Pilih **kapan wallpaper harus berganti**.
4. Biarkan **"Unduh paket wallpaper awal"** tercentang jika Anda ingin koleksi wallpaper gratis yang siap pakai (ukurannya ditampilkan di samping kotak). Hapus centangnya jika Anda hanya ingin memakai video sendiri.
5. Klik **Install**.

Itu saja. Anda tidak perlu kata sandi administrator.

## Pilih kapan wallpaper berganti

Buka **Pengaturan WindowSeat** dari menu Start dan pilih salah satu:

| Pilihan | Yang terjadi |
|---|---|
| **Setiap kali saya kembali ke komputer** *(bawaan)* | Wallpaper baru saat Anda menyalakan, membangunkan, atau membuka kunci komputer |
| **Sekali sehari** | Satu wallpaper baru per hari |
| **Setiap beberapa jam** | Anda memilih berapa jam |
| **Hanya saat saya menyalakan komputer** | Wallpaper baru hanya setelah Anda masuk (sign in) |
| **Tidak pernah (saya ganti sendiri)** | Gunakan **Ganti wallpaper sekarang** kapan pun Anda mau |

## Menambah atau menghapus wallpaper

- **Tambahkan milik Anda:** klik **Buka folder wallpaper saya** di Pengaturan dan masukkan file video (`.mp4`, `.webm`) ke dalamnya. WindowSeat menemukannya secara otomatis.
- **Hapus satu:** hapus dari folder itu.
- **Hapus semua wallpaper awal:** hapus folder **Starter pack**.
- **Dapatkan wallpaper awal nanti:** klik **Unduh wallpaper awal** di Pengaturan.

## Temukan lebih banyak wallpaper

Klik **Temukan lebih banyak wallpaper** di Pengaturan, atau buka halaman ini (dalam bahasa Inggris):

- [Situs terbaik untuk wallpaper](wallpaper-sites.md): tempat bagus untuk mengunduh wallpaper animasi, dan cara tetap aman saat melakukannya.
- [Rekomendasi saya](my-recommendations.md): wallpaper animasi favorit saya, masing-masing dengan tautan ke halaman tempat Anda bisa mengunduhnya.

Unduh sebuah video, lalu masukkan ke folder wallpaper Anda. Itu saja.

## Ganti sekarang juga

- Klik **Ganti wallpaper sekarang** di menu Start, atau
- tekan **Ctrl + Alt + W**.

## Mencopot pemasangan

Buka **Settings → Apps → Installed apps** di Windows, cari **WindowSeat**, lalu klik **Uninstall**. WindowSeat menghapus semua yang ditambahkannya. Lively Wallpaper tetap terpasang; Anda bisa menghapusnya dengan cara yang sama jika mau.

## Privasi Anda

- WindowSeat **tidak pernah terhubung ke internet dengan sendirinya**. Tidak ada akun, iklan, pelacakan, atau pemeriksaan pembaruan.
- Ia hanya online dalam dua kasus, dan hanya jika Anda setuju:
  - untuk memasang Lively jika Anda belum punya;
  - untuk mengunduh paket wallpaper awal dari halaman GitHub proyek ini.
- Paket awal diperiksa dengan sidik jari (SHA256) sebelum diekstrak. Jika tidak cocok persis, paket dihapus, sehingga Anda hanya mendapat file yang kami terbitkan.
- Wallpaper dan pengaturan Anda tetap ada di komputer Anda.
- Ia hanya berjalan dengan akun pengguna Anda, tidak pernah sebagai administrator.
- Lively Wallpaper adalah aplikasi terpisah dengan pemeriksaan pembaruannya sendiri. Lihat [halaman Lively](https://github.com/rocksdanister/lively) untuk detailnya.

## Pertanyaan

**Apakah ini memperlambat komputer atau menguras baterai?**
Lively menjeda video saat ada game atau aplikasi layar penuh yang terbuka, dan Anda bisa membuatnya menjeda saat memakai baterai di pengaturan Lively. WindowSeat sendiri hanya berjalan sekitar satu detik saat mengganti wallpaper.

**Saya punya dua layar. Apa yang terjadi?**
Anda bisa menampilkan wallpaper yang sama di semua layar, atau yang berbeda di setiap layar (di Pengaturan).

**Bisakah saya memakai foto sendiri?**
Bisa. Gambar dan GIF juga berfungsi, selama Lively dapat memutarnya.

## Kredit

- Pemutaran wallpaper oleh [Lively Wallpaper](https://github.com/rocksdanister/lively) karya rocksdanister.
- Semua wallpaper di paket awal berstatus domain publik. Pembuat dan sumber masing-masing tercantum di [`packs/starter/pack.csv`](../packs/starter/pack.csv) dan di `credits.txt` dalam folder Starter pack Anda.
- Wallpaper di halaman rekomendasi adalah milik pembuatnya dan tidak disertakan dalam WindowSeat.

## Lisensi

Kode WindowSeat dirilis di bawah [Lisensi Apache 2.0](../LICENSE).
