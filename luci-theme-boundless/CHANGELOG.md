# Changelog

Semua perubahan penting tema ini dicatat di sini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/),
versi mengikuti [Semantic Versioning](https://semver.org/).

## [2.6.11] - 2026-11-30

### Fixed

- **Hover sidebar** di Glass Hitam RGB: latar hover
  memakai `--submenu-bg-hover` `#e8eaed` terang — item
  (mis. Firewall) jadi pill putih dan teksnya tenggelam.
  Kini kaca putih samar `rgba(255,255,255,.08)`.
- **Rel kosong bar progres** (Status > Overview):
  memakai `--m3-surface-4` terang → putih mencolok.
  Kini `rgba(255,255,255,.10)`, label persen terang.
- **Penguat gelap menyeluruh** ("masih banyak blank
  putih"): lapisan gradien cascade mengecat
  `background-image` terang di kartu ifacebox dan tabel
  status jaringan → dimatikan di mode ini; latar
  input/select/textarea ditegaskan `!important`
  (form System > System tadinya kotak putih teks
  putih); label form `.cbi-value-title` kini terang di
  semua halaman; bilah `.cbi-page-actions` digelapkan.

## [2.6.10] - 2026-11-30

### Fixed

- **Label & input halaman login** di Glass Hitam RGB
  (screenshot Syamsul): label Username/Password masih
  gelap di atas panel hitam → kini `#e9e9ee !important`
  di lingkup `.node-main-login`. Input yang pucat itu
  **autofill Chrome** (popup kata sandi terlihat di
  screenshot): latar pucat bawaan browser menimpa tema
  sementara teksnya sudah terang — kini input
  `:-webkit-autofill` dicat ulang dengan bayangan inset
  warna panel + `-webkit-text-fill-color` terang.

## [2.6.9] - 2026-11-30

### Fixed

- **Garis pemisah baris tabel terlalu terang** di Glass
  Hitam RGB (laporan Syamsul: "ganggu, hampir di setiap
  halaman LuCI"): lapisan M3 cascade menggambar
  `border-bottom` semua baris dengan `var(--m3-outline)`
  `#dadce0` nyaris putih solid. Di `rgb.css` kini
  `border-bottom-color: rgba(255,255,255,.08)` untuk
  seluruh `#maincontent` (sel tabel, `.cbi-section-table-row`,
  baris form `.cbi-value`), dan bingkai luar tabel
  dilembutkan `.14` → `.08`.

## [2.6.8] - 2026-11-29

### Fixed

- **Cincin RGB hilang di sudut & beberapa sisi** pada
  ketebalan 0.5px (laporan Syamsul): padding pecahan di
  lengkung sudut ter-antialias sampai tak ter-render.
  Triknya diganti — ketebalan kembali **1px** (utuh di
  semua sisi & sudut) tapi **`opacity: .55`** pada cincin,
  jadi kesan tipisnya dari transparansi, bukan dari
  geometri pecahan.

## [2.6.7] - 2026-11-29

### Changed

- **Cincin RGB setipis garis rambut** (permintaan Syamsul:
  "tipis banget yang penting terlihat"): padding cincin
  conic di `rgb.css` 1px → **0.5px** — di layar biasa
  tampil sebagai garis samar setengah piksel, di layar
  HiDPI tepat satu piksel perangkat. Berlaku serentak di
  header, dock, sidebar, dan kartu.

## [2.6.6] - 2026-11-29

### Added

- **10 preset background baru** (total 19): **Kisi**
  (grid perspektif), **Gurun** (bukit pasir malam),
  **Samudra** (laut gelap), **Hutan** (pinus berkabut),
  **Kristal** (pecahan low-poly), **Bokeh** (titik cahaya
  buram), **Karbon** (serat karbon), **Hujan** (jendela
  berembun hujan), **Galaksi** (galaksi spiral samar),
  **Lava** (retakan bara di batu hitam). Semua gelap &
  subtil, 1920×1152 WebP.

### Changed

- **Jarak napas di bawah header** (permintaan Syamsul:
  konten & nav terlalu menempel): offset `.main`/
  `.main-left`/`#modal_overlay` 4rem → **4.5rem** di
  `cascade.css`, dan layout desktop ≥1153px 5.125rem →
  **5.875rem** (jarak bawah sidebar dijaga tetap).

## [2.6.5] - 2026-11-29

### Added

- **5 preset background baru** (total 9): **Nebula**
  (kabut antariksa ungu-teal), **Gelombang** (ombak abstrak
  biru dongker), **Heksagon** (pola heksagon teknologi
  samar), **Topografi** (garis kontur peta), **Kabut**
  (siluet pegunungan berlapis kabut). Semua gelap & subtil
  di `bg/`, 1920×1152 WebP.

### Changed

- **Cincin RGB lebih tipis**: padding cincin conic di
  `rgb.css` 1.5px → **1px** (header, dock, sidebar, kartu —
  satu aturan bersama).

## [2.6.4] - 2026-11-29

### Fixed

- **Halaman login ikut gelap di Glass Hitam RGB** (laporan
  Syamsul: kartu login masih putih): `.node-main-login
  .container` bawaan cascade itu putih solid dengan judul
  & label gelap — di `rgb.css` kini jadi kaca hitam
  berblur + teks terang, label formulir diterangkan,
  tombol Reset digelapkan, dan pesan error login dibuat
  merah transparan. Panel formulirnya sudah kena kaca +
  cincin RGB dari aturan `.cbi-section` umum.

## [2.6.3] - 2026-11-29

### Fixed

- **Tabel app custom ikut gelap di Glass Hitam RGB**
  (laporan Syamsul dari Monitoring Kuota: baris tabel masih
  zebra putih + teks gelap): override zebra & warna sel
  tabel di `rgb.css` diperluas dari `#maincontent
  .cbi-section` ke **seluruh `#maincontent`** — zebra generik
  cascade menembak semua tabel dan warna `td` bawaannya
  adalah aturan langsung yang mengalahkan warna warisan
  app, jadi perbaikan 2.6.1 belum menjangkau tabel di luar
  kartu standar LuCI.

## [2.6.2] - 2026-11-29

### Fixed

- **Sapu permukaan terang generik di Glass Hitam RGB**
  (laporan Syamsul: "masih banyak yang ga konsisten tuh
  putih" dari 6 screenshot): zebra `cbi-rowstyle-2` &
  `cbi-section-node` (baris putih halaman Modem), kartu
  `ifacebox` Status > Overview, warna teks bawaan
  `#maincontent`, dan kontrol form (input/select/textarea)
  di luar `.cbi-section` kini ikut gelap transparan + teks
  terang di `rgb.css`. Aplikasi ber-stylesheet sendiri
  (HG680PCLS, Monitoring Kuota, tab Boundless Tools) tetap
  butuh dukungan mode gelap di aplikasinya masing-masing.

## [2.6.1] - 2026-11-29

### Fixed

- **Tabel di mode Glass Hitam RGB terbaca lagi** (laporan
  Syamsul dari Status > Overview): zebra terang bawaan tema
  bikin baris genap putih mencolok dan baris ganjil berteks
  gelap tak terbaca di atas kaca hitam. Di `rgb.css` semua
  baris tabel kini transparan beraksen zebra tipis, teks sel
  & judul seksi dibalik terang, garis tabel dilembutkan.

### Added

- **Cincin RGB juga di sidebar** (`.main-left::before`,
  atas permintaan Syamsul) — panel sidebar kini ikut
  berbingkai RGB seperti header, dock, dan kartu.

## [2.6.0] - 2026-11-29

### Added

- **Ganti Background dari dashboard**: file baru
  `background.css` (dimuat header sesudah `material.css`,
  ditulis dashboard) + folder `bg/` berisi **4 wallpaper
  preset gelap** (Circuit, Aurora, Geometris, Antariksa —
  WebP, total ±520 KB). Gambar pilihan menjadi latar halaman
  yang tembus lewat permukaan kaca di mode Glass & Glass
  Hitam RGB; gambar upload user (`bg-custom.*`) dan
  `background.css` dipertahankan `install.sh` lintas
  install ulang, seperti scheme.css/material.css.

## [2.5.2] - 2026-11-29

### Fixed

- **Glass Hitam RGB kini transparan + blur betulan**
  (laporan Syamsul atas 2.5.1: "gak transparan blur kaya
  Alpha"). Sebabnya: backdrop hitam polos + lantai opacity
  .84 membuat kartu hitam pekat, dan blur `glass.css` tidak
  punya apa-apa untuk diburamkan. Sekarang backdrop halaman
  adalah **gradien skema yang digelapkan** (color-mix
  `--m3-c1`/`--m3-c2` ke hitam, terpasang tetap di `body`),
  dan kartu/sidebar kembali transparan mengikuti slider
  opacity — blur memburamkan gradien di belakangnya, persis
  mekanisme Alpha, tapi warnanya tetap skema Boundless.

## [2.5.1] - 2026-11-29

### Fixed

- **Glass Hitam RGB terlihat menyatu** (laporan Syamsul:
  tampilan 2.5.0 "aneh"; arah perbaikan mencontoh
  luci-theme-alpha — backdrop gelap total): latar halaman
  (`.main` / `body`) kini ikut nyaris hitam dan judul halaman
  di luar kartu dibalik terang, jadi kartu kaca hitam tidak
  lagi melayang di atas latar terang.
- **Teks submenu sidebar terbaca**: link submenu
  (`.slide-menu > li > a`) kini terang — di 2.5.0 warnanya
  kalah oleh aturan `var(--m3-text-2)` cascade.css yang
  lebih spesifik.
- **Teks catatan & judul dashboard terbaca**: override
  variabel `--btw-*` diperkuat selectornya (`#maincontent
  .btw-wrap`) — versi polos kalah urutan muat dari `<style>`
  halaman dashboard, dan `--btw-muted` sedikit diterangkan.

## [2.5.0] - 2026-11-29

### Added

- **Efek Glass Hitam RGB** (file baru `rgb.css`, dimuat sesudah
  `glass.css` saat mode dipilih dari dashboard): permukaan kaca
  yang sama digelapkan jadi kaca hitam — header dan dock memakai
  gradien hitam, sidebar dan kartu hitam pekat dengan teks
  dibalik ke terang (kontrol formulir di kartu gelap ikut
  dibalik supaya tetap terbaca; panel dropdown terbuka tetap
  terang). Header, dock, dan kartu mendapat **border gradasi
  RGB yang berputar** (conic-gradient via `@property`, 1.5px)
  — **tanpa shadow/glow**, sesuai permintaan Syamsul. Sidebar
  tanpa cincin (menempel tepi layar). Browser tanpa
  `@property` menampilkan border RGB diam; mode ini tidak
  menambah filter/transform/backdrop-filter baru di `header`
  atau leluhur `#menu` mana pun.

## [2.4.5] - 2026-11-15

### Fixed

- **Dock bawah di HP tidak lagi membentuk oval raksasa**
  (laporan Syamsul dari screenshot HP: "bug dock gak
  responsif"): pembungkusan baris dari 2.4.4 di layar ≤640px
  diganti satu baris yang bisa **digeser menyamping** — item
  tidak menyusut, scrollbar disembunyikan. Tampilan desktop
  tidak berubah.

## [2.4.4] - 2026-11-12

### Fixed

- **Dock bawah tidak lagi menutupi konten** (umpan balik
  Syamsul dari screenshot halaman Kuota: "ui rusak"): sejak
  dock bawaan 11 item, satu barisnya hampir selebar layar.
  Kini chip link diperamping (padding .45rem .7rem, font
  .8rem, jarak ikon 4px), lebar dock dibatasi
  `calc(100vw - 1.5rem)`, item boleh membungkus ke baris kedua
  dengan rapi di tengah bila tetap tidak muat, dan ruang bawah
  konten ditambah jadi 6.5rem. Mode pojok kanan bawah tidak
  berubah.

## [2.4.3] - 2026-11-12

### Added

- Daftar bawaan di `dock-render.js` (dipakai bila dock-data.js
  belum ada) kini sama dengan bawaan aplikasi 2.4.3: 11 item,
  termasuk **Led** (hg680pcls) dan **Kuota** (boundless-kuota).

## [2.4.2] - 2026-11-06

### Changed

- **Konten kembali full width saat dock di pojok kanan bawah**
  (pilihan Syamsul): padding kanan 7rem pada `#maincontent`
  yang diwarisi dari dock tengah-kanan (2.3.0) dibuang — dock
  kini melayang di atas konten di pojok, seperti rel aksi
  TikTok/IG, dan Main tidak menyempit lagi.

## [2.4.1] - 2026-11-06

### Changed

- **Radius link dock diperkecil** (permintaan Syamsul, supaya
  tidak terlihat oval): link dock bawah dari pill penuh 999px
  menjadi 12px, link dock pojok kanan bawah disamakan 12px
  (dari 14px). Radius wadah dock tidak berubah.

## [2.4.0] - 2026-11-05

### Changed

- **Semua link dock kini berchip latar** (permintaan Syamsul:
  dock bawah juga): gaya tombol berbingkai yang di 2.3.3 hanya
  ada di dock kanan kini hidup di aturan dasar `#menu a` —
  latar samar, bingkai tipis, bayangan teks dan ikon — berlaku
  untuk dock bawah maupun pojok kanan bawah. Item aktif dock
  bawah latarnya lebih terang, selaras dengan dock kanan;
  deklarasi ganda di blok dock kanan dilebur.

## [2.3.3] - 2026-11-05

### Changed

- **Dock kanan kini nempel di pojok kanan bawah** (usulan
  Syamsul, meniru rel aksi video TikTok/IG) — sebelumnya
  melayang di tengah sisi kanan. Tumpukan item tumbuh ke atas
  dari pojok; jarak ke tepi kanan/bawah sama seperti dock
  bawah (0.9rem / 1rem). Panel dan tombolnya dibuat menonjol
  (bingkai terang + bayangan kuat; tiap item chip berbingkai
  dengan bayangan teks/ikon) atas permintaan Syamsul sebelum
  rilis ini diterapkan — "aksinya gak kelihatan, kasi style".

## [2.3.2] - 2026-11-05

### Fixed

- **Teks dock kanan kini sejajar** (umpan balik Syamsul: yang
  bikin jelek teksnya tidak sejajar): link tiap item kini
  membentang selebar dock (`display: flex; width: 100%`) dengan
  isi rata kiri — semua ikon mulai dari x yang sama dan semua
  label mulai dari x yang sama. Chip item aktif dan hover ikut
  selebar baris, seperti seleksi sidebar. Mode ikon-saja di
  layar sempit tetap rata tengah.

## [2.3.1] - 2026-11-05

### Fixed

- **Tampilan dock kanan diperbaiki** (umpan balik Syamsul dari
  screenshot STB: "jelek ui nya"): wadah dock kanan bukan lagi
  kapsul raksasa (radius 999px diganti panel 22px, padding
  dirapatkan), titik penanda di kiri semua baris yang terbaca
  seperti bullet list dimatikan — item aktif kini ditandai chip
  latar terang pada link-nya — dan baris dirapatkan
  (gap .1rem, padding .5rem .85rem, radius chip 14px).

## [2.3.0] - 2026-11-05

### Added

- **Mode dock kanan**: bila dashboard mengatur posisi dock ke
  Kanan, `dock-render.js` memasang kelas `dock-right` (dari
  `BOUNDLESS_DOCK_POS` di dock-data.js) dan cascade.css
  menampilkannya sebagai dock vertikal melayang di sisi kanan
  layar — item tersusun ke bawah, titik penanda aktif pindah ke
  sisi kiri item, konten diberi padding kanan supaya tidak
  tertutup dock, dan di layar ≤900px label disembunyikan
  (ikon saja) agar ramping. Efek Glass tetap berlaku.

## [2.2.2] - 2026-11-03

Tidak ada perubahan kode tema pada rilis ini — nomor versi
mengikuti rilis gabungan 2.2.2 (perubahan ada di aplikasi:
geser urutan item dock dengan seret & letakkan).

## [2.2.1] - 2026-11-03

Tidak ada perubahan kode tema pada rilis ini — nomor versi
mengikuti rilis gabungan 2.2.1 (perbaikan routing endpoint dock
di aplikasi pengelola).

## [2.2.0] - 2026-11-03

### Changed

- **Dock kini dinamis, tidak lagi hardcoded di header.** Item
  dock digambar `dock-render.js` dari `dock-data.js` (ditulis
  dashboard Boundless Theme dari konfigurasi UCI; lihat changelog
  aplikasi). Header (`header.ut` + `header.htm`) hanya memuat dua
  file script itu di dalam `<ul id="menu">`; script penanda item
  aktif tidak berubah dan tetap berjalan sesudahnya.
- Bila `dock-data.js` tidak ada (aplikasi pengelola belum
  terpasang), renderer memakai **daftar bawaan** yang sama persis
  dengan dock sampai 2.1.6 — termasuk ikon, warna per item, dan
  href Zsb dinamis (sekarang lewat pola umum `{host}` di href,
  bukan script khusus Zsb lagi).
- Aturan warna ikon per-href dari 2.1.6 di cascade.css **dihapus**:
  warna sekarang datang dari data item sebagai style inline pada
  ikon. Aturan dasar `.bicon` tetap.
- `install.sh` tema kini **menjaga `dock-data.js`** saat install
  ulang (seperti scheme.css & material.css), jadi dock custom
  tidak kembali ke bawaan setiap update tema.

## [2.1.6] - 2026-11-03

### Changed

- **Ikon dock berwarna** (permintaan Syamsul): tiap ikon item
  dock kini punya warna sendiri — Modem biru langit `#38bdf8`,
  Terminal hijau `#4ade80`, Zsb ungu `#a78bfa`, Clear cyan
  `#22d3ee`, Sunset oranye `#fb923c`, Sinyal lime `#a3e635`,
  SMS pink `#f472b6`, Tools kuning `#facc15`, Tema fuchsia
  `#e879f9`. Label teks tetap putih; warna diatur per item di
  cascade.css berdasarkan href item (Zsb berdasarkan id).

## [2.1.5] - 2026-11-03

### Added

- **Item dock "Tools"** (permintaan Syamsul): menuju halaman
  Boundless Tools `/cgi-bin/luci/admin/services/boundlesstools`
  (aplikasi terpisah `luci-app-boundless-tools`), ikon Material
  `build` (kunci inggris), posisi sesudah SMS sebelum Tema.
  Dock sekarang: Modem, Terminal, Zsb, Clear, Sunset, Sinyal,
  SMS, Tools, Tema.

## [2.1.4] - 2026-11-03

### Added

- **Item dock "Sinyal" dan "SMS"** (permintaan Syamsul):
  Sinyal → `/cgi-bin/luci/admin/modem/3ginfo-lite` (ikon
  `signal_cellular_alt`), SMS → `/cgi-bin/luci/admin/modem/5gmodem/readsms`
  (ikon `sms`), posisi sesudah Sunset. Dock sekarang: Modem,
  Terminal, Zsb, Clear, Sunset, Sinyal, SMS, Tema.

### Removed

- **Ikon modem & monitor dari baris ikon navbar header** — kedua
  link itu persis yang dipindah ke dock (3ginfo-lite dan readsms),
  jadi duplikatnya di header dihapus sesuai permintaan Syamsul.
  Sisa ikon navbar: nikki, openclash, tinyfm, netmon, interface.

## [2.1.3] - 2026-11-03

### Added

- **Item dock "Sunset"** (permintaan Syamsul): shortcut ke halaman
  luci-app-sunset (`/cgi-bin/luci/admin/services/sunset`), ikon
  Material Symbols `wb_twilight`, posisi di antara Clear dan Tema.
  Dock sekarang: Modem, Terminal, Zsb, Clear, Sunset, Tema. Karena
  link-nya LuCI lokal, titik penanda aktif ikut bekerja di halaman
  Sunset seperti item lokal lain.

## [2.1.2] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 2.1.2 (perubahan ada di aplikasi: tombol reset slider
Efek Glass dipindah ke samping saklar, diganti nama "Reset Opacity",
dan diberi gaya tombol primer).

## [2.1.1] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 2.1.1 (perubahan ada di aplikasi: tombol Reset ke
Default untuk slider Efek Glass + perbaikan ruang kosong kartu
dashboard).

## [2.1.0] - 2026-10-30

### Changed

- **Opacity Efek Glass kini variabel CSS** — `--glass-header`,
  `--glass-dock`, `--glass-side`, `--glass-card` — yang ditulis
  dashboard (slider, lihat changelog aplikasi) ke `material.css`
  sesudah `@import` file ini. Fallback di `glass.css` tetap nilai
  2.0.2 (68% / 68% / 42% / 50%), dan header sekarang bisa beda
  opacity dari dock walau sumber gradiennya sama.

## [2.0.2] - 2026-10-30

### Changed

- **Efek Glass dikuatkan** (permintaan Syamsul; pengukuran piksel
  screenshot 2.0.1 membuktikan glass bekerja tapi terlalu halus
  di latar pucat): gradien header/dock turun ke 68% opacity,
  sidebar putih 42%, kartu putih 50%, blur naik ke 16–18px.
  Di halaman berlatar wallpaper efeknya kini kentara; teks tetap
  terbaca karena blur + saturasi ikut naik.

## [2.0.1] - 2026-10-30

### Fixed

- **Dock terpental ke atas saat Glass aktif**: `backdrop-filter`
  di elemen `header` menjadikannya containing block bagi
  descendant `position: fixed` — dan dock adalah anak header,
  jadi posisi fixed-nya dihitung dari kotak header, bukan
  viewport. Blur header dipindah ke lapisan `header::after`
  (bukan ancestor dock) + `.fill` diangkat ke z-index 1; dock
  kembali ke bawah dan efek kaca header tetap jalan.

## [2.0.0] - 2026-10-30

### Added

- **Efek Glass**: gaya material kaca buram yang bisa dinyalakan
  dari dashboard pengelola (saklar "Efek Glass" di kartu Ganti
  Tema). Header + dock memakai gradien skema semi-transparan +
  blur latar; sidebar + kartu konten jadi kaca terang. Tint
  mengikuti skema warna aktif (termasuk Skema Custom) lewat
  variabel `--m3-c1`/`--m3-c2` + `color-mix`. Mekanismenya sama
  seperti skema: pilihan tersimpan di perangkat dan ditulis ke
  `material.css` (di-link template header sesudah cascade.css),
  awet lewat install ulang.

## [1.9.1] - 2026-10-30

### Fixed

- **Sudut header tidak rounded di perangkat**: gradien header
  dicat juga oleh elemen anak `header > .fill` yang sudutnya
  kotak dan menutupi radius header. Sekarang `.fill` ikut
  `border-radius: 1rem` + `height: 100%`, jadi keempat sudut
  header benar-benar bulat.

## [1.9.0] - 2026-10-30

### Added

- **Header + sidebar rounded melayang**: di layout desktop, header
  dan sidebar kiri kini berjarak dari tepi layar dengan sudut
  rounded dan bayangan lembut — satu bahasa visual dengan dock
  bawah. Offset konten digeser sepadan dan tepi kanan sidebar
  tetap di posisi semula, jadi area konten tidak berubah.
  Layout mobile tetap seperti bawaan.

## [1.8.4] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.8.4 (perubahan ada di aplikasi pengelola: installer
aplikasi tanpa folder backup lagi).

## [1.8.3] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.8.3 (perubahan ada di aplikasi pengelola: baris
Aplikasi Pengelola di kartu Status dihapus).

## [1.8.2] - 2026-10-30

### Added

- **Ikon di dock bawah**: tiap item kini punya ikon Material
  Symbols inline (SVG, `currentColor`) di kiri labelnya — router
  (Modem), terminal (Terminal), dashboard (Zsb), memory (Clear),
  palette (Tema). Tanpa file gambar tambahan.

## [1.8.1] - 2026-10-30

### Removed

- Item **About** dan **Youtube** di dock bawah dihapus (permintaan
  Syamsul) — dock kini: Modem, Terminal, Zsb, Clear, Tema.

### Changed

- Item **Yacd** di dock diganti **Zsb** — tautan ke
  `http://<host>:9090/ui/zsb` (Zashboard; host mengikuti alamat
  LuCI yang sedang dibuka, pola yang sama seperti Yacd dulu).

## [1.8.0] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.8.0 (perubahan ada di aplikasi pengelola: skema
Custom dengan editor warna + terapkan ulang skema otomatis habis
update).

## [1.7.1] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.7.1 (perubahan ada di aplikasi pengelola: tombol
Rollback dihapus, tombol Hapus sebaris tombol update).

## [1.7.0] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.7.0 (perubahan ada di aplikasi pengelola: kartu
Install/Update dan Rollback & Hapus digabung jadi satu).

## [1.6.0] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.6.0 (perubahan ada di aplikasi pengelola: tombol
Install / Update hanya muncul bila ada versi baru).

## [1.5.0] - 2026-10-30

### Changed

- **Tanda titik dock kini di semua item** (menyempurnakan 1.4.0):
  item tidak aktif bertitik putih redup (35%), item aktif putih
  penuh dan sedikit lebih besar — semua tombol seragam bertanda,
  yang aktif tetap langsung ketahuan.

## [1.4.0] - 2026-10-30

### Added

- **Tanda titik di dock bawah**: item dock yang halamannya sedang
  dibuka (Terminal, About, Clear, Tema) kini punya titik putih
  kecil di bawah labelnya; item lain tetap teks polos. Penanda
  berupa class `on` yang dipasang script kecil di template header
  (mencocokkan alamat halaman dengan href item); titiknya digambar
  CSS di `<li>` (karena `a::after` sudah dipakai ripple). Link
  eksternal (Modem, Yacd, Youtube) tidak pernah ditandai.

## [1.3.0] - 2026-10-30

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.3.0 (perubahan ada di aplikasi pengelola: panel
dashboard kini mengikuti skema aktif).

## [1.2.0] - 2026-10-29

Tidak ada perubahan kode tema pada rilis ini — nomor versi mengikuti
rilis gabungan 1.2.0 (perubahan ada di aplikasi pengelola: update
dari dashboard kini memasang tema + aplikasi sekaligus).

## [1.1.0] - 2026-10-29

### Added

- **Dukungan skema warna**: `cascade.css` kini meng-`@import`
  `scheme.css` setelah `custom.css`. File itu terpasang kosong
  (= skema bawaan Love Couple) dan ditulis ulang oleh dashboard
  Boundless Theme saat pengguna memilih skema — variabel gradien +
  primer tertimpa tanpa mengubah file tema lain.
- **Tombol "Tema" di dock bawah** menuju dashboard pengelolaan
  (System → Boundless Theme).
- `install.sh` menjaga `scheme.css` yang sedang aktif agar pilihan
  skema pengguna tidak hilang saat install/update ulang.

## [1.0.0] - 2026-10-29

Rilis pertama sebagai bagian dari proyek gabungan
[boundless-luci](https://github.com/syamsulsariphidayat7/boundless-luci)
— tema dan dashboard berbagi satu nomor versi (versi bundle).
Terpasang dan terverifikasi di STB asli (HG680P, firmware REYRE-WRT,
OpenWrt 24.10.8).

### Added

- Tema LuCI lengkap berbasis `luci-theme-material` resmi (OpenWrt
  24.10) yang dimodernisasi ke Material 3 terang, dengan identitas
  **Boundless** (nama, logo header + favicon "Titik Lepas").
- Palet tonal terang: background `#F4F6FA`, primer datar `#0B486B`,
  gradien khas `#29445E → #89253E` (biru baja → burgundy) di header,
  tombol utama, state aktif, progress bar, dan dock.
- Komponen Material 3: switch & radio, dialog radius 28px, filled
  text field, bar aksi melayang, progress bar dengan label chip,
  ripple saat klik, animasi hover (angkat + kilau) pada tombol.
- Kompatibilitas firmware REYRE-WRT: baris ikon shortcut navbar di
  header, footer Temperature & CPU Usage, dan bar menu
  Modem/Terminal/Yacd/Youtube/About/Clear sebagai dock mengambang
  di tengah bawah; notifikasi Release RAM sebagai toast di atas dock.
- Installer lengkap: `install.sh` (manual, dengan pencatatan tema
  sebelumnya untuk rollback), `uninstall.sh` (rollback /
  `--remove-files`), dan `online-install.sh` (satu baris dari GitHub,
  mendownload rilis terbaru repo boundless-luci).
- Penanda versi di `VERSION`, header `cascade.css`, dan `Makefile` —
  versi terpasang bisa dicek di perangkat dengan
  `grep -m1 "Version:" /www/luci-static/boundless/cascade.css`.
