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
| GET | `/api/accounts/users/` | Daftar seluruh pengguna yang terdaftar, diurutkan berdasarkan username. |
| GET, PUT, PATCH | `/api/accounts/profile/` | Melihat dan memperbarui profil pengguna yang sedang login (wajib login). |
| GET | `/api/accounts/users/<username>/` | Detail profil publik pengguna berdasarkan username. |
| GET | `/api/accounts/users/<username>/reviews/` | Daftar ulasan (review) yang diterima oleh pengguna tertentu, terbaru lebih dulu. |
| GET | `/api/accounts/verification/` | Melihat status pengajuan verifikasi akun pengguna yang sedang login (wajib login). |

Endpoint `/api/accounts/profile/` dan `/api/accounts/verification/` hanya dapat diakses setelah login. Endpoint autentikasi (login, register, logout), pengajuan verifikasi, hapus akun, serta tambah dan ubah ulasan menyusul sebelum pengumpulan akhir.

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
| GET | `/swap/api/items/` | Mengambil barang pengguna lain yang tersedia untuk barter; barang yang sudah direservasi dan pengguna yang saling memblokir tidak ditampilkan. |
| POST | `/swap/api/requests/` | Mengajukan swap dengan JSON `{"requested_item": <id>}`. Permintaan aktif yang sama dikembalikan tanpa membuat duplikat. |
| GET | `/swap/api/requests/incoming/` | Mengambil permintaan swap masuk milik pengguna yang sedang login. |
| GET | `/swap/api/requests/outgoing/` | Mengambil permintaan swap keluar milik pengguna yang sedang login. |

Seluruh endpoint Swap wajib login. Dari tab Swap, pengguna memilih **New swap**, memilih barang, lalu mengonfirmasi pengajuan. Backend memakai logika pengajuan yang sama dengan website dan membuat kartu Swap di Chat. Setelah berhasil, aplikasi memuat ulang tab Outgoing. Pemilihan barang penukar belum tersedia pada tahap ini.

Endpoint daftar barang dan pengajuan memerlukan backend yang sudah memuat perubahan API terbaru. Untuk mencoba dengan backend lokal melalui Android Emulator, gunakan `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`.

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

### 2. Modul Feed

- **Nama & NPM**: Nauval Adiva Daneshwara — 2506623074
- **Tool AI**: Claude (Anthropic)
- **Link Chat**: (isi dengan tautan *share* percakapan)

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

### 4. Modul Chat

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

### Modul Lainnya

Diisi oleh penanggung jawab modul masing-masing.
