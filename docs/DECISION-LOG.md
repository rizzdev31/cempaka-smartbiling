# DECISION LOG — Cempaka Smart Billing

Keputusan di file ini **menang atas PRD** kalau bentrok.
Owner keputusan bisnis: Product/GM. Agent tidak boleh menambah entry tanpa persetujuan — hanya boleh mengusulkan di §Open Decisions.

Format: `DEC-xxx` = sudah diputuskan · `OD-xxx` = belum diputuskan (`NEEDS DECISION`)

---

## DEC-001 — Urutan tahap diubah: Flutter → Kotlin TV → Laravel Superadmin
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Override:** PRD §32 (P0–P11)

Tahap 1 = Flutter Operator. Tahap 2 = Kotlin APK Android TV. Tahap 3 = Laravel Superadmin.

**Klarifikasi penting:** yang pindah ke Tahap 3 adalah **Superadmin Web UI + reporting + finance + migrasi VPS + Customer Portal + payment gateway**. **Laravel API Core tetap wajib di Tahap 0**, karena PRD §8/§33 melarang Flutter menyimpan business rule.

**Alasan:** operator app adalah yang paling cepat memberi nilai di lapangan dan paling cepat mengungkap salah asumsi alur kasir. Superadmin butuh data transaksi nyata dulu agar reporting tidak dibangun di atas tebakan.

**Konsekuensi:** `ROADMAP.md` menggantikan PRD §32. PRD §32 tetap disimpan sebagai referensi historis.

---

## DEC-002 — Tahap 0–2 berjalan lokal; VPS masuk di Tahap 3A
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Override:** PRD §25 (sebagian), Lampiran B

Laravel + MySQL + Reverb jalan di laptop/PC lokal selama Tahap 0, 1, 2. Migrasi ke VPS di Tahap 3A.

**Alasan:** testing Sabtu dilakukan di lokasi dengan WiFi lokal; menunggu VPS siap akan memblokir Tahap 1.

**Batasan yang mengikat:**
1. Semua konfigurasi lewat `.env` / build flavor. **Tidak ada IP/host hardcode** di kode.
2. DB dibangun hanya lewat **migration + seeder**, agar pindah VPS = `migrate --seed`, bukan export dump.
3. Cleartext HTTP hanya di flavor **dev**. Flavor **prod** HTTPS-only.
4. Data lokal = **data test**. Jangan dipakai untuk transaksi uang nyata sebelum backup/restore terbukti (PRD §26).
5. Keputusan arsitektur PRD (VPS = server utama V1) **tidak dibatalkan** — hanya dijadwalkan ulang.

---

## DEC-003 — Server-time offset wajib di semua client
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Melengkapi:** PRD §16, R08

Client tidak boleh menghitung sisa waktu dari jam device mentah. Setiap response API menyertakan `server_time`; client menyimpan `offset = server_time − device_time` dan menghitung `remaining = end_at − (device_now + offset)`. Offset di-refresh setiap heartbeat/reconnect.

**Alasan:** jam laptop, tablet, dan Android TV hampir pasti berbeda — terutama TV yang baru boot dan belum sync NTP. Tanpa ini timer bisa salah beberapa menit dan customer dirugikan atau rental kehilangan uang.

---

## DEC-004 — Flutter TIDAK pakai offline write queue di Tahap 1
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Menutup:** PRD §35 "Offline queue Flutter"

Tahap 1 hanya pakai **read cache / last-known state** + retry dengan `Idempotency-Key`. Tidak ada queue untuk write (create session, payment, order).

**Alasan:** offline write queue adalah sumber utama duplicate transaction dan double payment (R06). Risikonya lebih besar daripada manfaatnya saat operator berada 5 meter dari server lokal. Bisa dipertimbangkan ulang setelah data lapangan menunjukkan koneksi benar-benar sering putus.

---

## DEC-005 — Timezone & uang
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Melengkapi:** PRD §22 (tidak diatur di PRD)

- Timezone aplikasi: `Asia/Jakarta`. Semua timestamp disimpan **UTC** di DB, dikirim **ISO-8601 UTC** di API, dikonversi di UI.
- Semua nilai uang: **integer rupiah**, tanpa desimal. Tidak ada `float`/`double` untuk uang di mana pun.

**Alasan:** PRD tidak menyebut keduanya. Tanpa aturan ini `end_at` bisa geser 7 jam dan total tagihan bisa beda 1 rupiah antar layer — keduanya langsung terlihat customer.

---

## DEC-006 — Scope testing Sabtu: 1 station, bukan 6
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Sesuai:** PRD §29

Testing Sabtu dibatasi ke **ST01** sebagai vertical slice. TV lain hanya diuji konektivitas, bukan alur.

**Alasan:** PRD §29 eksplisit melarang PoC langsung 6 TV. Menguji 6 sekaligus membuat kegagalan tidak bisa dilacak penyebabnya.

**Detail eksekusi:** `TEST-PLAN-SABTU.md`

---

## DEC-007 — Extend: blok 30 menit + grace 10 menit setelah EXPIRED

> ## ⚠️ SEBAGIAN DICABUT
> **DEC-033** (8 Okt 2026) mencabut izin extend sampai 10 menit setelah `end_at`
> — "habis ya habis". Rumus harga, kelipatan 30 menit, dan aturan
> `end_at_baru = end_at_lama + durasi` **tetap berlaku**. Extend sekarang hanya
> boleh SEBELUM waktu habis.

**Tanggal:** 2 Okt 2026 · **Status:** SEBAGIAN DICABUT (grace), sisanya APPROVED · **Menutup:** OD-003, PRD §35 "Extend pricing dan durasi"

**Durasi & harga**
- Extend hanya kelipatan **30 menit** (30, 60, 90, …). Tidak ada extend 15 menit atau per menit.
- `tarif_per_jam = harga_paket ÷ durasi_paket_dalam_jam` (dari paket yang dipakai session aktif).
- `harga_extend = ceil( tarif_per_jam ÷ 2 × (durasi_menit ÷ 30) )` → integer rupiah.
- Contoh: paket Rp 20.000/jam, extend 30 menit = **Rp 10.000**; extend 90 menit = **Rp 30.000**.
- Item EXTEND masuk `session_items` → Open Tab → default dibayar saat checkout (PRD §12).

**Grace period**
- Extend boleh diajukan selama `now ≤ end_at + 10 menit`.
- `end_at_baru = end_at_lama + durasi_extend` — **dihitung dari `end_at` lama, bukan dari waktu approve.** Waktu grace yang sudah lewat tetap terhitung, tidak ada waktu gratis.
- Lewat 10 menit → extend **ditolak**. Operator harus checkout lalu buat session baru.
- Tetap butuh approval operator (PRD §14 default control).

**Alasan:** blok 30 menit menghilangkan angka receh sehingga kasir tidak perlu menghitung manual. Grace 10 menit menutup celah paling mahal: customer minta lanjut tepat saat waktu habis, dan tanpa aturan ini operator cenderung memberi waktu lewat secara gratis.

**Catatan:** grace 10 menit ini **hanya mengatur kebolehan extend**. Perilaku TV saat EXPIRED (lock, overlay, auto-off) masih **OD-001**.

---

## DEC-008 — Satu session = satu customer
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Menutup:** OD-007

- `sessions.customer_id` = **nullable single FK**. Walk-in non-member → `null` + field nama opsional.
- **Tidak ada** tabel pivot `session_customers` di V1.
- Walau yang bermain 4 orang, hanya satu customer/member yang tercatat per session.

**Alasan:** schema dan laporan customer tetap sederhana. Tidak ada kebutuhan bisnis V1 yang menuntut pembagian poin/diskon antar beberapa member dalam satu session.

**Konsekuensi:** kalau nanti membership perlu dibagi antar pemain, itu **Change Request**, bukan penyesuaian kecil — butuh tabel pivot + perubahan laporan customer.

---

## DEC-009 — Rounding durasi: per 30 menit, toleransi 5 menit
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Menutup:** OD-008

**Formula** (`m` = menit aktual, dibulatkan ke atas ke menit penuh):

```
sisa = m mod 30

sisa == 0   → billable = m
sisa <= 5   → billable = m - sisa          (dibulatkan ke BAWAH)
sisa >  5   → billable = m + (30 - sisa)   (dibulatkan ke ATAS)

billable minimum = 30 menit
```

| Menit aktual | Ditagih |
|---|---|
| 35 | 30 menit |
| 60 | 60 menit |
| 63 | 60 menit (1 jam) |
| 70 | 90 menit (1,5 jam) |
| 95 | 90 menit |

**Berlaku untuk:** perhitungan durasi **aktual**, yaitu rental **Postpaid**.

**Tidak berlaku untuk:** Prepaid (durasi sudah ditetapkan paket di depan, `end_at` fix) dan Extend (sudah blok 30 menit per DEC-007).

**Alasan:** toleransi 5 menit menghilangkan keluhan paling sering — customer yang lewat 2–3 menit ditagih setengah jam tambahan. Blok 30 menit menjaga angka tetap bulat.

**Catatan:** penagihan **overstay** (customer masih bermain melewati `end_at` pada Prepaid) belum diatur di sini — menunggu **OD-001**.

---

## DEC-010 — Monorepo satu git, folder terpisah per app
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Melengkapi:** PRD §34

Satu repository git: `https://github.com/rizzdev31/cempaka-smartbiling.git`

```
/                     ← satu .git
├── CLAUDE.md, README.md
├── docs/             ← PRD, Decision Log, Roadmap, Progress, UI Spec
│   └── contracts/    ← API.md, REALTIME.md, CHANGELOG.md
├── backend/          ← Laravel: API + Admin Web + Customer Portal
├── operator-app/     ← Flutter
└── tv-agent/         ← Kotlin Android TV
```

**Alasan:**
1. Kontrak API/realtime adalah titik kopling terbesar proyek ini. Satu repo = ubah kontrak + backend + Flutter + Kotlin dalam satu commit, sehingga tidak mungkin ada client yang tertinggal (PRD §34, R10).
2. `CLAUDE.md` + `docs/` harus terbaca agent di setiap folder. Repo terpisah berarti sesi di repo Flutter tidak melihat Decision Log.
3. Tim masih kecil — tiga repo berarti tiga PR untuk satu perubahan field.

**Aturan yang mengikat:**
- Setiap folder app **berdiri sendiri** dan bisa di-build tanpa yang lain.
- Deploy ke VPS (Tahap 3A) hanya mengambil `backend/` lewat path filter — bukan seluruh repo.
- **Tidak ada git repo bersarang.** Satu `.git` di root.
- `backend/` menampung API, Admin Web, dan Customer Portal karena ketiganya satu aplikasi Laravel, bukan tiga proyek.
- `.env` dan semua kredensial **tidak pernah** di-commit.

**Konsekuensi:** CI perlu path filter per folder; IDE akan mengindeks folder yang tidak relevan. Keduanya kecil. Memecah repo nanti jauh lebih mudah daripada menyatukan.

---

## DEC-011 — Kontrak API & realtime ditulis sebelum kode
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Melengkapi:** PRD §34

`docs/contracts/API.md` + `REALTIME.md` ditulis dan disepakati **sebelum** ada kode Laravel maupun Flutter. Keduanya adalah artefak resmi (PRD §34: "API Contract", "Realtime Contract").

**Alasan:** kalau Flutter dibangun dengan model tebakan lalu Laravel dibuat belakangan, nama field akan berbeda (`end_at` vs `endAt`) dan seluruh model + parsing Flutter harus ditulis ulang. Kontrak lebih dulu membuat backend dan Flutter bisa dikerjakan **paralel**.

**Aturan yang mengikat:**
- Field yang tidak ada di kontrak **tidak boleh** diasumsikan client.
- Setiap perubahan kontrak dicatat di `docs/contracts/CHANGELOG.md` **sebelum** client menyesuaikan.
- Aturan bisnis yang bisa dihitung server **tidak boleh** diduplikasi di client. Contoh: `extend_deadline_at` dan `extendable` dikirim server supaya aturan grace DEC-007 tidak ditulis dua kali.
- Pengecualian yang disengaja: perhitungan sisa waktu memang di client (PRD §16) — server hanya mengirim `end_at`.

---

## DEC-012 — Flutter dibangun lebih dulu dengan fake repository dari kontrak
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Melengkapi:** DEC-001, DEC-011

Urutan kerja (dikerjakan **sendiri**, jadi sekuensial — bukan paralel):

```
Sabtu 3 Okt    recon lokasi (SESI 1) — 0 kode
Hari kerja 1–3 Flutter: scaffold, flavor, tema, komponen, ticker,
               settings IP, dashboard + session detail → fake repository
Hari kerja 4–6 Laravel thin slice: auth, stations, packages, sessions, payments
               + middleware X-Server-Time & Idempotency-Key
Hari kerja 7   Ganti fake → API asli. Vertical slice hidup.
Lanjut         sisa screen Flutter & sisa endpoint, bergantian per fitur
Lalu           SESI 2 di lokasi (golden path T01–T17)
```

**Alasan Flutter dulu:** hal yang paling mungkin salah di PRD bukan backend-nya, tapi **alur kasir** — prepaid vs postpaid, kapan F&B ditagih, bentuk checkout. Dashboard yang bisa diklik dan ditunjukkan ke operator asli mengungkap itu dalam satu jam. Kalau backend dibangun dulu, alur yang salah sudah terkunci di schema.

**Kenapa ini sekarang aman** (sebelumnya tidak): kontrak `API.md` sudah ada (DEC-011). Model Flutter **ditranskrip** dari `API.md` §7, bukan ditebak. Risiko model drift — satu-satunya alasan menolak Flutter-first — sudah hilang.

**Dua syarat yang mengikat:**
1. Model, enum, dan error code di Flutter **ditranskrip dari kontrak, tidak pernah dikarang.** Field yang tidak ada di `API.md` tidak boleh diasumsikan.
2. Fake repository **wajib diganti API asli pada vertical slice pertama** (login + dashboard + start session). Jangan menumpuk sampai semua screen jadi.

**Alasan syarat 2:** fake repository tidak bisa membuktikan kontraknya lengkap. Hanya Laravel asli yang mengungkap field yang kurang. Makin lama Flutter jalan di atas data palsu, makin banyak asumsi menumpuk dan makin mahal koreksinya.

**Bentuk fake repository:** satu implementasi in-memory di belakang interface yang sama dengan versi API-nya, berisi JSON yang ditranskrip langsung dari contoh di `API.md`. Harus **meniru kontrak apa adanya**, termasuk delay dan error code — bukan jalur yang selalu sukses. Nanti dipakai ulang sebagai fixture widget test, jadi tidak terbuang.

---

## DEC-013 — Satu tablet operator per lokasi (satu kasir)
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Melengkapi:** PRD §18

Hanya ada **satu** tablet operator di lokasi. Tidak ada tablet kedua untuk dapur, dan tidak ada dua kasir bekerja bersamaan.

**Yang menjadi tidak perlu di V1:**

| Usulan | Status |
|---|---|
| Event `fnb.order.updated` | **Tidak perlu di Tahap 1.** Dengan satu tablet, perubahan status order langsung terlihat di layar yang sama — tidak ada layar kedua yang perlu disinkronkan |
| Event `shift.closed` | **Tidak perlu.** Hanya relevan kalau ada beberapa tablet |
| Penanganan konflik antar tablet | **Tidak perlu.** Tidak ada dua operator menulis bersamaan |
| Polling agresif untuk antrian F&B | **Tidak perlu.** Refresh saat layar dibuka sudah cukup |

**Yang TETAP perlu:**
- WebSocket Reverb — Kotlin TV Agent (Tahap 2) tetap mengkonsumsi `session.started/updated/extended/swapped/expired`. Keputusan ini tentang tablet, bukan tentang TV.
- `device.offline` (usulan) — itu soal TV, bukan tablet. Masih terbuka.
- Fitur Shift tetap dibangun. Shift bukan soal beberapa kasir bersamaan, tapi soal **pertanggungjawaban kas per periode kerja** — operator berbeda di hari atau jam berbeda.

**Catatan penting — ini penundaan, bukan penghapusan:**
`fnb.order.updated` akan **kembali dibutuhkan di Tahap 3C**. PRD §13 mewajibkan "Customer melihat status order dan total sementara", dan Customer Portal adalah layar kedua. Jadi event itu tetap tercatat sebagai usulan di `REALTIME.md` §9, dengan tahap yang digeser.

---

## DEC-014 — Desain UI mengikuti `contoh.html`
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Override:** `UI-UX-SPEC.md` versi pertama

User menilai desain pertama belum pas dan memberi `operator-app/contoh.html`
sebagai acuan. Arah visual sekarang: **Material 3 dark** dengan aksen cyan +
mint, permukaan biru-gelap bertingkat, glow halus pada elemen aktif, dan
shell bersidebar.

**Yang berubah:**

| | Sebelum | Sekarang |
|---|---|---|
| Navigasi | bar aksi di bawah grid | **sidebar** dengan lima tujuan + badge |
| Palet | biru-slate, aksen amber | **cyan + mint**, Material 3 roles |
| Font | font sistem | **Space Grotesk / Plus Jakarta Sans / JetBrains Mono**, dibundel |
| Kartu station | rail status, chip, bar waktu | header (kode + tipe konsol \| status) → timer → bar → blok customer → **aksi cepat** |
| Filter | tidak ada | chip Semua / Bermain / Tersedia / Hampir Habis / Menunggu Bayar + pencarian |

**Tiga penyesuaian yang sengaja menyimpang dari contoh**, karena contoh itu
mockup web sementara targetnya tablet sentuh:

1. **Tombol aksi 44 px, bukan 34 px.** Contoh memakai tombol kecil dengan
   asumsi presisi mouse. Aksi di kartu ini mengubah uang; mis-tap mahal.
   44 px adalah minimum sentuh iOS. Material meminta 48 px, tapi 48 membuat
   enam kartu tidak muat tanpa scroll di tablet 1280x800 — 44 px kompromi
   yang disengaja.
2. **Sidebar menyusut jadi rail ikon di bawah 1040 px.** 288 px dari 800 px
   layar portrait adalah 36% untuk navigasi saja (aturan
   `adaptive-navigation`).
3. **Tombol +30m / +1j tetap pakai konfirmasi.** Contoh tidak punya
   konfirmasi, tapi salah tap +1j menagih customer satu jam yang tidak
   diminta dan kontrak tidak punya jalur pembatalan.

**Yang TIDAK diambil dari contoh karena datanya tidak ada:**
bel notifikasi (tidak ada sistem notifikasi), badge terminal POS-01 (tidak
ada konsep terminal; DEC-013 satu kasir), indikator "Auto Refresh Aktif"
(tidak ada auto-refresh — menampilkannya akan menjadi klaim palsu), teknisi
dan nomor tiket pada kartu maintenance (OD-016). Slot bel diisi dengan
indikator koneksi yang memang nyata.

---

## DEC-015 — Tahap 0 ditahan; TV Agent dibangun lebih dulu sebagai kiosk kontrol-langsung
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Menahan:** DEC-012 urutan kerja

User menahan Laravel dan memilih membangun **APK TV lebih dulu**, sebagai kiosk
yang dikontrol operator lewat WiFi/jaringan lokal, **tanpa login dan tanpa
backend**.

### Konflik dengan PRD — dan kenapa tetap dijalankan

PRD §8 menyatakan TV Agent "bukan source of truth" dan client "tidak boleh
menentukan harga/state". PRD §16 menyatakan TV menerima `start_at`/`end_at`
dari Laravel lewat WebSocket. Kontrol langsung operator → TV **melanggar
keduanya**.

Tapi kebutuhan di belakangnya sah dan mendesak:
1. **R01 adalah risiko HIGH yang belum tersentuh.** Apakah TV bisa dijadikan
   kiosk sama sekali belum terbukti. Tidak ada gunanya menyelesaikan Laravel
   kalau ternyata TV-nya tidak bisa dipasangi APK.
2. **OD-005 dijawab lebih baik dengan APK nyata** daripada dengan browser TV.
3. PRD §29 sendiri meminta vertical slice lebih dulu, bukan sistem lengkap.

Jadi ini diperlakukan sebagai **technical spike untuk membuktikan kendali TV**,
bukan perubahan arsitektur permanen.

### Yang mengikat agar pekerjaannya tidak terbuang

1. **Sumber perintah di belakang interface.** Kotlin memakai `CommandSource`
   dengan dua implementasi: `LocalHttpCommandSource` (sekarang) dan
   `ReverbCommandSource` (Tahap 2 sebenarnya). Layar kiosk, timer, persistence,
   dan recovery **tidak tahu** dari mana perintahnya datang — jadi saat Laravel
   masuk, yang diganti hanya satu kelas.
2. **Timer tetap dihitung dari `end_at`**, bukan dari hitungan mundur yang
   dikirim per detik. Sama seperti PRD §16, jadi tidak perlu diubah nanti.
3. **Kontrol langsung WAJIB berautentikasi** — lihat di bawah.
4. **Tidak ada logika billing di TV.** TV hanya menampilkan `end_at` yang
   diberikan. Harga, kelayakan extend, dan rounding tetap tidak pernah ada di
   TV, bahkan dalam mode langsung ini.

### Kenapa autentikasi tidak bisa ditunda

Kontrol langsung tanpa autentikasi berarti **siapa pun di WiFi yang sama bisa
menyetel timer TV**. Customer yang terhubung ke Guest Wi-Fi bisa memperpanjang
sesinya sendiri secara gratis — ini kelas risiko yang sama dengan *prank order*
di PRD §13, dan R05 (unauthorized customer access, HIGH).

Jadi kontrol langsung memakai **pairing**: TV menampilkan kode, operator
memasukkannya sekali, lalu menerima token device. Setiap perintah berikutnya
membawa token itu. Token dapat dicabut — sejalan dengan PRD §10 dan §24, dan
polanya sama dengan `enrollment_code` di kontrak §9, jadi tidak terbuang.

### Mode kiosk punya dua tingkat — dan tingkat 2 belum pasti

| Tingkat | Cara | Bisa keluar? |
|---|---|---|
| **1** — selalu bisa | fullscreen immersive + foreground service + auto-start saat boot | Ya, lewat tombol HOME |
| **2** — kiosk sebenarnya | Lock Task mode + Device Owner | Tidak |

Tingkat 2 butuh **Device Owner**, yang umumnya hanya bisa di-set pada TV tanpa
akun Google — artinya factory reset (OD-005 / V10). Jadi aplikasi melaporkan
tingkat mana yang aktif lewat `GET /health`, dan **tidak mengklaim** kiosk
penuh sebelum terbukti. PRD §5 melarang klaim itu.

### Yang ditahan

Tahap 0 (Laravel API Core) ditahan, termasuk login. Konsekuensinya:
- Operator app tetap memakai fake repository (DEC-012 syarat 2 belum bisa
  dipenuhi)
- Tidak ada audit trail untuk apa pun yang dilakukan lewat kontrol langsung
- Tidak ada recovery dari server kalau TV kehilangan state-nya

Ketiganya **akan** dibutuhkan sebelum produksi. Dicatat di sini supaya tidak
dianggap sudah selesai.

---

## DEC-016 — Tema terang; dark mode dihentikan
**Tanggal:** 2 Okt 2026 · **Status:** APPROVED · **Override:** DEC-014, `UI-UX-SPEC.md` §1

User meminta UI putih dengan gradasi putih, dan secara eksplisit meminta
hasilnya **tidak terlihat seperti dibuat AI**.

### Alasan lama yang di-override — dicatat supaya tidak digali ulang

`UI-UX-SPEC.md` §1 versi sebelumnya menolak light mode dengan dua alasan:
ruang rental PlayStation gelap sehingga UI terang mengganggu operator, dan
layar terang mencolok dari kursi customer.

Alasan itu **tidak terbantahkan, hanya dikesampingkan**: user sudah melihat
versi gelapnya di perangkat dan menilai ruangannya sendiri. Kalau nanti
ternyata memang mengganggu di lokasi, alasannya ada di sini — tidak perlu
ditemukan ulang.

### Yang membuat UI terlihat "dibuat AI", dan apa yang dilakukan

| Ciri | Yang dilakukan |
|---|---|
| Gradasi diagonal pada logo & tombol | Dihapus. Logo mark jadi isian rata; tidak ada satu pun `LinearGradient` di aplikasi |
| Glow pada elemen aktif | Dihapus. Nav aktif memakai **penanda tepi kiri 3 px** + isian abu lembut — cara panel kontrol menunjukkan "kamu di sini" sejak lama |
| Shadow di setiap kartu | Kartu dipisahkan **garis setipis mungkin + nada permukaan**. Shadow hanya untuk yang benar-benar melayang: modal, bottom sheet, popup |
| Radius besar seragam di semua elemen | Dirapatkan dan dibedakan per peran: chrome data 4 px, tombol/input 6 px, kartu 10 px, modal 12 px. `pill` hanya untuk chip filter dan titik status |
| Banyak warna aksen | Satu aksen (teal). Warna lain hanya status, dan setiap status tetap disertai ikon + teks |
| Chip status berlatar penuh warna | Titik + teks, atau tint sangat muda |
| Kotak bertumpuk di dalam kotak | Statistik header dibuat rata tanpa kotak; blok di dalam kartu memakai bidang cekung, bukan kartu lagi |
| Ripple Material 3 | Diganti `InkRipple` klasik — pada permukaan putih, ripple M3 terbaca sebagai genangan |

### Palet

Lapisan dibangun dari **nada putih**, bukan dari shadow: kanvas `#F6F7F9`,
kartu `#FFFFFF`, bidang cekung `#F1F3F5`, garis `#E3E6EA`.

Aksen **teal `#0E7490`** — garis keturunan cyan dari `contoh.html` tapi gelap
agar terbaca di atas putih. Cyan neon `#00E5FF` pada latar terang tidak bisa
memenuhi kontras apa pun; memaksakannya berarti teks yang tidak terbaca.

Status memakai warna 700-an: hijau `#047857`, amber `#B45309`, merah
`#B91C1C`, indigo `#4338CA` (menunggu bayar), ungu `#7E22CE` (checkout, satu-
satunya pemakaian ungu di aplikasi), slate `#475569` (offline).

"Menunggu bayar" sengaja indigo, **jauh dari amber**, supaya tidak tertukar
dengan "hampir habis" — keduanya menuntut tindakan yang berbeda. Jarak hue-nya
dijaga test (>60°), bukan hanya oleh ingatan.

### Kontras diverifikasi, bukan dikira-kira

31 pasangan warna dihitung dengan rumus WCAG. Semuanya memenuhi target:
teks utama 17,8:1 · teks sekunder 6,0:1 · aksen 4,8:1 (di bidang cekung) ·
status terendah 4,5:1 · putih di atas tombol teal 5,4:1.

Dua tempat, satu sumber warna — keduanya membaca `AppColors`:

| | Peran |
|---|---|
| `test/theme_discipline_test.dart` | **yang mengikat.** Ikut jalan di `flutter test` |
| `docs/tools/contrast.py` | tabel untuk dibaca manusia saat menyetel warna |

Setiap warna status diuji di **dua** latar: kartu putih **dan** bidang cekung
`surfaceContainer`. Ini bukan kehati-hatian berlebihan — pemeriksaan pertama
hanya menguji latar putih dan lolos, lalu versi yang membaca token langsung
menemukan `statusOffline` gagal di 4,28:1 pada kartu read-only, yang justru
latar yang dipakai order dibatalkan. Slate dinaikkan dari `#64748B` ke
`#475569`. Yang membuat status itu terasa tenang adalah saturasinya yang
nyaris nol, bukan kontrasnya yang rendah.

Teks pendukung `#8A939F` berada di 3,1:1 — **di bawah 4,5:1 dan itu
disengaja**. Dipakai hanya untuk label pendukung (alamat, jam, kode order),
tidak pernah untuk informasi yang harus dibaca. Target untuk peran itu 3:1,
dan test menahannya tetap **di bawah** 4,5 supaya catatan ini tidak jadi basi
tanpa ada yang tahu.

### Aturannya ditegakkan mesin, bukan niat

Daftar "yang dilarang" di atas akan bocor kembali satu widget pada satu waktu
kalau hanya berupa tulisan. `test/theme_discipline_test.dart` membaca source
`lib/` dan menolak: gradasi apa pun, `Color(0x` di luar `tokens.dart`,
`BoxShadow(` di luar `tokens.dart`, dan sisa `Brightness.dark`.

Keempat lint itu sudah dibuktikan menyala terhadap berkas uji yang sengaja
melanggar — lint yang tidak pernah bisa gagal tidak menjaga apa pun.

### Layar TV tetap hitam

`tv-agent` **tidak** diubah. TV berada di ruang yang gelap, dilihat dari 2–3
meter, dan layar putih terang di depan customer yang sedang bermain adalah hal
yang berbeda sama sekali dari tablet di meja kasir. Hitam murni juga memberi
kontras maksimum dan hemat daya pada panel OLED.

Yang tetap sama di keduanya: **makna warna status**. Hijau tetap bermain,
amber tetap hampir habis, merah tetap habis — nilainya berbeda karena latarnya
berbeda, tapi artinya identik.

---

## DEC-017 — Merek pelanggan pertama: Amor Gaming Space

**Tanggal:** 3 Okt 2026 · **Status:** APPROVED · **Terkait:** OD-012

Operator app dipasangi merek pelanggan pertama. Logo dikirim user
(`logo-amor.png`), nama **Amor Gaming Space**, atribusi naungan di footer
diubah jadi **"Powered by Cempaka Smart Billing"**.

### Logo ditempel apa adanya — tanpa alas, tanpa bingkai

**Diputuskan user 3 Okt 2026**, setelah percobaan pertama memakai alas navy.
Bentuk logonya sendiri yang jadi bentuknya.

Kekhawatiran awal — logo ini 60% nyaris putih sehingga hilang di chrome putih
— **ternyata tidak berlaku untuk emblemnya.** Angka 60% itu dari lockup
penuh, yang sebagian besarnya wordmark. Diukur ulang pada emblem saja:

| | Emblem saja | Lockup penuh |
|---|---|---|
| Nyaris putih (>220) | 33% | — |
| Terang (>200) | 44% | 60% |
| Menengah & gelap | **56%** | 40% |
| Wordmark saja | — | 80% terang |

Stik kontrolernya gelap dan sapuan birunya pekat, dan keduanya **mengelilingi**
huruf "A" yang putih. Huruf itu terbentuk oleh tetangganya, bukan oleh
kontrasnya sendiri terhadap latar. Jadi di atas putih logonya tetap terbaca.

Pelajarannya: angka yang diukur pada keseluruhan berkas tidak otomatis
berlaku untuk bagian yang benar-benar dipakai.

Alas dilepas berikut token `brandPlate` dan flag `logoNeedsDarkPlate` —
keduanya tidak disisakan sebagai abstraksi yang tidak dipakai.

### Berkas dipangkas — 62% isinya ruang kosong

Konten aslinya 2532x1781 di dalam kanvas 3373x4770, 1,9 MB untuk slot ~44 px.
Dipasang apa adanya, logo tampil jauh lebih kecil dari ruang yang diberikan.

| Berkas | Isi | Ukuran |
|---|---|---|
| `logo-amor-mark.png` | emblem saja, dipangkas | 256x137, 37 KB |
| `logo-amor-full.png` | lockup penuh, untuk splash/Tentang nanti | 640x450, 155 KB |
| `logo-amor.png` | kiriman asli — **sumber, tidak dibundel** | 1,9 MB |

`pubspec.yaml` menyebut berkas satu per satu, bukan seluruh folder, supaya
sumber 1,9 MB tidak ikut ke dalam APK.

> **Menambah aset baru butuh `flutter run` ulang, bukan hot reload.** Bundel
> aset dibangun saat build; hot reload dan hot restart tidak membangunnya
> ulang. Logo yang "tidak muncul" pada percobaan pertama penyebabnya ini —
> bundel di `build/` masih berisi 11 aset font tanpa satu pun gambar.

### Wordmark dipotong dari penanda

Emblem saja yang dipakai di sidebar. Logo aslinya sudah memuat tulisan
"AMOR GAMING SPACE"; dipasang utuh di sebelah nama merek sebagai teks,
keduanya jadi berulang.

Nama ditulis **dua baris** — "Amor" besar, "GAMING SPACE" kecil dengan jarak
huruf — meniru kunci logo aslinya. Satu baris, nama sepanjang ini terpotong di
sidebar 268 px; dua baris justru memberi ruang untuk membuatnya lebih besar.

Baris kedua memakai **Space Grotesk, bukan `labelSm`**. `labelSm` memakai
JetBrains Mono, dan itu font untuk angka serta label teknis (UI-UX-SPEC §3) —
nama merek bukan keduanya, dan mono membuatnya terbaca seperti kode.

### Ukuran

Logo setinggi **44 px**, lebarnya mengikuti rasio aslinya (~82 px) — tidak
dipaksa ke kotak persegi, karena dipaksa persegi logo menyusut sampai
setengahnya. Sebelumnya kotak monogram 34x34.

Pada rail (72 px) tingginya 38 supaya lebarnya tetap muat.

Ikon navigasi 20 -> 22.

### Yang ini bukti untuk OD-012, bukan keputusannya

Pemasangan ini membuktikan jalur **white-label per-instance** bisa: satu
pelanggan, satu build, semua string merek di satu berkas. Tapi OD-012 tetap
**belum diputuskan** — yang menentukan bukan ini, melainkan apakah beberapa
pelanggan berbagi satu database.

Yang masih memakai nama naungan dan belum ikut rebrand: **APK TV**
(`Brand.tvAppName`), `applicationId` Android, dan nama repo.

> **DITUNDA — user, 3 Okt 2026:** "rebrand apk tv jadi Amor Gaming Space juga
> ini nanti saja." Dikerjakan **setelah SESI TV**, bukan sebelumnya.
>
> Alasannya bukan sekadar urutan: mengganti `applicationId` membuat Android
> memperlakukannya sebagai aplikasi berbeda, sehingga APK yang sudah terpasang
> di TV harus dicopot dulu dan pairing-nya hilang. Melakukan itu di tengah
> sesi pengujian hanya menambah variabel.
>
> Cakupannya nanti: `app_name` di `strings.xml`, `applicationId`, banner TV
> (@drawable/tv_banner, kini masih bentuk sederhana), dan `Brand.tvAppName`
> di operator app supaya layar pairing menyebut nama yang sama.

### Aksen aplikasi tetap teal

Biru dominan logonya `#0080F0`. Aksen aplikasi tetap teal `#0E7490` (DEC-016)
— menggantinya berarti mengulang seluruh verifikasi kontras, dan belum ada
yang meminta. Dicatat di sini supaya pilihannya ada kalau nanti diminta.

---

## DEC-018 — White-label per-instance: satu server untuk satu rental
**Tanggal:** 7 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-012

Diputuskan user (pemilik backend): **satu server = satu rental.** Tiap pelanggan
punya instance Laravel + MySQL sendiri. Bukan multi-tenant.

**Konsekuensi untuk schema:** tidak ada `tenant_id`. Migration ditulis untuk
satu rental. Sesuai rekomendasi di detail OD-012.

**Yang masih terbuka** (tidak memblokir Tahap 0): poin-poin di
"OD-012 → Yang masih perlu diputuskan saat fiturnya dikerjakan" — logo per
build/per server, nama APK, lisensi per pelanggan.

---

## DEC-019 — Tarif berbeda per tipe konsol, diatur dari aplikasi kasir
**Tanggal:** 7 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-015 · **Melengkapi:** PRD §22

Diputuskan user: **tarif berbeda per tipe konsol** (contoh PS5 VIP vs PS4 Slim),
dan tarifnya **bisa diatur dari aplikasi kasir (Flutter)**.

**Konsekuensi untuk schema (usulan teknis backend):**
- Tabel baru tipe konsol (mis. `station_types`: PS5 VIP, PS4 Slim, …).
- `stations` punya FK ke tipe konsolnya.
- `packages` punya FK ke tipe konsol → harga paket berlaku per tipe.
- Harga tetap **dihitung server** dari tabel itu. Rumus extend DEC-007
  (`tarif_per_jam = harga_paket ÷ durasi_paket_jam`) otomatis ikut tarif tipe
  konsol station yang dipakai.

**Konsekuensi untuk API:** perlu endpoint ubah tarif/paket (belum ada di
`contracts/API.md` — ditambahkan saat implementasi, dicatat di
`contracts/CHANGELOG.md`). Setiap perubahan harga **wajib masuk `audit_logs`**
(PRD §24: price/master-data change).

**Konsekuensi untuk Flutter:** butuh layar pengaturan tarif — dikerjakan tim
Flutter.

**Siapa yang boleh mengubah tarif:** → **DEC-020** (hanya owner).

**Catatan swap:** swap antar tipe konsol **tidak diizinkan** → **DEC-021**.

---

## DEC-021 — Station Swap hanya boleh dalam tipe konsol yang sama
**Tanggal:** 7 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-018 · **Melengkapi:** PRD §15, DEC-019

Diputuskan user: **pindah ke tipe konsol berbeda tidak boleh.** Alasannya
paketnya berbeda — "harus bikin paket baru".

Jadi `POST /sessions/{id}/swap` **hanya menerima station tujuan dengan tipe
konsol yang sama** dengan station asal. Tipe berbeda → ditolak, bukan
dihitung ulang harganya.

Ini sekaligus memperjelas kata **"kompatibel"** di PRD §15, yang sebelumnya
tidak didefinisikan: kompatibel = **tipe konsol sama**.

**Yang mengikat di backend:**
- Validasi tipe konsol sebelum swap dijalankan, dengan error code tersendiri
  (ditambahkan ke `contracts/API.md` §11 saat implementasi).
- Swap tetap tidak menyentuh harga sama sekali — tidak ada perhitungan ulang
  tarif, karena tarifnya pasti sama.
- Sisanya tidak berubah: atomic, `session_id` tetap, `end_at` tetap, histori
  ikut (PRD §15).

**Kalau customer memang ingin pindah tipe konsol:** itu **session baru dengan
paket baru**, bukan swap. Session lama diselesaikan lebih dulu (checkout).

**Yang belum diputuskan → OD-020:** sisa waktu yang sudah dibayar di session
lama jadi apa — dipotong dari paket baru, hangus, atau ditagih penuh? Ini soal
uang, jadi **jangan diputuskan di kode**. Tidak memblokir golden path, karena
golden path tidak memuat perpindahan tipe konsol.

---

## DEC-020 — Hanya owner yang boleh mengubah tarif
**Tanggal:** 7 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-017 · **Melengkapi:** PRD §6, DEC-019

Diputuskan user: **yang bisa mengubah harga hanya owner.** Operator tidak,
dan admin biasa juga tidak — hanya owner.

**Konsekuensi untuk RBAC — role bertambah jadi tiga.** Sampai sekarang
`ROADMAP.md` Tahap 0 hanya menyebut dua role: `admin` dan `operator`.
Keputusan ini memaksa `owner` menjadi role tersendiri, bukan sinonim `admin`:

| Role | Ubah tarif/paket | Sisa akses |
|---|---|---|
| `owner` | **YA** | semua akses admin |
| `admin` | tidak | master data lain, laporan, device |
| `operator` | tidak | session, payment, F&B, extend, swap, checkout, shift |

PRD §6 menulis "Admin / Owner" sebagai satu aktor — **keputusan ini
memisahkannya**, khusus untuk harga. Seeder Tahap 0 jadi butuh 3 user contoh:
owner, admin, operator.

**Yang mengikat di backend:**
- Endpoint ubah tarif/paket ditolak (403) untuk siapa pun selain `owner`,
  **ditegakkan server** — menyembunyikan tombol di Flutter bukan kontrol
  keamanan (PRD §24).
- Perubahan harga tetap wajib masuk `audit_logs` dengan actor + nilai
  sebelum/sesudah.

**Konsekuensi untuk Flutter (tim rekan):** layar pengaturan tarif hanya muncul
untuk login owner. Tetap harus siap menerima 403 dari server.

**Yang belum diputuskan — tidak memblokir Tahap 0:** apakah owner mengubah
tarif lewat **login owner sendiri** di tablet, atau lewat **PIN** di atas sesi
operator yang sedang jalan. Backend-nya sama (token owner), bedanya hanya cara
login di Flutter. Dicatat di `PROGRESS.md` sebagai pertanyaan tertunda.

---

## DEC-022 — Penahanan Tahap 0 dicabut; Laravel API Core dimulai
**Tanggal:** 7 Okt 2026 · **Status:** APPROVED · **Mencabut:** DEC-015 (bagian "Yang ditahan")

Diputuskan user: **Laravel dimulai sekarang.** Penahanan Tahap 0 dari DEC-015
berakhir.

**Yang dicabut hanya penahanannya.** Sisa DEC-015 tetap berlaku — TV Agent
tetap memakai `CommandSource` dengan dua implementasi, kontrol langsung tetap
berautentikasi, dan kiosk tetap tidak diklaim penuh sebelum terbukti.

**Alasan boleh paralel:** pekerjaan backend tidak bersinggungan dengan masalah
jaringan yang sedang menahan SESI TV. Empat keputusan hari ini (DEC-018 s/d
DEC-021) sudah menutup semua Open Decision yang memblokir migration pertama.

**Pembagian kerja:** `backend/` dikerjakan pemilik backend; `operator-app/` dan
`tv-agent/` oleh rekan tim. Perubahan kontrak API/realtime wajib dicatat di
`contracts/CHANGELOG.md` dan dikomunikasikan (PRD §34).

**Konsekuensi untuk DEC-012:** syarat "fake repository diganti pada vertical
slice pertama" jadi bisa dipenuhi setelah langkah 7 (payment manual).

---

## DEC-023 — Overstay Prepaid: timer jalan terus, kelebihan ditagih saat checkout

> ## ⛔ DICABUT — jangan dipakai
> Dibatalkan **DEC-033** pada hari yang sama. User menegaskan yang sebaliknya:
> waktu habis berarti TV mati dan tidak ada penagihan kelebihan sama sekali.
> Entry ini disimpan sebagai riwayat, bukan aturan yang berlaku.

**Tanggal:** 8 Okt 2026 · **Status:** DICABUT (sebelumnya APPROVED) · **Menjawab:** OD-001 (bagian penagihan) · **Melengkapi:** PRD §11, DEC-007, DEC-009

Diputuskan user: customer **boleh terus bermain** melewati `end_at`. Sesi tidak
dihentikan. Kelebihan waktunya ditagih saat checkout.

**Konsekuensi terbesar — `EXPIRED` berubah arti.** Sampai sekarang `EXPIRED`
dibaca sebagai "sesi habis, berhenti". Sejak keputusan ini `EXPIRED` adalah
**penanda bahwa waktu paket sudah lewat**, bukan penghenti. Station tetap
terpakai, timer tetap berjalan maju, dan sesi baru pindah ke `CHECKOUT` ketika
operator menutupnya.

**Rumus penagihan overstay:**

```
overstay_menit = durasi_aktual - (durasi_paket + total_menit_extend)
blok           = pembulatan DEC-009 atas overstay_menit, TANPA lantai 30 menit
harga          = blok ÷ 30 × ceil(hourly_rate ÷ 2)
```

Item masuk Open Tab sebagai `ADJUSTMENT` bernama "Kelebihan waktu", `is_paid: false`,
dibayar saat checkout bersama F&B dan extend. Rental Prepaid yang sudah dibayar
**tidak dihitung ulang** — PRD §12 "tidak ada pembayaran rental kedua" tetap berlaku.

**Hubungannya dengan grace extend DEC-007.** Keduanya hidup berdampingan dan
tidak bertabrakan: extend dalam 10 menit pertama **lebih murah dan terencana**
(waktu ditambahkan ke `end_at`, customer tahu di depan). Overstay adalah
penagihan **setelah kejadian** untuk customer yang tidak minta extend. Operator
tetap didorong menawarkan extend lebih dulu.

**Yang mengikat di backend:**
- Scheduler reconciliation tetap menandai `ACTIVE/WARNING → EXPIRED` saat `end_at`
  lewat, tapi **tidak** menutup sesi dan **tidak** mengosongkan station.
- `SessionStatus::EXPIRED->occupiesStation()` tetap `true` — sudah benar sejak awal.
- Checkout menghitung overstay sebelum menjumlahkan balance.

**Konsekuensi untuk Kotlin TV Agent (tim rekan):** TV **tidak boleh** mematikan
tampilan atau mengunci saat `end_at` lewat. Yang ditampilkan: waktu berjalan maju
(overtime), bukan layar mati. Perilaku lock/overlay saat EXPIRED tetap **OD-004**.

**Asumsi yang perlu dikonfirmasi → OD-021.** Toleransi pembulatan overstay memakai
DEC-009 (sisa ≤ 5 menit dibulatkan ke bawah) **tanpa** lantai minimum 30 menit.
Artinya overstay 4 menit tidak ditagih, overstay 20 menit ditagih 30 menit. Lantai
30 menit sengaja tidak dipakai karena akan menagih 30 menit untuk kelebihan 2 menit.

---

## DEC-024 — Sisa waktu Prepaid hangus; hanya member yang bisa menyimpannya
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-001 (bagian sisa waktu) · **Melengkapi:** PRD §12, DEC-009

Diputuskan user: customer Prepaid yang berhenti lebih awal **tidak mendapat
pengembalian**. Bayar paket 1 jam, main 40 menit → tetap bayar 1 jam penuh.

Pengecualian: **member**. Sisa waktunya boleh disimpan untuk dipakai lain hari.
Customer non-member yang ingin menyimpan sisa waktunya **harus mendaftar member
lebih dulu** — operator menawarkan saat checkout. Kalau menolak, sisanya hangus.

**Alasannya konsisten dengan DEC-009:** Prepaid memang tidak di-rounding dan
memakai durasi paket apa adanya. Kalau sisa waktu dikembalikan tunai, Prepaid
berubah jadi deposit dan kasir harus memegang uang kembalian — beban operasional
yang tidak diminta.

**Yang mengikat di backend:**
- Rental Prepaid di checkout = `package_price`, tidak pernah dihitung ulang dari
  durasi aktual. Hanya Postpaid yang memakai rounding DEC-009.
- Penyimpanan sisa waktu member butuh tabel saldo tersendiri — **belum dibuat**,
  menyusul bersama endpoint checkout.

**Belum diputuskan → OD-022** (tidak memblokir butir 1–5): biaya mendaftar member,
siapa yang boleh mendaftarkan di kasir (bentrok dengan OD-014 yang menahan
`customer.create` dari operator), masa berlaku saldo, dan apakah saldo bisa
diuangkan. Semuanya soal uang — jangan diputuskan di kode.

---

## DEC-025 — Sisa waktu member saat pindah tipe konsol dikonversi senilai rupiah
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-020 · **Melengkapi:** DEC-021, DEC-024

Diputuskan user: sisa waktu **langsung jadi waktu di sesi baru**, dikonversi
berdasarkan nilai rupiahnya, bukan jumlah menitnya.

```
nilai_sisa  = sisa_menit ÷ 60 × hourly_rate_konsol_lama
menit_baru  = floor(nilai_sisa ÷ hourly_rate_konsol_baru × 60)
```

Contoh: sisa 30 menit di PS4 (10.000/jam) = 5.000 → di PS5 (15.000/jam) jadi
**20 menit**. Tidak ada saldo mengendap; semuanya habis dipakai di sesi baru.

**Alasan dikonversi senilai rupiah, bukan menit apa adanya:** DEC-019 membuat
tarif berbeda per tipe konsol. Memindahkan 30 menit PS4 jadi 30 menit PS5 berarti
rental memberi 2.500 gratis setiap kali customer pindah ke konsol lebih mahal.

**Tetap berlaku DEC-021:** pindah tipe konsol **bukan swap**. Sesi lama di-checkout,
sesi baru dibuat dengan paket baru. Konversi ini terjadi di pembuatan sesi baru,
bukan di endpoint swap.

**Hanya untuk member** (DEC-024). Non-member yang pindah tipe konsol → sisa hangus.

---

## DEC-026 — Saldo member: buku besar rupiah, dipakai untuk tagihan apa pun
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Melengkapi:** DEC-024, DEC-025 · **Menjawab sebagian:** OD-022

Diputuskan user: *"orang yang ingin menjadi member dengan sisa waktu berapapun
akan disimpan di akunnya. Lalu nanti bisa dipakai dan digabungkan dengan
tambahan biling lainnya."*

Tiga hal yang dikunci oleh kalimat itu:

| | |
|---|---|
| **Berapapun** | Tidak ada minimum. Sisa 3 menit tetap disimpan — tidak dibulatkan ke blok 30 menit |
| **Di akunnya** | Saldo melekat pada customer, bukan pada sesi. Bertahan lintas kunjungan |
| **Digabungkan dengan tagihan lain** | Saldo mengurangi **seluruh** Open Tab — rental, F&B, extend, adjustment — bukan hanya rental |

**Disimpan dalam rupiah, bukan menit.** DEC-019 membuat tarif berbeda per tipe
konsol, jadi "30 menit" tidak punya nilai tetap. Menyimpan menit berarti saldo
yang diperoleh di PS4 tiba-tiba lebih berharga saat dipakai di PS5. Konversi ke
menit terjadi saat dipakai, memakai tarif konsol yang sedang dipakai (DEC-025).

```
nilai_disimpan = floor(sisa_menit × tarif_per_jam ÷ 60)
```

Dibulatkan ke **bawah** supaya saldo tidak pernah melebihi nilai yang benar-benar
tersisa.

**Disimpan sebagai buku besar (`customer_credits`), bukan satu kolom saldo.**
PRD §24 mewajibkan jejak audit untuk semua yang menyangkut uang. Satu kolom
saldo hanya menyimpan hasil akhir; kalau angkanya dipertanyakan customer, tidak
ada yang bisa dijelaskan. Dengan ledger, setiap penambahan dan pemakaian punya
barisnya sendiri beserta sesi asalnya. Saldo berjalan = `SUM(amount)`.

**Yang mengikat di backend:**
- `POST /sessions/{id}/checkout` menerima `use_credit` (boolean, default `false`).
  Default-nya sengaja `false`: memakai saldo harus keputusan sadar operator di
  depan customer, bukan perilaku diam-diam yang baru ketahuan saat saldonya habis.
- Saldo yang dipakai muncul sebagai item `DISCOUNT` bernama "Saldo member"
  supaya terbaca di struk.
- Hanya membership **aktif** yang berhak memperoleh saldo (DEC-024). Membership
  yang dinonaktifkan kehilangan hak menambah, tapi saldo yang sudah terkumpul
  tidak dihapus.

**Masih belum diputuskan (OD-022 menyempit):** biaya mendaftar member, siapa yang
boleh mendaftarkan di kasir (bentrok OD-014), masa berlaku saldo, dan apakah
saldo bisa diuangkan. Tiga yang terakhir belum memblokir — tanpa keputusan, saldo
**tidak kedaluwarsa** dan **tidak bisa dicairkan**. Keduanya pilihan paling aman
untuk dibatalkan belakangan.

---

## DEC-027 — Operator boleh mendaftarkan member di kasir
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-014 · **Membuka:** DEC-024

Diputuskan user: **"operator atau kasir boleh mendaftarkan member baru."**

Ini membuka jalan buntu yang ditemukan saat implementasi: DEC-024 mengharuskan
operator menawarkan membership saat checkout supaya sisa waktu customer bisa
disimpan, tapi `Permission::CUSTOMER_CREATE` hanya dipegang admin dan owner.
Operator menawarkan, lalu tidak punya tombolnya.

**Yang mengikat di backend:**
- `Permission::CUSTOMER_CREATE` masuk ke daftar permission **operator**.
- `POST /customers` dan pendaftaran membership boleh dipanggil operator.
- Pendaftaran tetap masuk `audit_logs` dengan aktor — PRD §24. Operator boleh,
  tapi tidak boleh tidak terlacak.

PRD §6 memberi akses `customer` hanya kepada Admin/Owner. Keputusan ini
**override** bagian itu, dengan alasan yang sama seperti DEC-020 memisahkan
owner dari admin: aturan di PRD ditulis sebelum alur kasir nyata diketahui.

---

## DEC-028 — Diskon hanya boleh diberikan owner
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-006 (bagian diskon) · **Melengkapi:** DEC-020

Diputuskan user: **"untuk diskon sejauh ini hanya owner."**

Konsisten dengan DEC-020 — yang menyentuh harga hanya owner. Diskon adalah
pengurangan harga setelah transaksi berjalan, jadi perlakuannya sama.

**Yang mengikat di backend:**
- Permission baru `discount.manage`, **hanya owner**. Operator dan admin tidak.
- Item `DISCOUNT` hanya boleh lahir dari dua jalur: endpoint diskon milik owner,
  dan pemakaian saldo member (DEC-026) yang bukan diskon sesungguhnya melainkan
  uang customer sendiri.
- Setiap diskon wajib masuk `audit_logs` dengan nilai sebelum/sesudah.

**Belum diputuskan:** `ADJUSTMENT` (koreksi tagihan selain diskon, mis. kompensasi
TV rusak) belum diatur siapa yang boleh. Sekarang hanya lahir dari sistem
(overstay DEC-023), belum ada endpoint manual. Tetap di OD-006.

---

## DEC-029 — Biaya mendaftar member Rp 10.000 (sementara)
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED (sementara) · **Melengkapi:** OD-022, DEC-024

Diputuskan user: **"untuk sementara biaya jadi member 10 ribu."**

Ditandai **sementara** karena user menyebutnya begitu, dan karena angkanya
berinteraksi dengan DEC-026: customer dengan sisa waktu 20 menit (senilai 6.666)
membayar 10.000 untuk menyimpannya. Untuk satu kali kunjungan itu merugikan;
masuk akal hanya kalau membership punya manfaat lain. Itu urusan bisnis, bukan
kode — tapi operator perlu tahu supaya tidak menawarkannya sebagai "biar sisa
waktunya tidak hangus" kepada customer yang tidak akan kembali.

**Yang mengikat di backend:**
- Nilainya di `config/billing.php` (`membership_fee`), bukan dipatri di kode.
  Owner mengubah tarif dari aplikasi (DEC-019/020); sampai layarnya ada, satu
  tempat di config lebih mudah diubah daripada tersebar.
- Kalau pendaftaran dilakukan saat sesi berjalan, biayanya masuk Open Tab sesi
  itu sebagai item `ADJUSTMENT` bernama "Biaya daftar member", dibayar di
  checkout bersama tagihan lain.

---

## DEC-030 — Warning di TV: overlay kecil di kanan atas
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-004 · **Membuka:** TAHAP 2

Diputuskan user: **"overlay di kanan atas."**

Ini mencabut salah satu dari dua penghalang Tahap 2 (sisanya OD-005, fakta TV).

**Yang mengikat di Kotlin TV Agent (tim rekan):**
- Peringatan 10/5/1 menit tampil sebagai **overlay di pojok kanan atas**, bukan
  layar penuh dan bukan dialog yang menutupi permainan.
- Dihitung client dari `end_at` + server-time offset. **Tidak ada event warning**
  dari server (REALTIME.md §4) — kalau dikirim lewat WebSocket, warning justru
  hilang saat koneksi putus, yaitu skenario yang paling harus selamat.
- Sejak DEC-023 `EXPIRED` bukan penghenti: setelah lewat `end_at`, overlay
  berganti menampilkan waktu berjalan maju (overtime), bukan layar mati.

**Belum diputuskan:** apakah overlay berbunyi, dan apakah customer bisa
menutupnya. Tidak memblokir — default: tanpa suara, tidak bisa ditutup.

---

## DEC-031 — Struk: di layar, bisa dicetak, dan bisa dikirim ke WA member
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-010

Diputuskan user: **"bisa dicetak atau di layar, lalu bisa dikirimkan ke customer
lewat WA kalau jadi member."**

**Yang mengikat:**
- Struk **selalu** tampil di layar tablet setelah checkout. Mencetak jadi
  opsional, jadi printer bukan prasyarat untuk mulai beroperasi.
- Pengiriman WA hanya untuk **member**, karena hanya member yang nomor
  teleponnya tersimpan (`customers.phone`). Walk-in tidak punya nomor.
- Data struk sudah lengkap di response checkout (`receipt`) — nomor, dua durasi,
  baris, totals, payments, operator. Tidak ada field baru yang dibutuhkan.

**Belum diputuskan, dan ini bukan hal kecil:** cara mengirim WA-nya. Membuka
`wa.me` dari tablet (gratis, operator menekan kirim sendiri) berbeda jauh dari
WhatsApp Business API (berbayar, otomatis, butuh verifikasi bisnis). Yang pertama
bisa dikerjakan Flutter tanpa backend sama sekali. Ditambahkan sebagai **OD-023**.

---

## DEC-032 — Postpaid: extend hanya menggeser jam, tidak menambah tagihan
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-024 · **Melengkapi:** DEC-009, PRD §12

Diputuskan user: **"Pakai Pilihan 1."**

Pada Postpaid, tagihan rental dihitung dari **waktu yang benar-benar dipakai**
(DEC-009). Tombol extend di tengah permainan hanya **menggeser jam di layar**
supaya timer dan TV tidak menyatakan habis — extend **tidak** menambah baris
tagihan sendiri di atas waktu terpakai.

**Contoh:** tarif 20.000/jam. Paket 1 jam, extend 30 menit, main 90 menit.

```
Pilihan 1 (dipilih) : 90 menit x 20.000/jam                = 30.000
Pilihan 2 (ditolak) : 90 menit (30.000) + baris extend     = 40.000
```

Pilihan 2 ditolak karena menagih 30 menit yang sama dua kali — sekali lewat
hitungan waktu terpakai, sekali lagi lewat baris extend.

**Yang mengikat di backend:**
- `CheckoutBilling` mengurangi menit extend dari menit rental pada Postpaid,
  sehingga totalnya tetap `tarif x durasi aktual`.
- Prepaid **tidak** terpengaruh: di sana harga paket dibekukan di depan, jadi
  extend memang pembelian tambahan yang sah.

Sudah berjalan sejak 8 Okt sebagai asumsi; keputusan ini hanya mengubah
statusnya dari tebakan jadi aturan. Tidak ada kode yang berubah.

---

## DEC-033 — Waktu habis berarti berhenti: TV mati, tidak ada kelebihan waktu, tidak ada grace extend
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **MENCABUT:** DEC-023 (seluruhnya), DEC-007 (bagian grace 10 menit)

Diputuskan user: **"Kalau jamnya sudah selesai ya TV-nya mati atau mode standby
atau selesai. Tidak ada toleransi — kalau dia bayar 1 jam bisa lebih mainnya,
tidak bisa."**

Ditanyakan ulang karena ini **kebalikan** dari DEC-023 yang dipilih user sendiri
pagi harinya. User menegaskan jawaban yang baru, dan menambahkan bahwa extend
setelah waktu habis juga tidak boleh: **"habis ya habis."**

### Aturan yang berlaku sekarang

| | |
|---|---|
| `now > end_at` | Status `EXPIRED`. **TV mati / standby.** Customer tidak bisa melanjutkan |
| Kelebihan waktu | **Tidak ada.** Tidak ada penagihan apa pun di luar hak waktu |
| Extend | Hanya **sebelum** waktu habis (`now ≤ end_at`). Setelah itu ditolak |
| Mau lanjut? | **Sesi baru dengan paket baru.** Bukan extend, bukan perpanjangan |
| Prepaid | Tagihan = harga paket + extend yang sudah dibeli. Titik |
| Postpaid | Tagihan = durasi aktual dibulatkan DEC-009 (tidak berubah, lihat DEC-032) |

### Apa yang dicabut, dan kenapa itu perlu ditulis

**DEC-023 dicabut seluruhnya.** Seluruh jalur penagihan kelebihan waktu
(`OverstayPolicy`, item `ADJUSTMENT` "Kelebihan waktu", toleransi 5 menit)
dihapus dari kode. Bersamanya ikut hilang **OD-021**, yang menanyakan toleransi
pembulatan overstay — pertanyaan itu tidak punya objek lagi.

**DEC-007 kehilangan bagian grace-nya.** Rumus harga extend
(`ceil(tarif_per_jam ÷ 2 × (menit ÷ 30))`), kelipatan 30 menit, dan aturan
`end_at_baru = end_at_lama + durasi` **tetap berlaku**. Yang dicabut hanya izin
extend sampai 10 menit setelah `end_at`.

`extend_deadline_at` di `API.md` §7 **tidak dihapus** supaya client lama tidak
patah, tapi nilainya sekarang sama persis dengan `end_at`.

### Biaya keputusan ini — jujur dicatat

Instruksi ke Kotlin TV Agent **berbalik dua kali dalam satu hari**:

| | Isi instruksi |
|---|---|
| CHANGELOG DRAFT 6 (pagi) | TV **tidak boleh** mengunci atau memblank saat `end_at` lewat |
| CHANGELOG DRAFT 9 (sore) | TV **harus** mati/standby saat `end_at` lewat |

Kalau rekan yang memegang Kotlin sudah mengerjakan yang pertama, pekerjaan itu
terbuang. Ini bukan alasan untuk tidak mengubah — keputusan bisnis boleh
berubah, dan lebih murah berubah sekarang daripada setelah dipakai di lokasi.
Dicatat supaya jelas bahwa yang terbuang itu akibat perubahan keputusan, bukan
kesalahan implementasi.

### Yang jadi lebih sederhana

Mesin billing kehilangan satu cabang penuh. `EXPIRED` kembali punya satu arti
tunggal — waktu habis, berhenti — dan tidak perlu lagi dijelaskan sebagai
"penanda, bukan penghenti" di setiap tempat.

### Yang belum diputuskan

Apakah "TV mati" berarti layar benar-benar padam, masuk standby, atau menampilkan
layar "waktu habis, silakan ke kasir". Itu urusan tampilan Tahap 2 dan tidak
menyentuh backend. Digabungkan ke **OD-004** yang sudah mengatur overlay warning.

---

## DEC-034 — Postpaid tidak punya batas waktu
**Tanggal:** 8 Okt 2026 · **Status:** APPROVED · **Override:** `API.md` §7 (`POSTPAID → end_at = now + package.duration_minutes`) · **Melengkapi:** DEC-033

Diputuskan user: Postpaid = **"main dulu berapapun, lalu kalau mau bayar baru
TV-nya mati."** Tanpa batas waktu. TV baru berhenti saat customer sendiri
menyatakan selesai dan operator menutup sesinya.

Ditemukan saat user bertanya apakah perilakunya sudah terpasang. Ternyata
belum: kontrak menulis Postpaid mendapat `end_at = now + durasi paket`, jadi
Postpaid ikut dipotong persis seperti Prepaid dan bedanya cuma kapan membayar.
Kalimat itu ditulis sebelum maksud Postpaid dijelaskan — salah tangkap dari
awal, bukan keputusan yang pernah diambil.

### Yang berubah

| | Prepaid | Postpaid |
|---|---|---|
| `end_at` | `started_at + durasi paket` | **`null`** — tidak ada batas |
| Peringatan 10/5/1 menit | ada | **tidak ada** — tidak ada yang habis |
| TV mati sendiri | ya, saat waktu habis (DEC-033) | **tidak** — menyala sampai operator menutup sesi |
| Timer di TV | menghitung **mundur** | menghitung **maju** |
| Extend | boleh sebelum habis | **tidak berlaku** — tidak ada yang bisa diperpanjang |
| Tagihan rental | harga paket, dibekukan di depan | durasi aktual, dibulatkan DEC-009 |

Paket pada Postpaid hanya menentukan **tarif per jam**, bukan durasi. Customer
tetap memilih paket saat start karena tarif berbeda per tipe konsol (DEC-019).

### Tagihan berjalan harus benar sejak menit pertama

Konsekuensi yang tidak boleh dilewatkan: rental Postpaid **baru pasti saat sesi
ditutup**. Kalau baris rental dibuat di awal dengan harga paket, operator akan
melihat tagihan 25.000 untuk customer yang baru main 5 menit — dan menagihkannya.

Karena itu baris `RENTAL` Postpaid **tidak dibuat saat start**; ia lahir saat
checkout dengan angka final. Selama sesi berjalan, `totals.rental` dihitung
langsung dari waktu yang sudah terpakai, memakai rumus yang sama persis dengan
checkout (`CheckoutBilling`) supaya tidak ada dua cara menghitung yang bisa
berbeda. Minimum tetap 30 menit (DEC-009), jadi di menit pertama pun angkanya
sudah masuk akal.

### Risiko yang jadi lebih besar

Tanpa batas waktu, tidak ada rem otomatis sama sekali untuk customer yang pergi
tanpa bayar. **OD-002** (mitigasi Postpaid kabur) yang user tunda jadi lebih
mendesak — dulu kerugian terbatas pada durasi paket, sekarang tidak terbatas.

**Yang mengikat untuk Kotlin TV Agent:** sesi dengan `end_at: null` berarti TV
menghitung **maju** dari `started_at`, tanpa peringatan dan tanpa mati sendiri.
TV baru berhenti ketika menerima `session.updated` berstatus `COMPLETED`.

---

## DEC-035 — Struk dikirim lewat tautan `wa.me`, bukan WhatsApp Business API
**Tanggal:** 9 Okt 2026 · **Status:** APPROVED · **Menjawab:** OD-023 · **Melengkapi:** DEC-031

Diputuskan user: **"pakai yang gratis saja."**

Operator menekan tombol di tablet, WhatsApp terbuka dengan pesan sudah terisi,
operator menekan kirim. Tidak ada biaya bulanan, tidak perlu verifikasi bisnis,
dan tidak ada nomor perusahaan yang harus didaftarkan.

**Konsekuensi yang perlu diterima:** pengirimannya **manual**. Tidak ada
pengiriman otomatis, tidak ada bukti terkirim yang tercatat di sistem, dan
operator harus punya WhatsApp di tablet itu. Kalau nanti dibutuhkan pengiriman
otomatis atau jejak terkirim, pindah ke WhatsApp Business API adalah keputusan
baru — bukan perbaikan.

### Pekerjaan backend-nya hampir nol — kecuali satu hal

Tautan `wa.me` dibentuk Flutter dari data yang sudah ada di response checkout
(`receipt`). Server tidak mengirim apa pun dan tidak perlu tahu soal WhatsApp.

Yang tetap perlu server: **bentuk nomornya**. Operator mengetik nomor seperti
yang diucapkan customer — `0812-3456-7890`. Tautan `wa.me` menolak bentuk itu;
ia butuh `6281234567890`. Objek `customer` karena itu membawa field baru
`phone_wa` berisi nomor yang sudah siap pakai, `null` kalau nomornya kosong
atau terlalu pendek untuk masuk akal.

Dikerjakan di server dan bukan di Flutter karena Admin Web (Tahap 3B) akan
butuh aturan yang sama. Satu tempat yang tahu caranya, bukan dua yang bisa
berbeda.

`phone` yang tersimpan **tidak diubah** — tetap seperti yang diketik operator.
Nomor yang sudah "dirapikan" membuat pencarian gagal ketika operator mengetik
ulang persis seperti yang dia ketik dulu.

### Batasnya

Hanya member yang punya nomor telepon (DEC-031), jadi walk-in tidak bisa
dikirimi struk. Itu bukan batasan teknis — memang tidak ada nomornya.

---

## DEC-036 — Tarif asli: PS3 dan PS4
**Tanggal:** 10 Okt 2026 · **Status:** APPROVED (sebagian) · **Override:** data uji seeder 8 Okt

Dari catatan user, dikonfirmasi lewat tanya-jawab 10 Okt.

| Tipe | Per jam | 3 jam + 1 jam gratis |
|---|---|---|
| **PS4** | 10.000 | 35.000 (240 menit) |
| **PS3** | 8.000 | 30.000 (240 menit) |

Catatan asli menulis "paketan 3 jam : 25k (ps3)" di bawah judul PS4 —
dikonfirmasi user sebagai **salah ketik**, yang benar PS4.

Biaya member 10.000 di catatan **cocok** dengan DEC-029 yang sudah terpasang.

### Konsekuensi yang sudah diketahui, bukan bug

Paket "3 jam gratis 1 jam" disimpan sebagai paket **240 menit**, karena itu
durasi yang benar-benar didapat customer. Akibatnya tarif per jam paket itu
**di bawah** tarif normal:

```
PS3  30.000 / 4 jam = 7.500/jam   (normal 8.000)
PS4  35.000 / 4 jam = 8.750/jam   (normal 10.000)
```

Harga extend dihitung dari tarif per jam paket (DEC-007), jadi **extend di
paket promo lebih murah daripada extend biasa**. Itu akibat wajar dari cara
paket promo bekerja, bukan kesalahan hitung. Ada unit test khusus yang
mengunci angkanya supaya kalau suatu hari terasa janggal di laporan, jelas
bahwa ini sudah diketahui sejak awal.

### Yang BELUM masuk, dan kenapa

| Dari catatan | Kenapa belum |
|---|---|
| Paket 3 jam PS3 20.000 / PS4 25.000 | User menegaskan ini **harga jam sepi**. Harga berdasarkan waktu belum ada → **OD-025** |
| Paket "free 2 minuman" PS3 40.000 / PS4 50.000 | Harga paket (bukan per jam) sudah dipastikan, tapi **durasinya belum diketahui**, dan sistem belum bisa membundel F&B → **DEC-037** + **OD-026** |

### Yang masih asumsi

Pembagian station per tipe — sekarang ST01–ST03 PS4, ST04–ST06 PS3. Catatan
user tidak menyebut berapa unit masing-masing. Ditandai di berkas seeder.

---

## DEC-037 — Paket berisi F&B: jatahnya diketahui sistem, bukan ditandai operator
**Tanggal:** 10 Okt 2026 · **Status:** APPROVED · **Belum dibuat** · **Melengkapi:** DEC-036

Diputuskan user: paket yang sudah termasuk minuman ditangani **otomatis** —
paket menyimpan daftar F&B yang sudah termasuk, dua minuman pertama tidak
ditagih, yang ketiga bayar.

Dua pilihan lain ditolak, dan alasannya perlu diingat:

- **Operator menandai "gratis" sendiri** — cepat dibuat, tapi bergantung pada
  kejujuran dan ketelitian operator. Itu celah kebocoran kas yang persis sama
  jenisnya dengan diskon tanpa kendali (DEC-028).
- **Di luar sistem** — stok F&B jadi tidak akurat dan laporan HPP ikut salah,
  padahal HPP sudah disiapkan kolomnya sejak awal.

**Yang dibutuhkan saat dibuat:** tabel penghubung paket ↔ produk F&B beserta
jumlah jatahnya, dan logika di `FnbService` yang menghitung berapa yang sudah
dipakai sebelum menagih. Jatah yang tidak terpakai **hangus** — belum
diputuskan sebaliknya.

**Belum dikerjakan.** Tidak memblokir Tahap 0; dibutuhkan sebelum paket
"free 2 minuman" bisa dijual lewat aplikasi.

---

## DEC-038 — Kode pendaftaran TV tinggal di station, bukan tabel tersendiri
**Tanggal:** 10 Okt 2026 · **Status:** APPROVED (keputusan teknis) · **Melengkapi:** `API.md` §9, PRD §10

Kontrak menyebut `POST /devices/register` "butuh kode pendaftaran yang dibuat
Admin", tapi tidak menetapkan di mana kode itu tinggal. Ditaruh di kolom
`stations.enrollment_code`.

**Alasannya:** kode itulah yang menentukan TV ini milik station yang mana —
response register mengembalikan `station: { code }`, jadi pemetaannya memang
berasal dari kodenya.

**Alternatif yang ditolak:** tabel `device_enrollments` tersendiri, yang
memungkinkan kode sekali pakai dan kedaluwarsa. Lebih aman, tapi selama Tahap 2
teknisi akan mendaftarkan ulang TV berkali-kali saat uji coba — dan kode sekali
pakai tanpa UI Admin (Tahap 3B) akan buntu setelah percobaan pertama.

**Yang mengikat di backend:**
- Kode dibuat seeder, enam karakter, tanpa huruf ambigu (`0/O`, `1/I/L`) karena
  teknisi membacakannya ke layar TV lewat remote.
- Seeder hanya membuat kode kalau **belum ada**. Kalau ikut di-update setiap
  seed, TV yang sudah terdaftar kehilangan acuannya.
- Mendaftarkan ulang TV yang **sama** boleh (token baru, yang lama mati).
  Station yang sudah dipegang TV **lain** ditolak `409 STATION_HAS_DEVICE`.

**Konsekuensi yang perlu diterima → OD-027.** Kode ini **berumur panjang** dan
tidak kedaluwarsa. Siapa pun yang melihatnya dan berada di WiFi yang sama bisa
mendaftarkan TV ke station itu — tapi hanya kalau station itu belum dipegang TV
lain, dan token yang didapat cuma bisa heartbeat serta membaca state station
tersebut. Risikonya kecil di jaringan lokal; perlu ditinjau ulang saat pindah
VPS (Tahap 3A).

---

## DEC-039 — `display.mode: LOCKED` akhirnya dipakai
**Tanggal:** 10 Okt 2026 · **Status:** APPROVED · **Menutup:** catatan "LOCKED belum dipakai" di `API.md` §9 · **Turunan:** DEC-030, DEC-033

Kontrak menandai `LOCKED` sebagai "belum dipakai di v1, menunggu OD-001 &
OD-004". Keduanya sudah diputuskan — DEC-033 (waktu habis berarti berhenti, TV
mati/standby) dan DEC-030 (warning overlay) — jadi penahannya sudah hilang.

| Keadaan sesi | `display.mode` |
|---|---|
| tidak ada sesi, atau `PENDING_PAYMENT` | `IDLE` |
| `ACTIVE` / `WARNING` | `TIMER` |
| `EXPIRED` / `CHECKOUT` | `LOCKED` |

`LOCKED` berarti **station ini tidak boleh dimainkan**. Server berhenti di
situ: bentuk visualnya — padam, standby, atau layar "waktu habis, silakan ke
kasir" — adalah sisa OD-004 dan urusan Tahap 2.

Dipisahkan dari `IDLE` dengan sengaja. Keduanya sama-sama "tidak bisa main",
tapi artinya berbeda bagi customer yang duduk di depannya: `IDLE` berarti belum
ada yang menyewa, `LOCKED` berarti waktunya sudah habis dan dia perlu ke kasir.

---

## DEC-040 — Perubahan master data disiarkan; harga sesi berjalan tetap beku
**Tanggal:** 10 Okt 2026 · **Status:** APPROVED · **Melengkapi:** DEC-019, DEC-020 · **Menambah:** event ke-9 di luar PRD §23

Diminta user: *"pokoknya semua backend bisa disinkronkan kapan saja kalau
update... biar ketika saya update harga atau apapun itu, yang lain ikut
ter-update."*

Dua hal yang ternyata belum ada, keduanya dibangun:

1. **Cara mengubah harga lewat API.** `Permission::PRICING_MANAGE` sudah ada
   sejak DEC-020 tapi tidak dipakai endpoint mana pun — harga hanya bisa
   diubah lewat seeder atau SQL.
2. **Cara memberi tahu client.** Tanpa ini, owner yang menaikkan harga di satu
   tablet tidak punya cara memberi tahu tablet lain; layar Start Session akan
   terus menampilkan harga lama sampai ditutup dan dibuka kembali.

### Endpoint baru

| Endpoint | Siapa |
|---|---|
| `POST /packages` · `PATCH /packages/{id}` | **owner saja** (DEC-020) |
| `PATCH /fnb/products/{id}` | `fnb.manage`, tapi field **`price` butuh owner** |

Menu dipisah per field karena "Mie Goreng habis" adalah kejadian harian. Kalau
seluruh endpoint dikunci untuk owner, operator menunggu owner hanya untuk
mematikan satu menu — dan di lapangan itu berarti menu habis tetap muncul di
tablet sampai ada yang mengangkat telepon.

### Event `master.updated`

Event **kesembilan**, di luar delapan event PRD §23. Hanya ke
`private-operator`: TV tidak pernah menampilkan harga, layarnya cuma timer.

Payload-nya **ringan** — menyebut apa yang berubah, bukan objeknya:

```json
{ "resource": "package", "action": "updated", "id": "uuid", "server_time": "...Z" }
```

Berbeda dengan `session.updated` yang membawa objek penuh. Alasannya: master
data dibaca sebagai **daftar**. Mengirim satu paket memaksa client
menyisipkannya ke daftar yang sudah dipegang, lalu mengurus sendiri urutan,
penyaringan, serta paket yang baru dibuat atau dinonaktifkan. Memuat ulang
daftarnya jauh lebih sulit salah, dan master data jarang berubah.

### Yang TIDAK berubah, dan ini yang paling penting

**Harga sesi yang sedang berjalan tetap beku.** Saat sesi dibuat, harga paket
dan tarif per jamnya disalin ke baris sesi (`package_price`, `hourly_rate`).
Menaikkan harga di tengah hari **tidak** mengubah tagihan siapa pun yang sudah
bermain — termasuk harga extend-nya, karena rumus DEC-007 memakai tarif yang
dibekukan itu.

Itu disengaja sejak awal: customer sudah disebutkan harganya di depan, dan
harga itu tidak boleh bergerak setelah dia duduk. Ada dua test khusus yang
menjaganya.

Sesi **berikutnya** memakai harga baru — itu memang gunanya mengubah harga.

### Jejak

Setiap perubahan masuk `audit_logs` dengan nilai **sebelum dan sesudah**
(PRD §24). Pertanyaan "kenapa tagihan hari Senin beda dengan hari ini" hanya
bisa dijawab kalau harga lamanya tercatat.

### Yang belum tercakup

Station (nama, status MAINTENANCE) dan tipe konsol belum punya endpoint ubah.
Keduanya bukan harga, jadi perlu keputusan tersendiri soal siapa yang boleh —
**OD-028**.

---

## DEC-041 — Client menemukan server sendiri: ingat alamat terakhir, lalu pindai subnet
**Tanggal:** 10 Okt 2026 · **Status:** APPROVED · **Menutup:** OD-011 Bagian A

User bertanya: *"bisa gak waktu teman saya udah ada apinya lalu ini langsung
bisa otomatis konek?"* Jawabannya saat itu **tidak** — alamat server harus
diketik sekali di setiap tablet dan TV, dan IP laptop dari DHCP bisa berganti
setiap kali menyambung ulang WiFi. Satu pergantian IP memutus seluruh
perangkat sekaligus, biasanya di jam operasional, dan tidak ada gejala yang
menunjuk ke penyebabnya.

**Keputusan:** client mencoba alamat yang diingat dulu; kalau diam, ia
memindai subnet-nya sendiri mencari `GET /api/v1/health` yang menjawab dengan
`app` yang cocok, lalu menyimpan temuannya.

### Urutannya dan alasan tiap langkah

| Langkah | Kenapa begitu |
|---|---|
| 1. Ketuk alamat tersimpan | Satu request, ±600 ms. Memindai setiap kali buka aplikasi berarti menunggu 2–5 detik setiap hari demi masalah yang muncul sebulan sekali |
| 2. Kalau diam, pindai `x.y.z.1`–`.254` | 254 alamat, 32 paralel, timeout 600 ms |
| 3. Cocokkan `app == "cempaka-smart-billing"` | **Ini pengamanannya.** Tanpanya, printer atau router yang kebetulan menjawab di port 8000 akan diterima sebagai server billing |
| 4. Lebih dari satu temuan → manusia memilih | Dua server hidup biasanya laptop cadangan yang lupa dimatikan. Menebak berarti transaksi masuk ke database yang keliru, dan itu baru ketahuan saat laporan tidak cocok |
| 5. Tidak ketemu → **alamat lama dipertahankan** | Server pindah dan server mati tidak bisa dibedakan dari sisi client. Kalau alamatnya dihapus, mematikan laptop sebentar membuat setiap perangkat lupa alamatnya |

### Yang mengikat backend

`HealthController::APP_ID` = `cempaka-smart-billing` adalah **kontrak**.
Mengubah nilainya membuat setiap tablet dan TV berhenti mengenali servernya
sendiri. Nilai itu sudah ditandai "JANGAN diubah" di kodenya.

`/health` juga harus tetap **tanpa auth** — pemindaian terjadi sebelum ada
token apa pun.

### Yang sengaja tidak dipakai

- **mDNS/Bonjour** — lebih rapi secara teori, tapi butuh responder yang tidak
  ada bawaannya di Windows, dan banyak AP murah men-drop multicast.
- **Port 80** — tidak akan dipakai di LAN (Nginx baru muncul di Tahap 3A, di
  VPS, dengan nama domain yang diketik manual), sementara ia justru port yang
  paling sering dijawab router dan printer. Memindainya menggandakan waktu
  sambil menambah kandidat palsu.
- **IPv6** — subnet-nya terlalu besar untuk ditebak satu per satu.

### Catatan terhadap alasan penundaan di OD-011

Dua alasan OD-011 menunda ini masih benar, dan tetap tidak menghalangi:

1. *"Tidak terpakai di Tahap 3A."* Benar — setelah pindah VPS alamatnya domain
   tetap. Tapi Tahap 0–2 dipakai berbulan-bulan sebelum itu, dan kodenya tidak
   mengganggu: alamat domain yang tersimpan akan selalu menjawab di langkah 1,
   jadi pemindaian tidak pernah jalan.
2. *"DHCP reservation menyelesaikan masalah yang sama tanpa kode."* Benar, dan
   tetap dianjurkan. Bedanya reservation butuh akses router di setiap lokasi;
   ini tidak. Keduanya boleh dipakai bersamaan.

### Di mana kodenya

| Bagian | File |
|---|---|
| Flutter | `operator-app/lib/data/api/server_discovery.dart`, `server_connector.dart`, tombol **Cari otomatis** di layar Pengaturan |
| Kotlin | `tv-agent/.../ServerDiscovery.kt`, `ServerConnector.kt`, `ServerAddressStore` di `AgentPorts.kt` |

Aturannya **sengaja identik** di dua client. Dua aturan berbeda untuk hal yang
sama berarti tablet dan TV bisa memilih server yang berbeda di jaringan yang
sama.

---

## DEC-042 — Admin Web dimulai lebih awal; bentuk dari referensi, warna dari merek
**Tanggal:** 11 Okt 2026 · **Status:** APPROVED · **Mengubah urutan:** DEC-001 · **Melengkapi:** DEC-016, DEC-017

User memberi `backend/resources/uireference.html` — dashboard SaaS "Boltshift"
— dan meminta: *"pelajari design systemnya agar nantinya konsisten baik warna
atau shape nya, dan fontnya menggunakan Plus Jakarta Sans."*

### Dua hal yang diputuskan

**1. Admin Web dikerjakan sekarang, bukan di Tahap 3.**

DEC-001 menempatkan Laravel Admin Web di Tahap 3, setelah Flutter dan Kotlin.
Urutan itu digeser atas permintaan user, yang menilai backend-nya sudah
stabil dan ingin melihat tampilannya. Yang dikerjakan sejauh ini hanya
**satu halaman dengan data contoh** — tidak ada endpoint baru, tidak ada
migration, dan tidak ada yang berubah di Tahap 0.

**2. Bentuk dari referensi, warna dari merek yang sudah ada.**

Ditawarkan tiga pilihan; user memilih **teal Amor dengan bentuk referensi**.
Alasannya langsung terasa: owner membuka web dan tablet berdampingan, dan dua
warna merek yang berbeda akan terbaca seperti dua aplikasi.

Ternyata pemetaannya bersih — teal Amor **persis skala `cyan` Tailwind**:
`AppColors.primary #0E7490` = `cyan-700`, `primaryFixedDim #155E75` =
`cyan-800`. Jadi biru referensi bisa diganti satu-per-satu tanpa menebak
warna antara.

### Kenapa web boleh melanggar larangan di UI-UX-SPEC

`UI-UX-SPEC.md` §1 melarang gradasi, shadow pada kartu, ikon di dalam
lingkaran berwarna, dan radius besar seragam. Referensi memakai keempatnya.

Larangan itu **tidak dicabut**. Ia lahir dari tablet 10 inci yang penuh kartu
station, tempat setiap hiasan mengambil ruang dari informasi, dipakai operator
delapan jam sehari. Admin Web dibuka di layar lebar, beberapa menit sekali,
oleh satu orang yang mencari angka — di sana satu kartu sorot justru memberi
halaman titik masuk.

Web karena itu punya spec sendiri: `docs/UI-UX-SPEC-WEB.md`. **Tablet dan TV
tidak berubah sama sekali**, dan `theme_discipline_test.dart` tetap berlaku
penuh di sana.

### Yang tetap sama di ketiga permukaan

| Aturan | Kenapa tidak boleh berbeda |
|---|---|
| Makna warna status | Operator yang belajar "hijau = bermain" di tablet tidak boleh menemukan arti lain di web |
| `color-not-only` | Status selalu warna + ikon/titik + teks |
| Teks kecil ≥ 4,5:1 | |
| Angka bertabulasi untuk uang | Kolom nominal tidak boleh bergoyang antar baris |
| Font di-self-host | Jaringan lokal bisa tanpa internet (DEC-002) |

### Satu penyimpangan yang dicatat

`ink-faint #8e9caa` — nada label redup referensi — hanya **2,8:1**, di bawah
AA. Dipertahankan **hanya untuk dekorasi** (gridline, tick sumbu). Semua label
yang dibaca manusia memakai `ink-soft #5b6472` (6,0:1). Ini penyimpangan dari
tampilan referensi, dan disengaja: pada 11px, nada aslinya tidak terbaca.

### Yang menegakkannya

`backend/tests/Unit/WebDesignTokensTest.php` — padanan
`theme_discipline_test.dart`. Menolak kelas warna bawaan Tailwind di Blade,
hex mentah, `@fonts` yang hilang, dan **web yang menyimpang warna dari
Flutter** (test itu membaca `tokens.dart` langsung).

### Yang belum ada, dan mengikat langkah berikutnya

**Login web belum ada.** Sanctum yang dipakai tablet adalah token API, bukan
session web. Selama halaman masih memakai `DashboardSampleData` itu aman —
tidak ada data asli yang bocor karena tidak ada yang dibaca. **Begitu query
nyatanya masuk, login wajib lebih dulu.**

---

## DEC-043 — Login Admin Web: guard session, Owner & Admin saja, pemeriksa kredensial dibagi
**Tanggal:** 11 Okt 2026 · **Status:** APPROVED · **Melanjutkan:** DEC-042 · **Melengkapi:** DEC-020

DEC-042 meninggalkan halaman admin **tanpa auth sama sekali**, dan itu hanya
aman selama isinya data contoh. Ini menutupnya.

### Tiga keputusan

**1. Guard `web` (session), bukan Sanctum.**

Sanctum yang dipakai tablet adalah token API: setiap request membawa
`Authorization: Bearer`. Browser tidak melakukan itu — ia membawa cookie.
Keduanya hidup berdampingan; tidak ada yang berubah di sisi tablet.

**2. Admin Web hanya untuk OWNER dan ADMIN.**

Operator memakai tablet. Dashboard ini menampilkan pendapatan seluruh usaha —
angka yang bukan urusannya, dan PRD §6 tidak pernah memberinya akses laporan.
`UserRole::isAdminLevel()` yang sudah ada dipakai apa adanya.

Rolenya diperiksa **sebelum** `Auth::login`, bukan oleh middleware sesudahnya:
sesi yang dibuat lalu ditolak tetap meninggalkan cookie login yang sah, dan
halaman mana pun yang lupa dipasangi middleware akan menerimanya.

**3. Pemeriksa kredensial DIBAGI dengan API.**

`App\Support\Auth\CredentialCheck` sekarang dipakai login tablet maupun web.
Isinya tiga aturan yang mudah terlihat seperti detail yang bisa
disederhanakan saat seseorang menulis login kedua:

| Aturan | Kalau hilang di salah satu salinan |
|---|---|
| `Hash::check` tetap jalan untuk username yang tidak ada, memakai hash dummy | Username salah menjawab jauh lebih cepat daripada password salah — cukup untuk menebak username mana yang terdaftar |
| Pesan sama untuk username salah dan password salah | Separuh pekerjaan penebak password selesai |
| Akun nonaktif ditolak (PRD §6) | Orang yang baru diberhentikan masih bisa masuk |

Audit ikut di dalamnya, bukan di controller, karena PRD §24 mewajibkan login
tercatat **dari permukaan mana pun**.

Yang tetap berbeda hanya bentuk jawabannya: `ApiException` di API, kembali ke
form di web. Karena itu `CredentialCheck` sengaja **tidak melempar** —
masing-masing permukaan menerjemahkan hasilnya sendiri.

### Pembatasan percobaan dibuat terpisah dari API

API memakai `throttle:login` (5/menit/**IP**). Web memakai hitungan sendiri,
5/menit per **username + IP**, karena dua alasan:

- Middleware itu menjawab halaman 429 telanjang. Di form login, pesannya harus
  muncul di tempat yang sama dengan error lain, menyebut sisa waktunya.
- Per IP saja berarti beberapa admin di satu jaringan rental bisa saling
  mengunci.

Blokirnya berlaku pada **kredensialnya**, bukan sekadar menolak yang salah —
password benar pun ikut tertahan selama terblokir. Kalau tidak, pembatasnya
tidak memperlambat penebakan sama sekali. Ada test khusus untuk itu.

### Yang diperiksa ulang setiap request

Session bertahan berhari-hari. Middleware `admin.web` memeriksa role dan
status aktif di **setiap** request, jadi akun yang diturunkan atau
dinonaktifkan di tengah jalan langsung kehilangan akses — bukan menunggu
orangnya kebetulan logout. Keduanya menjawab pertanyaan berbeda: login
menjawab "boleh masuk?", middleware menjawab "masih boleh?".

`EnsureUserIsActive` milik API tidak dipakai di sini: ia melempar
`ApiException`, yang di browser hanya menghasilkan halaman error tanpa
penjelasan.

### Catatan

- `LOGIN_BLOCKED_ROLE` ditambahkan ke `AuditAction`.
- `RedirectIfAuthenticated` diarahkan ke dashboard; bawaannya `/`, yang cuma
  melompat sekali lagi.
- `tests/Feature/ExampleTest.php` dihapus — scaffold Laravel yang menguji
  `GET /` = 200, padahal `/` sekarang mengarah ke `/admin`. Perilaku barunya
  sudah diuji `LoginTest`.
- **Data nyata masih belum masuk.** Dashboard tetap `DashboardSampleData`.
  Sekarang penghalangnya sudah hilang, jadi itu langkah berikutnya.

---

## DEC-044 — Pembagian peran: Laravel mengatur, Flutter melayani
**Tanggal:** 11 Okt 2026 · **Status:** APPROVED · **Mempertegas:** PRD §18/§19, DEC-001 · **Melanjutkan:** DEC-042, DEC-043

User: *"ternyata di laravel ini yang bisa setting semuanya. yang flutter itu
untuk yang kasir hanya melayani customer dan input member baru… untuk stock,
harga, promo, kas, pengeluaran [di Laravel]."*

### Pembagiannya

| | Laravel Admin Web | Flutter Tablet |
|---|---|---|
| **Peran** | mengatur & mengawasi | melayani customer |
| Harga & paket | ✅ sumbernya | melihat saja |
| Stok F&B | ✅ sumbernya | melihat saja |
| Kas, pengeluaran, laporan | ✅ | — |
| Buka/tutup sesi, bayar, extend, swap | — | ✅ |
| Daftar member baru | — | ✅ (DEC-027) |
| Antar pesanan F&B | ✅ bisa | ✅ |

Ini **bukan** perubahan arah dari PRD — §18 memang mendaftar layar operator
dan §19 mendaftar modul admin. Yang ditegaskan di sini: begitu sebuah
pengaturan ada di Laravel, Flutter **tidak** membuat salinannya. Dua tempat
mengubah harga berarti dua tempat yang bisa berbeda.

### Satu aturan yang mengikat setiap aksi ubah di web

**Web memanggil Service yang sama dengan API.** Tidak ada satu pun aturan
bisnis ditulis ulang.

Alasannya bukan kerapian. `MasterDataService::updateFnbProduct()` memeriksa
bahwa hanya owner yang boleh mengubah `price` (DEC-020) dan mencatat nilai
sebelum/sesudah ke audit log (PRD §24). Controller web yang menulis
`$product->update()` sendiri akan melewati keduanya — dan kehilangannya
tidak menimbulkan error apa pun.

Yang berbeda hanya bentuk jawabannya: JSON di API, kembali ke form di web.
`ApiException` **wajib** ditangkap di web — ia hanya dirender JSON untuk
`api/*`, dan dibiarkan lewat ia jadi halaman 500 kosong padahal isinya
kalimat yang justru perlu dibaca.

### ⛔ Izin disalin PERSIS dari `routes/api.php`

Letak penegakannya berbeda per sumber daya, dan itu mudah salah:

| Sumber daya | Gerbangnya |
|---|---|
| **Paket** | `can:pricing.manage` **di route**. Service tidak memeriksa apa pun |
| **Produk F&B** | `can:fnb.manage` di route, lalu **Service** menolak `price` dari non-owner |

Versi pertama route web melewatkan gerbang paket, dan **admin bisa mengubah
seluruh tarif rental**. Ditemukan test, bukan saat dibaca. Dua pintu ke
service yang sama harus dijaga sama ketatnya.

### Realtime: polling, bukan WebSocket

Reverb sudah ada dan menyiarkan sembilan event. Tapi dua kali dalam seminggu
terakhir realtime-nya mati diam-diam — sekali karena `REVERB_HOST` salah,
sekali karena `queue:work` tidak jalan. Keduanya tidak menimbulkan error
yang terlihat.

Halaman admin yang bergantung pada Reverb akan membeku dengan cara yang
sama: menampilkan angka lama sambil terlihat normal. Itu **lebih buruk**
daripada tidak realtime, karena owner mengambil keputusan dari angka yang
dia kira baru.

Polling tidak bisa gagal diam-diam — kalau server mati, penanda waktunya
berhenti maju dan itu terlihat. Dashboard admin tidak butuh reaksi
sub-detik; tablet dan TV butuh, dan di sana Reverb tetap jalur yang benar.

Aturan yang menyertainya: penyegaran **dilewati** kalau ada yang sedang
mengetik atau ada form yang sudah disentuh. Menyegarkan halaman saat
seseorang mengisi kas akhir akan menghapus ketikannya.

### Yang belum bisa, dan kenapa

| Diminta user | Status |
|---|---|
| Stok, harga | ✅ |
| Kas (tutup shift) | ✅ |
| **Pengeluaran** | ✅ **DEC-046** — tabel `cash_expenses`, ikut hitungan laci |
| **Promo** | ❌ belum ada di backend sama sekali |
| Ubah station & tipe konsol | ✅ **DEC-048** — tambah station, ubah nama/kode/tipe/status, tambah tipe konsol |
| HPP produk | ❌ `UpdateFnbProductRequest` belum menerimanya |

---

## DEC-045 — Laravel punya SEMUA akses, termasuk operasi sesi
**Tanggal:** 11 Okt 2026 · **Status:** APPROVED · **Membalik sebagian:** DEC-044

User: *"laravelnya ini anggap saja dia owner dari semua fiturnya jadi dia
harus punya semua akses nya walaupun dia tidak langsung melayani customer."*

DEC-044 menetapkan Laravel **tidak** melakukan operasi sesi — mengatur saja.
Itu dibalik. Admin Web sekarang bisa: mulai sesi, catat pembayaran, extend,
pindah station, pesan F&B, checkout, batalkan sesi, buka & tutup shift.

### Yang TIDAK berubah

| | |
|---|---|
| Siapa boleh masuk | Owner & Admin saja (DEC-043). DEC-045 menambah **fitur**, bukan membuka pintunya |
| Peran sehari-hari | Kasir tetap melayani dari tablet. Web adalah jalur owner, bukan pengganti |
| Aturan bisnis | Tidak ada satu pun yang ditulis ulang |

### ⛔ Konsekuensi yang harus disadari

**Sekarang ada DUA pintu ke operasi yang memegang uang.** Itu aman hanya
karena keduanya memanggil Service yang sama — aturan billing, state machine,
broadcast, dan audit semuanya hidup di sana. Begitu salah satu pintu mulai
menulis aturannya sendiri, keduanya akan berbeda, dan yang berbeda adalah
uang.

Izin di `routes/web.php` **disalin persis** dari `routes/api.php`. Dua pintu
dengan gerbang berbeda sama saja dengan satu pintu tanpa gerbang.

### Yang sengaja berbeda dari API

| | Web | Kenapa |
|---|---|---|
| `Idempotency-Key` | tidak dipakai | Di tablet ia mencegah duplikat saat jaringan putus di tengah kirim. Di browser, form yang dikirim dua kali adalah dua niat berbeda. Pengamannya state machine — sesi COMPLETED menolak checkout kedua |
| Alasan pembatalan | **wajib** | API membolehkannya kosong. Membatalkan sesi dari belakang meja tanpa alasan adalah persis yang perlu dijelaskan saat laporan tidak cocok |
| Split payment | satu pembayaran saja | Split dipakai tablet, tempat customer berdiri membagi tunai dan QRIS. Menambahnya di web berarti merawat dua tempat untuk kasus yang jarang |

### Satu bug yang hanya ketahuan dengan mencoba sungguhan

Penyegaran otomatis **menutup panel aksi dan menghapus isinya** sebelum
sempat dikirim. Penjaganya hanya aktif setelah ada yang diketik — membuka
panel lalu membaca pilihan paketnya sepuluh detik sudah cukup kehilangan.

Sekarang penyegaran juga dilewati selama ada `<details open>` di dalam
`#live`. Test tidak menemukannya, karena test tidak menunggu sepuluh detik.

---
## DEC-046 — Pengeluaran kasir dicatat, dan ikut dalam hitungan laci
**Tanggal:** 12 Okt 2026 · **Status:** APPROVED · **Menutup:** OD-029

User, 11 Okt: *"lalu buat Pengeluaran kasir OD-029."*

### Masalahnya bukan "fiturnya kurang"

Rekonsiliasi laci seharusnya:

```
Kas seharusnya = Modal awal + Tunai masuk − Pengeluaran
```

Suku terakhirnya tidak pernah dibangun. Akibatnya bukan sekadar angka yang
kurang lengkap: kasir yang mengambil Rp 20.000 dari laci untuk beli galon
membuat sistem melaporkan kas **kurang** Rp 20.000 saat tutup shift — dan
selisih itu masuk audit log dengan namanya tertera.

Fitur anti-bocor yang justru jadi sumber tuduhan palsu. Itu yang ditutup di
sini.

### Keputusannya

| Pertanyaan OD-029 | Jawaban |
|---|---|
| Menempel ke apa? | **Shift**, bukan tanggal. Yang dibandingkan dengan uang fisik adalah isi satu laci pada satu shift |
| Siapa boleh mencatat? | **Pemegang shift, atau admin ke atas** — aturan yang sama persis dengan menutup shift |
| Perlu persetujuan owner? | **Tidak.** Persetujuan per belanja akan membuat kasir menunda pencatatan sampai owner sempat membalas, dan pengeluaran yang diingat belakangan selalu lebih kecil dari yang sebenarnya |
| Batas nominal? | **Tidak ada.** Batas hanya memindahkan belanja besar ke luar catatan |
| Keterangan wajib? | **Wajib, minimal 3 huruf.** Pengeluaran tanpa keterangan persis yang tidak bisa dijelaskan saat laporan diperiksa |
| Kategori? | Daftar tertutup 6 pilihan + "Lainnya". Teks bebas membuat "es batu", "Es Batu", dan "esbatu" jadi tiga kelompok di laporan |
| Bisa dihapus? | **Tidak.** Pengeluaran yang bisa dihapus adalah jalan keluar paling mudah dari selisih kas. Salah catat diselesaikan di catatan tutup shift |
| Boleh ke shift yang sudah ditutup? | **Tidak.** Itu mengubah selisih yang sudah ditandatangani orang lain — pintu belakang untuk menutupi selisih setelah ketahuan |

### Satu rumus, bukan dua

`ShiftService::expectedCash()` adalah satu-satunya tempat rumus itu ditulis.
Dipakai `close()`, `ShiftPresenter` (tablet), dan halaman Shift.

Ini bukan soal kerapian. Rumus yang disalin ke layar akan melenceng dari
rumus yang dipakai saat tutup shift, dan kasir yang menyetor uang **sesuai
angka di layar** justru tercatat punya selisih. Selisih itu tidak akan
pernah bisa dijelaskan oleh siapa pun.

Halaman Shift juga menampilkan sukunya satu per satu dengan angkanya
(`Rp 200.000 modal awal + Rp 0 tunai masuk − Rp 67.000 pengeluaran`), supaya
kasir bisa mengulang hitungannya di kertas tanpa memanggil siapa pun.

### Yang masih di luar

HPP dan laba bersih tetap belum tersentuh. Pengeluaran kasir adalah uang
keluar dari **laci**, bukan biaya operasional bulanan (listrik, sewa, gaji).
Menyatukan keduanya akan membuat laporan laba terlihat ada padahal
komponennya belum lengkap.

---
## DEC-047 — Tidak ada F&B tanpa sesi. OD-030 ditutup tanpa dibangun
**Tanggal:** 12 Okt 2026 · **Status:** APPROVED · **Menutup:** OD-030

User, ditanya langsung bagaimana bentuk penjualan F&B walk-in:

> *"tidak bisa beli fnb saja. minimal ya sewa. kecuali dia bersama temannya
> yang sewa tapi dianya yang beli fnb. atau berkelompok ya boleh boleh saja."*

### Keputusannya

**F&B selalu menempel ke sesi rental.** Tidak ada order berdiri sendiri,
tidak ada sesi tanpa station. `POST /sessions/{session}/fnb/orders` yang
sudah ada memang bentuk yang benar — bukan keterbatasan yang perlu ditambal.

Kasus "temannya yang beli" sudah tertangani tanpa kode baru: order menempel
ke **sesi**, bukan ke orang. Siapa pun dalam satu rombongan yang membayar,
pesanannya masuk ke sesi yang menyewa meja itu.

### Kenapa ini dicatat, bukan sekadar dihapus dari daftar

OD-030 ditulis sebagai lubang kas: "pembeli yang cuma beli rokok tidak bisa
dilayani sama sekali — uangnya tidak tercatat di mana pun". Analisis itu
benar secara teknis dan **salah secara bisnis**: di AMOR memang tidak ada
pembeli seperti itu. Warung rokok bukan model usahanya.

Tanpa catatan ini, analisis yang sama akan muncul lagi enam bulan lagi,
lengkap dengan desain tabelnya.

### Yang ikut gugur

- `fnb_orders.session_id` **tetap NOT NULL**. Jangan dilonggarkan.
- Pembayaran tetap punya satu induk: sesi. Tidak ada cabang kedua.
- `shift.summary.fnb` tetap dihitung dari item pada sesi milik shift itu —
  tidak ada sumber F&B lain yang perlu dijumlahkan.

---
## DEC-048 — Station & tipe konsol bisa ditambah dan diubah dari web
**Tanggal:** 12 Okt 2026 · **Status:** APPROVED · **Menutup:** OD-028

User: *"aku mau kamu buat untuk edit di owner ini lebih flexsibel atau bisa
custom sesuai hati. kayak tambah ps. nah ini bisa custome namanya,
tipenya, dll. begitu juga berlaku ke semua halnya."*

### Siapa boleh apa (jawaban OD-028)

Dua tingkat, bukan satu. Permission baru `station.manage` dipegang **admin
ke atas**; yang lebih dalam ditegakkan Service.

| Tindakan | Siapa | Kenapa |
|---|---|---|
| Ubah `status` (Aktif / Perbaikan / Nonaktif) | admin | "PS3 nomor 4 rusak" kejadian harian. Dikunci untuk owner = station rusak tetap ditawarkan ke customer sampai owner sempat membuka laptopnya |
| Ubah `name`, `sort_order` | admin | label, bukan identitas |
| **Buat station baru** | **owner** | station lahir dengan `enrollment_code`; siapa pun yang bisa membuat station bisa membuat kode pendaftaran TV sebanyak yang dia mau |
| **Ubah `code`** | **owner** | kode = alamat channel realtime |
| **Ubah tipe konsol station** | **owner** | tipe = pembawa tarif (DEC-019) |
| **Tipe konsol: buat / ubah / nonaktifkan** | **owner** | membuat tipe berarti membuka tempat untuk daftar harga baru |

Polanya sama dengan menu F&B: `can:` di route, lalu Service memisahkan per
field. Route yang dikunci owner sepenuhnya akan membuat admin menunggu
hanya untuk menandai satu station rusak.

### Tiga kunci yang mencegah kerusakan diam

Ketiganya ada karena akibatnya **tidak menimbulkan error**:

1. **Kode terkunci selama TV terdaftar.** TV berlangganan
   `private-station.{code}` saat boot. Kode yang berubah membuatnya diam
   selamanya — tidak ada error, tidak ada yang tahu sampai seseorang
   menyadari layarnya tidak pernah berganti. → `409 STATION_HAS_DEVICE`.
2. **Tipe terkunci selama ada sesi berjalan.** Tipe menentukan paket mana
   yang sah (DEC-019) dan ke mana sesi boleh dipindahkan (DEC-021).
   Menukarnya saat ada yang bermain membuat sesi berjalan menunjuk tarif
   yang bukan dasar harganya. → `409 STATION_HAS_ACTIVE_SESSION`.
3. **Tipe tidak bisa dinonaktifkan selagi dipakai station aktif.** Kalau
   boleh, station-nya tetap terlihat kosong dan bisa diklik, lalu tidak ada
   satu pun paket yang bisa dipilih. Kasir akan mengira sistemnya rusak.

Yang DIBOLEHKAN, dan sengaja: mengubah `name` station yang TV-nya sudah
terdaftar. Yang berbahaya kodenya, bukan namanya — mengunci keduanya
membuat station yang sudah dipasang TV tidak bisa dirapikan sama sekali.

### Kode station tidak boleh mengandung titik

`private-station.{code}` memakai titik sebagai pemisah segmen. "ST.07"
menghasilkan channel yang tidak pernah bisa dilanggani siapa pun — tanpa
error. Validasinya `^[A-Za-z0-9_-]+$`.

### Tidak ada hapus, hanya nonaktif

Station dipegang setiap sesi yang pernah berjalan di atasnya; tipe dipegang
paket, station, dan sesi. Menghapusnya berarti membuang dasar harga dari
riwayat yang **sudah dibayar** — dan riwayat itu adalah catatan uangnya.

Station yang tidak dipakai lagi: status `DISABLED`, hilang dari kasir,
riwayatnya utuh.

### Kode pendaftaran TV ditampilkan di kartu station

Hanya selama belum ada TV yang memakainya. Sebelum ini kodenya cuma ada di
database — station yang baru dibuat tidak punya cara dipasangkan ke TV sama
sekali. Setelah TV terdaftar kodenya hilang dari layar: tidak ada gunanya
lagi, dan kode pendaftaran yang tertinggal di layar adalah kode yang bisa
dipakai orang lain.

---
## DEC-049 — Data customer bisa diperbaiki, dan jalur web akhirnya ikut tercatat
**Tanggal:** 12 Okt 2026 · **Status:** APPROVED

Bagian dari permintaan yang sama dengan DEC-048: *"ingat buat semua datanya
bisa di edit di halaman laravelnya dan tersimpan nantinya."*

### Yang hilang

Customer hanya bisa **dibuat**, tidak pernah bisa diubah. Nama salah ketik
dan nomor HP yang kurang satu angka permanen — dan keduanya baru ketahuan
saat struk gagal terkirim ke WhatsApp, atau saat orangnya datang lagi dan
tidak ditemukan di pencarian.

### Lubang kedua, yang ditemukan sambil mengerjakannya

`AdminActionController::storeCustomer()` memanggil `Customer::create()`
sendiri. Jalur API mencatat audit setelahnya; **jalur web tidak mencatat
apa pun**. Customer yang ditambahkan dari Admin Web tidak punya jejak siapa
yang menambahkannya, dan itu tidak menimbulkan error — hanya pertanyaan
yang tidak bisa dijawab berbulan-bulan kemudian.

Diperbaiki dengan `CustomerService`: satu pintu, satu jejak. Dua pintu yang
menulis sendiri-sendiri selalu berakhir dengan salah satunya lupa — ini
kejadian keduanya di repo ini.

### Izinnya `customer.create`, bukan permission baru

Orang yang paling mungkin menyadari nama salah ketik adalah operator yang
baru saja mengetiknya, sedetik setelahnya. Permission terpisah berarti dia
harus mencari admin — dan dalam praktiknya salah ketiknya akan dibiarkan,
yang persis keadaan sebelum keputusan ini.

Namanya memang jadi kurang pas (`customer.create` yang juga mengizinkan
update). Mengganti namanya berarti perubahan kontrak di
`data.user.permissions` untuk keuntungan kosmetik.

### Yang TIDAK ikut berubah saat nama diubah

Saldo, membership, dan riwayat sesi. Semuanya menempel ke `customer_id`,
bukan ke nama atau nomornya. Ada test khusus untuk ini — bukan karena
kodenya meragukan, tapi karena pertanyaannya pantas muncul dan tidak boleh
dijawab dengan tebakan.

### Form ubah di atas daftar, bukan di dalam barisnya

Panel di dalam sel tabel akan terjepit selebar kolomnya, dan di bawah 768px
tabel ini berubah jadi kartu bertumpuk (`table-stacked`) — panel mengambang
di dalamnya tidak punya tempat.

Yang dipakai: tombol "Ubah" tiap baris adalah **tautan GET** ke
`?edit=<id>`, dan halaman menampilkan satu form di atas daftar. Tanpa
JavaScript, bekerja sama di setiap lebar, dan tidak ada keadaan buka/tutup
yang bisa macet. Setelah disimpan, redirect tanpa `?edit=` supaya formnya
tertutup sendiri.

---
## DEC-050 — Halaman Laporan, dan HPP yang dibekukan
**Tanggal:** 12 Okt 2026 · **Status:** APPROVED

User: *"halaman laporan kok tidak bisa? buatkan segera."*

Menu "Laporan" memang sengaja diredupkan sejak DEC-042 — modulnya belum
ada. Sekarang ada.

### Isinya (PRD §19 "Reports" & §27)

Uang diterima · rental · F&B dengan modalnya · kas bersih · grafik per
jam/per hari · metode bayar · performa per station · pengeluaran kasir per
kategori · menu terlaris · uang masuk per operator. Periode: hari ini, 7
hari, 30 hari, bulan ini, atau rentang tanggal bebas.

### Satu definisi "pendapatan" untuk seluruh sistem

**Pendapatan = payment berstatus CONFIRMED**, sama persis dengan
`DashboardData` dan `ShiftService::summary()`.

Bukan pilihan gaya. Halaman laporan dengan dasar berbeda akan selalu
selisih dengan dashboard, dan yang dicurigai pertama adalah sistemnya —
bukan definisinya. Ada test yang membandingkan kedua halaman untuk hari
yang sama.

### Bug yang ditemukan karena keduanya dibandingkan

Dashboard melaporkan **Rp 346.000**; Laporan menyebut **Rp 394.000** untuk
hari yang sama. Selisih Rp 48.000.

Penyebabnya `whereBetween`, yang inklusif di **kedua** ujungnya, dipakai di
dua belas tempat di `ReportData`. Transaksi tepat pada tengah malam
terhitung di hari ini **dan** besok. Tidak ada error, tidak ada yang ganjil
di layar mana pun — hanya dua halaman yang tidak sepakat, dan tidak ada
cara tahu mana yang benar.

`BusinessDay::range()` sudah memperingatkan ini di komentarnya sendiri.
Rentang sekarang setengah terbuka: `>= from AND < to`.

### Baris tabel WAJIB menjumlah ke totalnya sendiri

Versi pertama tabel Performa Station memakai "sesi yang berakhir" sementara
angka besar di atasnya memakai "item yang dibuat" — kolom Omzet tidak
menjumlah ke Rental + F&B.

Keduanya sah sebagai definisi, tapi laporan yang baris-barisnya tidak
menjumlah ke totalnya sendiri akan selalu dicurigai rusak. Sekarang satu
dasar, dengan test yang menjaganya.

### HPP dibekukan saat order dibuat

`name` dan `unit_price` sudah dibekukan sejak awal; `unit_hpp` tidak.
Akibatnya: es teh dijual 5.000 dengan modal 1.500 di Januari; Februari
harga gula naik dan HPP diubah jadi 2.500; **laporan laba Januari ikut
berubah sendirinya**, karena ia menghitung ulang dari angka hari ini.

Kolom `fnb_order_items.unit_hpp` nullable, **tidak diisi mundur**: HPP saat
itu memang tidak pernah disimpan, dan mengisinya dengan angka hari ini akan
terlihat seperti data yang benar padahal tebakan. Halaman menyebutkan
berapa porsi yang begitu, karena laba yang dihitung dari sebagian data
bukan laba.

Bukan perubahan kontrak: `unit_hpp` tidak pernah dikirim ke client.

### Grafik: batang CSS, bukan pustaka

Satu halaman tidak sebanding dengan 70 KB JavaScript, dan batang yang
digambar browser tetap tampil saat skrip gagal dimuat (rental ini dipakai
di jaringan lokal — DEC-002).

Rentang satu hari digambar **per jam**, bukan satu batang tunggal: "hari
ini" adalah tampilan yang paling sering dibuka, dan sebaran per jam
menjawab pertanyaan yang memang ditanyakan pemilik rental. Di atas 90 hari
grafiknya tidak digambar sama sekali — 90 batang tidak terbaca di layar
mana pun, dan angkanya tetap benar.

### Izin: `audit.read`, bukan `pricing.manage`

Laporan adalah bacaan. Admin yang mengelola operasi harian tidak bisa
bekerja tanpa melihat angkanya. Operator tetap ditolak: dia memakai tablet,
dan tidak punya alasan melihat omzet sepanjang bulan.

---
## DEC-051 — Server lokasi pemegang kebenaran; pusat menerima satu arah
**Tanggal:** 15 Nov 2026 · **Status:** APPROVED · **Mengubah:** ROADMAP 3A · **Menegaskan:** DEC-002, DEC-004 · **Membuka:** OD-034

User 15 Nov: *"Pusat satu arah saja."*

**Laravel di lokasi adalah satu-satunya source of truth operasional.** Semua
tulisan — sesi, payment, extend, F&B, checkout, shift, saldo member, tarif,
dan seluruh Admin Web (DEC-042…DEC-050) — terjadi di sana, di LAN yang sama
dengan tablet dan TV.

**Server pusat hanya menerima.** Ia tidak pernah menulis apa pun yang kembali
ke lokasi: tidak harga, tidak master data, tidak status sesi. Kalau pusat
tidak terjangkau, yang tertunda hanya pengirimannya — operasional tidak
terpengaruh sama sekali.

**Yang mengirim adalah Laravel lokasi, bukan tablet.** Ini bagian yang paling
mudah salah. Masalah yang dipecahkan adalah **internet**, dan tablet tidak
pernah butuh internet — ia bicara ke LAN. Yang butuh internet hanyalah
pengiriman ke pusat, dan itu terjadi di server. Karena itu **DEC-004 tetap
berlaku**: tidak ada offline write queue di Flutter, dan risiko double payment
(R06) tidak dihidupkan kembali.

```
tablet ──LAN──┐
              ├──► Laravel lokasi ──► MySQL lokasi ──(saat ada internet)──► pusat
TV ────LAN────┘        ▲                                                     │
Admin Web ─────────────┘   tidak pernah menulis balik ◄──────────────────────┘
```

**Alasan:** rental tidak boleh berhenti karena ISP mati. Satu arah dipilih,
bukan replikasi dua arah, karena dua penulis atas data yang sama menghasilkan
dua kebenaran — dan pada `customer_credits` (saldo member) itu berarti uang
terpakai dua kali.

### Yang ikut terjawab sendiri

| Pertanyaan | Jawaban yang mengikut |
|---|---|
| Siapa pemegang saldo member? | **Lokasi.** Pusat tidak pernah mengotorisasi pemakaian, jadi tidak ada double-spend |
| Siapa pemegang harga? | **Lokasi.** Owner mengubah tarif lewat Admin Web yang berjalan di server lokasi |
| Perlakuan konflik? | **Tidak ada konflik yang mungkin** — hanya satu penulis |
| Nomor sesi bentrok antar lokasi? | Tidak mendesak. `S-YYYYMMDD-NNNN` tetap unik **per lokasi**; pusat membedakannya dengan kolom lokasi. Format kode di struk tidak perlu berubah |
| Admin Web ikut pindah ke pusat? | **Tidak.** Ia menulis (DEC-045 memberinya operasi sesi), jadi tempatnya di lokasi. Apakah pusat perlu UI laporan sendiri yang read-only → OD-034 |

### Konsekuensi untuk ROADMAP 3A

Sebelumnya 3A memindahkan **satu-satunya** server ke VPS, yang berarti ISP
mati = rental berhenti. Itu membatalkan DEC-051, jadi 3A ditulis ulang:
**3A-1** menaikkan server **lokasi** ke produksi (LXC, `docs/DEPLOY-LXC.md`),
**3A-2** menambahkan pusat. "Cabut internet, semua tetap jalan" jadi exit
criteria 3A-1, bukan catatan tambahan.

Pengiriman ke pusat wajib **idempotent** dan tahan kirim ulang. Mekanismenya
sudah ada (`idempotency_keys`), tinggal dipakai ke arah keluar.

### Yang TIDAK berubah sekarang

Tidak ada kode yang ditulis untuk ini. Pengiriman ke pusat baru berguna
setelah ada transaksi nyata yang layak dikirim, dan spesifikasi LXC tidak
berubah apa pun jawabannya — container lokasi memang sudah berperan sebagai
server operasional.

---

## DEC-052 — Pembukaan layar TV: idle berlogo, video pembuka, lalu serah terima HDMI
**Tanggal:** 15 Nov 2026 · **Status:** APPROVED · **Membuka:** OD-036 · **Mengubah:** perilaku `DisplayMode.TIMER` di TV

Permintaan user 15 Nov: TV yang menyala tanpa perintah operator menampilkan
**logo rental dan nomor station**; saat operator memulai sesi, diputar
**video pembuka sampai selesai**, lalu layar **menunggu input HDMI**, dan
begitu sinyalnya masuk layar **diserahkan ke konsol**.

### Tahap baru, dipisah dari `DisplayMode`

`StartupPhase`: `NONE → INTRO → AWAITING_HDMI → HANDED_OVER`, searah.

Sengaja **bukan** nilai baru di `DisplayMode`. Enum itu memakai nama kontrak
(`API.md` §9) dan datang dari server; tahap pembukaan hanya diketahui TV.
Menggabungkannya berarti menambah nilai ke enum kontrak untuk sesuatu yang
server tidak tahu — dan nilai itu akan bocor ke payload saat Reverb masuk.

Aturan yang mengikat, semuanya diuji:

| Aturan | Kenapa |
|---|---|
| Video diputar **sekali per sesi** | `session.updated` datang setiap extend dan setiap order F&B. Tanpa ini, customer yang sedang bermain dilempar kembali ke video pembuka karena operator menambahkan sebotol minum |
| Sinyal HDMI saat video berjalan **diabaikan** | Konsol yang menyala duluan tidak boleh memotong video |
| Video gagal/rusak **tetap memajukan tahap** | Customer sudah membayar. Codec yang tidak didukung tidak boleh menahan layar |
| Restart TV di tengah sesi **tidak memutar ulang video** | Tahap dipulihkan langsung ke `HANDED_OVER`; 10 detik logo di tengah permainan adalah gangguan |
| Menunggu bayar tidak memutar video | Sesi belum berjalan |

### Konsekuensi yang diterima: timer tidak terlihat saat bermain

Setelah layar diserahkan, yang tampil adalah konsol — **timer tidak ada di
layar**. Itu yang diminta, dan berbeda dari desain sebelumnya yang selalu
menampilkan hitungan mundur.

Ikutannya: DEC-033 (waktu habis → TV berhenti) menuntut agen **merebut layar
kembali**, padahal sejak Android 10 aplikasi background tidak boleh memulai
Activity. Dipakai jalan yang didokumentasikan untuk itu — notifikasi
`setFullScreenIntent()` pada channel `IMPORTANCE_HIGH`, dicoba bersama
`startActivity()` biasa yang berhasil bila ada Device Owner.

### Yang TIDAK diklaim

PRD §5 dan R01 melarang menjanjikan HDMI switching sebelum diuji di TV
aktual. `HdmiInput` karena itu tidak pernah berpura-pura berhasil: ia
melaporkan apa yang ditemukan, dan **kalau serah terima ditolak sistem,
tahapnya dikembalikan ke `AWAITING_HDMI`** sehingga layar menampilkan
petunjuk menekan SOURCE — bukan layar diam.

Dipakai `TvInputManager`, bukan daftar intent per merek: itu satu-satunya
jalan yang didokumentasikan Android, dan ia juga yang memberi tahu apakah
ada sinyal. Deteksi memakai polling 1 detik, bukan callback, karena
`registerCallback` tidak merata di TV murah.

**Belum diuji di TV aktual.** Yang sudah terbukti di emulator: idle berlogo,
video pembuka, layar menunggu, dan fallback saat tidak ada input HDMI sama
sekali — persis jalur yang akan terjadi kalau TV-nya menolak.

---

## Open Decisions — tambahan hasil analisis

Belum diputuskan. **Jangan diperlakukan sebagai requirement.**

| ID | Pertanyaan | Kenapa penting | Blokir tahap |
|---|---|---|---|
| **OD-037** | **Bagaimana TV memulihkan diri dari pairing yatim?** Kode pairing sekali pakai dan layar berhenti menampilkannya setelah terpasang. Kalau token hilang di sisi operator, TV buntu — hanya bisa dipulihkan dengan menghapus data aplikasi di TV. Pilihan: tampilkan kode kecil di layar idle (melemahkan pairing), atau beri jalur reset lewat remote, atau biarkan begini | Di lab tinggal `pm clear`. Di lokasi, TV menempel di dinding dan tidak ada yang bisa membuka Setelan Android-nya. Sudah terjadi sekali saat uji 15 Nov | Tahap 2 |
| **OD-036** | **Apa yang terjadi kalau TV menolak serah terima HDMI?** DEC-052 menyiapkan fallback "tekan SOURCE di remote", tapi belum diuji di TV di `192.168.0.100`. Kalau ditolak, apakah petunjuk manual cukup, atau timer harus tetap terlihat (artinya serah terima dibatalkan)? Ikut belum terbukti: apakah notifikasi layar penuh benar-benar mengembalikan layar saat waktu habis (DEC-033) | Hanya bisa dijawab dengan APK di TV aktual — ini isi OD-005 yang belum tuntas. Sampai terjawab, jangan janjikan TV mati sendiri saat waktu habis | Tahap 2 |
| **OD-035** | **Plus Jakarta Sans dikembalikan, atau terima font sistem?** Pengambilan font saat build dimatikan 15 Nov karena membuat Admin Web tidak bisa di-build di jaringan yang tidak menjangkau fonts.bunny.net — dan `public/build` di-gitignore, jadi setiap mesin wajib build sendiri. Mengembalikannya = taruh `.woff2` di `resources/fonts/`, commit (OFL), tulis `@font-face` di `app.css` | Sekarang Admin Web memakai `ui-sans-serif, system-ui`. Tata letaknya utuh, tapi bobot 800 pada angka metrik besar akan dipalsukan browser. Murni tampilan — tidak memblokir apa pun | Kapan saja, saat ada jaringan yang bisa mengunduh fontnya |
| **OD-034** | **Apakah pusat perlu UI laporannya sendiri, dan apa yang dikirim ke sana?** DEC-051 menetapkan pusat hanya menerima. Admin Web tetap di lokasi karena ia menulis. Yang belum: (a) pusat cukup database + backup, atau perlu halaman laporan read-only lintas lokasi? (b) yang dikirim transaksi final saja (sesi selesai, payment, shift tutup) atau seluruh perubahan? | Menentukan bentuk 3A-2. Tidak memblokir 3A-1 maupun spesifikasi LXC | Tahap 3A-2 |
| ~~OD-029~~ | ~~Pengeluaran kasir (petty cash) belum ada tabelnya~~ | **DIPUTUSKAN → DEC-046** (tabel `cash_expenses`, menempel ke shift, keterangan wajib, tidak bisa dihapus, ikut `expectedCash()`) | — |
| ~~OD-030~~ | ~~Penjualan F&B tanpa sesi (walk-in)~~ | **DIPUTUSKAN → DEC-047** — tidak ada. F&B selalu menempel ke sesi; teman yang ikut beli masuk ke sesi yang menyewa. Tidak ada yang perlu dibangun | — |
| **OD-033** | **Siapa boleh mengubah HPP?** Untuk sekarang dikunci **owner**, sama seperti harga jual. HPP bukan angka yang dibayar customer, jadi secara teknis ia bisa saja cukup `fnb.manage` — tapi ia menentukan margin di setiap laporan laba | Dipilih yang lebih ketat dulu: melonggarkan nanti jauh lebih murah daripada menarik kembali akses yang terlanjur diberikan. Kalau owner sering tidak ada saat belanja, aturannya perlu dilonggarkan | Saat laporan laba dipakai |
| **OD-032** | **Promo / diskon** — user menyebutnya sebagai hal yang diatur dari Laravel (DEC-044), tapi backend **tidak punya apa pun**: tidak ada tabel promo, tidak ada endpoint diskon. `SessionItemType::DISCOUNT` ada tapi hanya diisi otomatis oleh potongan saldo member. Perlu: bentuk promonya apa (potongan rupiah? persen? paket gratis F&B?), siapa yang boleh memberi, dan apakah berlaku otomatis atau dipilih kasir | Disebut user 11 Okt sebagai kebutuhan, tapi belum pernah dirinci. Tanpa bentuknya, tidak ada yang bisa dibangun | Sebelum promo pertama dijalankan |
| **OD-031** | **Kendali TV manual dari kasir** — lock/unlock darurat, kirim teks ke layar ("pesanan diantar", "sisa 5 menit"), broadcast semua TV, power on/off. Sekarang TV hanya bereaksi **otomatis** pada status sesi; kasir tidak bisa memerintah apa pun | Butuh event/perintah baru di `private-station.{code}` dan dukungan di Kotlin. Power on/off butuh CEC atau relay IoT — keputusan perangkat keras, bukan hanya software. Diprioritaskan user 11 Okt | Tahap 2 |
| ~~OD-001~~ | ~~Overstay: EXPIRED tapi customer masih bermain~~ | **DIPUTUSKAN → DEC-023** (timer jalan terus, kelebihan ditagih di checkout) + **DEC-024** (sisa waktu hangus kecuali member). Perilaku lock/overlay TV saat EXPIRED tetap di OD-004 | — |
| **OD-025** | **Harga berdasarkan waktu** — jam pagi, happy hour, jam malam. User: "nanti ada aplikasi minta... jadi kita custom harganya kalau lagi sepi." Paket 3 jam PS3 20.000 / PS4 25.000 di catatan adalah harga jam sepi, jadi sudah ada contoh nyatanya | Muncul dari DEC-036. Butuh jadwal tarif per tipe konsol, dan keputusan apa yang terjadi kalau sesi melewati pergantian jadwal | Tahap 3B |
| **OD-026** | **Durasi paket "free 2 minuman"** (PS3 40.000, PS4 50.000). Harganya sudah pasti, jamnya belum disebut | Muncul dari DEC-036. Tanpa durasi, paketnya tidak bisa dimasukkan ke sistem sama sekali | Saat paket F&B dibuat |
| **OD-027** | Kode pendaftaran TV **tidak kedaluwarsa dan bisa dipakai berulang** (DEC-038). Perlu sekali pakai + masa berlaku, atau cukup begini? | Risikonya kecil di WiFi lokal: butuh akses jaringan, station harus belum dipegang TV lain, dan tokennya cuma bisa heartbeat. Perlu ditinjau ulang saat pindah VPS | Tahap 3A |
| ~~OD-028~~ | ~~Siapa yang boleh mengubah station dan tipe konsol?~~ | **DIPUTUSKAN → DEC-048** — permission baru `station.manage` (admin ke atas) untuk status/nama; membuat station, mengubah kode & tipe, dan seluruh tipe konsol tetap owner | — |
| **OD-002 🔴** | **Jadi lebih mendesak sejak DEC-034** — Postpaid tidak lagi punya batas waktu, jadi kerugian kalau customer kabur tidak terbatas. Deposit? batas maksimum? catat identitas? — deposit? batas maksimum open tab? catat identitas? | PRD §12 memperbolehkan Postpaid tapi tidak punya mitigasi kerugian. | Tahap 1 |
| ~~OD-003~~ | ~~Extend pricing & extend setelah EXPIRED~~ | **DIPUTUSKAN → DEC-007** | — |
| ~~OD-004~~ | ~~Perilaku warning di TV~~ | **DIPUTUSKAN → DEC-030** (overlay kecil di kanan atas). Bunyi & bisa-ditutup belum, default: tanpa suara, tidak bisa ditutup | — |
| **OD-005** | Model & versi Android TV final; bisa sideload APK? ADB over network aktif? | Menentukan apakah Tahap 2 layak sama sekali (R01). **Cek Sabtu.** | Tahap 2 |
| **OD-006** | Siapa yang boleh membuat item **ADJUSTMENT** manual (koreksi tagihan selain diskon, mis. kompensasi TV rusak)? | Bagian diskon sudah dijawab DEC-028 (hanya owner). ADJUSTMENT manual belum ada endpointnya — sekarang hanya lahir dari sistem (overstay DEC-023) | Tahap 3B |
| ~~OD-007~~ | ~~Satu session bisa beberapa customer?~~ | **DIPUTUSKAN → DEC-008** | — |
| ~~OD-008~~ | ~~Rounding durasi~~ | **DIPUTUSKAN → DEC-009** | — |
| **OD-009** | Formula profit/margin & target achievement | PRD §35 TBD. Belum blokir karena reporting di Tahap 3B. | Tahap 3B |
| ~~OD-010~~ | ~~Struk dicetak atau di layar~~ | **DIPUTUSKAN → DEC-031** (layar + cetak opsional + kirim WA untuk member). Cara kirim WA-nya jadi OD-023 | — |
| ~~**OD-011**~~ | Apakah Flutter perlu **penemuan IP server otomatis** (scan subnet), atau cukup DHCP reservation? | ✅ **DIPUTUSKAN 10 Okt 2026 — lihat DEC-041.** Scan subnet dikerjakan, di Flutter dan Kotlin. Bagian B (deteksi TV) tetap lewat heartbeat, tidak berubah. | — |
| ~~OD-015~~ | ~~Tarif berbeda per tipe konsol?~~ | **DIPUTUSKAN → DEC-019** (ya, diatur dari aplikasi kasir) | — |
| ~~OD-017~~ | ~~Siapa yang boleh mengubah tarif dari aplikasi kasir?~~ | **DIPUTUSKAN → DEC-020** (hanya owner) | — |
| ~~OD-018~~ | ~~Swap ke tipe konsol berbeda?~~ | **DIPUTUSKAN → DEC-021** (tidak boleh) | — |
| ~~OD-020~~ | ~~Sisa waktu saat pindah tipe konsol~~ | **DIPUTUSKAN → DEC-025** (dikonversi senilai rupiah ke menit di tarif konsol baru, member saja) | — |
| ~~OD-021~~ | ~~Toleransi pembulatan overstay~~ | **TIDAK BERLAKU LAGI → DEC-033** mencabut penagihan overstay sepenuhnya, jadi pertanyaannya kehilangan objek | — |
| ~~OD-022~~ | ~~Biaya & wewenang daftar member~~ | **DIPUTUSKAN → DEC-027** (operator boleh) + **DEC-029** (Rp 10.000, sementara) | — |
| ~~OD-023~~ | ~~Cara mengirim struk ke WA~~ | **DIPUTUSKAN → DEC-035** (tautan `wa.me`, gratis, operator menekan kirim sendiri) | — |
| **OD-016** | Apakah **maintenance perlu data pendukung** — teknisi, nomor tiket, estimasi selesai? | Desain contoh menampilkannya, tapi tidak ada entity-nya di PRD §22. Sekarang kartu maintenance hanya menampilkan "Sedang diperbaiki" — tidak memalsukan data yang tidak ada | Tahap 3B (Admin) |
| ~~OD-014~~ | ~~Bolehkah operator mendaftarkan member baru?~~ | **DIPUTUSKAN → DEC-027** (boleh) | — |
| **OD-013** | Ringkasan shift: `rental`/`fnb` dihitung saat item **dibuat** (nilai transaksi) atau saat **dibayar** (uang masuk)? | Keduanya sudah dibedakan di UI, tapi mana yang jadi dasar laporan belum diputuskan. Mempengaruhi laporan harian dan formula profit (OD-009). `cash`/`qris`/`total` tidak terpengaruh — itu selalu uang masuk | Tahap 3B (reporting) |
| ~~OD-012~~ | ~~White-label per-instance atau multi-tenant?~~ | **DIPUTUSKAN → DEC-018** (per-instance, satu server satu rental) | — |

**Tidak ada lagi Open Decision yang memblokir Tahap 0.** Billing engine sudah boleh ditulis.

Yang masih menghalangi **Tahap 2**: OD-004 (perilaku warning) dan OD-005 (fakta TV — dicek Sabtu). Penagihan overstay sudah dibuka oleh DEC-023; yang tersisa dari OD-001 hanya perilaku TV, yang memang milik OD-004.

---

---

## OD-011 — detail: penemuan IP otomatis & deteksi TV

> ✅ **BAGIAN A SUDAH DIPUTUSKAN 10 Okt 2026 → DEC-041.** Scan subnet
> dikerjakan di Flutter dan Kotlin, dengan urutan yang persis seperti analisis
> di bawah. Bagian B tidak berubah: deteksi TV tetap lewat heartbeat, bukan
> scan. Analisis ini disimpan karena DEC-041 bersandar padanya.

### Bagian A — penemuan IP server otomatis

Keadaan saat analisis ini ditulis: manual lewat `--dart-define` + layar
Pengaturan.

| Cara | Keandalan di C64 | Kerja server |
|---|---|---|
| **Scan subnet** — baca IP sendiri, probe `GET /api/v1/health` ke `.1`–`.254` | **Tinggi** — HTTP biasa, tidak bergantung fitur router | **Tidak ada** (endpoint sudah ada) |
| mDNS / Bonjour | Sedang — multicast sering di-drop AP murah, perlu WiFi multicast lock | Perlu mDNS responder di Windows (tidak ada bawaan) |
| UDP broadcast | Sedang-tinggi | Perlu listener UDP custom di Laravel |

Kalau dikerjakan, urutannya: alamat terakhir yang berhasil → scan subnet → lebih dari satu hasil tampilkan pilihan → tidak ketemu buka Pengaturan. Biaya ± 100 baris, tanpa dependensi baru. 254 host dengan 32 request paralel dan timeout 300 ms ≈ 2–3 detik.

**Dua pertimbangan yang membuat ini ditunda:**
1. **Jadi tidak terpakai di Tahap 3A.** Setelah pindah VPS, alamatnya domain tetap dengan HTTPS — tidak ada yang perlu ditemukan.
2. **DHCP reservation menyelesaikan masalah yang sama tanpa kode.** Sudah masuk checklist SESI 1 §1.3.

### Bagian B — deteksi TV yang terhubung

**Sudah dirancang, sengaja TIDAK memakai scan jaringan.**

```
Kotlin TV Agent ──POST /api/v1/devices/heartbeat──► Laravel
Flutter ──GET /api/v1/stations──► { device: { status, last_seen_at, app_version } }
```

Alasan tidak memakai scan: TV yang terjangkau di WiFi **tidak berarti** agent-nya jalan atau menampilkan sesi yang benar. TV bisa hidup dan WiFi nyambung sementara aplikasinya crash — ping akan berkata "online" padahal customer melihat layar kosong. Heartbeat tidak bisa bohong soal itu. PRD §10 juga menegaskan IP bukan kontrol keamanan; identitas device adalah token unik yang dapat dicabut.

Sudah siap: kontrak `API.md` §9, model `DeviceSummary`, indikator offline di kartu station. Di build sekarang datanya masih dari seed fake.
Belum ada: heartbeat-nya sendiri → **Tahap 2**, masih diblokir OD-005.

**Yang tidak bisa otomatis:** memasangkan TV mana = station mana. Tidak ada protokol jaringan yang bisa tahu suatu TV secara fisik berada di ST01. Dibinding sekali oleh manusia lewat `enrollment_code` (Admin buat kode untuk ST01 → dimasukkan di TV ST01), setelah itu permanen. Ini memang yang diminta PRD §10.

---

---

## OD-012 — detail: aplikasi dijual ke beberapa pengguna (white-label)

**Disampaikan user 2 Okt 2026.** User minta fiturnya dikerjakan nanti, fokus ke fitur dulu.
**Tapi satu bagiannya tidak bisa ditunda** — lihat "Yang harus diputuskan sebelum Tahap 0 selesai".

Kebutuhan: nama dan logo menyesuaikan tiap pengguna, tetap di bawah naungan Cempaka Smart Billing.

> **Diperbarui 3 Okt 2026 (DEC-017).** Pelanggan pertama sudah dipasang:
> **Amor Gaming Space**. Sisi klien terbukti siap — satu berkas `Brand`
> memegang semua string dan aset, dan mengganti merek tidak menyentuh satu
> widget pun.
>
> **Itu tidak menjawab OD-012.** Yang menentukan bukan tampilan merek,
> melainkan apakah beberapa pelanggan berbagi satu database. Keputusannya
> tetap ditunggu sebelum migration pertama.
>
> **DIPUTUSKAN 7 Okt 2026 → DEC-018: per-instance.**

### Dua model yang sangat berbeda konsekuensinya

| | **White-label per-instance** | **Multi-tenant satu server** |
|---|---|---|
| Deployment | Tiap rental punya VPS/DB sendiri | Satu VPS, satu DB, banyak rental |
| Schema | Tidak berubah | `tenant_id` di **hampir semua** tabel + row-level scoping |
| Isolasi data | Mutlak | Bergantung disiplin query — satu query lupa filter = data rental lain bocor |
| Biaya per pelanggan | Satu VPS per pelanggan | Dibagi |
| Update | Deploy ke tiap instance | Sekali |
| Risiko | Operasional (banyak instance) | Keamanan (kebocoran antar tenant) |

PRD §5 menyatakan "multi-cabang penuh bukan fokus V1" — jadi kebutuhan ini **belum tercakup PRD** dan perlu masuk sebagai Change Request (PRD §34).

### Yang harus diputuskan sebelum Tahap 0 selesai

Hanya satu pertanyaan: **multi-tenant atau tidak.**

Kalau nanti dipilih multi-tenant, `tenant_id` harus ada di schema **sejak migration pertama**. Menambahkannya setelah ada data transaksi nyata berarti membongkar setiap tabel, setiap query, setiap laporan, dan setiap endpoint — sekaligus memverifikasi tidak ada kebocoran. Itu pekerjaan berminggu-minggu, bukan berhari-hari.

Kalau dipilih per-instance, schema sekarang sudah benar dan tidak ada yang perlu diubah.

**Rekomendasi:** mulai **per-instance**. Alasannya: isolasi data mutlak tanpa bergantung disiplin query, cocok untuk pelanggan awal yang jumlahnya sedikit, dan tidak menambah kerumitan pada tahap yang belum terbukti jalan. Pindah ke multi-tenant nanti tetap mahal — tapi memilih multi-tenant sekarang berarti menanggung risiko kebocoran data sejak hari pertama untuk kebutuhan yang belum ada pelanggannya.

### Yang sudah dikerjakan sekarang sebagai persiapan murah

`operator-app/lib/core/brand.dart` — semua nama, tagline, dan atribusi dikumpulkan di satu file. Tidak ada string merek yang tertulis di widget. Mengubah merek nanti = mengubah satu file, bukan berburu string di seluruh app.

Ini **bukan** implementasi white-label. Ini hanya memastikan white-label nanti tidak perlu menyentuh puluhan file. Biayanya nol.

### Yang masih perlu diputuskan saat fiturnya dikerjakan

Logo: dibundel per build, atau diunduh dari server per tenant? · Warna: ikut tenant atau tetap? (mengubah warna berarti menguji ulang kontras — UI-UX-SPEC §1) · Nama aplikasi di launcher Android: beda APK per pelanggan, atau satu APK dengan nama netral? · Bagaimana "di bawah naungan Cempaka" ditampilkan — footer, splash, atau halaman Tentang? · Lisensi & masa aktif per pelanggan.

---

## Open Decisions dari PRD §35 yang masih berlaku

Spesifikasi VPS · domain & subdomain · exact TV lock/unlock mechanism · Device Owner/Lock Task/Accessibility/HDMI behavior · booking grace period & late arrival · booking cancellation/refund · Midtrans setup/webhook/MDR/settlement · backup retention & secondary storage · guest bandwidth policy · notification provider & consent.

---

## DEC-053 — Klien mencoba LAN dulu, domain publik sebagai cadangan
**Tanggal:** 11 Des 2026 · **Status:** APPROVED · **Mengubah:** DEC-041 (penemuan server), alasan DEC-004 · **Tidak mengubah:** DEC-051

Permintaan user 11 Des: server lokasi dipasang di belakang reverse proxy
dengan nama domain, supaya bisa dihubungi dari luar lokasi — IP Proxmox-nya
lokal. Ditanyakan balik apakah domain menjadi satu-satunya jalur; user
memilih **LAN dulu, domain cadangan**.

### Urutan yang mengikat

```
1. http://<ip-lokasi>:8000           LAN, ~1 ms, tidak butuh internet
2. https://<domain>                  lewat reverse proxy, butuh internet
```

Urutannya **tidak boleh dibalik**, dan ini alasan utamanya: kalau klien
selalu lewat domain, maka **internet mati = rental berhenti total**. Tidak
bisa memulai sesi, tidak bisa checkout, tidak bisa menerima pembayaran.
Lewat LAN, server tetap melayani meski ISP mati. Itulah inti DEC-004 —
tablet tidak pernah butuh internet — dan jalur domain adalah **tambahan**
untuk akses dari luar, bukan penggantinya.

DEC-051 tetap utuh: yang menulis tetap Laravel di lokasi. Proxy hanya
meneruskan, tidak menyimpan dan tidak menulis.

### Yang berubah di klien

| | Sebelum | Sesudah |
|---|---|---|
| `normalizeBaseUrl` IP tanpa port | `http://ip:8000` | sama |
| `normalizeBaseUrl` domain tanpa port | `https://domain:8000` — **mati** | `https://domain` |
| `normalizeBaseUrl` domain tanpa skema | `http://...` | `https://...` |

Perilaku lama bukan kecelakaan: test lamanya tertulis *"Tahap 3A: masih di
port 8000 **sampai ada reverse proxy**"*. Proxy-nya sekarang ada. Nama domain
yang diberi `:8000` tidak bisa dihubungi — proxy melayani 443.

`ServerDiscovery` (pemindai subnet, DEC-041) **tetap** dan tetap hanya port
8000. Ia melayani jalur 1 saja; domain tidak pernah ditemukan dengan memindai
dan harus dikonfigurasi. Dari emulator, pemindaian itu memang tidak berguna:
emulator ada di subnet NAT-nya sendiri (10.0.2.x), bukan di LAN.

### Server: proxy harus dipercaya secara eksplisit

`TRUSTED_PROXIES` (`config/proxy.php`), diisi **alamat proxy saja**.

**Bukan `*`.** Server ini juga dihubungi langsung di LAN pada port 8000, jadi
mempercayai semua pengirim membuat tablet mana pun bisa memalsukan
`X-Forwarded-For` — dan IP itu masuk ke audit log pembayaran.

Dua jebakan yang sudah memakan waktu, keduanya gagal tanpa pesan apa pun:

1. **`trustProxies()` di `bootstrap/app.php` membaca `env()` saat bootstrap.**
   `deploy/install.sh` menjalankan `config:cache`, dan dengan config ter-cache
   Laravel tidak memuat `.env` — `env()` jadi `null` dan proxy berhenti
   dipercaya. `TrustLocationProxy` membaca `config()` saat request.
2. **`TrustProxies` bawaan Laravel ada di stack global** dan memanggil
   `setTrustedProxies` dengan nilainya sendiri. Middleware yang hanya
   di-`prepend` akan ditimpa olehnya. Karena itu dipakai `$middleware->replace()`,
   mengambil posisinya.

Tanpa ini, `GET https://domain/admin` menjawab `Location: http://domain/login`
— turun kelas ke HTTP polos sambil membawa cookie sesi Admin Web.

### Koreksi 11 Des: jangan memindai LAN di setiap siklus

Versi pertama aturan ini sengaja **tidak menyimpan** alamat publik, supaya
prioritas LAN tidak hilang. Niatnya benar, harganya tidak terduga: setiap
siklus heartbeat menyapu 254 alamat LAN dari nol.

Gejalanya menipu dan sempat terlihat di emulator: aplikasi hidup,
`AgentService` jalan, jam tetap tersinkron — tapi **heartbeat berhenti sama
sekali** dan server menandai TV `OFFLINE`. Penyebabnya satu siklus menjadi
lebih lama daripada selang heartbeat, karena pemindaian membuka ratusan soket
ke alamat yang semuanya mati.

Sekarang alamat publik yang terbukti hidup dicatat **waktunya** (bukan
alamatnya — alamatnya dari BuildConfig dan tidak pernah berubah). Selama
`RECHECK_MILLIS` (5 menit), siklus berikutnya memakai alamat publik langsung
tanpa memindai. Sesudah itu pemindaian dijalankan lagi dan LAN merebut
kembali prioritasnya begitu sehat.

Yang dijaga tetap sama, dan tetap diuji: alamat publik **tidak pernah**
disimpan sebagai `apiBaseUrl`, jadi ia tidak bisa menjadi "alamat yang
diingat" dan menetap selamanya.

- **OD-039 NEEDS DECISION — Reverb lewat domain.** WebSocket (8080) belum
  diteruskan proxy, jadi realtime hanya jalan di jalur LAN. Belum ada klien
  Reverb di Flutter/Kotlin, jadi ini belum menghalangi apa pun.
- **OD-040 NEEDS DECISION — redirect HTTP→HTTPS di proxy.** Jalur domain
  masih menjawab HTTP polos. Tempatnya di proxy/Cloudflare ("Always Use
  HTTPS"), bukan di Laravel.

---

## DEC-054 — Identitas TV diturunkan dari ANDROID_ID, bukan UUID acak
**Tanggal:** 11 Des 2026 · **Status:** APPROVED · **Memperbaiki:** pairing hilang setiap APK dipasang ulang

Laporan user 11 Des: TV agent yang sudah didaftarkan lewat PIN tidak
mempertahankan kredensialnya.

### Apa yang sebenarnya terjadi

Diuji di emulator, dan dugaan awalnya salah:

| Kejadian | Kredensial bertahan? |
|---|---|
| Proses dimatikan paksa | **ya** |
| Reboot perangkat | **ya** — aplikasi hidup sendiri lewat `BOOT_COMPLETED` |
| Data aplikasi terhapus (pasang ulang, clear data) | **tidak** |

Jadi bukan mati listrik. Yang mematikannya adalah hilangnya data aplikasi —
dan penyebabnya bukan token, tapi **identitas**.

`device_uid` dulu adalah `UUID.randomUUID()` yang hanya hidup di
SharedPreferences, dengan `allowBackup="false"` sehingga tidak ada jalur
pemulihan. Sekali data hilang, TV fisik yang sama memperkenalkan diri sebagai
**perangkat baru**.

### Kenapa itu mengunci station, bukan hanya minta pairing ulang

`DeviceService::register` menolak station yang sudah dipegang device lain:

```
409 STATION_HAS_DEVICE — "Station ST01 sudah dipakai TV lain. Cabut dulu yang lama."
```

Komentar di kode itu sendiri berasumsi uid stabil: *"Mendaftarkan ulang TV
yang SAMA (device_uid cocok) tetap boleh: itu kejadian normal saat APK
dipasang ulang."* Server dirancang benar; klien tidak pernah memenuhi
asumsinya. Hasilnya: pasang ulang → uid baru → baris lama tetap memegang
station → pairing ulang ditolak oleh hantu TV itu sendiri.

### Aturan baru

```
1. nilai tersimpan          -> selalu menang
2. sha256(ANDROID_ID)[0:12] -> bertahan melewati pasang ulang
3. UUID acak                -> hanya kalau ANDROID_ID tidak sah
```

- **Nilai tersimpan menang** supaya TV yang hari ini sudah terpasang tidak
  berganti identitas hanya karena aplikasinya diperbarui — itu akan
  menciptakan masalah yang sedang diperbaiki. Terbukti di emulator: setelah
  APK diperbarui, uid dan pairing tidak berubah.
- **Di-hash, tidak mentah.** ANDROID_ID adalah pengenal perangkat, dan uid
  ini terkirim ke server serta masuk log.
- **ANDROID_ID yang terkenal rusak ditolak** (`9774d56d682e549c` dan
  kawan-kawan): beberapa image lama mengembalikan nilai sama untuk semua
  perangkat, dan dua TV dengan uid identik akan saling menendang dari station
  yang sama — jauh lebih buruk daripada sekadar pairing ulang.

Konsekuensi yang diterima: uid acak yang sudah ada **tetap** sampai data
terhapus satu kali. Jadi satu pergantian identitas terakhir masih akan
terjadi pada install lama, sesudahnya stabil.

Token sendiri tetap tidak bisa bertahan melewati penghapusan data — ia
rahasia. Yang diperbaiki adalah agar pairing ulang **berhasil**, bukan
ditolak 409.

### Masih terbuka

- **OD-041 NEEDS DECISION — tidak ada cara mencabut device dari station.**
  Tidak ada di API (`routes/api.php` hanya punya `index`, `register`,
  `heartbeat`, `me/state`), tidak ada di Admin Web, tidak ada artisan
  command. Pesan 409 menyuruh "cabut dulu yang lama" — tindakan yang tidak
  ada di sistem. Satu-satunya jalan sekarang: `POST /unpair` di TV itu
  sendiri, yang menuntut token yang justru sudah hilang. Kalau sebuah TV
  kehilangan identitasnya (install lama, reset pabrik, ANDROID_ID tidak
  sah), station itu **tidak bisa dipulihkan tanpa membedah database**.
  Perlu diputuskan: endpoint pencabutan untuk OWNER/ADMIN, atau tombol di
  Admin Web, beserta siapa yang boleh menekannya.

---

## DEC-055 — Operator memakai registry TV milik server; wewenang kontrol belum pindah
**Tanggal:** 11 Des 2026 · **Status:** APPROVED (bagian registry) · **Membuka:** OD-042

Laporan user 11 Des: TV sudah terdaftar lewat PIN, operator app sudah
terhubung ke server, tapi TV tidak terkontrol dari operator — dan di tablet
tertulis token kontrol tidak tersedia.

### Pesan itu benar, bukan bug

`device_screen.dart` memang menulis *"Terdaftar di Laravel · … Token kontrol
lokal tidak tersedia di tablet ini."* Itu laporan yang akurat. Penyebabnya
pairing dijalankan dengan `curl`, bukan dari tablet — dan TV menyerahkan
`device_token` **kepada pemanggil `/pair`**.

### Yang diperbaiki: `GET /devices` tidak pernah dipanggil

`fetchDevices()` ada di `BillingRepository`, izin `can:device.read` sudah
mencakup OPERATOR (komentar di `routes/api.php`: *"Layar Status TV di Flutter.
Read-only untuk operator"*), model `Device`/`DeviceList` lengkap — tapi tidak
ada satu pun pemanggil. Kode mati.

Akibatnya `GET /stations` menjadi satu-satunya sumber, dan payload itu
membawa `device` **tanpa `device_uid`**. Operator hanya bisa tahu "station ini
punya TV", bukan terikat ke TV yang mana.

Sekarang `DashboardController.load()` ikut memuat registry itu dan
`serverDeviceFor(stationId)` memberi identitasnya. Layar Status TV menyebut
uid-nya, dan memperingatkan kalau **tablet memegang TV yang tidak diakui
server untuk station itu** — dibandingkan lewat `device_uid`, bukan alamat,
karena alamat berubah setiap DHCP memberi IP baru.

Peringatan itu dibuat mencolok karena gejalanya tidak ada: perintah tetap
terkirim dan tetap dijawab, hanya saja ke layar yang salah. Yang menyadarinya
pertama adalah customer.

Kegagalan `GET /devices` **tidak** dilempar: status TV adalah informasi
tambahan, bukan prasyarat melayani customer. Kalau dibiarkan lewat
`Future.wait`, satu endpoint TV yang error akan menjatuhkan station, paket,
dan shift sekaligus — operator tidak bisa membuka sesi apa pun. Registry lama
dipertahankan saat gagal, bukan dikosongkan. Keduanya diuji.

### Masih terbuka

### Koreksi 11 Des: tombol pairing disembunyikan justru saat paling dibutuhkan

Ditemukan saat user mencoba memasangkan ST01 dari tablet dan tombolnya tidak
ada. `_actions()` menukar tombol dengan teks begitu server mengenal device:

```dart
if (status.link == null) {
  if (serverDevice != null) {
    return Text('… minta Admin mengatur ulang pemetaan device …');
  }
  return AsyncButton(label: 'Pasang TV', onPressed: onPair);  // tak tercapai
}
```

Dua kesalahan menumpuk. Teks itu menyuruh operator melakukan sesuatu yang
**tidak ada di sistem mana pun** — bukan di API, bukan di Admin Web, bukan
artisan (OD-041); UI sudah mengandalkan fitur yang tidak pernah dibuat. Dan
sekaligus ia **menyembunyikan satu-satunya tindakan yang berhasil**:
memasangkan dari tablet untuk TV yang sama memang diizinkan server, yang
komentarnya sendiri menyebut itu "kejadian normal saat APK dipasang ulang".

Hasilnya jalan buntu: jalan keluar yang ditawarkan tidak ada, jalan yang
bekerja disembunyikan.

Sekarang tombolnya selalu ada, dengan label **"Ambil kendali"** saat server
sudah mengenal device-nya — karena yang dilakukan operator bukan memasang TV
baru, melainkan mengambil alih kendali TV yang sudah terdaftar. Penolakan 409
hanya terjadi kalau station dipegang TV LAIN, dan pesannya sudah jelas.

- **OD-042 NEEDS DECISION — wewenang kontrol TV masih lokal di tablet.**
  Token kontrol endpoint lokal TV **adalah** token device Laravel
  (`Pairing.isTokenValid` membandingkannya dengan `store.currentToken`).
  Konsekuensinya: hanya tablet yang melakukan pairing bisa mengendalikan TV;
  server tidak boleh membagikannya (tablet akan bisa menyamar sebagai TV);
  dan tablet kedua — atau tablet yang data aplikasinya terhapus — tidak akan
  pernah bisa mengendalikan TV yang sudah terpasang, meski server tahu
  persis station itu terikat ke TV mana.

  `TvLinkStore` sendiri sudah menandai ini sebagai utang: *"Saat Laravel
  masuk, pemetaan station↔device pindah ke tabel `devices` dan kelas ini
  hilang."* Yang sudah pindah baru **status**, belum **wewenang**.

  Tiga bentuk yang mungkin, konsekuensi keamanannya berbeda:
  1. pairing ulang per tablet — berlaku sekarang, dan setiap tablet baru
     memaksa TV menerbitkan token baru;
  2. TV memverifikasi token operator ke server sebelum menerima perintah —
     menuntut TV online ke server untuk setiap perintah;
  3. server menerbitkan token kontrol terpisah per station, dibagikan ke
     tablet yang berwenang — menambah satu kredensial baru yang harus
     dirotasi dan dicabut.
