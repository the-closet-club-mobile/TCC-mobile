# The Closet Club (TCC) Mobile

**Aplikasi Mobile Komunitas Fashion untuk Mendukung Gerakan Slow Fashion dan Conscious Shopping.**

The Closet Club (TCC) Mobile adalah versi *mobile* dari platform media sosial dan barter busana The Closet Club yang menghubungkan para pecinta gaya hidup berkelanjutan (*sustainable living*). Aplikasi ini dibangun dengan Flutter dan terhubung ke situs web TCC dari Proyek Tengah Semester melalui *web service* Django REST Framework sehingga pertukaran pakaian (*swap/barter*), lemari digital (*digital closet*), inspirasi *outfit feed*, dan komunikasi langsung dapat diakses langsung dari ponsel.

[**Situs Web The Closet Club**](https://faiz-yusuf51-the-closet-club.pws.cs.ui.ac.id) · [**Desain Figma**](https://www.figma.com/design/J0qX3Zzg8MoB0V0tbXXUo8/TCC-mobile) · [**Download APK**](https://github.com/the-closet-club-mobile/TCC-mobile/releases/latest/download/the-closet-club.apk)

---

## Daftar Isi

- [Gambaran Umum Proyek](#gambaran-umum-proyek)
- [Fitur Utama](#fitur-utama)
- [Peran Pengguna](#peran-pengguna)
- [Alur Integrasi Data Mobile dan Web](#alur-integrasi-data-mobile-dan-web)
- [Screenshot dan Demonstrasi](#screenshot-dan-demonstrasi)
- [Teknologi dan API](#teknologi-dan-api)
- [Panduan Instalasi](#panduan-instalasi)
- [Modul Proyek dan Anggota Tim](#modul-proyek-dan-anggota-tim)
- [Desain Proyek](#desain-proyek)
- [Deployment](#deployment)
- [AI Disclosure](#ai-disclosure)

---

## Gambaran Umum Proyek

Industri *fast fashion* mendorong kebiasaan konsumtif yang menghasilkan jutaan ton limbah pakaian setiap tahunnya. Banyak pakaian berkualitas baik berakhir menumpuk di lemari dan jarang terpakai.

**The Closet Club (TCC)** hadir sebagai solusi *circular fashion* berbasis komunitas. Melalui aplikasi *mobile* ini, pengguna dapat:
1. Membagikan dan menjelajahi inspirasi *outfit* harian pada feed sosial media.
2. Mengatalogkan koleksi busana pribadi ke dalam *digital closet*.
3. Menandai pakaian tertentu untuk dibarter (*swap*) kepada pengguna lain.
4. Berkomunikasi langsung melalui *chat* untuk membahas detail pakaian dan menyepakati serah terima.

Seluruh data aplikasi tetap tersimpan di situs web Django dari Proyek Tengah Semester. Aplikasi Flutter tidak memiliki data statis dan hanya mengambil serta mengirim data melalui *endpoint* Django REST Framework.

---

## Fitur Utama

### 1. Login, Profile, & Reputation (`accounts`)
Mengelola sistem identitas akun pengguna, keamanan sesi, penanda verifikasi resmi, serta penilaian kredibilitas berbasis transaksi.
- Registrasi, login/logout, dan profil pengguna yang terhubung ke sesi Django.
- Badge verifikasi akun dan rata-rata rating ulasan dari transaksi swap yang telah selesai.

### 2. Feed & Clothing Post (`feed`)
Kanal interaksi sosial utama yang menampilkan inspirasi busana harian dan pakaian yang tersedia untuk pertukaran.
- Menjelajahi katalog foto *outfit* dan busana dengan kartu pakaian yang informatif.
- Fitur pencarian dan filter pakaian berdasarkan kategori, ukuran, atau status ketersediaan.

### 3. Lemari Digital (*My Closet*) (`closet`)
Ruang personal bagi setiap pengguna terdaftar untuk menginventarisasi pakaian mereka.
- Daftar pakaian dalam bentuk grid berisi foto, nama, ukuran, kondisi, dan status ketersediaan, lengkap dengan pencarian, filter status, dan *pull-to-refresh*.
- Operasi CRUD pakaian: menambah pakaian dengan foto dari galeri atau kamera, mengubah data dan foto, mengubah status ketersediaan, serta menghapus pakaian.
- Status pakaian: koleksi pribadi, tersedia untuk barter, barter dengan tambahan biaya (*top-up*), diberikan gratis, dan sudah terbarter. Pakaian yang sedang dalam proses swap atau sudah ditukar terkunci sehingga tidak dapat dihapus atau diubah statusnya.
- Katalog publik: pengguna lain dapat melihat pakaian yang sedang ditawarkan melalui profil publik pemiliknya.
- Tombol *View Closet* pada kartu swap di chat membuka katalog publik lawan bicara.

### 4. Percakapan Langsung (*Chat*) (`chat`)

Modul *Chat* merupakan sarana komunikasi privat antarpengguna yang memungkinkan penyampaian informasi dan pembahasan detail pakaian sebelum proses pertukaran dilakukan. Sistem komunikasi ini menerapkan mekanisme *polling* secara berkala untuk memperbarui pesan dan informasi percakapan secara otomatis, sebagaimana diterapkan pada versi web.

Fungsionalitas yang disediakan dalam modul ini meliputi:

- **Pengelolaan daftar percakapan**, yang menampilkan pratinjau pesan terakhir, waktu pengiriman pesan, jumlah pesan yang belum dibaca, status verifikasi pengguna, serta penanda permintaan percakapan. Daftar ini juga dilengkapi fitur pencarian dan mekanisme pembaruan otomatis setiap 5 detik.
- **Inisiasi percakapan**, yang memungkinkan pengguna memulai komunikasi dengan pengguna lain melalui fitur pencarian. Modul lain juga dapat mengarahkan pengguna langsung ke ruang percakapan melalui fungsi `openChatWithUser` pada `lib/modules/chat/chat_launcher.dart`. Fungsi ini dipakai oleh tombol *Interested* pada modul Feed, yang sekaligus mengirim barang yang dibahas sehingga ruang obrolan menampilkan banner barang, serta tombol *Chat* pada daftar permintaan di modul Swap.
- **Pengelolaan pesan**, yang mendukung pengiriman pesan teks, pembalasan pesan, pengeditan dan penghapusan pesan, penandaan status pesan telah dibaca maupun diedit, pengelompokan pesan berdasarkan tanggal, serta penyediaan pilihan balasan cepat (*quick replies*).
- **Berbagi informasi lokasi**, yang memungkinkan pengguna mencari dan membagikan lokasi pertemuan dengan memanfaatkan layanan OpenStreetMap Nominatim. Pencarian dilengkapi filter berdasarkan kategori lokasi, yaitu stasiun, minimarket, dan halte, serta fitur untuk membuka lokasi pada peta.
- **Pengiriman lampiran**, yang mendukung pengunggahan gambar melalui galeri maupun pengambilan gambar menggunakan kamera, serta pengiriman dokumen dengan batas ukuran maksimal 10 MB.
- **Integrasi proses pertukaran (*swap*)**, melalui kartu swap yang ditampilkan dalam ruang percakapan. Kartu ini menyajikan informasi barang yang diminta dan ditawarkan, status pertukaran, serta pilihan tindakan yang disesuaikan dengan peran pengguna dan tahapan pertukaran. Tindakan yang tersedia meliputi *Agree*, *Decline*, *Cancel request*, *Start exchange*, *Confirm exchanged*, *Request cancellation*, *Approve cancellation*, dan *Continue swap*. Setiap tindakan dihubungkan dengan logika bisnis pada modul Swap di Django. Penerima permintaan juga dapat menekan **View Closet** untuk membuka katalog publik pakaian milik pengaju melalui modul Closet, serta **Propose Item** untuk memilih barang penukar melalui halaman *counter-offer* milik modul Swap.
- **Pengelolaan keamanan percakapan**, yang mencakup mekanisme penerimaan permintaan percakapan, pemblokiran dan pembukaan blokir pengguna, pelaporan pengguna maupun pesan, serta penghapusan percakapan dari daftar percakapan pengguna.
- **Penanganan kondisi sistem**, yang mencakup penanganan sesi pengguna yang kedaluwarsa, kegagalan koneksi ke server, serta kondisi ketika daftar percakapan atau pesan tidak memiliki data untuk ditampilkan.
- **Profil lawan bicara**, yang menampilkan rating, jumlah ulasan, dan status verifikasi pada bagian atas ruang obrolan. Pengguna dapat mengetuk nama lawan bicara untuk membuka profil publiknya.

### 5. Barter & Pertukaran (*Swap / Barter*) (`swap`)
Manajemen siklus hidup transaksi barter busana dari pengajuan hingga selesai.
- Alur transaksi terstruktur: pemilihan item yang diinginkan → penawaran item penukar → status permintaan (*Pending*, *Counter offered*, *Accepted*, *In progress*, *Declined*, *Cancelled*, *Completed*).

---

## Peran Pengguna

| Peran | Hak Akses | Aksi yang Diizinkan | Aksi yang Dibatasi |
|---|---|---|---|
| **Tamu (*Guest / Anonymous*)** | *Read-only* pada konten publik | Menjelajahi *feed outfit*, melihat lemari digital publik pengguna lain, menggunakan pencarian dan filter barang. | Mengunggah pakaian/outfit, mengakses menu obrolan (*chat*), mengajukan barter pakaian, memberikan ulasan/rating, mengedit profil. |
| **Pengguna Terdaftar (*Registered User*)** | Hak penuh (*Authenticated*) | Seluruh akses tamu, mengelola *My Closet*, memposting ke *feed*, mengirim pesan via *chat*, mengajukan permohonan *swap*, mengajukan verifikasi akun, serta memberi ulasan transaksi. | Mengubah status verifikasi secara mandiri tanpa persetujuan admin panel. |

---

## Alur Integrasi Data Mobile dan Web

Data aplikasi tetap tersimpan pada basis data situs web Django di PWS dari Proyek Tengah Semester. Aplikasi Flutter mengaksesnya melalui *web service* yang dibangun dengan **Django REST Framework** di dalam proyek Django yang sama.

1. **Login:** Pengguna masuk dari aplikasi, lalu Django membuat sesi dan mengirimkan *session cookie*.
2. **Penyimpanan Sesi:** Objek `CookieRequest` dari paket `pbp_django_auth` menyimpan cookie tersebut dan menyertakannya pada setiap permintaan berikutnya. Objek ini dibagikan ke seluruh modul melalui `Provider`.
3. **Pemanggilan Asinkron:** Setiap modul memanggil *endpoint* DRF miliknya menggunakan `async` dan `await`.
4. **Pemrosesan di Django:** Django memvalidasi sesi, membaca atau menulis data pada basis data yang sama dengan situs web, lalu membalas dalam format JSON.
5. **Penampilan Data:** Aplikasi mengubah JSON menjadi model Dart dan menampilkannya melalui *widget*.

Karena situs web dan aplikasi *mobile* memakai basis data yang sama, pesan yang dikirim dari satu sisi langsung terlihat di sisi lainnya. Autentikasi *endpoint* memakai `CsrfExemptSessionAuthentication` karena klien *mobile* tidak memiliki token CSRF seperti halaman web.

Pada modul Chat, mekanisme komunikasi antara aplikasi Flutter dan backend Django diimplementasikan melalui beberapa tahapan. Proses diawali ketika antarmuka Flutter memanggil `ChatService` untuk mengirimkan permintaan ke backend melalui `CookieRequest`. Permintaan tersebut kemudian diproses oleh *view* Django REST Framework (DRF) yang terdapat pada direktori `chat/api/`.

Dalam pemrosesan permintaan, *view* DRF memanfaatkan kembali fungsi-fungsi bantu yang telah didefinisikan dalam `chat/views.py`, meliputi pemeriksaan keanggotaan pengguna dalam percakapan, status pemblokiran antarpengguna, dan visibilitas pesan. Pendekatan ini bertujuan untuk memastikan konsistensi penerapan aturan bisnis antara platform web dan aplikasi Flutter.

Selanjutnya, data hasil pemrosesan dikonversi ke dalam format JSON menggunakan *serializer*. Data tersebut diterima oleh aplikasi Flutter dan diubah menjadi objek pesan melalui metode `Message.fromJson` sebelum ditampilkan pada antarmuka menggunakan `ListView`. Sementara itu, pengelolaan daftar percakapan dilakukan oleh `ConversationsProvider` yang menerapkan pola `ChangeNotifier`. Provider ini bertanggung jawab untuk memperbarui data percakapan secara berkala melalui mekanisme *polling* setiap 5 detik sehingga informasi yang ditampilkan pada aplikasi tetap diperbarui secara otomatis. Ruang obrolan memperbarui pesan secara terpisah setiap 4 detik selama layar tersebut terbuka.

### Daftar Endpoint Modul Chat

Modul Chat menyediakan sejumlah *endpoint* REST API yang digunakan untuk menghubungkan aplikasi Flutter dengan layanan backend Django. Setiap *endpoint* memiliki fungsi spesifik dalam mendukung pengelolaan percakapan, pertukaran pesan, berbagi informasi, serta integrasi proses *swap*. Rincian *endpoint* beserta metode HTTP dan fungsionalitasnya disajikan pada tabel berikut.

| Method | Endpoint | Fungsi |
|---|---|---|
| GET | `/chat/api/conversations/` | Mengambil daftar percakapan yang dimiliki oleh pengguna yang sedang login. |
| POST | `/chat/api/conversations/start/` | Memulai atau membuka percakapan dengan pengguna lain, termasuk menentukan barang yang menjadi topik pembahasan. |
| GET | `/chat/api/conversations/<id>/messages/` | Mengambil informasi percakapan, profil lawan bicara, status pemblokiran, dan pesan terbaru. |
| POST | `/chat/api/conversations/<id>/messages/` | Mengirim pesan teks, dengan dukungan fitur balasan terhadap pesan tertentu. |
| POST | `/chat/api/conversations/<id>/accept/` | Menerima permintaan percakapan dari pengguna lain. |
| POST | `/chat/api/conversations/<id>/delete/` | Menghapus percakapan dari daftar milik pengguna. |
| POST | `/chat/api/conversations/<id>/block/` | Memblokir pengguna lain dalam percakapan. |
| POST | `/chat/api/conversations/<id>/unblock/` | Membatalkan pemblokiran terhadap pengguna lain. |
| POST | `/chat/api/conversations/<id>/report/` | Mengirim laporan terhadap pengguna atau pesan tertentu. |
| GET | `/chat/api/conversations/<id>/places/` | Mencari lokasi pertemuan berdasarkan kata kunci dan kategori tempat. |
| POST | `/chat/api/conversations/<id>/location/` | Mengirimkan informasi lokasi pertemuan melalui percakapan. |
| POST | `/chat/api/conversations/<id>/attach/` | Mengunggah lampiran berupa gambar atau dokumen. |
| POST | `/chat/api/conversations/<id>/swap/<swap_id>/<action>/` | Menjalankan tindakan terhadap kartu *swap*, meliputi `accept`, `decline`, `cancel`, `keep`, `start`, dan `complete`. |
| POST | `/chat/api/messages/<id>/edit/` | Mengubah isi pesan teks yang dikirim oleh pengguna sendiri. |
| POST | `/chat/api/messages/<id>/delete/` | Menghapus pesan milik pengguna sendiri. |
| GET | `/chat/api/users/` | Mencari pengguna lain sebagai tujuan untuk memulai percakapan baru. |

Seluruh *endpoint* pada modul Chat menerapkan autentikasi sehingga hanya dapat diakses oleh pengguna yang telah login. Selain itu, sistem menerapkan pembatasan akses berdasarkan keanggotaan percakapan. Permintaan dari pengguna yang bukan merupakan peserta percakapan akan menghasilkan respons HTTP 404 (*Not Found*). Sementara itu, permintaan pengiriman pesan ketika salah satu pengguna memblokir pengguna lainnya akan ditolak dengan respons HTTP 403 (*Forbidden*). Kesalahan yang terjadi selama pemrosesan permintaan disampaikan melalui respons JSON dengan atribut `detail` yang berisi informasi kesalahan.

### Daftar Endpoint Modul Accounts

| Method | Endpoint | Fungsi |
|---|---|---|
| POST | `/api/accounts/auth/register/` | Mendaftarkan akun pengguna baru beserta unggahan foto profil opsional. |
| POST | `/api/accounts/auth/login/` | Melakukan autentikasi pengguna dan membuat sesi login (*session cookie*). |
| POST | `/api/accounts/auth/logout/` | Menghapus sesi login pengguna yang sedang aktif. |
| GET | `/api/accounts/users/` | Mengambil daftar seluruh pengguna yang terdaftar, diurutkan berdasarkan *username*. |
| GET, PUT, PATCH | `/api/accounts/profile/` | Melihat dan memperbarui data profil pengguna yang sedang login (termasuk foto profil, bio, dan lokasi). |
| POST | `/api/accounts/delete/` | Menghapus akun pengguna secara permanen setelah konfirmasi *username* dan kata sandi. |
| GET | `/api/accounts/users/<username>/` | Melihat detail profil publik pengguna lain berdasarkan *username*. |
| GET | `/api/accounts/users/<username>/reviews/` | Mengambil daftar ulasan (*review*) yang diterima oleh pengguna tertentu, diurutkan dari yang terbaru. |
| POST | `/api/accounts/reviews/<review_id>/edit/` | Mengubah isi ulasan dan *rating* (1–5) milik sendiri dalam batas waktu 24 jam setelah ulasan dikirim. |
| GET, POST | `/api/accounts/verification/` | Melihat status pengajuan verifikasi (`GET`) serta mengajukan permohonan verifikasi akun centang biru (`POST`). |

Seluruh *endpoint* pengelolaan profil, hapus akun, pengajuan verifikasi, serta pengeditan ulasan hanya dapat diakses oleh pengguna yang telah login (*authenticated*).

---

### Daftar Endpoint Modul Closet

| Method | Endpoint | Fungsi |
|---|---|---|
| GET | `/closet/api/items/` | Daftar pakaian milik pengguna yang login, terbaru dulu. Filter opsional: `q`, `size`, `condition`, `status`. |
| POST | `/closet/api/items/` | Menambah pakaian (multipart: foto wajib, nama, ukuran, kondisi, status, deskripsi). |
| GET | `/closet/api/items/<id>/` | Detail satu pakaian milik pengguna (milik orang lain menerima 404). |
| PATCH | `/closet/api/items/<id>/` | Mengubah data, foto, atau status ketersediaan. Status terkunci jika item sedang dalam swap. |
| DELETE | `/closet/api/items/<id>/` | Menghapus pakaian (409 jika sedang dalam swap atau sudah ditukar). |
| GET | `/closet/api/users/<username>/items/` | Katalog publik pakaian yang ditawarkan pengguna lain (dipakai tombol View Closet di chat). |

Endpoint selain katalog publik hanya dapat diakses setelah login.

---

### Daftar Endpoint Modul Swap

| Method | Endpoint | Fungsi |
|---|---|---|
| GET | `/swap/api/items/` | Mengambil daftar barang pengguna lain yang tersedia untuk barter; barang yang sudah direservasi dan pengguna yang saling memblokir tidak ditampilkan. |
| POST | `/swap/api/requests/` | Mengajukan permintaan *swap* baru dengan payload JSON `{"requested_item": <id>}`. Permintaan aktif yang sama dikembalikan tanpa membuat duplikat. |
| GET | `/swap/api/requests/incoming/` | Mengambil daftar permintaan *swap* masuk milik pengguna yang sedang login. |
| GET | `/swap/api/requests/outgoing/` | Mengambil daftar permintaan *swap* keluar milik pengguna yang sedang login. |
| GET | `/swap/api/requests/<id>/counter/` | Mengambil pilihan barang untuk *counter-offer* beserta informasi barang yang diminta. |
| POST | `/swap/api/requests/<id>/counter/` | Mengirim *counter-offer* dengan data `offered_item`, serta `top_up_payer` dan `top_up_amount` apabila terdapat tambahan *top-up*. |
| POST | `/swap/api/requests/<id>/actions/<action>/` | Menjalankan aksi transaksi (`accept`, `decline`, `cancel`, `start`, `complete`, atau `keep`) sesuai status transaksi dan peran pengguna. |
| POST | `/swap/api/requests/<id>/review/` | Mengirimkan ulasan setelah transaksi *swap* berstatus selesai (*Completed*), dengan field `rating` dan `komentar`. |
| GET | `/swap/api/interests/` | Mengambil daftar *Interested*, mencakup data barang, status ketersediaan, serta ID dan status *request* yang aktif. |
| POST | `/swap/api/interests/<id>/remove/` | Menghapus barang dari daftar *Interested* tanpa membatalkan permintaan *swap* yang sudah ada. |

Seluruh *endpoint* pada modul Swap wajib login (*authenticated*). Dari tab Swap, pengguna dapat menelusuri barang yang tersedia, menandai barang pada daftar *Interested*, mengajukan *swap* baru, merespons atau mengajukan *counter-offer*, memperbarui status pertukaran hingga selesai, serta memberikan ulasan transaksi.

### Daftar Endpoint Modul Feed

| Method | Endpoint | Fungsi |
|---|---|---|
| GET, POST | `/api/feed/posts/` | Melihat daftar postingan outfit (mendukung pencarian, filter, pengurutan, dan paginasi) serta membuat postingan baru (POST wajib login). |
| GET, DELETE | `/api/feed/posts/<id>/` | Melihat detail satu postingan beserta pakaian yang ditandai, dan menghapus postingan milik sendiri (DELETE wajib login). |
| POST | `/api/feed/posts/<id>/like/` | Menyukai atau membatalkan suka pada sebuah postingan (wajib login). |
| GET | `/api/feed/my-clothes/` | Daftar pakaian milik pengguna yang sedang login, untuk ditandai pada postingan baru (wajib login). |
| GET | `/api/feed/stats/` | Jumlah outfit, pakaian yang ditawarkan, dan anggota untuk banner Feed. |

Endpoint `GET /api/feed/posts/`, `GET /api/feed/posts/<id>/`, dan `/api/feed/stats/` dapat diakses tanpa login. Pembuatan dan penghapusan postingan, like, serta `/api/feed/my-clothes/` hanya dapat diakses setelah login. Daftar postingan menerima parameter `q` (caption, username, atau nama pakaian), `sort` (`new`, `popular`, `oldest`), `size`, `condition`, dan `offer` (boleh diulang), serta `page` (9 postingan per halaman). Pembuatan postingan memakai `multipart/form-data` dengan field `image`, `caption`, dan `clothes`.

---

## Screenshot dan Demonstrasi
 
> *Berkas gambar visual antarmuka dan GIF demonstrasi aplikasi berada di direktori `docs/gifs/` dan `docs/screenshots/`.*
 
### Tamu, Login, dan Feed
Tanpa login, pengguna tetap dapat menjelajahi konten publik. Fitur yang membutuhkan akun mengarahkan pengguna untuk login. Setelah login, pengguna dapat menjelajahi feed, memakai pencarian dan filter, melihat detail postingan, dan menekan *Interested* untuk membuka chat dengan pemilik pakaian.
 
<p align="center">
  <img src="docs/gifs/flow-feed.gif" width="240" alt="Alur tamu, login, dan feed">
</p>
 
### Lemari Digital (My Closet)
Menambah pakaian dengan foto, melihat detail, mengubah status ketersediaan, lalu menghapus pakaian.
 
<p align="center">
  <img src="docs/gifs/flow-closet.gif" width="240" alt="Alur My Closet">
</p>
 
### Alur Swap / Barter
Dari pengajuan swap, permintaan masuk dan keluar, hingga kesepakatan di kartu swap pada chat.
 
<p align="center">
  <img src="docs/gifs/flow-swap.gif" width="240" alt="Alur swap">
</p>
 
### Ruang Percakapan (Chat)
Daftar percakapan, pengiriman pesan, dan berbagi lokasi.
 
<p align="center">
  <img src="docs/gifs/flow-chat.gif" width="240" alt="Alur chat">
</p>
 
### Profil Pengguna dan Ulasan Reputasi
<p align="center">
  <img src="docs/screenshots/profile.jpeg" width="240" alt="Profil pengguna dan ulasan">
</p>
 
### Sinkronisasi Data Mobile dan Web
Data yang ditambahkan dari aplikasi langsung muncul di situs web, karena keduanya memakai basis data Django yang sama.
 
<p align="center">
  <img src="docs/gifs/flow-web-mobile-sync.gif" alt="Sinkronisasi mobile dan web">
</p>
 
### Video Promosi & Demonstrasi Aplikasi
Tonton video promosi dan demonstrasi alur penggunaan **The Closet Club (TCC) Mobile & Web** melalui tautan berikut:

▶️ **[Tonton Video Promosi The Closet Club](https://drive.google.com/file/d/1iP0d_N9QF2gK470exfiyLR4EaYPqcjsv/view?usp=sharing)**
---


## Teknologi dan API

### Teknologi yang Digunakan (*Technology Stack*)

- **Aplikasi Mobile:** Flutter 3.50 dan Dart 3.14.
- **Antarmuka:** Widget Material melalui paket `material_ui`, dengan tipografi Gloock dan Work Sans melalui `google_fonts`.
- **Manajemen State dan Komunikasi Jaringan:** Menggunakan `provider` untuk mengelola *state* aplikasi dan menyediakan mekanisme berbagi data sesi serta daftar percakapan melalui `ChangeNotifier`. Autentikasi berbasis cookie ditangani menggunakan `pbp_django_auth` melalui `CookieRequest`, sedangkan pustaka `http` digunakan untuk mendukung proses pengunggahan berkas ke server.
- **Integrasi Fitur Perangkat:** Menggunakan `image_picker` untuk memilih atau mengambil foto melalui kamera, `file_picker` untuk memilih dokumen dari perangkat, serta `url_launcher` untuk membuka tautan lokasi pada aplikasi peta.
- **Backend:** Python dan Django Framework (v5.x) dari Proyek Tengah Semester, ditambah Django REST Framework untuk *web service*.
- **Database:** PostgreSQL pada PWS (*production*) dan SQLite untuk pengembangan lokal.

---

## Panduan Instalasi

Ikuti petunjuk di bawah ini untuk menjalankan TCC Mobile pada komputer lokal Anda.

### Prasyarat
- Flutter SDK 3.50 atau versi yang lebih baru.
- Git.
- Android Studio dengan Android Emulator, atau perangkat Android fisik.

### Langkah-langkah Menjalankan Aplikasi

**1. Clone repositori Git**
```bash
git clone https://github.com/the-closet-club-mobile/TCC-mobile.git
cd the_closet_club_mobile
```

**2. Pasang seluruh dependensi proyek**
```bash
flutter pub get
```

**3. Konfigurasi Alamat Backend**

Secara default, aplikasi menggunakan alamat backend PWS yang dikonfigurasi melalui variabel `pwsBaseUrl` pada berkas `lib/core/api_config.dart`. Apabila ingin menjalankan aplikasi dengan backend Django lokal melalui Android Emulator, alamat backend perlu disesuaikan menggunakan `10.0.2.2` sebagaimana dijelaskan pada langkah 4.

**4. Jalankan aplikasi pada emulator**
```bash
flutter emulators --launch <EMULATOR_ID>
flutter run
```

Untuk memakai Django lokal (`python manage.py runserver`) pada emulator:
```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

---

## Modul Proyek dan Anggota Tim

### Pembagian Modul Utama

| Modul | Penanggung Jawab | Deskripsi Tanggung Jawab |
|---|---|---|
| **Login, Profile, & Reputation** (`accounts`) | Ria Lavenia Kharissa — 2506543905 | Autentikasi pengguna, profil, pengajuan verifikasi, serta ulasan reputasi pada aplikasi *mobile*. |
| **Feed & Clothing Post** (`feed`) | Nauval Adiva Daneshwara — 2506623074 | Katalog busana umum, filter/search item, serta interaksi minat item. |
| **My Closet** (`closet`) | Nadya Alyssa Azzahra — 2506599270 | Manajemen inventaris pakaian pribadi pengguna (CRUD pakaian, status ketersediaan barter). |
| **Chat** (`chat`) | Faiz Yusuf Elriki — 2506607921 | Pengembangan sistem komunikasi privat antarpengguna untuk mendukung koordinasi sebelum pertukaran barang, meliputi pengiriman pesan, berbagi lokasi dan lampiran, integrasi kartu *swap*, serta fitur keamanan berupa pemblokiran dan pelaporan pengguna. Pembaruan pesan dilakukan secara berkala melalui mekanisme *polling*. |
| **Swap / Barter** (`swap`) | Naila Husna Teguh Suasono — 2506620444 | Alur pengajuan tukar busana, negosiasi barter barang, dan penentuan kesepakatan akhir. |

### Modul Bersama / Integrasi Global

| Komponen Bersama | Kontributor | Deskripsi Implementasi |
|---|---|---|
| **Kerangka Aplikasi dan Navigasi** | Faiz Yusuf Elriki | Pengembangan struktur direktori berbasis modul, implementasi navigasi bawah (*bottom navigation*), konfigurasi tema warna dan tipografi TCC melalui `app_theme.dart`, pengaturan alamat server melalui `api_config.dart`, integrasi ikon aplikasi, serta penyediaan mekanisme pengelolaan sesi bersama menggunakan `CookieRequest`. |

### Pembagian Tugas Non-Modul (Dokumentasi & Publikasi)

| Peran / Tugas | Kontributor | Deskripsi Tanggung Jawab |
|---|---|---|
| **Penyusunan Dokumentasi (`README.md`)** | Ria Lavenia Kharissa | Menyusun, merapikan, dan melengkapi struktur dokumentasi proyek pada repositori GitHub. |
| **Produksi Video Promosi & Demonstrasi** | Nauval Adiva Daneshwara & Naila Husna Teguh Suasono | Merancang alur demonstrasi video promosi gabungan yang menampilkan fungsionalitas aplikasi *mobile* dan situs web The Closet Club. |
| **Dokumentasi Visual & Aset Demonstrasi (*Screenshot* & *GIF*)** | Nadya Alyssa Azzahra | Mengambil tangkapan layar (*screenshot*) antarmuka setiap modul, serta merekam animasi demonstrasi fitur (*GIF*) untuk disematkan pada `README.md`. |
---

## Desain Proyek

Referensi desain purwarupa (*wireframe* dan *high-fidelity mockups*) aplikasi The Closet Club tersedia pada tautan Figma berikut:

[**Buka Desain The Closet Club di Figma**](https://www.figma.com/design/J0qX3Zzg8MoB0V0tbXXUo8/TCC-mobile)

---

## Deployment

Backend The Closet Club telah dideploy dan dapat diakses publik melalui Platform Web Service (PWS) Fasilkom UI:

**Tautan Situs Web Aktif:** [https://faiz-yusuf51-the-closet-club.pws.cs.ui.ac.id](https://faiz-yusuf51-the-closet-club.pws.cs.ui.ac.id)

**Tautan APK (GitHub Release):** [Unduh `the-closet-club.apk` (Latest)](https://github.com/the-closet-club-mobile/TCC-mobile/releases/latest/download/the-closet-club.apk) · [Lihat Semua Rilis](https://github.com/the-closet-club-mobile/TCC-mobile/releases)

---

## AI Disclosure

### Modul Feed

- **Nama & NPM**: Nauval Adiva Daneshwara — 2506623074
- **Tool AI**: ChatGPT
- **Link Chat**: (https://chatgpt.com/share/6b196267-7074-83ec-807d-479c316a2317)

Dalam pengembangan modul Feed, saya menggunakan AI sebagai alat bantu untuk menerjemahkan rancangan Figma dan fungsionalitas Feed versi web ke dalam aplikasi mobile berbasis Flutter. AI dimanfaatkan untuk membantu proses pengembangan tampilan, pengolahan data postingan, integrasi fitur, serta penyesuaian pengalaman pengguna agar sesuai dengan kebutuhan aplikasi.

AI membantu memberikan alternatif pendekatan dan penjelasan teknis selama proses pengembangan. Namun, saran yang diberikan tidak selalu dapat langsung diterapkan karena perlu disesuaikan dengan struktur proyek, dependensi, serta mekanisme autentikasi yang telah digunakan. Oleh karena itu, setiap rekomendasi dievaluasi dan disesuaikan secara mandiri sebelum diterapkan ke dalam kode aplikasi.

- **Cakupan Penggunaan**:
  - **Pengembangan Tampilan Feed**: Memanfaatkan AI untuk membantu membangun halaman utama Feed, kartu outfit, tampilan detail postingan, dan formulir pembuatan postingan berdasarkan rancangan Figma.
  - **Pengolahan Data Postingan**: Meminta bantuan dalam menyusun model data dan `FeedService` untuk mengambil, menampilkan, membuat, serta menghapus postingan melalui Django REST Framework.
  - **Fitur Eksplorasi Outfit**: Menggunakan AI untuk mengembangkan fitur pencarian, pengurutan, dan filter postingan berdasarkan kategori pakaian, ukuran, kondisi, serta jenis penawaran.
  - **Interaksi Pengguna**: Memanfaatkan AI untuk membantu implementasi fitur like dan unlike, penampilan detail outfit, serta pemilihan dan penandaan pakaian dari modul Closet ketika membuat postingan.
  - **Debugging**: Meminta bantuan untuk mengidentifikasi dan memperbaiki kendala pada tampilan Flutter, pemrosesan data JSON, komunikasi API, serta proses pengunggahan gambar.

- **Keterbatasan dan Penyesuaian Manual**:
  - **Penyesuaian Desain**: Hasil implementasi AI disesuaikan kembali dengan rancangan Figma dan konsistensi desain aplikasi.
  - **Integrasi Fitur**: Penyesuaian dilakukan agar data postingan, gambar, dan pakaian yang ditandai dapat terhubung dengan backend serta modul Closet.
  - **Validasi Fungsionalitas**: Setiap fitur diperiksa dan diuji untuk memastikan pencarian, filter, like, pembuatan postingan, dan penghapusan postingan berjalan sesuai kebutuhan.

Seluruh keputusan terkait desain akhir, implementasi fitur, dan integrasi modul ditentukan oleh saya sendiri. AI digunakan sebagai alat bantu pengembangan, sedangkan proses evaluasi, pengujian, dan tanggung jawab atas hasil akhir tetap berada pada saya.


### Modul Login, Profile, & Reputation

- **Nama & NPM**: Ria Lavenia Kharissa — 2506543905
- **Tool AI**: Gemini 
- **Link Chat**: https://share.gemini.google/kmIpe2wMRvUS

Dalam pengembangan modul Login, Profile, & Reputation (`accounts`) pada aplikasi mobile, saya memanfaatkan AI sebagai sarana konsultasi teknis untuk memahami arsitektur aplikasi, merancang integrasi antara Flutter dan Django REST Framework (DRF), serta membantu proses implementasi dan pemecahan masalah. Pemanfaatan AI mencakup perencanaan struktur layar autentikasi dan profil, pengembangan *endpoint* API akun, pengelolaan sesi pengguna, hingga integrasi tampilan ulasan serta profil publik yang sebelumnya telah tersedia pada versi web.

AI membantu memberikan alternatif pendekatan dan penjelasan teknis selama proses pengembangan. Namun, saran yang diberikan tidak selalu dapat langsung diterapkan karena perlu disesuaikan dengan struktur proyek, aturan bisnis dari versi web, serta antarmuka yang dirancang pada Figma. Oleh karena itu, setiap rekomendasi dievaluasi dan disesuaikan secara mandiri sebelum diterapkan ke dalam kode aplikasi.

- **Cakupan Penggunaan**:
  - **Perencanaan Alur dan Antarmuka Modul**: Memanfaatkan AI untuk memetakan kebutuhan modul `accounts` pada aplikasi mobile berdasarkan fungsionalitas versi web dan rancangan antarmuka Figma. Diskusi juga mencakup penyusunan alur perpindahan layar mulai dari registrasi, login, profil pribadi, edit profil, pengajuan verifikasi, penghapusan akun, hingga profil publik pengguna lain.
  - **Pengembangan Backend dan REST API**: Meminta bantuan dalam merancang *serializer* serta *view* Django REST Framework pada direktori `accounts/` (`serializers.py`, `api_views.py`, dan `api_urls.py`). Pembahasan mencakup implementasi autentikasi berbasis sesi melalui `CookieRequest`, unggahan foto profil, pembaruan data profil, pengajuan verifikasi akun, penghapusan akun secara permanen, daftar ulasan pengguna, serta pengeditan ulasan dalam batas waktu 24 jam.
  - **Implementasi Antarmuka Flutter**: Menggunakan AI untuk mempelajari dan menyusun struktur komponen antarmuka pada direktori `lib/modules/auth/screens/`, meliputi `AuthScreen`, `RegisterScreen`, `ProfileScreen`, `EditProfileScreen`, `DeleteAccountScreen`, `PublicProfileScreen`, dan `UserClosetScreen` untuk menampilkan lemari publik pengguna lain.
  - **Pengelolaan Sesi dan Interaksi Antarmodul**: Berdiskusi mengenai penerapan `CookieRequest` melalui `Provider` untuk menjaga status login tetap konsisten, mekanisme *callback* perpindahan tab otomatis saat login dan logout berhasil, serta penyambungan tombol *View Closet* pada profil publik dengan layanan modul `closet`.
  - **Pemecahan Masalah dan Debugging**: Memanfaatkan AI untuk menelusuri berbagai kendala selama pengembangan, termasuk penyelesaian konflik penggabungan kode pada `pubspec.yaml`, perbaikan galat respons HTML akibat kekurangan impor (`timedelta` dan `BasicAuthentication`) pada `EditReviewAPIView`, penambahan *field* `reviews_given` pada `UserSerializer`, serta penanganan pemeriksaan `context.mounted` pada proses asinkron di Flutter.

- **Keterbatasan dan Penyesuaian Manual**:
  - **Evaluasi Hasil AI**: Kode dan rekomendasi yang diberikan AI tidak langsung diterapkan tanpa pemeriksaan. Setiap implementasi ditinjau kembali agar sesuai dengan struktur proyek, kebutuhan fungsional, dan konvensi kode yang telah digunakan.
  - **Penyesuaian Integrasi Backend dan Frontend**: Penyesuaian dilakukan secara mandiri untuk memastikan komunikasi antara Flutter dan Django berjalan sesuai kebutuhan, termasuk pemetaan respons JSON ke tampilan antarmuka, pengelolaan unggahan foto profil, serta penanganan respons dan pesan kesalahan dari API.
  - **Konsistensi Logika Bisnis**: Integrasi dengan versi web memerlukan penyesuaian agar aturan terkait penguncian kolom nama dan email bagi akun terverifikasi (`get_fields()`), batas waktu pengeditan ulasan 24 jam, serta validasi penghapusan akun tetap konsisten. Beberapa duplikasi kode hasil saran AI pada `accounts/serializers.py` juga dibersihkan secara manual.
  - **Pengujian dan Verifikasi Mandiri**: Seluruh implementasi diuji secara mandiri dengan menjalankan aplikasi pada lingkungan lokal maupun peramban (`flutter run -d chrome --web-port 8080`), menguji seluruh alur fitur akun secara menyeluruh, serta menjalankan `flutter analyze` untuk memastikan tidak ada kesalahan maupun peringatan pada kode.

Seluruh keputusan akhir terkait rancangan antarmuka, pemilihan pendekatan implementasi, penyesuaian kode, dan integrasi dengan modul lain ditentukan oleh saya sendiri. AI digunakan sebagai alat bantu pembelajaran dan konsultasi teknis, sedangkan proses pemeriksaan, pengujian, perbaikan, dan tanggung jawab atas hasil akhir implementasi tetap berada pada saya.

### Modul Closet
 
- **Nama & NPM**: Nadya Alyssa Azzahra — 2506599270
- **Tool AI**: ChatGPT
- **Link Chat**:                            
  - https://chatgpt.com/share/6b1968bb-afcc-83ec-b637-de7a0f5c3d0f    
  - https://chatgpt.com/share/6b1968eb-b478-83ec-83bd-715e2266a711
 
Dalam pengembangan modul Closet, saya menggunakan AI sebagai alat bantu untuk menerjemahkan fungsionalitas lemari digital versi web ke dalam aplikasi mobile berbasis Flutter. AI dimanfaatkan untuk memahami dan mengembangkan *endpoint* Django REST Framework (DRF), model data dan layanan di Flutter, antarmuka lemari digital, serta membantu proses debugging, penggunaan Git, dan dokumentasi.
 
AI membantu memberikan alternatif pendekatan dan penjelasan teknis selama proses pengembangan. Namun, saran yang diberikan tidak selalu dapat langsung diterapkan karena perlu disesuaikan dengan struktur proyek, dependensi, serta mekanisme autentikasi yang telah digunakan. Oleh karena itu, setiap rekomendasi dievaluasi dan disesuaikan secara mandiri sebelum diterapkan ke dalam kode aplikasi.
 
- **Cakupan Penggunaan**:
  - **Pengembangan Backend dan REST API**: Meminta bantuan dalam menyusun *serializer* dan *view* DRF pada direktori `closet/api/`, yaitu endpoint daftar pakaian dengan pencarian dan filter, penambahan pakaian dengan unggahan foto, detail, pengubahan, penghapusan, serta katalog publik pakaian milik pengguna lain. Pembahasan mencakup validasi foto, autentikasi berbasis sesi melalui `CsrfExemptSessionAuthentication`, dan penerapan kembali aturan penguncian pakaian dari `closet/locks.py` agar pakaian yang sedang dalam proses swap atau sudah ditukar tidak dapat dihapus atau diubah statusnya.
  - **Implementasi Antarmuka Flutter**: Menggunakan AI untuk mempelajari dan menyusun struktur model `Clothing`, `ClosetService`, serta tampilan daftar pakaian berbentuk grid dengan pencarian, filter status, dan *pull-to-refresh*, formulir tambah dan ubah pakaian dengan pemilihan foto dari galeri atau kamera, halaman detail, pengubahan status ketersediaan, dan dialog konfirmasi penghapusan.
  - **Integrasi Antarmodul**: Berdiskusi mengenai pemanfaatan endpoint katalog publik oleh modul lain, yaitu profil publik dan penawaran balasan pada modul Swap, serta penyambungan tombol *View Closet* pada kartu swap di modul Chat.
  - **Dokumentasi dan Git**: Meminta bantuan menyusun daftar endpoint dan deskripsi fitur pada README, serta penyelesaian konflik *merge* dan perbedaan *line ending*.
  - **Pemecahan Masalah dan Debugging**: Memanfaatkan AI untuk menelusuri kendala, termasuk urutan daftar pakaian yang tidak sesuai dengan yang diharapkan akibat pengurutan bawaan model, galat *Authentication credentials were not provided* saat dijalankan di Chrome karena peramban tidak mengirimkan header cookie secara manual, ketidaksesuaian versi Dart SDK, serta kegagalan *build* Gradle akibat NDK yang belum terpasang.
 
- **Keterbatasan dan Penyesuaian Manual**:
  - **Evaluasi Hasil AI**: Rekomendasi AI tidak langsung diterapkan tanpa pemeriksaan. pemeriksaan. Setiap implementasi ditinjau kembali agar sesuai dengan struktur proyek, kebutuhan fungsional, dan konvensi kode yang telah digunakan.
  - **Konsistensi Aturan Bisnis**: Aturan penghapusan dan perubahan status pada API disamakan dengan perilaku situs web agar data tetap konsisten pada kedua platform.
  - **Keterbatasan Peramban**: Unggah foto, pengubahan, dan penghapusan memerlukan pengujian pada perangkat Android karena pengiriman cookie sesi pada peramban web berbeda dengan perangkat native.
  - **Verifikasi dan Pengujian**: Endpoint diuji dengan menjalankan *test* Django pada modul closet, sedangkan fitur pada aplikasi diuji pada perangkat Android dengan akun uji, serta kode diperiksa menggunakan `flutter analyze`.
 
Seluruh keputusan akhir terkait penerapan kode, penyesuaian tampilan, dan integrasi dengan modul lain ditentukan oleh saya sendiri. AI digunakan sebagai alat bantu pengembangan, sedangkan proses pemeriksaan, pengujian, perbaikan, dan tanggung jawab atas hasil akhir tetap berada pada saya.

### Modul Chat

- **Nama & NPM**: Faiz Yusuf Elriki — 2506607921
- **Tool AI**: Claude (Anthropic), Gemini
- **Link Chat**:
  - https://claude.ai/share/22e8bfd0-2c08-4b28-a3ce-ca8cb41ded9b
  - https://claude.ai/share/6d6ed05c-db33-4a78-bf52-1d186c51cd25
  - https://share.gemini.google/VuCzkf7kfjWM

Dalam pengembangan modul Chat pada aplikasi mobile, saya memanfaatkan AI sebagai sarana konsultasi teknis untuk memahami arsitektur aplikasi, merancang integrasi antara Flutter dan Django REST Framework (DRF), serta membantu proses implementasi dan pemecahan masalah. Pemanfaatan AI mencakup perencanaan struktur modul, pengembangan layanan komunikasi API, pengelolaan *state* aplikasi, hingga integrasi fitur-fitur percakapan yang sebelumnya telah tersedia pada versi web.

AI membantu memberikan alternatif pendekatan dan penjelasan teknis selama proses pengembangan. Namun, saran yang diberikan tidak selalu dapat langsung diterapkan karena perlu disesuaikan dengan struktur proyek, dependensi, serta mekanisme autentikasi yang telah digunakan. Oleh karena itu, setiap rekomendasi dievaluasi dan disesuaikan secara mandiri sebelum diterapkan ke dalam kode aplikasi.

- **Cakupan Penggunaan**:
  - **Perencanaan Arsitektur dan Integrasi**: Memanfaatkan AI untuk memetakan kebutuhan modul Chat pada aplikasi mobile berdasarkan fungsionalitas versi web dan rancangan antarmuka Figma. Diskusi juga mencakup pembagian komponen aplikasi, alur komunikasi antara Flutter dan Django, serta strategi integrasi agar aturan bisnis tetap konsisten pada kedua platform.
  - **Pengembangan Backend dan REST API**: Meminta bantuan dalam memahami dan merancang *serializer* serta *view* Django REST Framework pada direktori `chat/api/`. Pembahasan mencakup penggunaan kembali fungsi bantu dari `chat/views.py`, implementasi autentikasi berbasis sesi melalui `CookieRequest`, serta penyediaan *endpoint* untuk pengelolaan percakapan, pesan, lampiran, lokasi, dan aksi kartu swap.
  - **Implementasi Antarmuka Flutter**: Menggunakan AI untuk mempelajari dan menyusun struktur model data, `ChatService`, `ConversationsProvider`, serta komponen antarmuka untuk daftar percakapan dan ruang obrolan. Bantuan juga mencakup pengembangan *widget* pendukung, seperti gelembung pesan, kartu swap, pemilih lokasi, dan dialog pelaporan.
  - **Pengelolaan State dan Interaktivitas**: Berdiskusi mengenai penerapan `Provider` dengan `ChangeNotifier` untuk mengelola daftar percakapan, mekanisme *polling* berkala, pembaruan antarmuka, serta pengelolaan posisi gulir pada ruang obrolan.
  - **Pemecahan Masalah dan Debugging**: Memanfaatkan AI untuk menelusuri berbagai kendala selama pengembangan, termasuk konflik tipe `TextTheme` akibat migrasi ke `material_ui`, kegagalan autentikasi sesi pada peramban akibat konfigurasi CORS, ketidaksesuaian kunci kategori pada `chat/osm.py` yang menyebabkan filter lokasi tidak berfungsi, kesalahan penulisan tag HTML pada `_messages.html`, serta permasalahan posisi gulir pada ruang obrolan versi web.

- **Keterbatasan dan Penyesuaian Manual**:
  - **Evaluasi Hasil AI**: Kode dan rekomendasi yang diberikan AI tidak langsung diterapkan tanpa pemeriksaan. Setiap implementasi ditinjau kembali agar sesuai dengan struktur proyek, kebutuhan fungsional, dan konvensi kode yang telah digunakan.
  - **Penyesuaian Integrasi Backend dan Frontend**: Penyesuaian dilakukan secara mandiri untuk memastikan komunikasi antara Flutter dan Django berjalan sesuai kebutuhan, termasuk pemetaan respons JSON ke model aplikasi, pengelolaan sesi melalui `CookieRequest`, serta penanganan respons dan kesalahan dari API.
  - **Konsistensi Logika Bisnis**: Integrasi dengan versi web memerlukan penyesuaian agar aturan terkait peserta percakapan, pemblokiran pengguna, visibilitas pesan, dan tindakan pada kartu swap tetap konsisten. Keputusan penggunaan kembali fungsi bantu dari `chat/views.py` diterapkan untuk menghindari duplikasi logika bisnis.
  - **Konfigurasi Autentikasi dan Jaringan**: Penanganan kendala komunikasi antara aplikasi dan backend, termasuk konfigurasi CORS, pengelolaan cookie sesi, serta penyesuaian alamat backend untuk lingkungan Android Emulator, dilakukan melalui pemeriksaan dan pengujian secara mandiri.
  - **Verifikasi dan Pengujian**: Seluruh implementasi diuji secara mandiri dengan memanggil setiap *endpoint* melalui *Browsable API*, menjalankan alur percakapan secara menyeluruh menggunakan Android Emulator dengan dua akun berbeda, serta menjalankan `flutter analyze` untuk memeriksa konsistensi dan potensi kesalahan pada kode.

Seluruh keputusan akhir terkait rancangan arsitektur, pemilihan pendekatan implementasi, penyesuaian kode, dan integrasi dengan modul lain ditentukan oleh saya sendiri. AI digunakan sebagai alat bantu pembelajaran dan konsultasi teknis, sedangkan proses pemeriksaan, pengujian, perbaikan, dan tanggung jawab atas hasil akhir implementasi tetap berada pada saya.

### Modul Swap / Barter

- **Nama & NPM**: Naila Husna Teguh Suasono — 2506620444
- **Tool AI**: ChatGPT (OpenAI)
- **Link Chat**: https://chatgpt.com/share/6b183561-53fc-83ec-be3b-db8232678fe3

Selama pengembangan modul *Swap / Barter* (`swap`) pada aplikasi *mobile*, saya berdiskusi dengan AI untuk memperdalam pemahaman mengenai integrasi Flutter dengan Django REST Framework (DRF), alur pertukaran barang, serta penyesuaian tampilan versi web ke aplikasi *mobile*. Diskusi dilakukan berdasarkan kebutuhan fitur, potongan kode, dan kendala yang ditemukan selama pengerjaan.

Pembahasan tidak hanya mencakup pendekatan implementasi, tetapi juga alasan di baliknya, alternatif penyelesaian masalah, dan cara memeriksa hasil perubahan. Hasil diskusi kemudian ditinjau serta disesuaikan secara mandiri dengan struktur proyek dan kebutuhan modul Swap.

- **Cakupan Penggunaan**:
  - **Pemahaman Integrasi Backend dan Frontend**: Berdiskusi mengenai hubungan model data Flutter, `SwapService`, *serializer*, dan *endpoint* Django. Pembahasan membantu saya memahami bagaimana data barang, pengguna, status *request*, dan ketentuan pertukaran dikirim serta ditampilkan pada aplikasi.
  - **Pemahaman Alur Pertukaran**: Mendiskusikan hubungan antara pengiriman *request*, *counter-offer*, penerimaan penawaran, *top-up*, pembatalan, konfirmasi penerimaan, dan *review*. Diskusi juga mencakup perbedaan tindakan yang tersedia bagi pengirim dan penerima pada setiap status transaksi.
  - **Autentikasi dan Penanganan Kesalahan**: Membahas penggunaan `CookieRequest`, konsistensi alamat backend, serta perbedaan masalah koneksi, autentikasi, dan respons API. Penjelasan tersebut menjadi acuan untuk memeriksa kendala ketika pengguna telah login tetapi halaman Swap belum memperbarui tampilannya.
  - **Pendampingan Implementasi dan Debugging**: Membahas potongan kode dan *log* yang berkaitan dengan kendala pada modul Swap. AI membantu menjelaskan kemungkinan penyebab, memberikan usulan perubahan kode, dan mendukung perbaikan bagian yang relevan.
  - **Pengujian Alur Fitur**: Mendiskusikan skenario pengujian manual beserta langkah-langkah pelaksanaannya, mencakup pembatalan dialog, aksi *skip* dan *Undo*, pengiriman *request*, pencarian dan filter, pembaruan status, serta pemberian *review*.

- **Keterbatasan dan Penyesuaian Manual**:
  - **Evaluasi Rekomendasi**: Saran AI tidak selalu sesuai dengan kondisi proyek. Hasil diskusi diperiksa kembali berdasarkan kode yang tersedia, perilaku aplikasi, dan kebutuhan fitur sebelum dipertahankan.
  - **Penyesuaian Tampilan**: Saya menentukan arah tampilan dan memberikan revisi terhadap hasil yang belum sesuai, terutama pada tipografi, jarak antarkomponen, susunan tombol, formulir *review*, dan halaman awal Swap.
  - **Pembatasan Ruang Lingkup**: Pembahasan dan perubahan diarahkan khusus pada modul Swap, sedangkan kendala yang berkaitan dengan modul lain dikoordinasikan kepada anggota tim yang bertanggung jawab.
  - **Pemeriksaan Berdasarkan Bukti**: Kemungkinan penyebab *error* dari AI diperlakukan sebagai dugaan awal, lalu diverifikasi melalui respons API, *log* terminal, dan pengujian langsung pada aplikasi.
  - **Verifikasi Hasil**: Pemeriksaan dilakukan melalui tes otomatis, analisis kode, dan pengujian manual menggunakan akun lokal. Karena sebagian pengujian Android terkendala emulator, hasil pengujian pada peramban Chrome tetap dievaluasi dengan mempertimbangkan perbedaan perilaku pada perangkat Android.
  - **Pengelolaan Perubahan**: Saya meninjau seluruh perubahan yang akan dikirimkan serta menjalankan proses *commit*, *push*, dan pembuatan *pull request* secara mandiri.

Diskusi dengan AI membantu saya memahami hubungan antarbagian dalam modul Swap dan mempertimbangkan penyelesaian masalah selama pengembangan. Penentuan kebutuhan, peninjauan hasil, pengujian manual, koordinasi dengan tim, dan tanggung jawab atas kode yang dikumpulkan tetap berada sepenuhnya pada saya.

---

