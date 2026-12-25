# WindowSeat

[English](../README.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [العربية](README.ar.md) · **Bahasa Indonesia** · [Türkçe](README.tr.md)

> Terjemahan mesin, belum ditinjau oleh penutur asli. Versi bahasa Inggris ([README.md](../README.md)) adalah versi aslinya.

**Selalu ada pemandangan baru.**

WindowSeat memberi desktop Windows Anda wallpaper yang bergerak (video pendek yang berulang, seperti kereta yang lewat saat matahari terbenam atau salju yang turun di danau) dan menggantinya secara otomatis. Setiap wallpaper ditampilkan satu kali sebelum ada yang diulang.

> **Status: pengembangan selesai.** Versi 1 tersedia di [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) dan di [halaman rilis](../../../releases). Versi winget sedang menunggu peninjauan.

---

## Yang Anda perlukan

- Komputer dengan **Windows 10 atau Windows 11**
- Koneksi internet **hanya saat memasang**. Setelah itu semuanya berjalan tanpa internet.

WindowSeat memakai aplikasi gratis [Lively Wallpaper](https://github.com/rocksdanister/lively) untuk memutar video. Jika Anda belum punya, WindowSeat membuka halamannya di [Microsoft Store](https://apps.microsoft.com/detail/9ntm2qc6qws7) agar Anda bisa memasangnya.

## Memasang

Pilih satu cara. Ketiganya gratis dan memberi aplikasi yang sama.

- **Microsoft Store** (paling mudah): buka WindowSeat di [Microsoft Store](https://apps.microsoft.com/detail/9PMVWT0T163J) dan klik **Get**.
- **winget**: buka Terminal dan ketik `winget install SaadAgaria.WindowSeat`. *(Menunggu peninjauan. Belum tersedia.)*
- **Unduh**: ambil **`Windowseat-Setup.exe`** dari [halaman Releases](../../../releases) lalu klik dua kali file tersebut.
  - Jika Windows menampilkan *"Windows protected your PC"*, klik **More info**, lalu **Run anyway**. Pesan ini muncul untuk aplikasi baru yang belum banyak dikenal. Anda bisa membaca seluruh kode WindowSeat di halaman ini.

Anda tidak perlu kata sandi administrator.

Saat pertama kali Anda membuka WindowSeat, layar sambutan menanyakan dua hal:

1. **Kapan wallpaper harus berganti?**
2. **Unduh paket wallpaper awal?** Ini koleksi gratis wallpaper domain publik (ukurannya ditampilkan di samping kotak). Kotak ini awalnya tidak dicentang: centang jika Anda ingin wallpaper ini. Jika Anda hanya ingin memakai video sendiri, biarkan kosong.

Klik **Mulai**, dan wallpaper pertama Anda muncul.

## Aplikasi WindowSeat

Buka **WindowSeat** dari menu Start. Semuanya ada di satu tempat:

- **Wallpaper**: lihat semua wallpaper di folder Anda, pratinjau, dan pasang yang Anda suka sekarang juga.
- **Pengaturan**: pilih kapan dan bagaimana wallpaper berganti.
- **Cari wallpaper lainnya**: situs yang bagus dan rekomendasi saya sendiri.
- **Tentang**: versi, kredit, dan lisensi.

Anda tidak perlu membiarkan aplikasi tetap terbuka. Wallpaper tetap berganti setelah Anda menutupnya.

## Pilih kapan wallpaper berganti

Di aplikasi, buka **Pengaturan** dan pilih salah satu:

| Pilihan | Yang terjadi |
|---|---|
| **Saat saya membangunkan atau membuka kunci komputer** *(bawaan)* | Wallpaper baru saat Anda menyalakan, membangunkan, atau membuka kunci komputer |
| **Sekali sehari** | Satu wallpaper baru per hari |
| **Setiap beberapa jam** | Anda memilih berapa jam |
| **Hanya saat saya menyalakan komputer** | Wallpaper baru hanya setelah Anda masuk (sign in) |
| **Tidak pernah (saya ganti sendiri)** | Gunakan **Ganti wallpaper sekarang** kapan pun Anda mau |

Untuk menghentikan pergantian otomatis sementara, pilih **Tidak pernah (saya ganti sendiri)**. Saat Anda ingin menyalakannya lagi, pilih opsi yang biasa Anda pakai dan klik **Simpan**.

## Menambah atau menghapus wallpaper

- **Tambahkan milik Anda:** klik **Buka folder wallpaper saya** di aplikasi dan masukkan file video (`.mp4`, `.webm`) ke dalamnya. WindowSeat menemukannya secara otomatis.
- **Hapus satu:** hapus dari folder itu.
- **Hapus semua wallpaper awal:** hapus folder **Starter pack**.
- **Dapatkan wallpaper awal nanti:** klik **Unduh wallpaper awal** di halaman Wallpaper pada aplikasi.

## Temukan lebih banyak wallpaper

Buka **Cari wallpaper lainnya** di aplikasi, atau buka halaman ini (dalam bahasa Inggris):

- [Situs terbaik untuk wallpaper](wallpaper-sites.md): tempat bagus untuk mengunduh wallpaper animasi, dan cara tetap aman saat melakukannya.
- [Rekomendasi saya](my-recommendations.md): wallpaper animasi favorit saya, masing-masing dengan tautan ke halaman tempat Anda bisa mengunduhnya.

Unduh sebuah video, lalu masukkan ke folder wallpaper Anda. Itu saja.

## Ganti sekarang juga

- Klik **Ganti wallpaper sekarang** di aplikasi atau di menu Start, atau
- tekan **Ctrl + Alt + W**.

## Aksesibilitas

- Anda bisa memakai seluruh WindowSeat dengan keyboard.
- Aplikasi ini berfungsi dengan Windows Narrator dan pembaca layar lain. Hanya Narrator yang diuji.
- Aplikasi ini mengikuti kontras tinggi Windows dan mendukung bahasa dari kanan ke kiri. Bahasa Arab yang diuji.
- Tersedia dalam 13 bahasa.
- Pratinjau video hanya untuk dilihat. Semua yang ditampilkannya bisa Anda lakukan dari daftar dan tombol.
- Tekan **Ctrl + Alt + W** dari mana saja untuk mengganti wallpaper.

## Mencopot pemasangan

Buka **Settings → Apps → Installed apps** di Windows, cari **WindowSeat**, lalu klik **Uninstall**. WindowSeat menghapus semua yang ditambahkannya. Lively Wallpaper tetap terpasang; Anda bisa menghapusnya dengan cara yang sama jika mau.

## Privasi Anda

- WindowSeat **tidak pernah terhubung ke internet dengan sendirinya**. Tidak ada akun, iklan, pelacakan, atau pemeriksaan pembaruan.
- Ia hanya online dalam satu kasus, dan hanya jika Anda setuju: untuk mengunduh paket wallpaper awal dari halaman GitHub proyek ini.
- Mengklik **Dapatkan Lively Wallpaper** membuka halaman Microsoft Store Lively di browser Anda. WindowSeat tidak memasang Lively untuk Anda.
- Paket awal diperiksa dengan sidik jari (SHA256) sebelum diekstrak. Jika tidak cocok persis, paket dihapus, sehingga Anda hanya mendapat file yang kami terbitkan.
- Wallpaper dan pengaturan Anda tetap ada di komputer Anda.
- Ia hanya berjalan dengan akun pengguna Anda, tidak pernah sebagai administrator.
- Jika Anda memasang dari Microsoft Store atau winget, keduanya bisa memperbarui WindowSeat untuk Anda. Itu dilakukan oleh Store atau winget, bukan oleh WindowSeat.
- Lively Wallpaper adalah aplikasi terpisah dengan pemeriksaan pembaruannya sendiri. Lihat [halaman Lively](https://github.com/rocksdanister/lively) untuk detailnya.

## Pertanyaan

**Apakah ini memperlambat komputer atau menguras baterai?**
Lively menjeda video saat ada game atau aplikasi layar penuh yang terbuka, dan Anda bisa membuatnya menjeda saat memakai baterai di pengaturan Lively. WindowSeat sendiri hanya berjalan sekitar satu detik saat mengganti wallpaper. Aplikasinya hanya berjalan selama Anda membukanya.

**Saya punya dua layar. Apa yang terjadi?**
Anda bisa menampilkan wallpaper yang sama di semua layar, atau yang berbeda di setiap layar (di Pengaturan).

**Bisakah saya memakai foto sendiri?**
Bisa. Gambar dan GIF juga berfungsi, selama Lively dapat memutarnya.

## Berkontribusi

Terjemahan, saran wallpaper, dan laporan bug sangat disambut. Lihat [CONTRIBUTING.md](../CONTRIBUTING.md) (dalam bahasa Inggris). Cara termudah untuk membantu adalah memeriksa terjemahan bahasa Anda sendiri.

## Kredit

- Dibuat oleh **Saad Agaria**.
- Pemutaran wallpaper oleh [Lively Wallpaper](https://github.com/rocksdanister/lively) karya rocksdanister.
- Semua wallpaper di paket awal berstatus domain publik. Pembuat dan sumber masing-masing tercantum di [`packs/starter/pack.csv`](../packs/starter/pack.csv) dan di `credits.txt` dalam folder Starter pack Anda.
- Wallpaper di halaman rekomendasi adalah milik pembuatnya dan tidak disertakan dalam WindowSeat.

## Lisensi

Kode WindowSeat dirilis di bawah [Lisensi Apache 2.0](../LICENSE). Lihat [NOTICE](../NOTICE) untuk kredit.
