# PROGRESS — Cempaka Smart Billing

Log harian. **Update setiap selesai kerja**, jangan ditumpuk.
Format entry: tanggal → apa yang dikerjakan → hasil → known issue → next step.

---

## Status sekarang

| | |
|---|---|
| **Tahap aktif** | **TAHAP 2 — Kotlin TV Agent** (kiosk kontrol-langsung, DEC-015) **+ TAHAP 0 — Laravel API Core** berjalan paralel sejak 7 Okt (DEC-022) |
| **Blocker** | **tidak ada** — kontrak sudah fix, billing rule sudah fix |
| **Blocker Tahap 2** | OD-004 (perilaku warning), OD-005 (fakta TV — dicek di **SESI 1, Sab 3 Okt 2026**) |
| **Milestone terdekat** | **SESI TV sedang berjalan.** APK sudah terpasang di TV (`192.168.0.100`); tertahan di jaringan — laptop/tablet harus pindah ke SSID yang sama |
| **Repo** | monorepo private, `github.com/rizzdev31/cempaka-smartbiling` (DEC-010) |
| **Kontrak** | `docs/contracts/` DRAFT 1 selesai (DEC-011) |
| **operator-app** | Menggunakan `ApiBillingRepository`; status TV kini menggabungkan koneksi lokal dan status heartbeat Laravel di layar Status TV. Login, penemuan server, dan kontrol lokal TV tersedia; Reverb masih belum ada |
| **tv-agent** | kiosk + timer + kontrol HTTP lokal; enrollment Laravel, token persisten, state recovery, dan heartbeat 30 detik dibuat 25 Nov. Emulator sudah terdaftar di ST01; service otomatis berjalan setelah ADB reboot dan heartbeat kembali tercatat tanpa pairing ulang setelah route Wi-Fi pulih. AVD sempat boot tanpa default route; Reverb dan uji TV fisik belum |
| **backend** | **TAHAP 0 SELESAI.** Laravel 13.35.0 + Sanctum; 18 entity; auth + RBAC 3 role; mesin state + billing engine; F&B, swap, checkout, shift, customer/membership; Reverb 8 event + debounce; scheduler; **endpoint `/devices/*` (10 Okt) — Tahap 2 terbuka**. **520 test LULUS** (1.627 assertion), **golden path 38/38 lewat HTTP tanpa menyentuh database**, dan realtime terbukti sampai ke client. 32 endpoint, 9 event realtime. Berikutnya: keputusan OD-002 sebelum dipakai untuk uang nyata. **Sudah jalan di mesin Rifqi (11 Okt)** — PHP 8.4 berdampingan, 25 tabel, seeder terisi, login terbukti |
| **Admin Web** | **BARU 11 Okt (DEC-042, DEC-043).** Login (guard session, Owner & Admin saja) + dashboard di `/admin`. Design system dari referensi user, aksen teal Amor, Plus Jakarta Sans, Tailwind v4. **8 halaman** (dashboard, sesi, station, F&B, harga, customer, shift, audit), semuanya data nyata dan **penuh layar** dari 375px sampai 2560px (diukur, 40 kombinasi). Sudah bisa **mengubah** harga, paket, stok, status F&B, dan tutup shift (DEC-044), serta **menyegarkan diri otomatis**. Spec: `docs/UI-UX-SPEC-WEB.md` |

### ⏳ Pertanyaan tertunda — ingatkan user

| ID | Pertanyaan | Ditunda sejak | Pemicu peninjauan |
|---|---|---|---|
| **OD-019** | Owner ubah tarif lewat **login owner** di tablet, atau **PIN** di atas sesi operator? | 7 Okt 2026 | Saat layar pengaturan tarif dikerjakan. Backend sama (token owner) — ini soal cara login di Flutter |
| **OD-002** | Mitigasi Postpaid/Open Tab kabur tanpa bayar — deposit? batas maksimum? catat identitas? | 2 Okt 2026 | User menunda 8 Okt: "tanyakan nanti lagi, saya konfirmasi dulu" |

| **OD-021** | Toleransi pembulatan **overstay** — dipakai DEC-009 tanpa lantai 30 menit (lewat 4 menit = tidak ditagih). Benar? | 8 Okt 2026 | Saat checkout dikerjakan. Sudah jalan sebagai asumsi; mengubahnya cukup di `OverstayPolicy` |
| **OD-022** | Daftar member di kasir: biayanya berapa, siapa yang boleh mendaftarkan (bentrok OD-014), saldo berlaku berapa lama, bisa diuangkan? | 8 Okt 2026 | Saat checkout dikerjakan. Muncul dari DEC-024 |

> Sudah diputuskan 7 Okt 2026: OD-012 → **DEC-018** (per-instance) · OD-015 → **DEC-019** (tarif per tipe konsol, diatur dari aplikasi kasir) · OD-017 → **DEC-020** (hanya owner yang boleh ubah tarif) · OD-018 → **DEC-021** (swap hanya dalam tipe konsol yang sama).
>
> Sudah diputuskan 10 Okt 2026: OD-011 Bagian A → **DEC-041** (pindai subnet + ingat alamat terakhir; dikerjakan di Flutter dan Kotlin). Bagian B tidak berubah — deteksi TV tetap lewat heartbeat, bukan scan.

Analisis lengkap ada di `DECISION-LOG.md` → OD-011 (termasuk deteksi TV lewat heartbeat) dan OD-012.

---

### Checklist Tahap 0

- [x] Monorepo + struktur folder + `.gitignore` (DEC-010)
- [x] Kontrak `docs/contracts/API.md` + `REALTIME.md` + `CHANGELOG.md` DRAFT 1 (DEC-011)
- [x] Repo Laravel dibuat + `.env.example` — Laravel 13.35.0 + Sanctum (7 Okt)
- [x] MySQL lokal + migration 16 entity Tahap 0 (PRD §22) — 7 Okt. `bookings`/`expenses`/`targets`/`notifications`/`backups` ditunda ke Tahap 3 (aturannya masih TBD)
- [x] Seeder: ST01–ST06, tipe konsol (DEC-019), packages, F&B dummy, 1 owner, 1 admin, 1 operator — 7 Okt
- [x] Auth + RBAC **owner/admin/operator** (3 role — DEC-020) — 7 Okt, login/me/logout + Gate per permission
- [x] `GET /api/v1/health` (tanpa auth) — 7 Okt
- [x] Header `server_time` di semua response (DEC-003) — 7 Okt, middleware global
- [x] Middleware `Idempotency-Key` — 7 Okt, 8 test
- [x] Session state machine + test per transisi — 8 Okt, `SessionStatus::allowedNext()` + 12 test
- [x] Billing engine: Prepaid / Postpaid / Open Tab / `session_items` — 8 Okt, `SessionTotals` + `SessionService`
- [x] Rounding durasi Postpaid per DEC-009 + unit test (35→30, 63→60, 70→90, 95→90) — 8 Okt
- [x] Extend blok 30 menit per DEC-007 — 8 Okt. ~~Grace 10 menit~~ **dicabut DEC-033**: extend hanya boleh sebelum waktu habis
- [x] Payment manual cash + QRIS statis + audit — 8 Okt (checkout belum)
- [x] ~~Overstay DEC-023~~ — **dicabut DEC-033**: waktu habis berarti berhenti, TV mati, tidak ada penagihan kelebihan sama sekali
- [x] F&B order endpoint → 8 Okt, 4 endpoint + antrian dapur
- [x] Extend + approval operator → 8 Okt (operator = approver, PRD §14)
- [x] Station Swap atomic → 8 Okt, jaminan R07 diuji terpisah
- [x] Checkout → satu final transaction → 8 Okt, termasuk saldo member (DEC-026)
- [x] Reverb lokal + semua event PRD §23 → 8 Okt, 8 event (`device.heartbeat` menunggu Tahap 2)
- [x] Scheduler reconciliation `session.expired` → 8 Okt, `sessions:reconcile` tiap menit
- [x] `audit_logs` terisi untuk aksi sensitif → 8 Okt, 14 aksi termasuk saldo member
- [x] Shift kasir: `open` / `close` / `current` → 8 Okt. Sebelumnya `shift_id` selalu NULL
- [x] Customer + membership: cari, daftar, jadikan member (DEC-027/029) → 8 Okt
- [x] Master data read-only: `GET /stations`, `GET /packages` → 9 Okt. `/packages` menerima filter `station_id` (DEC-019)
- [x] `POST /sessions/{id}/cancel` → 9 Okt. Batal dari `PENDING_PAYMENT`, station langsung kosong
- [x] Throttle broadcast (REALTIME.md §7): debounce `session.updated` 500 ms → 10 Okt, lewat job tertunda yang membaca ulang sesi saat berjalan
- [x] Golden path ST01 lulus → 8 Okt. 33/33 lewat HTTP (`php artisan serve` + curl), plus `GoldenPathTest` otomatis. Koleksi Postman di `docs/postman/`. **9 Okt: exit criteria ROADMAP terpenuhi penuh** → 38 pemeriksaan lewat HTTP, semua id dari `GET /stations` / `GET /packages` / `GET /fnb/products`, tanpa menyentuh database sama sekali

### Checklist Tahap 1 (Flutter)

- [x] Project Flutter + pemisahan dev/prod lewat Android source set
- [x] `ApiConfig` + settings screen ganti IP tanpa rebuild
- [x] Tema dark + tokens dari `UI-UX-SPEC.md`
- [x] Komponen: `StationCard`, `CountdownText`, `MoneyText`, `StatusChip`, `ConnectionBanner`, `ConfirmDialog`, `AsyncButton`
- [x] Ticker global timer + server-time offset
- [x] Model + error code ditranskrip dari kontrak
- [x] Fake repository yang mencerminkan aturan server
- [x] Dashboard 6 station (grid 3×2 landscape)
- [x] Start Session (Prepaid/Postpaid + pilih member)
- [x] Session Detail + Open Tab
- [x] Payment (cash + QRIS manual)
- [x] Extend + Station Swap + Tambah F&B
- [x] Checkout + struk (durasi aktual vs tertagih)
- [x] 128 test lulus (billing + layout + F&B + shift + device + customer + filter)
- [x] Design pass 1: rail status, bar proporsi waktu, brand mark, permukaan bertingkat
- [ ] Login / auth
- [ ] Reverb client + auto-reconnect + reconcile
- [x] F&B Queue (layar antrian + badge di dashboard)
- [x] Shift start/close/handover + pertanggungjawaban kas
- [x] Device status (layar Status TV, read-only)
- [ ] **Ganti fake repository → `ApiBillingRepository`** (DEC-012 syarat 2)
- [ ] Bundel font Fira Sans/Code

---

## Log

### 2026-10-02 — Setup dokumentasi

**Dikerjakan**
- PRD Word dibaca & dikonversi → `PRD-V2.md`
- `CLAUDE.md` dibuat sebagai kontrak kerja agent (dibaca setiap sesi)
- Urutan tahap diubah sesuai keputusan tim → `ROADMAP.md` + DEC-001
- `DECISION-LOG.md`: DEC-001 s/d DEC-006 + 10 Open Decision baru (OD-001…OD-010)
- `TEST-PLAN-SABTU.md`: persiapan server lokal, tes jaringan N1–N6, golden path T01–T14, pengumpulan fakta TV V1–V10
- `UI-UX-SPEC.md`: design system dark mode, status color, aturan timer, 10-foot UI untuk TV

**Temuan penting**
1. Keputusan "Laravel tahap 3" bentrok dengan PRD §8/§33 kalau diartikan API juga ditunda. Diselesaikan dengan memisahkan **API Core (Tahap 0)** dari **Superadmin Web (Tahap 3)**. Keputusan tim tetap jalan.
2. PRD tidak mengatur **timezone** dan **tipe data uang** → ditetapkan di DEC-005 sebelum ada kode.
3. PRD tidak mengatur **apa yang terjadi saat EXPIRED tapi customer masih bermain** (OD-001) — padahal ini kejadian harian.
4. PRD memperbolehkan Postpaid/Open Tab tanpa mitigasi kerugian kalau customer kabur (OD-002).
5. Tiga keputusan memblokir Tahap 0: pricing extend (OD-003), satu session banyak customer (OD-007), rounding durasi (OD-008).
6. Risiko terbesar hari Sabtu bukan Flutter, tapi **apakah TV bisa dipasang APK dan tidak memutus WiFi saat idle** (V4, V5, N6, V9).

**Known issues**
- Belum ada kode sama sekali
- OD-003 / OD-007 / OD-008 belum diputuskan → billing engine belum boleh ditulis

**Next step**
1. Inisialisasi repo Laravel + migration + seeder
2. Siapkan server lokal sesuai `TEST-PLAN-SABTU.md` Bagian 0

---

### 2026-10-02 — Keputusan billing (lanjutan)

**Dikerjakan**
- OD-003, OD-007, OD-008 dijawab user → jadi **DEC-007, DEC-008, DEC-009**
- Aturan billing final ditambahkan ke `CLAUDE.md` §4 supaya dibaca setiap sesi
- Checklist Tahap 0 ditambah dua item test billing

**Keputusan**
| | |
|---|---|
| Extend | kelipatan 30 menit, tarif proporsional dari tarif per jam paket |
| Extend setelah EXPIRED | boleh dalam grace **10 menit**; `end_at_baru` dihitung dari `end_at` lama |
| Customer per session | **satu**; `customer_id` nullable single FK, tanpa tabel pivot |
| Rounding durasi | per 30 menit, toleransi 5 menit; **Postpaid saja** |

**Known issues**
- Penagihan **overstay** (Prepaid lewat `end_at`) sengaja belum diatur → OD-001. Jangan diputuskan di kode.
- OD-004 & OD-005 masih menghalangi Tahap 2.

**Next step**
1. Inisialisasi repo Laravel + migration + seeder
2. Tulis billing engine + unit test rounding & extend sesuai DEC-007/009

---

### 2026-10-02 — Monorepo + kontrak API/realtime

**Dikerjakan**
- `git init` (branch `main`) + remote `github.com/rizzdev31/cempaka-smartbiling`
- `.gitignore` mencakup Laravel, Flutter, Android/Kotlin, IDE, OS — `.env` dan semua kredensial diblokir
- Struktur monorepo: `backend/`, `operator-app/`, `tv-agent/`, `docs/contracts/` → DEC-010
- README per folder app berisi aturan yang mengikat + blocker-nya
- `docs/contracts/API.md` DRAFT 1 — konvensi, envelope, 22 error code, aturan idempotency, semua endpoint Tahap 0–2, protokol reconnect
- `docs/contracts/REALTIME.md` DRAFT 1 — 3 channel, 8 event + payload, throttle, kewajiban per client
- `docs/contracts/CHANGELOG.md` + DEC-011

**Keputusan desain kontrak yang perlu diingat**
- `extend_deadline_at` & `extendable` dikirim **server** → aturan grace DEC-007 tidak diduplikasi di Flutter/Kotlin
- `receipt` membawa `actual_duration_minutes` **dan** `billable_duration_minutes` → operator bisa menjelaskan rounding DEC-009 ke customer
- **Tidak ada** `remaining_seconds` dan **tidak ada event warning** — keduanya dihitung client dari `end_at` (PRD §16). Kalau warning dikirim lewat WebSocket, warning justru hilang saat koneksi putus
- `session.expired` dari scheduler bisa terlambat beberapa detik → tampilan "habis" ditentukan timer lokal
- Kotlin kirim heartbeat lewat **HTTP**, Laravel yang broadcast → client tidak boleh jadi producer event

**Known issues**
- Belum di-push ke GitHub (menunggu konfirmasi user)
- Tiga event diusulkan tapi **belum disetujui**: `fnb.order.updated`, `device.offline`, `shift.closed` (`REALTIME.md` §9). Sampai disetujui → polling HTTP
- Klarifikasi transport `device.heartbeat` (`REALTIME.md` §6) perlu konfirmasi tim apakah dianggap perubahan kontrak

**Next step** *(digantikan entry di bawah)*

---

### 2026-10-02 — Urutan kerja disesuaikan: Flutter dulu, Sabtu jadi recon

**Temuan**
- **Hari ini Jumat; Sabtu = besok 3 Okt**, dan belum ada kode. Testing APK besok tidak mungkin.
- Tapi bagian paling berharga dari sesi lokasi **tidak butuh kode**: fakta TV (V1–V10) dan jalur jaringan. Keduanya justru risiko terbesar proyek (R01, R02, R04).

**Dikerjakan**
- `TEST-PLAN-SABTU.md` dipecah jadi **SESI 1** (Sabtu 3 Okt, 0 kode) dan **SESI 2** (golden path, setelah vertical slice)
  - Sesi 1 pakai `python -m http.server 8000 --bind 0.0.0.0` untuk membuktikan jalur jaringan tanpa Laravel
  - N4 (WebSocket) dipindah ke Sesi 2 karena butuh Reverb
  - Ditambah bagian "jangan dilakukan di Sesi 1" — terutama **jangan factory reset TV** sebelum ada keputusan Device Owner
- **DEC-012**: Flutter dibangun lebih dulu dengan fake repository dari kontrak, dikerjakan sendiri (sekuensial)
- `ROADMAP.md` ditambah tabel urutan kerja nyata
- Tabel hasil testing di file ini dipisah per sesi

**Alasan Flutter dulu (dicatat supaya tidak dibahas ulang)**
Yang paling mungkin salah di PRD bukan backend-nya, tapi **alur kasir**. Dashboard yang bisa diklik dan ditunjukkan ke operator asli mengungkap itu dalam satu jam; kalau backend dibangun dulu, alur yang salah sudah terkunci di schema. Risiko model drift — satu-satunya alasan menolak Flutter-first — sudah hilang sejak kontrak ditulis (DEC-011).

**Known issues**
- Belum di-push ke GitHub (user minta tunda; perlu konfirmasi repo private atau public dulu)
- Fake repository punya batas: **tidak bisa** membuktikan kontraknya lengkap. Wajib diganti di vertical slice pertama (DEC-012 syarat 2)

**Next step** *(selesai — lihat entry di bawah)*

---

### 2026-10-02 — Flutter operator: fondasi + Dashboard + Session Detail

**Files changed** (semua baru, 23 file di `operator-app/`)
- `lib/main.dart`, `lib/app.dart`
- `lib/core/`: `config/api_config.dart`, `theme/{tokens,app_theme,status_style}.dart`, `time/{server_time,ticker}.dart`, `util/format.dart`
- `lib/domain/`: `models/{enums,models}.dart`, `errors/api_error.dart`, `repositories/billing_repository.dart`
- `lib/data/fake/fake_billing_repository.dart`
- `lib/ui/widgets/`: `station_card`, `countdown_text`, `money_text`, `status_chip`, `connection_banner`, `confirm_dialog`
- `lib/ui/dashboard/`: `dashboard_controller`, `dashboard_screen`, `start_session_sheet`
- `lib/ui/session/`: `session_detail_controller`, `session_detail_screen`, `session_actions`
- `lib/ui/settings/settings_screen.dart`
- `android/app/src/debug/AndroidManifest.xml` + `res/xml/network_security_config.xml`
- `test/billing_rules_test.dart`

**DB changes** — tidak ada (client)

**API/Events** — tidak ada perubahan kontrak. Semua model ditranskrip dari `contracts/API.md` §6–§8, error code dari §11.

**Tests** — `flutter test`: **32 lulus**. `flutter analyze`: **bersih**.
Memetakan ke acceptance test: T05, T08, T13, T14, T15, T16, T17.

**Manual test**
```
flutter run --dart-define=API_BASE_URL=http://192.168.0.50:8000
```
Seed fake: ST01 ACTIVE prepaid + F&B · ST03 postpaid hampir habis · ST05 PENDING_PAYMENT · ST04 TV offline · ST06 maintenance · ST02 kosong.
Alur yang bisa dicoba: ketuk ST02 → Prepaid 1 jam → konfirmasi tunai → timer jalan → Tambah F&B → Tambah Durasi → Pindah Station → Checkout → struk.

**Keputusan teknis yang diambil (dicatat agar tidak dibahas ulang)**
1. **Tanpa flavor gradle.** Perbedaan dev/prod ditegakkan Android source set: `src/debug/AndroidManifest.xml` berisi `usesCleartextTraffic="true"` dan hanya digabung pada build debug; `src/main` tidak punya atribut itu. Sudah diverifikasi pada manifest hasil build debug. Lebih sederhana daripada flavor, dan tidak mungkin bocor ke release.
2. **Paket `google_fonts` tidak dipakai** walau UI-UX-SPEC menyebut Fira Sans/Code. Paket itu mengunduh font saat runtime, sementara app ini dirancang untuk jaringan lokal tanpa internet. Yang wajib — tabular figures untuk timer dan uang — tetap benar karena Roboto mendukung `tnum`. Hook untuk membundel Fira ada di `app_theme.dart`.
3. **Paket `intl` tidak dipakai.** Kebutuhannya hanya rupiah dan durasi; ditulis sendiri di `core/util/format.dart`, menghindari friksi versi.
4. **Status station diturunkan dari `end_at` di client**, bukan dari snapshot server (`deriveStationViewStatus`). Server menandai WARNING/EXPIRED lewat scheduler sehingga bisa terlambat beberapa detik — tanpa ini kartu bisa menunjukkan timer `-00:00:14` sementara label masih "Bermain". Pola yang sama dipakai Kotlin TV nanti.
5. **`Idempotency-Key` dibuat saat dialog dibuka**, bukan saat tombol ditekan. Jadi double-tap dan retry setelah timeout memakai key yang sama. Diuji di test idempotency.
6. **Fake repository memajukan jamnya sendiri** (`advanceClock`) alih-alih memakai jam device. Tanpa itu, aturan yang bergantung waktu (grace extend, rounding) tidak bisa diuji sama sekali.

**Known issues**
- `ConnectionStatus` masih statis `connected` — belum ada WebSocket. Indikator di header sudah terpasang, tinggal disambungkan.
- Belum ada login; app langsung masuk Dashboard.
- Build **release** belum pernah dibuat (butuh signing config). Mekanisme HTTPS-only sudah benar secara struktur tapi belum diverifikasi lewat build nyata — dicek di Tahap 3A.
- Fake repository tidak bisa membuktikan kontraknya lengkap (DEC-012 syarat 2).

**Next step**
1. **Besok (Sabtu 3 Okt):** SESI 1 di lokasi — checklist cetak `TEST-PLAN-SABTU.md` §1.6. Bawa `app-debug.apk` untuk melihat UI di tablet, walau datanya masih palsu.
2. Tunjukkan Dashboard + alur checkout ke operator asli — ini tujuan utama Flutter-first (DEC-012). Catat koreksi alur kasir yang muncul.
3. F&B Queue + Shift + Device status (masih di fake)
4. Lalu Laravel thin slice, baru ganti fake → API

---

### Template entry berikutnya

```
### YYYY-MM-DD — <judul singkat>

**Dikerjakan**
-

**Files changed**
-

**DB changes**
-

**API / Events**
-

**Tests**
-

**Manual test**
-

**Known issues**
-

**Next step**
-
```

---

## SESI 1 — Sabtu 3 Okt, recon lokasi (diisi di lokasi)

### Jaringan
| ID | Hasil | Catatan |
|---|---|---|
| N1 IP laptop | ⬚ | IP: |
| N2 Laptop dari tablet | ⬚ | |
| N3 **Laptop dari browser TV** | ⬚ | |
| N5 Latency 60 detik | ⬚ | |
| N6 **TV idle 15 menit** | ⬚ | |

### Router
| Item | Hasil | Catatan |
|---|---|---|
| Ada akses admin C64? | ⬚ | |
| DHCP reservation laptop | ⬚ | |
| AP/client isolation mati | ⬚ | |

### Fakta TV
| ID | Yang dicatat | Hasil |
|---|---|---|
| V1 | Merek + model | |
| V2 | Versi Android/Google TV | |
| V3 | Android TV / Google TV | |
| V4 | **Bisa sideload APK?** | |
| V5 | **ADB over network?** | |
| V6 | Input USB / tombol remote | |
| V7 | Punya browser? | |
| V8 | Perilaku saat PS5 mati | |
| V9 | Auto-sleep berapa lama, bisa dimatikan? | |
| V10 | **Sudah ada akun Google?** | |

### Kesimpulan Sesi 1 — isi setelah selesai
- OD-005 terjawab? → 
- Tahap 2 layak dengan TV ini? → 
- Yang perlu dibeli/diurus sebelum Sesi 2? → 

---

## SESI 2 — golden path (setelah vertical slice jalan)

### Jaringan
| ID | Hasil | Catatan |
|---|---|---|
| N4 WebSocket connected | ⬚ | |

### Golden path
| ID | Hasil | Catatan |
|---|---|---|
| T01 Login | ⬚ | |
| T02 Dashboard | ⬚ | |
| T03 Start Prepaid | ⬚ | |
| T04 Konfirmasi cash | ⬚ | |
| T05 Akurasi timer | ⬚ | |
| T06 F&B Open Tab | ⬚ | |
| T07 Extend | ⬚ | |
| T08 Station Swap | ⬚ | |
| T09 Warning | ⬚ | |
| T10 WiFi putus & reconnect | ⬚ | |
| T11 Force-close & buka | ⬚ | |
| T12 Checkout | ⬚ | |
| T13 COMPLETED | ⬚ | |
| T14 Double-tap bayar | ⬚ | |
| T15 Extend dalam grace 10 menit | ⬚ | |
| T16 Extend lewat 10 menit → ditolak | ⬚ | |
| T17 Postpaid 63 menit → ditagih 60 | ⬚ | |

---

### 2026-10-02 — Design pass 1 + white-label dicatat

**Files changed**
- Baru: `lib/core/brand.dart`, `lib/ui/widgets/brand_mark.dart`, `test/station_card_layout_test.dart`
- Diubah: `lib/core/theme/{tokens,app_theme}.dart`, `lib/ui/widgets/{station_card,status_chip}.dart`, `lib/ui/dashboard/dashboard_screen.dart`, `lib/ui/session/session_detail_screen.dart`, `lib/domain/models/models.dart`, `lib/data/fake/fake_billing_repository.dart`, `lib/ui/dashboard/dashboard_controller.dart`
- Dokumen: `contracts/API.md`, `contracts/CHANGELOG.md` (DRAFT 2), `DECISION-LOG.md` (OD-012)

**API/Events** — satu penambahan kontrak, non-breaking:
`GET /stations` → `station.session.started_at`. Dibutuhkan untuk menggambar bar proporsi waktu di kartu tanpa memuat detail enam sesi. Tercatat di `contracts/CHANGELOG.md` DRAFT 2 berikut aksi untuk backend.

**Tests** — `flutter test`: **49 lulus** (naik dari 32). `flutter analyze`: bersih.
Test baru `station_card_layout_test.dart`: anti-overflow pada beberapa ukuran kartu, penurunan status dari `end_at`, dan perhitungan proporsi waktu.

**Arah visual**
Dark Mode (OLED) sebagai dasar, dilapisi **Soft UI Evolution** dari skill ui-ux-pro-max: kedalaman dari nada permukaan dan shadow berlapis halus, bukan garis tegas di mana-mana. Radius 16, animasi 220 ms, kontras AA+.

**Yang berubah di kartu station**
- **Rail status** 4 px di tepi kiri — isyarat paling cepat terbaca dari jarak beberapa meter
- **Bar proporsi waktu** di bawah timer; warnanya ikut status, jadi saat mendekati habis rail, chip, timer, dan bar berubah serentak
- **Empat tingkat permukaan** (`bg` / `surfaceSunken` / `surface` / `surfaceRaised`) menggantikan garis sebagai pembentuk kedalaman
- Chip status tanpa garis tebal supaya tidak bersaing dengan timer
- Station kosong **tidak lagi** menampilkan `--:--:--` — deretan tanda hubung terlihat seperti data gagal dimuat; diganti ikon + "Mulai sesi"
- `BrandMark` di header, semua nama dari `Brand` (persiapan OD-012)

**Dua bug layout yang ditemukan test, bukan saat dilihat**
1. Dua `Spacer()` di dalam `Column` membuat kartu overflow 28–48 px pada jendela pendek. Diganti `mainAxisAlignment: spaceBetween`.
2. Nominal panjang (mis. Rp 9.850.000) menabrak nama customer sebesar 1 px pada kartu sempit. Dibungkus `Flexible` + `FittedBox`.

Keduanya hanya muncul di ukuran kecil — kalau hanya dilihat di jendela besar, tidak akan ketahuan sampai dibuka di tablet.

**Keputusan baru**
- `minStationCardHeight = 200`. Grid menjamin tinggi kartu tidak di bawah itu; kalau jendela terlalu pendek untuk enam kartu, **grid-nya di-scroll** — bukan kartunya dipaksa mengecil sampai rusak. Target spec (enam kartu tanpa scroll) tetap tercapai di tablet.
- **OD-012** dicatat: aplikasi akan dijual ke beberapa pengguna. User minta fiturnya nanti, tapi satu bagiannya **tidak bisa ditunda** — keputusan multi-tenant atau tidak harus diambil sebelum migration pertama, karena menambahkan `tenant_id` setelah ada data produksi berarti membongkar setiap tabel, query, dan laporan. Rekomendasi: per-instance.

**Known issues**
- **Belum diverifikasi secara visual.** Analyze dan test bersih, dan test anti-overflow menutup risiko layout, tapi rasa visualnya tetap perlu dilihat user.
- Masih belum ada: login, WebSocket, F&B Queue, Shift, Device screen, pilih member.

**Next step**
1. User melihat hasilnya di Chrome dan memberi koreksi
2. Lanjut fitur: F&B Queue → Shift → Device → pilih member
3. Login (butuh backend) lalu Laravel thin slice

---

### 2026-10-02 — F&B Queue

**Files changed**
- Baru: `lib/ui/fnb/fnb_queue_controller.dart`, `lib/ui/fnb/fnb_queue_screen.dart`, `test/fnb_queue_test.dart`
- Diubah: `lib/ui/dashboard/{dashboard_controller,dashboard_screen}.dart`, `lib/domain/models/enums.dart`, `lib/data/fake/fake_billing_repository.dart`

**API/Events** — tidak ada perubahan kontrak. Memakai `GET /fnb/orders` dan `POST /fnb/orders/{id}/status` yang sudah ada di `API.md` §8.

**Tests** — `flutter test`: **62 lulus** (naik dari 49). `flutter analyze`: bersih.
13 test baru: pengelompokan antrian, transisi status, aturan pembatalan, order baru masuk antrian.

**Yang dibangun**
- Layar antrian terpisah, dikelompokkan per status: **Belum diproses → Sedang diproses → Siap diantar**. Bukan satu daftar panjang, karena "belum disentuh" dan "siap diantar" adalah dua pertanyaan berbeda untuk operator dapur.
- **Satu tombol per kartu** yang memajukan order satu langkah: Proses → Tandai Siap → Antar. Label pakai kata kerja, bukan nama status.
- Tab **Aktif / Riwayat**. Riwayat urut dari yang terbaru.
- **Umur order** dengan peringatan bertingkat: setelah 10 menit oranye, setelah 20 menit merah. Ini sinyal operasional, bukan hiasan — order yang menganggur perlu terlihat tanpa operator menghitung sendiri.
- Ketuk kartu → buka sesi terkait, karena operator sering perlu melihat Open Tab-nya.
- Badge di bar aksi dashboard. Hanya menghitung `PENDING` + `PROCESSING`; yang sudah `READY` tidak dihitung karena tinggal diantar, bukan dikerjakan.
- Bar aksi baru di bawah grid dashboard — akan menampung Shift dan Device.
- Seed fake menambah order di empat status supaya layarnya bisa langsung dinilai.

**Dua pelanggaran kontrak yang ditemukan dan diperbaiki**
1. `updateFnbOrderStatus` di fake mengizinkan cancel dari **status apa pun**, padahal kontrak §8 membatasi cancel hanya dari `PENDING` atau `PROCESSING`. Order yang sudah siap atau diantar tidak boleh dibatalkan begitu saja — barangnya sudah dibuat. Diperbaiki, dan pesan errornya dibuat spesifik.
2. Tombol batal muncul di semua order termasuk yang tidak boleh dibatalkan. Ditambah `FnbOrderStatus.canCancel`; tombolnya kini disembunyikan, supaya operator tidak pernah menemui error yang bisa dicegah.

Keduanya ditemukan saat menulis test, bukan saat memakai layarnya.

**Known issues**
- Belum ada `fnb.order.updated` di realtime (usulan `REALTIME.md` §9, belum disetujui). Sampai itu ada, antrian disegarkan manual atau saat layar dibuka — belum otomatis kalau ada tablet kedua.
- Belum diverifikasi secara visual.

**Next step**
1. Shift start/close/handover
2. Device status
3. Pilih member di Start Session

---

### 2026-10-02 — Satu kasir dikonfirmasi + layar Shift

**Keputusan baru: DEC-013 — satu tablet operator per lokasi**
User mengkonfirmasi hanya ada satu kasir. Yang jadi tidak perlu: event `fnb.order.updated`, event `shift.closed`, penanganan konflik antar tablet, polling agresif.
Yang **tetap** perlu: WebSocket Reverb (Kotlin TV Agent tetap mengkonsumsi `session.*` — ini soal tablet, bukan TV) dan fitur Shift itu sendiri.

**Catatan penting:** `fnb.order.updated` hanya **digeser**, bukan dihapus. PRD §13 mewajibkan customer melihat status order, dan Customer Portal (Tahap 3C) adalah layar kedua — jadi event itu akan kembali dibutuhkan. `REALTIME.md` §9 sudah diperbarui.

**Files changed**
- Baru: `lib/ui/shift/shift_controller.dart`, `lib/ui/shift/shift_screen.dart`, `test/shift_test.dart`
- Diubah: `lib/domain/models/models.dart` (model `Shift`, `ShiftSummary`), `lib/domain/repositories/billing_repository.dart` (4 method shift), `lib/data/fake/fake_billing_repository.dart` (log pembayaran + state shift), `lib/ui/dashboard/dashboard_screen.dart`
- Dokumen: `DECISION-LOG.md` (DEC-013, OD-013), `contracts/REALTIME.md` §9

**API/Events** — tidak ada perubahan kontrak. Memakai `/shifts/*` yang sudah ada di `API.md` §10. Empat method ditambahkan ke `BillingRepository`: `fetchCurrentShift`, `openShift`, `closeShift`, `fetchShiftHistory`.

**Tests** — `flutter test`: **78 lulus** (naik dari 62). `flutter analyze`: bersih.
16 test baru: kas seharusnya, selisih kurang/lebih/pas, penolakan tutup shift saat ada sesi berjalan, serah terima, idempotency, dan pemisahan tunai vs QRIS.

**Yang dibangun**
Layar shift berpusat pada satu pertanyaan: **berapa kas yang seharusnya ada di kotak?**

- `Kas seharusnya = kas awal + penerimaan tunai`. **QRIS sengaja tidak dihitung** — uangnya tidak masuk kotak kas. Ini kesalahan hitung yang paling mudah terjadi kalau tidak dipisahkan eksplisit.
- Selisih dihitung **saat operator mengetik** hasil hitungannya, bukan setelah shift ditutup. Operator melihat "Kurang Rp 50.000" sebelum menekan tombol, bukan sesudahnya.
- Selisih bukan nol → **konfirmasi kedua** dengan peringatan bahwa angkanya dicatat permanen di audit log (PRD §24).
- **Shift tidak bisa ditutup kalau masih ada sesi berjalan.** Tagihannya belum selesai, jadi pertanggungjawaban kas belum bisa ditutup. Pesan errornya menyebut jumlah sesinya.
- **Serah terima**: kas akhir shift ini diusulkan sebagai kas awal shift berikutnya, ditampilkan di laporan penutupan.
- Riwayat shift dengan penanda Pas / Lebih / Kurang.

**Keputusan teknis**
Fake repo kini punya **log pembayaran**, bukan hanya `paid` per sesi. Tanpa itu ringkasan shift harus diisi angka karangan, dan test tidak akan membuktikan apa pun.

**OD-013 baru**
Ringkasan shift memisahkan **uang masuk** (`cash`/`qris`/`total`, dari log pembayaran) dan **nilai transaksi** (`rental`/`fnb`, dari waktu item dibuat). Keduanya memang bisa berbeda — Open Tab yang dibuka pagi tapi dibayar malam. Mana yang jadi dasar laporan harian belum diputuskan; mempengaruhi formula profit (OD-009). Sudah dijelaskan di layar supaya tidak menyesatkan.

**Known issues**
- Shift masih memakai operator dummy (`Operator`) karena belum ada login. Nama sebenarnya ikut setelah auth.
- Belum diverifikasi secara visual.

**Next step**
1. Device status
2. Pilih member di Start Session
3. Login (butuh backend) lalu Laravel thin slice

---

### 2026-10-02 — Status TV (Device)

**Files changed**
- Baru: `lib/ui/device/device_screen.dart`, `test/device_test.dart`
- Diubah: `lib/domain/models/models.dart` (model `Device`, `DeviceList`), `lib/domain/repositories/billing_repository.dart` (`fetchDevices`), `lib/data/fake/fake_billing_repository.dart`, `lib/ui/dashboard/dashboard_screen.dart`
- Dokumen: `contracts/API.md` §9, `contracts/CHANGELOG.md` (DRAFT 3)

**API/Events** — satu penambahan kontrak:
Bentuk response `GET /devices` didefinisikan. Sebelumnya hanya disebut "daftar device + status, last_seen_at, app_version" tanpa skema. Ditambah `meta.offline_threshold_seconds` dan `station` yang nullable. Tercatat di `contracts/CHANGELOG.md` DRAFT 3 berikut aksi untuk backend.

**Tests** — `flutter test`: **89 lulus** (naik dari 78). `flutter analyze`: bersih.
11 test baru: urutan offline di atas, penentuan status dari `last_seen`, perubahan status saat waktu berjalan, dan rekonsiliasi angka badge vs layar.

**Yang dibangun**
Layar **read-only**. Operator di sini hanya menjawab satu pertanyaan: TV mana yang tidak mengirim kabar, dan sejak kapan. Pendaftaran, pemetaan ulang, dan pencabutan token device adalah wewenang Admin (PRD §19) → Tahap 3B.

- Ringkasan Online / Offline / Tanpa station, berikut keterangan ambang offline-nya
- Kartu per device: station, status, terakhir terlihat, model + versi OS, versi aplikasi
- Device offline **diurutkan di atas** — itu yang menuntut perhatian
- Badge jumlah offline di bar aksi dashboard
- Peringatan jujur di layar bahwa **belum ada TV yang benar-benar mengirim kabar** karena aplikasi TV belum dibuat. Tanpa catatan ini operator bisa menyimpulkan TV benar-benar mati

**Keputusan desain**
- `status` diambil **apa adanya dari server**, tidak dihitung client dari `last_seen_at`. Ini berbeda dari status sesi — yang memang diturunkan client dari `end_at` — karena ambang offline adalah **kebijakan operasional**, bukan hitungan waktu yang pasti. Ambangnya tetap dikirim (`meta.offline_threshold_seconds`) supaya client bisa *menjelaskan* alasannya tanpa menduplikasi aturannya.
- `station` dibuat **nullable**: PRD §10 memperbolehkan perubahan pemetaan, dan device yang pemetaannya dicabut harus tetap terlihat — bukan hilang dari daftar.

**Satu ketidakkonsistenan yang ditemukan dan diperbaiki**
Awalnya `offlineCount` menghitung **semua** device offline termasuk cadangan yang tidak dipetakan ke station. Hasilnya badge di dashboard menunjukkan "1" sementara layar Device menunjukkan "Offline 2". Operator yang melihat dua angka berbeda untuk hal yang sama akan berhenti mempercayai keduanya.

Diperbaiki: `onlineCount`/`offlineCount` hanya menghitung device yang dipetakan ke station, dan cadangan dihitung terpisah sebagai "Tanpa station". Ada test yang mengunci kesamaan angka badge dan layar.

**Known issues**
- Semua data device masih dari seed. Angka nyata baru ada setelah Tahap 2.
- Belum diverifikasi secara visual.

**Next step**
1. Pilih member di Start Session (satu-satunya item PRD §18 yang masih kurang)
2. Login (butuh backend)
3. Laravel thin slice, lalu ganti fake → API

---

### 2026-10-02 — Pilih member di Start Session

**Files changed**
- Baru: `lib/ui/customer/customer_picker.dart`, `test/customer_selection_test.dart`
- Diubah: `lib/ui/dashboard/{start_session_sheet,dashboard_screen}.dart`, `lib/data/fake/fake_billing_repository.dart`
- Dokumen: `DECISION-LOG.md` (OD-014)

**API/Events** — tidak ada perubahan kontrak. Memakai `GET /customers?q=` yang sudah ada di `API.md` §6.

**Tests** — `flutter test`: **103 lulus** (naik dari 89). `flutter analyze`: bersih.
14 test baru: pencarian nama & telepon, pemetaan `CustomerChoice` ke field kontrak, dan pembuatan sesi dengan member / walk-in.

**Yang dibangun**
- Baris "Customer" yang bisa diketuk di sheet Mulai Sesi, menggantikan kolom nama bebas. Satu baris dan satu cara mengubahnya — sesuai DEC-008 yang hanya mengizinkan satu customer per sesi.
- Pemilih berupa bottom sheet: pencarian nama/telepon, opsi **Walk-in selalu di atas** (pilihan paling sering dipakai), lalu daftar member.
- Pencarian **di-debounce 300 ms** dan hasil yang datang terlambat diabaikan kalau kolom sudah berubah. Tanpa itu, mengetik "budi" mengirim empat permintaan dan daftar bisa berkedip ke hasil yang salah.
- Badge membership. **Membership kedaluwarsa sengaja ditampilkan berbeda, bukan disembunyikan** — operator perlu tahu orangnya pernah member tapi tidak berhak harga member sekarang.
- Seed customer ditambah jadi tujuh, termasuk satu dengan membership kedaluwarsa.

**Batas wewenang yang ditegakkan — OD-014 baru**
Operator **tidak bisa mendaftarkan member baru** dari layar ini. PRD §6 memberi akses `customer` hanya kepada Admin/Owner; operator tidak termasuk. Customer yang belum terdaftar dilayani sebagai Walk-in.

Catatan penjelasan dipasang di dalam pemilih, supaya operator tidak mencari tombol "Tambah member" dan menyimpulkan aplikasinya belum jadi.

Tapi ini perlu keputusan: customer yang ingin jadi member di meja kasir adalah kejadian harian. Dicatat sebagai **OD-014**, bukan diputuskan di kode.

**Satu bug ditemukan dan diperbaiki**
`createSession` di fake memakai `firstWhere` tanpa `orElse` untuk mencari customer. `customer_id` yang tidak ada melempar `StateError` mentah, bukan `ApiError` — sehingga UI menampilkan "kesalahan tidak terduga" alih-alih pesan yang berguna. Sekarang melempar `ApiError` dengan kode `NOT_FOUND`, dan ada test yang menguncinya.

**Status PRD §18 — operator app**

| Screen | Status |
|---|---|
| Login | ❌ butuh backend |
| Dashboard | ✅ |
| Start Session | ✅ |
| Session Detail | ✅ |
| F&B Queue | ✅ |
| Payment | ✅ |
| Shift | ✅ |
| Device | ✅ |
| Booking | ⏸ ditunda ke Tahap 3 (ROADMAP) |

**Known issues**
- Belum diverifikasi secara visual — seluruh Tahap 1 sejauh ini belum pernah dilihat user.
- Belum ada klien WebSocket; `ConnectionStatus` masih statis.
- Harga member belum berpengaruh apa pun. Paket masih satu harga untuk semua. Belum ada requirement PRD soal diskon member — kalau memang ada, perlu Change Request.

**Next step**
1. **User melihat hasilnya dan memberi koreksi** — ini yang paling berharga sekarang
2. Laravel thin slice (auth, stations, packages, sessions, payments)
3. Ganti fake repository → `ApiBillingRepository` (DEC-012 syarat 2)

---

### 2026-10-02 — Redesign UI mengikuti `contoh.html` (DEC-014)

User menilai desain pertama belum pas dan memberi `operator-app/contoh.html`
sebagai acuan. Arah visual baru: **Material 3 dark, aksen cyan + mint,
shell bersidebar**.

**Files changed**
- Baru: `lib/ui/shell/app_shell.dart`, `test/dashboard_filter_test.dart`,
  `assets/fonts/` (11 TTF + 3 lisensi OFL + README)
- Ditulis ulang: `lib/core/theme/{tokens,app_theme}.dart`,
  `lib/ui/widgets/station_card.dart`, `lib/ui/dashboard/dashboard_screen.dart`,
  `docs/UI-UX-SPEC.md`
- Diubah: `pubspec.yaml` (font), `lib/app.dart`, `lib/core/brand.dart`,
  `lib/ui/dashboard/dashboard_controller.dart` (filter, pencarian, shift),
  `lib/domain/models/models.dart`, `lib/data/fake/fake_billing_repository.dart`,
  + 14 file UI lain (migrasi nama token)
- Dokumen: `contracts/API.md`, `contracts/CHANGELOG.md` (DRAFT 4),
  `DECISION-LOG.md` (DEC-014, OD-015, OD-016)

**API/Events** — satu penambahan, non-breaking:
`GET /stations` → `station.console_type` (string, nullable). Desain menampilkan
label konsol per station; operator memakainya untuk memenuhi permintaan
"yang PS5". Teks bebas, **bukan enum** — tiap rental punya penamaan sendiri.
Tercatat di `contracts/CHANGELOG.md` DRAFT 4.

**Tests** — `flutter test`: **128 lulus** (naik dari 103). `flutter analyze`: bersih.
`flutter build bundle` lolos, font terverifikasi ikut ke bundle.
25 test baru: filter & pencarian station, tipe konsol, dan layout kartu pada
ukuran yang benar-benar bisa dihasilkan grid.

**Yang berubah**

| | Sebelum | Sekarang |
|---|---|---|
| Navigasi | bar aksi di bawah grid | sidebar 5 tujuan + badge, menyusut jadi rail di bawah 1040 px |
| Palet | biru-slate, aksen amber | cyan + mint, Material 3 roles, 6 tingkat permukaan |
| Font | font sistem | Space Grotesk / Plus Jakarta Sans / JetBrains Mono, **dibundel** |
| Kartu | rail status + chip | header (kode + tipe konsol \| status) → timer → bar → blok customer → **aksi cepat** |
| Filter | tidak ada | chip 5 status + pencarian (debounce 250 ms) |

**Font: dibundel, dan static — dua keputusan terpisah**
1. **Dibundel, bukan `google_fonts`.** Paket itu mengunduh saat runtime; app
   ini dipakai di jaringan lokal tanpa internet (DEC-002), jadi build pertama
   di lokasi akan memakai font sistem dan tampilannya beda dari rancangan.
2. **Static, bukan variable.** Google Fonts hanya menyediakan variable font
   untuk ketiganya. Variable font di Flutter butuh `fontVariations` di setiap
   `TextStyle`; `fontWeight` saja tidak mengubah ketebalan — mudah terlewat di
   satu widget. Static instance di-generate dengan `fontTools`, jadi
   `fontWeight` bekerja normal. Lisensi OFL disertakan.

**Tiga penyimpangan dari contoh — disengaja, karena contoh itu mockup web**
1. **Tombol aksi 44 px, bukan 34 px.** Contoh mengasumsikan presisi mouse.
   Aksi di kartu ini mengubah uang; mis-tap mahal. 48 px (Material) membuat
   enam kartu tidak muat tanpa scroll di tablet 1280×800, jadi 44 px (minimum
   iOS) dipilih sebagai kompromi — dicatat, bukan kelalaian.
2. **Sidebar menyusut jadi rail di bawah 1040 px.** 288 px dari 800 px layar
   portrait adalah 36% untuk navigasi saja.
3. **`+30m` / `+1j` tetap pakai konfirmasi** berisi perkiraan harga. Contoh
   tidak punya konfirmasi, tapi salah tap `+1j` menagih customer satu jam yang
   tidak diminta dan kontrak tidak punya jalur pembatalan.

**Empat elemen contoh yang TIDAK diambil**
Bel notifikasi (tidak ada sistem notifikasi — slotnya diisi indikator koneksi
yang nyata), badge terminal `POS-01` (DEC-013 satu kasir), "Auto Refresh
Aktif" (tidak ada auto-refresh; menampilkannya jadi klaim palsu), teknisi &
nomor tiket pada kartu maintenance (OD-016).

Prinsipnya: **UI yang menjanjikan data yang tidak ada lebih buruk daripada UI
yang kosong.** Operator akan mengandalkannya lalu kehilangan kepercayaan pada
seluruh layar.

**Masalah layout yang ditemukan test, bukan mata**
Kartu versi redesign tingginya **279 px**, sementara tablet 1280×800 landscape
hanya menyisakan ±265 px per baris setelah header, bar filter, strip shift,
dan footer. Kalau tidak ketahuan, enam kartu tidak muat tanpa scroll — target
utama UI-UX-SPEC §4 gagal justru oleh desain barunya.

Diperbaiki dengan merampingkan padding (12 px), padding body (8 px), dan jarak
aksi (8 px). Header dibuat anti-overflow: kode station tetap penuh, badge tipe
konsol di-ellipsis, label status mengecil lewat `FittedBox`. Baris aksi semua
`Expanded` sehingga tidak pernah overflow horizontal berapa pun lebarnya.
Tinggi minimum kartu ditetapkan **300 × 264** dan ada test untuk sembilan
kombinasi ukuran + status, termasuk penskalaan teks 1.3×.

**Known issues**
- **Belum diverifikasi secara visual.** Analyze, 128 test, dan build bundle
  bersih — tapi rasa visualnya hanya user yang bisa menilai.
- OD-015 (tarif per tipe konsol) kini **ikut memblokir migration pertama**,
  bersama OD-012.
- `contoh.html` masih ada di `operator-app/` sebagai acuan. Bisa dihapus
  setelah desain dianggap final.

**Next step**
1. User melihat hasilnya dan memberi koreksi
2. Putuskan OD-012 (multi-tenant) + OD-015 (tarif per konsol)
3. Laravel thin slice

---

### 2026-10-02 — TV Agent: kiosk + kontrol langsung lewat LAN (DEC-015)

User menahan Laravel dan memilih membangun **APK TV lebih dulu** sebagai kiosk
yang dikontrol operator lewat WiFi/jaringan lokal, tanpa login dan tanpa
backend.

**Files changed** — `tv-agent/` sebelumnya hanya README; kini project Android
penuh.
- Build: `settings.gradle.kts`, `build.gradle.kts`, `gradle/libs.versions.toml`,
  `app/build.gradle.kts`, `app/proguard-rules.pro`
- Manifest + resources: `AndroidManifest.xml`, `values/{colors,strings,themes,dimens}.xml`,
  `layout/activity_kiosk.xml`, `drawable/`, `xml/{network_security_config,device_admin}.xml`,
  `font/` (5 TTF)
- Kotlin: `AgentApp`, `AgentState`, `StateStore`, `TimeSync`, `AgentPorts`,
  `CommandSource` (+`CommandApplier`), `LocalHttpCommandSource`, `Pairing`,
  `Json`, `DeviceCapabilities`, `AgentService`, `BootReceiver`, `KioskActivity`,
  `AgentDeviceAdminReceiver`
- Test: `Fakes`, `TimeSyncTest`, `PairingTest`, `CommandApplierTest`
- Dokumen: `tv-agent/README.md`, `DECISION-LOG.md` (DEC-015), `ROADMAP.md`

**Tests** — 31 unit test JVM lulus, tanpa emulator. APK debug ter-build (4,0 MB),
terdeteksi sebagai aplikasi Android TV (leanback launcher), targetSdk 34.

**Konflik dengan PRD — diangkat, bukan disembunyikan**
PRD §8 menyatakan TV Agent bukan source of truth dan client tidak menentukan
state; PRD §16 menyatakan TV menerima `end_at` dari Laravel lewat WebSocket.
Kontrol langsung operator → TV melanggar keduanya.

Tetap dijalankan karena **R01 (HIGH) belum tersentuh**: apakah TV bisa
dijadikan kiosk sama sekali belum terbukti, dan tidak ada gunanya
menyelesaikan Laravel kalau ternyata TV-nya tidak bisa dipasangi APK. Jadi ini
diperlakukan sebagai **spike untuk membuktikan kendali TV**, bukan perubahan
arsitektur. Dicatat utuh di DEC-015.

**Empat hal yang membuat pekerjaan ini tidak terbuang**
1. **`CommandSource` sebagai batas.** `LocalHttpCommandSource` sekarang,
   `ReverbCommandSource` di Tahap 2. Layar kiosk, timer, persistence, dan
   recovery tidak tahu mana yang dipakai — yang diganti hanya satu blok di
   `AgentService.ensureCommandSource()`.
2. **`AgentCommand` dibentuk mengikuti event `REALTIME.md` §5**, bukan mengikuti
   bentuk HTTP lokal.
3. **Timer dihitung dari `end_at`** persis seperti PRD §16, jadi tidak perlu
   diubah nanti. Ini juga yang membuat timer tetap benar saat koneksi terputus.
4. **Bentuk error mengikuti kontrak §2**, sehingga penanganannya di operator app
   sama untuk agen maupun Laravel.

**Autentikasi tidak ditunda — ini yang paling penting**
Kontrol langsung tanpa autentikasi berarti siapa pun di WiFi yang sama bisa
menyetel timer TV; customer di Guest Wi-Fi bisa memperpanjang sesinya sendiri
secara gratis. Kelas risiko yang sama dengan *prank order* (PRD §13) dan R05.

Jadi dipakai **pairing**: TV menampilkan kode 6 digit, operator memasukkannya
sekali, TV memberi device token. Kode sekali pakai; 10 percobaan salah mengunci
pairing. Polanya sama dengan `enrollment_code` di kontrak §9, jadi tidak
terbuang.

Batasnya dicatat jujur: siapa pun yang melihat layar TV bisa membaca kodenya.
Memadai untuk jaringan operasional, **bukan** untuk TV yang terjangkau dari
Guest Wi-Fi — pemisahan guest di PRD §9 tetap wajib.

**Kiosk punya dua tingkat, dan yang kedua belum pasti**

| Tingkat | Cara | Bisa keluar? |
|---|---|---|
| 1 — selalu | fullscreen immersive, layar menyala, back ditahan, foreground service, auto-start saat boot | Ya, lewat HOME |
| 2 — kiosk sebenarnya | Lock Task mode + Device Owner | Tidak |

Aplikasi **melaporkan** tingkat mana yang aktif lewat `GET /health` dan baris
diagnostik di layar — tidak mengklaim. PRD §5 melarang klaim sebelum terbukti.
`AgentDeviceAdminReceiver` ditambahkan supaya perintah
`adb shell dpm set-device-owner` bisa dipakai; itu hanya berhasil pada perangkat
tanpa akun (OD-005 / V10).

**Satu kelemahan desain ditemukan test, bukan mata**
`CommandApplier` awalnya menerima `station_code` apa pun dari perintah.
Akibatnya perintah yang **salah kirim** — operator menekan ST01 padahal TV itu
ST02 — akan mengubah label TV diam-diam, sehingga dua TV mengaku station yang
sama dan tidak ada yang tahu mana yang benar. Sekarang perintah untuk station
lain **ditolak**; pemindahan harus eksplisit lewat unpair/pair agar tercatat
(PRD §10).

**Dua masalah build yang layak dicatat**
1. `local.properties` ditulis dengan backslash. Di file `.properties` Java,
   `\` adalah karakter escape, jadi `C:\Users\...` terbaca `C:Users...` dan
   Gradle gagal dengan pesan menyesatkan. Harus garis miring.
2. `TimeSync` semula memakai `SystemClock.elapsedRealtime()`, yang melempar
   `Stub!` di unit test JVM — 14 test gagal. Diganti `System.nanoTime()`:
   sama-sama monotonik tapi murni Java, sehingga aturan waktu (bagian paling
   mahal kalau salah) bisa diuji tanpa emulator.

**Konsekuensi penahanan Tahap 0 — dicatat supaya tidak dianggap selesai**
- Operator app masih memakai fake repository (DEC-012 syarat 2 belum terpenuhi)
- **Tidak ada audit trail** untuk apa pun yang dilakukan lewat kontrol langsung
- **Tidak ada recovery dari server** kalau TV kehilangan state-nya
- Belum ada login

Ketiganya akan dibutuhkan sebelum produksi.

**Known issues**
- Belum pernah dijalankan di TV atau emulator — baru terbukti **compile dan
  test lulus**, bukan berjalan.
- Integrasi dari aplikasi operator belum ada; sekarang hanya bisa dicoba lewat
  `curl` (lihat `tv-agent/README.md`).
- Peringatan 10/5/1 menit belum ada suara (OD-004); `LOCKED` belum berefek
  (OD-001).

**Next step**
1. Pasang APK ke TV atau emulator dan buktikan layarnya benar
2. Penemuan TV + panel kontrol di aplikasi operator
3. Kalau sudah terbukti: putuskan OD-012 + OD-015, lalu Laravel

---

### 2026-10-02 — Operator ↔ TV: penemuan, pairing, dan kontrol billing

Menyambungkan sisi billing ke TV. Operator sekarang bisa menemukan TV di
jaringan, memasangkannya ke station, dan sejak itu **setiap perubahan sesi
otomatis tampil di layar TV** — mulai sesi, tambah durasi, checkout.

**Files changed**
- Baru: `lib/data/tv/{tv_agent_client,tv_discovery,tv_link_store,tv_sync_service}.dart`,
  `lib/data/tv/{local_ip,local_ip_io,local_ip_stub}.dart`,
  `lib/domain/models/tv_agent.dart`, `lib/ui/device/tv_pair_sheet.dart`,
  `test/tv_sync_test.dart`, `web/` (platform web)
- Ditulis ulang: `lib/ui/device/device_screen.dart`
- Diubah: `pubspec.yaml` (`http`), `lib/app.dart`, `lib/main.dart`,
  `lib/ui/dashboard/dashboard_controller.dart`

**Tests** — `flutter test`: **154 lulus** (naik dari 128). `flutter analyze`: bersih.
`flutter build web`: lolos. 26 test baru untuk kontrol TV.

**Yang dibangun**
- **Penemuan** lewat pemindaian subnet /24, 32 probe paralel, dengan indikator
  kemajuan. Bukan mDNS: multicast sering di-drop access point murah dan butuh
  WiFi multicast lock di Android. Pemindaian hanya memakai HTTP biasa —
  kalau operator bisa membuka alamat TV di browser, pemindaian juga bisa.
- **Entri alamat manual selalu tersedia**, bukan cadangan darurat: di web itu
  satu-satunya cara, dan saat operator dan TV beda subnet pemindaian memang
  tidak akan menemukan apa pun.
- **Pairing** dari sheet: pilih TV → masukkan kode 6 digit dari layar TV →
  terpasang, lalu keadaan sesi langsung dikirim.
- **Layar Status TV** per station: status sambungan, perangkat, tingkat kiosk,
  kontak terakhir, dan **apa yang seharusnya tampil di TV sekarang**.
- Tombol Periksa / Kirim ulang / Ganti TV / Lepas.

**Keputusan desain yang menentukan perilaku**

*Dikirim saat berubah, bukan terus-menerus.* Dashboard menyegarkan data setiap
kali operator kembali ke monitor. Mengirim ulang ke TV setiap kali berarti
belasan permintaan per menit tanpa ada yang berubah. Jadi `TvSyncService`
menyimpan sidik keadaan per station dan hanya mengirim perubahan.

*Sidik berisi `session_id`, mode, dan `end_at` — bukan tagihan.* `end_at` masuk
karena **itu yang membuat extend terkirim**: menambah durasi tidak mengubah
`session_id`. Tagihan sengaja **tidak** masuk: TV tidak menampilkannya, dan
kalau dimasukkan setiap teh manis memicu satu permintaan ke TV tanpa ada yang
berubah di layarnya. Keduanya ada test-nya.

*Sidik tidak disimpan saat gagal.* Kalau disimpan, TV tertinggal sampai ada
perubahan berikutnya — bisa berjam-jam. Ada test yang mengunci ini.

*Token ditolak dibedakan dari tidak terjangkau.* Penanganannya berbeda: yang
pertama perlu pairing ulang, yang kedua perlu menunggu jaringan membaik.

*`unpair` tetap melepas walau TV tidak merespons.* TV yang mati atau sudah
dibawa pergi tidak boleh membuat station terjebak dengan perangkat yang tidak
ada.

*Satu TV tidak boleh terpasang di dua station* (PRD §10). Memasangkan perangkat
yang sama ke station lain melepas pasangan lamanya — kalau tidak, dua station
mengirim perintah ke TV yang sama dan timer-nya saling menimpa tanpa ada yang
tahu kenapa. Ada test-nya.

*`device_uid`, bukan IP, yang menentukan identitas TV.* DHCP bisa memberi
alamat berbeda setelah TV restart.

**Satu kesalahan saya yang perlu dikoreksi**
Saya beberapa kali memberi perintah `flutter run -d chrome` untuk melihat UI.
Project ini dibuat dengan `--platforms android`, jadi **perintah itu tidak akan
pernah jalan** — Flutter akan menolak dengan "not configured for the web".
Platform web sekarang ditambahkan dan `flutter build web` lolos, judul serta
warna tema web disesuaikan dengan merek.

**Satu hal yang test harness-nya sendiri menyesatkan**
Fake agen semula membalas `DEVICE_TOKEN_INVALID` untuk semua error. Akibatnya
test "TV tidak merespons" lulus/gagal karena alasan yang salah. Diganti error
generik `INTERNAL`, sesuai yang dibalas agen sebenarnya.

**Known issues**
- Belum pernah diuji terhadap TV atau emulator sungguhan — baru terbukti lewat
  fake HTTP. Yang membuktikan jalur nyata hanya pengujian di perangkat.
- Pemindaian tidak tersedia di web (browser tidak mengizinkan aplikasi membaca
  IP lokalnya). Entri manual dipakai di sana.
- Kartu station di dashboard masih menampilkan status device dari fake
  repository, belum dari `TvSyncService`. Berikutnya.
- Belum ada retry otomatis; operator menekan "Kirim ulang".

**Next step**
1. Uji operator ↔ TV di emulator atau TV sungguhan — ini yang membuktikan
   jalurnya
2. Satukan status TV di kartu dashboard dengan `TvSyncService`
3. Kalau sudah terbukti: putuskan OD-012 + OD-015, lalu Laravel

---

### 2026-10-02 — Status TV disatukan + data contoh ditandai jelas

Dua hal menjelang testing operator ↔ TV: **satu sumber kebenaran** untuk status
TV, dan **penanda jelas** mana yang nyata dan mana yang contoh.

**Files changed**
- Diubah: `lib/domain/repositories/billing_repository.dart` (`isSample`),
  `lib/data/fake/fake_billing_repository.dart`,
  `lib/ui/dashboard/{dashboard_controller,dashboard_screen}.dart`,
  `lib/ui/widgets/station_card.dart`, `lib/ui/shell/app_shell.dart`,
  `lib/ui/device/device_screen.dart`, `lib/ui/settings/settings_screen.dart`
- Ditulis ulang: `test/device_test.dart`
- Dokumen: `TEST-PLAN-SABTU.md` (SESI TV baru)

**Tests** — **155 lulus**, analyze bersih. APK debug per-ABI ter-build
(arm64 73 MB).

**Satu sumber kebenaran untuk status TV**

Sebelumnya ada **dua**: kartu station memakai `station.device` dari data
contoh (status online/offline karangan), sementara layar Status TV memakai
sambungan nyata dari `TvSyncService`. Keduanya bisa menampilkan angka berbeda
untuk hal yang sama, dan operator tidak punya cara tahu mana yang benar.

Diperbaiki dengan menghapus sumber palsunya:
- Fake repository mengembalikan `device: null` untuk semua station
- `fetchDevices()` mengembalikan daftar **kosong** — dan itu jawaban yang
  benar: tidak ada server yang menerima heartbeat sampai Laravel ada
- `DashboardController.offlineDeviceCount` dihapus
- Kartu station, badge sidebar, dan layar Status TV semuanya membaca
  `TvSyncService`

Kartu station kini punya **lencana TV** di header: tersambung (mint),
tidak merespons (merah), pairing ditolak (oranye), belum dipasang (abu).
Menempati slot yang sudah ada — tidak menambah keramaian, hanya menjadi benar.

**Data contoh ditandai, bukan disembunyikan**

Selama kontrol TV diuji, **sambungan ke TV nyata** sementara **sesi, customer,
dan nominal masih contoh**. Campuran itu paling berbahaya justru saat sedang
menguji, ketika perhatian ada di TV dan angka contoh mudah terbaca sebagai
angka asli.

Jadi:
- Chip **DATA CONTOH** di header shell, dengan tooltip penjelasan
- Layar Status TV memuat penjelasan eksplisit: status/alamat/perangkat dibaca
  langsung dari TV, tapi isi sesinya contoh
- Pengaturan memisahkan "Data billing: data contoh" dari "Sambungan TV: nyata"
- `BillingRepository.isSample` menjadi sumber penanda itu — hilang sendiri
  begitu `ApiBillingRepository` masuk

**`test/device_test.dart` ditulis ulang**

Versi lama menguji **daftar device karangan**: enam perangkat dengan status
online/offline buatan. Test itu menguji fiksi, dan menjadikannya acuan berarti
mempertahankan sumber kebingungan yang baru saja dihapus.

Sekarang menguji hal yang benar: fake repository memang **tidak lagi
mengarang**, penanda data contoh diteruskan ke UI, dan logika murni pada model
(`DeviceList` menghitung hanya device terpetakan, `TvAgentInfo` membaca
response agen termasuk nilai yang tidak dikenal).

**SESI TV ditambahkan ke rencana uji**

28 langkah, tiga bagian, tidak butuh Laravel:
- **TV-1 Pairing** termasuk kode salah dan penguncian setelah 10 percobaan
- **TV-2 Kontrol billing** — start, +30m, +1j, checkout, prepaid, swap. Termasuk
  **TV-14: tambah F&B tidak boleh mengubah TV** (kalau berubah, berarti tagihan
  masuk sidik keadaan)
- **TV-3 Ketahanan** — WiFi TV dimatikan, aplikasi di-force-stop, TV di-restart,
  idle 15 menit. **TV-24/TV-25 adalah inti PRD §16 dan T12**: timer harus lanjut
  dari waktu yang benar setelah restart, bukan dari nol

Bisa dijalankan dengan emulator di rumah, atau dengan TV sungguhan di lokasi.

**Known issues**
- Masih belum pernah diuji terhadap TV atau emulator sungguhan.
- Belum ada retry otomatis saat TV tidak merespons; operator menekan
  "Kirim ulang".

**Next step**
1. **Jalankan SESI TV** — ini yang membuktikan jalurnya
2. Catat hasilnya di bawah; TV-24/25 dan TV-26 melengkapi OD-005
3. Kalau lulus: lanjut melengkapi kebutuhan sistem sesuai PRD, mulai dari
   keputusan OD-012 + OD-015 lalu Laravel

---

### 2026-10-02 — Tema terang (DEC-016) + disiplin visual ditegakkan test

**Files changed**

Tema: `lib/core/theme/tokens.dart` (ditulis ulang terang),
`lib/core/theme/app_theme.dart` (`AppTheme.light()`, `InkRipple`),
plus 12 berkas UI menyesuaikan token.
Baru: `test/theme_discipline_test.dart`, `docs/tools/contrast.py`.
Dokumen: `DECISION-LOG.md` (DEC-016), `UI-UX-SPEC.md` §1–§2 ditulis ulang.

**DB changes** — tidak ada.
**API/Events** — tidak ada. Perubahan murni presentasi.

**Yang dikerjakan**

Permintaan user: UI putih, dan **tidak terlihat seperti dibuat AI**.

Yang kedua itu yang menentukan bentuknya. Yang membuat UI terasa dibuat AI
bukan warnanya, melainkan kebiasaan yang menumpuk: gradasi diagonal, glow di
elemen aktif, shadow di setiap kartu, radius besar seragam, kotak di dalam
kotak. Semuanya dihapus — kartu kini dipisahkan garis setipis mungkin plus
nada permukaan, nav aktif memakai penanda tepi kiri 3 px, radius dibedakan
per peran (4/6/10/12), shadow hanya untuk yang benar-benar melayang.

Aksen jadi teal `#0E7490` — keturunan cyan `contoh.html` tapi digelapkan.
Cyan neon tidak bisa memenuhi kontras apa pun di atas putih.

**Catatan:** `UI-UX-SPEC` §1 sebelumnya menolak light mode dengan alasan ruang
rental gelap dan layar terang mencolok dari kursi customer. Alasan itu tidak
terbantahkan, hanya dikesampingkan — user menilai ruangannya sendiri.
Dicatat di DEC-016 supaya tidak digali ulang kalau nanti terasa mengganggu
di lokasi.

**`tv-agent` tidak diubah** — tetap hitam. TV dilihat dari 2–3 meter di ruang
gelap; itu masalah yang berbeda dari tablet di meja kasir.

**Satu bug kontras nyata ditemukan**

Pemeriksaan pertama memakai palet yang saya salin manual dan hanya menguji
latar putih — lolos semua. Setelah skripnya diubah supaya **membaca
`tokens.dart` langsung** dan setiap status diuji juga di atas bidang cekung,
`statusOffline` `#64748B` gagal di **4,28:1**.

Bukan kasus teoretis: order F&B yang dibatalkan dirender `readOnly`, dan
kartu `readOnly` berlatar `surfaceContainer` — label statusnya teks. Slate
dinaikkan ke `#475569` (7,58 putih · 6,81 inset). Yang membuat status itu
terasa tenang adalah saturasinya yang nyaris nol, bukan kontras rendah.

**Tests** — +31 (`theme_discipline_test.dart`), total **186, semuanya lulus**.
`flutter analyze` bersih.

Test itu menegakkan dua hal yang sebelumnya cuma tulisan di dokumen:

1. **Lint source `lib/`** — menolak gradasi apa pun, `Color(0x` di luar
   `tokens.dart`, `BoxShadow(` di luar `tokens.dart`, sisa `Brightness.dark`.
2. **Kontras dari `AppColors`** — setiap status di **dua** latar (kartu putih
   dan bidang cekung), plus penjaga bahwa teks pendukung tetap **di bawah**
   4,5:1 supaya catatan "ini disengaja" tidak jadi basi diam-diam.

Keempat lint sudah dibuktikan menyala terhadap berkas yang sengaja melanggar,
lalu berkas itu dihapus. Lint yang tidak pernah bisa gagal tidak menjaga
apa pun.

**Manual test** — belum. Perubahan ini hanya terverifikasi lewat test dan
perhitungan; **belum pernah dilihat di layar tablet sungguhan.** Warna di
panel tablet murah bisa terasa berbeda dari perhitungan, terutama garis kartu
yang sengaja sangat tipis (1,17:1).

Langkah lihat sendiri:
1. `flutter run` di tablet
2. Dashboard — pastikan tepi kartu masih terlihat, tidak "rata" semua
3. F&B Queue — order dibatalkan: labelnya harus terbaca jelas di kartu abu
4. Lihat dari jarak duduk kasir, bukan dari jarak baca

**Known issues**
- Belum dilihat di layar sungguhan (di atas).
- Garis kartu 1,17:1 adalah angka paling berisiko; kalau hilang di tablet,
  naikkan `surfaceHigh` satu nada — bukan tambah shadow.
- `docs/tools/contrast.py` dan test punya daftar pasangan terpisah. Warnanya
  satu sumber jadi tidak bisa menyimpang, tapi cakupan pasangannya bisa beda.
  Test yang mengikat.

**Next step**
Tidak berubah: **jalankan SESI TV**. Tema tidak menyentuh jalur operator↔TV.

---

### 2026-10-03 — Lima overflow layout diperbaiki + penjaganya dipasang

**Files changed**

`lib/ui/widgets/brand_mark.dart`, `lib/ui/widgets/connection_banner.dart`,
`lib/ui/shell/app_shell.dart`, `lib/ui/dashboard/dashboard_screen.dart`,
`lib/core/theme/tokens.dart`, `lib/app.dart`.
Baru: `test/shell_overflow_test.dart`.

**DB changes** — tidak ada.
**API/Events** — tidak ada.

**Pemicu**

User menjalankan aplikasinya dan konsol mencetak **empat** `RenderFlex
overflowed` (5 px, 201 px, 22 px, 13 px). Ini terjadi sementara **186 test
lolos** — fakta yang paling penting dari sesi ini.

Penyebabnya: tidak ada satu pun test yang pernah memompa shell utuh.
`station_card_layout_test` menguji kartu secara **terpisah** pada ukuran yang
dijamin grid, jadi semua yang di luar kartu tidak pernah diuji — dan keempat
overflow itu semuanya di luar kartu.

**Yang diperbaiki**

| Lokasi | Sebab | Perbaikan |
|---|---|---|
| `brand_mark.dart:56` | Column nama+tagline minta lebar alaminya di dalam `Row` min | `Flexible` + ellipsis. Juga titik rawan OD-012: nama pelanggan tidak bisa ditebak panjangnya |
| `app_shell.dart` blok operator | teks shift di samping titik status berukuran tetap | `Expanded` + ellipsis |
| `app_shell.dart` header | chip DATA CONTOH + indikator koneksi berukuran tetap | Di bawah `headerCompactBreakpoint` (620) keduanya jadi **ikon saja**; tooltip & Semantics tetap membawa keterangan |
| `dashboard_screen.dart` strip shift | angka F&B + kas di kanan | Di bawah 520 px angkanya dilepas, **bukan** dipotong ellipsis |

Judul section juga diberi `maxLines: 1` — tanpa itu ia membungkus ke baris
kedua dan menabrak tinggi header yang tetap 60, bukan dipotong.

**Kenapa header memakai ikon-saja, bukan `Flexible`:** `Flexible` pada
cluster kanan akan ikut membagi ruang saat layar lebar, jadi judul section
terpotong padahal ruangnya masih ada. Melepas label jauh lebih jujur.

**Kenapa uang tidak di-ellipsis:** "Tunai Rp 1.2…" lebih berbahaya daripada
tidak ada angka, karena masih terbaca sebagai nominal. Keduanya ada di tempat
lain — antrian F&B punya badge di nav, kas ada di layar Shift.

**Temuan kelima, yang tidak terlihat di perangkat**

Test baru pada skala teks **1,3×** menemukan overflow **vertikal** 18 px di
`station_card.dart` `_ActiveBody`. Tidak muncul di perangkat user karena
skala teksnya normal, tapi laten.

Diperbaiki pada akarnya: tinggi minimum kartu sekarang **ikut skala teks**
(`AppSize.stationCardMinHeightFor`, dibatasi 1,4×). Kalau ruangnya kurang,
grid yang di-scroll — pilihan yang sama dengan yang sudah dipakai saat layar
pendek. "Enam station tanpa scroll" berlaku pada skala teks normal; operator
yang memperbesar teks memilih keterbacaan di atas kepadatan.

`UI-UX-SPEC` §10 sebelumnya mengklaim text scaling "ada test-nya" — itu
**tidak benar**. Sekarang benar, dan reduced motion ditandai jujur sebagai
belum ada test-nya.

**Tests** — +8 (`shell_overflow_test.dart`), total **194 lulus**.
`flutter analyze` bersih.

Diuji pada 7 lebar, termasuk **tepat di kedua sisi** kedua breakpoint
(1040 dan 620), plus satu skenario skala teks 1,3×. Tiap skenario mengunjungi
kelima section, karena masing-masing membawa layarnya sendiri.

**Dua catatan soal test ini**

1. Awalnya suite butuh **4 menit** untuk keluar. Penyebabnya `OperatorApp`
   membuat `http.Client` sungguhan; tidak ada permintaan yang keluar di test,
   tapi klien yang hidup menahan isolate. `OperatorApp` kini menerima
   `tvClient` opsional — hanya untuk test, `main()` tidak mengisinya.
   Sekarang 4 detik.
2. Widget test memakai font uji yang setiap glifnya kotak, jadi teksnya
   **lebih lebar** daripada di perangkat. Test ini lebih ketat dari
   kenyataan — bagus sebagai penjaga, tapi jumlah pikselnya tidak bisa
   dibandingkan dengan konsol perangkat.

**Manual test** — jalankan ulang `flutter run` dan pastikan konsol
**bersih dari `RenderFlex overflowed`**. Itu verifikasi yang belum bisa saya
lakukan sendiri.

**Known issues**
- Dialog, bottom sheet, dan Session Detail belum masuk cakupan test overflow;
  yang diuji baru shell + kelima section.
- Reduced motion masih belum ada test-nya.

**Next step**
Tetap: **jalankan SESI TV**.

---

### 2026-10-03 — Merek Amor Gaming Space dipasang (DEC-017)

**Files changed**

`lib/core/brand.dart`, `lib/ui/widgets/brand_mark.dart` (ditulis ulang),
`lib/ui/shell/app_shell.dart`, `lib/core/theme/tokens.dart`, `lib/app.dart`,
`lib/ui/device/tv_pair_sheet.dart`, `pubspec.yaml`,
`android/.../AndroidManifest.xml`, `web/index.html`, `web/manifest.json`.
Aset baru: `logo-amor-mark.png`, `logo-amor-full.png`.
Test baru: `test/brand_test.dart`. Pratinjau: `docs/brand/preview-navbar.png`.

**DB changes** — tidak ada. **API/Events** — tidak ada.

**Yang diminta** — logo di navbar, nama Amor Gaming Space, logonya jangan
kecil, navbar lebih iconic, footer jadi "Powered by Cempaka Smart Billing".

**Logo tidak muncul — penyebabnya bukan kode**

Percobaan pertama: logo tidak tampil di perangkat. Bundel aset di `build/`
masih tertanggal 2 Okt 20:44, berisi **11 aset font tanpa satu pun gambar**.

**Menambah aset baru butuh `flutter run` ulang.** Bundel aset dibangun saat
build; hot reload dan hot restart tidak membangunnya ulang. Layak diingat,
karena gejalanya terlihat persis seperti path aset yang salah.

**Alas gelap dilepas — dan ukuran ulang menunjukkan memang tidak perlu**

Percobaan pertama memberi logo alas navy, dengan alasan 60% pikselnya nyaris
putih sehingga hilang di chrome putih. User minta alasnya dilepas.

Diukur ulang, **angka 60% itu dari lockup penuh**, yang sebagian besarnya
wordmark (80% terang). Emblem yang benar-benar dipakai: 33% nyaris putih,
**56% menengah dan gelap**. Stik kontrolernya gelap dan sapuan birunya pekat,
dan keduanya mengelilingi huruf "A" yang putih — huruf itu terbentuk oleh
tetangganya, bukan oleh kontrasnya sendiri. Di atas putih tetap terbaca.

Pelajarannya: angka yang diukur pada keseluruhan berkas tidak otomatis
berlaku untuk bagian yang benar-benar dipakai. Token `brandPlate` dan flag
`logoNeedsDarkPlate` ikut dihapus, tidak disisakan sebagai abstraksi mati.

**Berkas tetap dipangkas** — 62% kiriman aslinya ruang kosong (konten
2532x1781 di kanvas 3373x4770, 1,9 MB untuk slot 44 px). Jadi
`logo-amor-mark.png` (emblem, 256x137, **37 KB**) dan `logo-amor-full.png`
(lockup penuh untuk splash nanti). Kiriman asli disimpan sebagai sumber tapi
**tidak dibundel** — `pubspec.yaml` menyebut berkas satu per satu.

**Hasilnya** — logo setinggi **44 px**, lebar mengikuti rasio aslinya (~82 px),
ditempel tanpa alas maupun bingkai. Sebelumnya kotak monogram 34x34. Nama dua
baris ("Amor" besar + "GAMING SPACE" berjarak huruf) meniru kunci logo
aslinya. Ikon nav 20 -> 22.

Baris kedua memakai Space Grotesk, **bukan** `labelSm` — `labelSm` memakai
JetBrains Mono, font untuk angka dan label teknis; nama merek bukan keduanya.

Pratinjau 3x hasilnya: `docs/brand/preview-navbar.png`.

**String merek yang sebelumnya ditulis langsung di widget**

Ditemukan dan dipusatkan ke `Brand` saat mengerjakan ini: judul `MaterialApp`
(`'Cempaka Billing'` hardcoded), nama aplikasi TV di layar pairing,
`android:label` yang masih `"operator_app"`, serta judul web.

**Tests** — +8 (`brand_test.dart`), total **202 lulus**. `analyze` bersih.

Test mengunci: aset dipakai (bukan monogram), nama dua baris, logo setinggi
yang diminta dan melebar apa adanya, **tidak ada alas/bingkai/gradasi yang
membungkus logo**, penanda memakai emblem (bukan lockup penuh), dan atribusi
naungan tetap berbentuk "Powered by ...".

**Manual test** — **stop dulu**, lalu `flutter run` (bukan hot reload — lihat
di atas). Sidebar: logo tanpa alas, "Amor" + "GAMING SPACE", footer
"Powered by Cempaka Smart Billing".

**Known issues**
- **Versi tanpa alas belum dilihat di perangkat.** Pratinjau dirender lewat
  test (`docs/brand/preview-navbar.png`).
- Yang masih bernama Cempaka: **APK TV**, `applicationId` Android, nama repo.
- Biru logo `#0080F0` vs aksen aplikasi teal `#0E7490` — sedikit berbeda.
  Sengaja tidak diubah: mengganti aksen berarti mengulang seluruh verifikasi
  kontras DEC-016, dan belum diminta.

**Next step**
Tetap: **jalankan SESI TV**.

---

### 2026-10-03 — Audit kesiapan tv-agent untuk dipasang di Android TV

**Files changed** — `tv-agent/app/src/main/AndroidManifest.xml` (satu koreksi).
**DB changes / API** — tidak ada.

Diminta user sebelum testing: apakah APK aman dipasang di Android TV.
Diperiksa pada **APK hasil build**, bukan pada source.

**Yang terbukti aman**

| Periksa | Hasil |
|---|---|
| Build debug | sukses, **4,2 MB** |
| Tanda tangan | v1 **dan** v2 — v1 yang dipakai Android 6/7, v2 untuk yang lebih baru |
| Flag `testOnly` | **tidak ada** — ini yang paling sering menggagalkan sideload |
| `LEANBACK_LAUNCHER` | ada → muncul di laci aplikasi Android TV |
| `leanback` & `touchscreen` | `required=false` → tetap bisa dipasang di tablet/HP |
| minSdk / targetSdk | 23 / 34 |
| Cleartext HTTP | diizinkan lewat `network_security_config` — wajib untuk LAN |
| Bind server | `NanoHTTPD(port)` tanpa hostname → `0.0.0.0`, bukan localhost |
| Lock Task | dijaga `isLockTaskPermitted` + `runCatching` → tidak crash kalau bukan Device Owner |
| Pairing pertama | `KioskActivity.onCreate` memanggil `AgentService.start`, jadi server hidup walau belum ada token |
| Unit test | **31 lulus** |

**Kontrak HTTP Kotlin ↔ Flutter dicocokkan satu per satu**

Titik paling berisiko: Flutter mengirim header `X-Agent-Token`, Kotlin membaca
`"x-agent-token"` huruf kecil. Kalau tidak dinormalkan, **semua** request
terautentikasi gagal.

Diverifikasi di bytecode NanoHTTPD 2.3.1, bukan dari ingatan:
`HTTPSession.decodeHeader` memanggil `toLowerCase(Locale.US)` pada nama
header. Cocok.

Path cocok semua. Seluruh field yang dibaca Flutter (`device_token`,
`device_uid`, `paired`, `pairing_locked`, `requires_pairing`, `station_code`,
`synced`, `seconds_since_sync`, dan delapan field di dalam `device`) memang
dikirim Kotlin.

**Satu koreksi**

`ACCESS_WIFI_STATE` menyiratkan perangkat **wajib** punya WiFi. Itu salah
untuk perangkat ini: banyak TV box dipasang dengan kabel Ethernet, dan agen
ini justru membaca IP dari `NetworkInterface` supaya Ethernet ikut terbaca.
Ditambahkan `uses-feature wifi required=false`.

Bukan penghalang sideload — `uses-feature` hanya menyaring di Play Store,
bukan saat `adb install`. Diperbaiki karena manifest-nya bertentangan dengan
rancangan kodenya sendiri.

**Celah yang tersisa — ketahui sebelum testing**

**Lapisan HTTP-nya sendiri belum pernah diuji.** 31 test mencakup state
machine, pairing, dan sinkronisasi jam — semuanya lewat `CommandApplier`.
Routing, pembacaan token, dan parsing JSON di `LocalHttpCommandSource` tidak
tercakup, karena kelas itu menerima `StateStore` (butuh `Context` Android).

Membuatnya bisa diuji berarti mengubah plumbing `StateStore` jadi antarmuka.
**Sengaja tidak dikerjakan sekarang** — merombak penyimpanan state beberapa
jam sebelum uji perangkat adalah risiko di tempat yang salah. Dikerjakan
setelah SESI TV.

Mitigasinya: kontrak dicocokkan dengan membaca kedua sisi (di atas), dan sisi
klien sudah diuji terhadap fake HTTP di `tv_sync_test`.

**Known issues**
- Lapisan HTTP belum ada test (di atas).
- APK masih bernama **Cempaka TV**, belum ikut rebrand Amor (DEC-017).
- Build debug: `applicationId` berakhiran `.debug`, dan `debuggable=true` —
  wajar untuk uji coba, bukan untuk dipasang permanen di lokasi.

**Next step**
**Jalankan SESI TV.** Langkah install sudah ada di `TEST-PLAN-SABTU.md` §V4/V5.

---

### 2026-10-03 — SESI TV dimulai: APK terpasang, tertahan di jaringan

**Files changed** — `tv-agent/scripts/tv.sh` (baru), `docs/TEST-PLAN-SABTU.md`,
`.gitignore`.
**DB changes / API** — tidak ada.

**Install ke TV**

Percobaan lewat flashdisk gagal — APK tidak muncul. Penyebabnya dicatat di
`TEST-PLAN-SABTU`: Android TV tidak punya file manager bawaan yang bisa
memasang APK, izin "install unknown apps" diberikan **per aplikasi** bukan
sekali untuk sistem, dan flashdisk exFAT/NTFS sering tidak terbaca.

Jalur yang dipakai: **ADB lewat jaringan**. APK berhasil terpasang di TV.

**`scripts/tv.sh`**

Langkah connect–install–log diulang puluhan kali, dan `adb` tidak ada di PATH
mesin ini. Skrip menyimpan IP TV sekali lalu memakainya untuk semua perintah:
`connect`, `install`, `log`, `logclear`, `health`, `restart`, `ip`,
`uninstall`, `disconnect`.

`health` memakai `curl` **dari laptop**, bukan `adb shell` — yang perlu
dibuktikan adalah jalur yang sama dengan yang dipakai tablet operator.
Dipanggil dari dalam TV, jalur itu tidak pernah benar-benar diuji.

**Tertahan: laptop dan TV beda jaringan**

TV tidak ditemukan, baik lewat `ip` maupun `health`. Diperiksa dari laptop:

| | Jaringan |
|---|---|
| TV | `192.168.0.100` (router TP-Link) |
| Laptop | `192.168.110.112`, SSID **PPM ANNUR PUTRA LT 3** |

Ping ke TV **100% hilang**. Beda subnet — paketnya tidak pernah sampai.

**Laptop berpindah sendiri.** Beberapa jam sebelumnya ia berada di
`192.168.0.106`, jaringan yang benar. WiFi lokal untuk pengujian ini tanpa
internet, dan Windows menilai jaringan tanpa internet sebagai lebih buruk lalu
pindah ke yang punya internet — tanpa pemberitahuan, dan bisa di tengah sesi.

**Pencegahannya dipasang, bukan sekadar dicatat.** `tv.sh connect` dan
`tv.sh health` kini memeriksa sendiri: minta OS memilih alamat lokal untuk
menuju IP TV, lalu bandingkan subnetnya. Kalau berbeda, peringatan merah
muncul sebelum perintahnya jalan.

Ini layak dipasang karena **gejala beda subnet sama persis dengan gejala
aplikasi tidak jalan** — dua-duanya "tidak ada jawaban". Tanpa peringatan itu,
waktu habis mencari bug di kode yang tidak bermasalah.

**Langkah berikutnya untuk user**
1. Sambungkan laptop ke SSID yang memberi `192.168.0.x` (kemungkinan
   **TP-Link_DCC6** — TP-Link memakai `192.168.0.x` sebagai bawaan)
2. Matikan **"Connect automatically"** pada WiFi yang ada internet
3. **Tablet operator juga** di SSID yang sama — tiga perangkat, satu jaringan
4. **Buka aplikasi Cempaka TV di TV** — server baru hidup setelah layar kiosk
   muncul; terpasang saja tidak menyalakan apa pun
5. `./scripts/tv.sh health` → kalau menjawab, lanjut ke 28 langkah SESI TV

**Known issues**
- Sambungan operator↔TV **belum terbukti** — tertahan di jaringan, bukan kode.
- Lapisan HTTP `LocalHttpCommandSource` masih belum ada test (lihat entri
  audit sebelumnya).
- APK masih bernama **Cempaka TV**; rebrand ditunda user sampai SESI TV
  selesai (DEC-017).

**Next step**
Pindahkan laptop & tablet ke WiFi TV, lalu `./scripts/tv.sh health`.

---

### 2026-10-11 — Setup backend di mesin ini: `.env` selesai, tertahan versi PHP

**Files changed** — `backend/.env` (dibuat, **tidak** di-commit — gitignored).
**DB changes** — belum. Migrasi **belum bisa dijalankan**, lihat di bawah.

**Yang sudah beres**

| | |
|---|---|
| MySQL | XAMPP MariaDB **10.4.32**, hidup di port 3306 |
| Kredensial | `root` tanpa password — **diuji, berhasil** |
| Database | `cempaka_billing` **sudah ada**, tapi **0 tabel** — migrasi belum pernah jalan |
| `.env` | dibuat dari `.env.example`, **semua kunci terisi** |

`APP_KEY` dibuat dengan format Laravel yang sah (32 byte acak, base64, berawalan
`base64:`), dan `REVERB_APP_ID` / `APP_KEY` / `APP_SECRET` dibuat acak. Tidak
ada kunci `.env.example` yang hilang maupun kelebihan — sudah dibandingkan.

**Tertahan: PHP di mesin ini terlalu lama**

| | Versi |
|---|---|
| `composer.json` meminta | `^8.3` |
| `composer.lock` sebenarnya butuh | **≥8.4.1** (`symfony/http-foundation` v8.1.8) |
| Terpasang di mesin ini | **8.2.12** — bawaan XAMPP, satu-satunya |

`composer install` gagal dengan 40 konflik versi. Ini bukan sesuatu yang bisa
dikodekan: Laravel 13 memang tidak berjalan di PHP 8.2.

**Jangan diselesaikan dengan `composer update`.** Itu akan menulis ulang
`composer.lock` dan menurunkan paket supaya muat di 8.2 — sementara mesin
Reyhan memakai 8.4. Hasilnya dua lingkungan yang berbeda diam-diam, dan bug
yang hanya muncul di satu sisi. Lebih murah menaikkan PHP di sini.

**Yang perlu dilakukan user**

Pasang **PHP 8.4 x64 Thread Safe** dari `windows.php.net/download`, ekstrak ke
mis. `C:\php84`, lalu di `php.ini` aktifkan: `pdo_mysql`, `mbstring`,
`openssl`, `fileinfo`, `curl`, `zip`, `sodium`.

Tidak perlu mengganti PHP XAMPP — cukup panggil yang baru secara eksplisit:

```bash
cd backend && /c/php84/php.exe /c/ProgramData/ComposerSetup/bin/composer.phar install
/c/php84/php.exe artisan migrate --seed
```

**Setelah PHP 8.4 ada, sisa langkahnya**

1. `composer install`
2. `php artisan migrate` — 12 migration
3. `php artisan db:seed` — user contoh (password dari `SEED_PASSWORD=password`),
   master data, menu F&B
4. `php artisan serve --host=0.0.0.0` supaya tablet bisa menjangkau

**Known issues**
- Login Flutter diparkir di branch `feat/flutter-login` (`278099d`), 5 test
  `shell_overflow_test` merah karena "Pending timers" — belum didiagnosis.
- `.env` hanya ada di mesin ini. Mesin lain harus membuat sendiri dari
  `.env.example`; `APP_KEY` dan kredensial Reverb **tidak boleh** disamakan
  lewat repo.

**Next step**
Pasang PHP 8.4, lalu `composer install` dan `migrate --seed`.

---

### 2026-10-11 — Backend JALAN di mesin ini

**Files changed** — tidak ada di repo. Semuanya setup lingkungan.
**DB changes** — **25 tabel dibuat**, 8 migration jalan, seeder lengkap.

**Hasil akhir**

| | |
|---|---|
| PHP 8.4.26 | `C:\php84`, berdampingan — XAMPP tetap 8.2.12, tidak tersentuh |
| Composer | 123 paket terpasang |
| Migrasi | 8 file, **25 tabel** |
| Seeder | 3 user · 2 tipe station · **6 station** · 4 paket · 7 produk F&B · 1 membership |
| `GET /api/v1/health` | `database: ok`, `broadcast: reverb` |
| `POST /api/v1/auth/login` | **berhasil** — token + permission terbit |

Login diuji dengan `operator1` / `password` (dari `SEED_PASSWORD`).

**Dua masalah lingkungan, dan keduanya layak diingat**

**1. MariaDB menolak migrasi** — `Invalid default value for 'expires_at'`.

MariaDB mematikan `explicit_defaults_for_timestamp`, yang **menyala secara
bawaan di MySQL 8**. Saat mati, kolom `TIMESTAMP` kedua dan seterusnya dalam
satu tabel diberi default implisit `'0000-00-00'`, lalu ditolak `NO_ZERO_DATE`
di `sql_mode`.

Ada **17 kolom** berpola sama di beberapa migrasi. Memperbaikinya di kode
berarti mengubah migrasi yang **sudah jalan di mesin Reyhan** — itu harus
dikoordinasikan, bukan diputuskan sepihak. Jadi yang disesuaikan lingkungannya:
`explicit_defaults_for_timestamp=ON` ditambahkan ke `[mysqld]` di
`C:\xampp\mysql\bin\my.ini`.

Tabel yang sudah ada tidak terpengaruh — defaultnya sudah tertulis di skema.
Yang berubah hanya pembuatan tabel baru. Cadangan:
`my.ini.backup-sebelum-smartbilling`.

**2. MariaDB gagal start — ini akibat kesalahan saya.**

Menjalankan `mysqld` dari background job shell lalu mematikannya paksa
membuat MariaDB menulis berkas `master-*.info` bernama **potongan baris
lognya sendiri**. Ia lalu membaca berkas itu sebagai konfigurasi replikasi,
gagal, dan membuat berkas baru dari log kegagalannya — berulang sampai 44
berkas, lalu `Failed to initialize multi master structures` dan `Aborting`.

Mesin ini tidak memakai replikasi sama sekali, jadi semuanya sampah.
Dipindahkan (bukan dihapus) ke `C:\xampp\mysql\data\_replinfo-sampah-11okt`.
Setelah itu MariaDB start bersih.

**Pelajaran:** jalankan `mysqld` lewat XAMPP Control Panel atau
`Start-Process` yang benar-benar terlepas — jangan sebagai background job
shell yang bisa mati bersama shell-nya.

**Satu bug client ditemukan karena server akhirnya hidup**

`/auth/login` mengembalikan `user.id` berupa **UUID string**, sementara
`AuthUser.fromJson` di branch `feat/flutter-login` meng-cast ke `int` —
setiap login akan melempar sebelum token tersimpan. Diperbaiki (`f084f81`).

Terkaan itu datang dari membaca `UserPresenter` yang menulis `$user->id`
tanpa menyebut tipenya. **Bentuk respons lain di branch itu sebaiknya
dicocokkan ulang ke server yang sekarang sudah hidup**, bukan dibaca dari
presenter.

**Cara menjalankan lagi nanti**

```bash
# 1. MySQL — lewat XAMPP Control Panel (tombol Start di baris MySQL)
# 2. API
cd backend && /c/php84/php.exe artisan serve --host=0.0.0.0 --port=8000
# 3. Reverb (kalau menguji realtime)
cd backend && /c/php84/php.exe artisan reverb:start
```

`--host=0.0.0.0` wajib supaya tablet dan TV di WiFi yang sama bisa menjangkau.

**Known issues**
- `.env` hanya ada di mesin ini; mesin lain membuat sendiri dari
  `.env.example`.
- Branch `feat/flutter-login` masih punya 5 `shell_overflow_test` merah.
- Reverb belum pernah dijalankan di mesin ini.

**Next step**
Lanjutkan `feat/flutter-login`: cocokkan bentuk respons ke server sungguhan,
perbaiki 5 test merah, lalu uji login dari tablet ke `http://<IP-laptop>:8000`.
### 2026-10-11 — Login Flutter selesai; app memakai data server

**Files changed** — baru: `domain/models/auth.dart`,
`data/api/auth_repository.dart`, `ui/auth/auth_controller.dart`,
`ui/auth/login_screen.dart`, `test/auth_test.dart`.
Diubah: `app.dart`, `main.dart`, `data/fake/fake_billing_repository.dart`,
`test/shell_overflow_test.dart`.
**Branch:** `feat/flutter-login`.

**Kenapa pengalihan repository tidak bisa berdiri sendiri**

Dari 31 route backend hanya **2 yang publik** (`/health`, `/auth/login`);
**29 di balik `auth:sanctum`**. Mengalihkan `BillingRepository` tanpa login
berarti setiap layar menerima 401 — aplikasi tidak bisa dipakai sama sekali.
Jadi login dikerjakan sekalian, bukan menyusul.

**Keputusan yang diambil, berikut alasannya**

| | |
|---|---|
| Satu `ApiClient` untuk seluruh app, dibuat di `main()` | Dua instance = token login tak terlihat repository billing, semua request 401 walau login tampak berhasil |
| Token dibaca sebelum UI dibangun | Kalau tidak, `AuthController` menyimpulkan belum ada token dan melempar operator ke layar masuk padahal tokennya ada di disk |
| Gate tunggal `_AuthGate` di `app.dart` | Kalau tiap layar memutuskan sendiri, muncul keadaan setengah masuk: sebagian panel berdata, sebagian 401 |
| Alamat server + "Cari otomatis" **di layar masuk** | Alamat salah = login gagal, dan Pengaturan ada di DALAM shell. Tanpa ini operator terkunci |
| Server tak terjangkau **tidak** membuang token | Jaringan putus sesaat bukan alasan memaksa masuk ulang — layar masuknya pun tidak akan jalan |
| Logout membuang token lokal apa pun jawaban server | Yang berbahaya tablet tetap terbuka, bukan token yatim yang akan kedaluwarsa sendiri |

**Empat bug ditemukan dan diperbaiki**

1. **`user.id` UUID string, bukan int** — ketahuan setelah server hidup dan
   `/auth/login` dipanggil sungguhan. Cast ke `int` melempar di setiap login.
2. **Mock test ikut salah** — mengirim `"id":1`. Mock yang menebak bentuk
   respons hanya memindahkan bug ke tempat yang tidak terlihat. Sekarang
   semua bentuk respons di `auth_test.dart` **disalin dari `curl` ke server
   sungguhan**.
3. **`signIn` gagal meninggalkan status `checking`** — ditangkap test. Di
   aplikasi tersamar karena `bootstrap()` jalan lebih dulu, tapi artinya gate
   bisa menahan spinner selamanya.
4. **`FakeBillingRepository._latency` membuat Timer menggantung** → 8 test
   `shell_overflow_test` gagal "Pending timers". Ditambahkan
   `simulateLatency: false` untuk test layout, yang memang tidak menguji
   penantian.

**Bentuk respons dicocokkan ke server sungguhan**

`Station.fromJson` membaca persis 7 field yang dikirim server
(`id, code, name, console_type, status, session, device`), dan `status:
"ACTIVE"` dikenali `StationMasterStatus.active`.

`session` dan `device` masih `null` di DB yang baru di-seed, jadi **bentuk
bersarangnya belum terverifikasi** — itu baru bisa setelah ada sesi berjalan.

**Tests** — +12 (`auth_test.dart`), total **237 lulus**, `analyze` bersih.

**Known issues**
- Belum pernah dijalankan di perangkat terhadap server sungguhan.
- Bentuk `session` dan `device` bersarang belum dicocokkan.
- `ServerConnector().connect()` masih **belum dipanggil otomatis** saat
  `main()` (SYNC item 3) — untuk sekarang alamat diperbaiki manual lewat
  "Cari otomatis" di layar masuk.
- Belum ada klien Reverb, jadi belum ada realtime.

**Next step**
Jalankan app, masuk dengan `operator1` / `password` ke
`http://<IP-laptop>:8000`, dan pastikan dashboard memuat 6 station dari server.

---

### 2026-10-11 — Merge ke main + tinjauan Admin Web

**Files changed** — `backend/README.md` (satu langkah setup yang kurang).
**DB changes** — tidak ada.

**Merge**

`main` kini memuat semuanya: `origin/backend/tahap-0` (5 commit — Admin Web
dashboard DEC-042, login DEC-043, docs) dan `feat/flutter-login` (3 commit).

Dua konflik, keduanya di `docs/PROGRESS.md`, keduanya karena dua pihak
menyisipkan entri di tempat yang sama. Diselesaikan dengan **mempertahankan
kedua sisi** — catatan harian yang berbeda tidak saling menggantikan. Pada
baris status backend, angka terbaru mereka (328 test, 32 endpoint) dipakai
dan fakta "sudah jalan di mesin Rifqi" ditambahkan.

`backend/package-lock.json` dikembalikan, tidak ikut di-commit: `npm install`
di Windows hanya menghapus metadata `libc` untuk Linux. Itu derau dari versi
npm, bukan perubahan dependensi, dan bisa merepotkan mesin lain.

**Verifikasi setelah merge** — `flutter analyze` bersih, **237 test Flutter
lulus**, **328 test backend lulus**.

**Satu langkah setup yang hilang, dan mahal**

Suite backend awalnya **324/328**. Empat yang gagal terlihat seperti dua
masalah berbeda: tiga test web 500, satu test login API **401**.

Keduanya satu sebab: **aset Vite belum dibangun**. `npm install && npm run
build` ada di `SYNC.md`, tapi **tidak di bagian "Pertama kali di mesin baru"
pada `backend/README.md`** — tempat yang justru dibaca orang saat setup.

Yang membuatnya mahal bukan test webnya, melainkan yang 401: ia **lulus
kalau dijalankan sendiri**, jadi gejalanya menunjuk ke bug autentikasi, bukan
ke aset yang belum ada. Langkahnya ditambahkan ke README berikut peringatan
itu.

**Tinjauan Admin Web (DEC-042/043)**

Diuji langsung terhadap server yang jalan, bukan dibaca saja:

| Jalur | Hasil |
|---|---|
| `/` belum login | 302 → `/admin` → 302 → `/login` |
| `operator1` (OPERATOR) | **ditolak**, kembali ke `/login` |
| `owner` (OWNER) | diterima → `/admin` |
| `/admin` sesudah login | 200 |

Yang dikerjakan dengan benar dan layak dicatat: session **di-regenerate**
setelah login (session fixation), CSRF token diperbarui saat logout, role
diperiksa **sebelum** `Auth::login` sehingga tidak ada cookie sah yang
tertinggal, middleware memeriksa ulang role **dan** status aktif di setiap
request, dan rate limit dihitung per **username + IP** — bukan IP saja,
supaya beberapa admin di satu jaringan tidak saling mengunci.

**Dua catatan kecil, bukan penghalang:**

1. `RateLimiter::hit` hanya dipanggil pada hasil `INVALID`. Akun nonaktif dan
   role yang ditolak **tidak menambah hitungan**, jadi kedua jalur itu bisa
   dicoba tanpa batas. Risikonya rendah — keduanya baru tercapai kalau
   passwordnya sudah benar.
2. Pesan "Admin Web hanya untuk Owner dan Admin" **memastikan kredensialnya
   benar**. Itu membantu operator yang salah pintu, tapi juga memberi tahu
   penebak bahwa password yang dicobanya sah. Trade-off yang masuk akal;
   dicatat supaya keputusannya sadar, bukan kebetulan.

**Known issues**
- Dashboard `/admin` masih **data contoh** (`DashboardSampleData`) — sudah
  ditandai sebagai langkah berikutnya oleh penulisnya.
- Operator app belum pernah dijalankan di perangkat terhadap server ini.

**Next step**
Jalankan operator app, masuk `operator1`/`password`, pastikan dashboard
memuat 6 station dari server.

---

### 2026-10-13 — Pull + merge Admin Web gelombang 2; klaim DEC-045 diuji

**Files changed** — `CLAUDE.md` §3, `docs/PROGRESS.md`. Merge membawa 96
berkas dari `origin/backend/tahap-0`.
**DB changes** — **2 migration baru jalan**: `cash_expenses` (DEC-046) dan
`unit_hpp` di `fnb_order_items`.

**Merge**

11 commit, DEC-044 s/d DEC-050. Satu konflik di `docs/PROGRESS.md`, pola yang
sama seperti sebelumnya — diselesaikan dengan memakai angka terbaru mereka
dan menambahkan kembali catatan "sudah jalan di mesin Rifqi".

Sempat mengkhawatirkan: `git diff` dua titik menampilkan seluruh berkas login
Flutter sebagai **terhapus**. Itu artefak — branch mereka bercabang sebelum
login di-merge, jadi berkas itu memang tidak ada di sana. Diperiksa sebelum
merge: `merge-base` tidak memuatnya dan branch mereka **tidak pernah
menyentuh** `operator-app/`, jadi merge mempertahankannya. Terbukti sesudahnya
— kelima berkas ada, `app.dart` tetap memakai `ApiBillingRepository`.

**Verifikasi** — Flutter: `analyze` bersih, **237 test lulus**.
Backend: **520 test lulus** (1.627 assertion).

Status di PROGRESS menulis 436; angka sebenarnya di tip branch **520**.
Dikoreksi.

**Klaim DEC-045 diuji, tidak sekadar dibaca**

DEC-045 membalik DEC-044: Admin Web kini bisa melakukan operasi sesi —
mulai, bayar, extend, swap, checkout, batal, shift. Artinya **ada dua pintu
ke operasi yang memegang uang.** Keamanannya bersandar pada satu klaim, dan
klaim itu diperiksa:

| Klaim | Hasil |
|---|---|
| Kedua pintu memanggil Service yang sama | **Benar.** `Web\SessionActionController` mengimpor `SessionService`, `PaymentService`, `ExtendService`, `SwapService`, `CheckoutService`, `CancelService`, `FnbService`, `ShiftService` |
| Web tidak menulis ulang aturan billing | **Benar.** Tidak ada aritmetika harga/durasi; harga dibaca dari hasil Service (`$hasil['price']`) |
| Izin web disalin dari API | **Hampir.** Semua izin **tulis** ada di keduanya. Web **tidak** memasang enam gerbang `.read` yang ada di API |

Yang terakhir diperiksa lebih jauh, bukan ditandai sebagai temuan: ketiga
role (Owner, Admin, Operator) **punya seluruh izin `.read`**, dan `admin.web`
sudah membatasi web ke Owner/Admin. Jadi gerbang itu tidak akan pernah
menolak siapa pun yang sudah lolos — ketiadaannya tidak membuka apa pun.

`audit.read` hanya ada di web, dan itu wajar: tidak ada endpoint audit di API.

**Known issues**
- Admin Web belum diuji manual setelah gelombang ini; yang diuji baru test
  otomatis dan pemeriksaan arsitektur di atas.
- Operator app masih belum pernah dijalankan di perangkat terhadap server.

**Next step**
Jalankan operator app, masuk `operator1`/`password`, pastikan dashboard
memuat 6 station dari server.

---

### 2026-10-13 — Sinkronisasi klien dengan backend: satu bug uang ditemukan

**Files changed** — `operator-app/lib/domain/models/models.dart`,
`operator-app/test/shift_test.dart`, `SYNC.md`.
**DB changes** — tidak ada.

**Bug uang: kas seharusnya dihitung dua kali dengan rumus berbeda**

DEC-046 menambahkan pengeluaran kasir ke rumus kas. Server:

```
expected_cash = modal + tunai − pengeluaran
```

Tablet menghitung versinya sendiri dan **melewatkan pengeluaran**:
`openingCash + summary.cash`.

Akibatnya persis seperti yang diperingatkan `SYNC.md`: kasir melihat angka
**lebih besar** daripada yang dipakai server saat `close()`, menyetor sesuai
layar, lalu **tercatat punya selisih yang tidak pernah dia buat**. Selisih
itu yang diaudit (PRD §24).

Diperbaiki: `Shift.expectedCash` memakai `expected_cash` dari server apa
adanya. `ShiftSummary.expense` ditambahkan karena sebelumnya field itu
dibuang saat parsing. Fallback tetap ada untuk jaga-jaga, tapi rumusnya
**dibuat sama persis** supaya tidak ada dua jawaban berbeda.

Empat test mengunci ini, termasuk satu yang memastikan **angka server menang**
walau berbeda dari hitungan lokal.

> Ini contoh kenapa "klien menghitung sendiri angka yang juga dihitung
> server" berbahaya walau rumusnya sedang sama: ia tidak salah saat ditulis,
> ia jadi salah saat server berubah — tanpa satu pun test gagal.

**`SYNC.md` diselaraskan**

Ditulis 12 Okt tanpa tahu login Flutter sudah selesai 11 Okt. Item 1 (layar
login) dan 2 (alihkan `main.dart`) masih tertulis sebagai pekerjaan, dan
baris keadaan masih menyebut operator app "masih memakai data palsu".

Ditandai selesai, sisanya dinomori ulang, dan `expected_cash` ikut ditandai
selesai. Catatan ⚠️ yang menunjuk "nomor 3" ikut disesuaikan.

**Tidak ada pekerjaan lokal yang hilang saat merge** — diperiksa lewat
reflog dan stash sebelum menyentuh apa pun.

**Tests** — Flutter **241 lulus** (+4), `analyze` bersih.

**Known issues**
- Sisa pekerjaan Flutter (`SYNC.md`): `ServerConnector().connect()` otomatis,
  klien Reverb, `master.updated`, layar catat pengeluaran.
- Layar catat pengeluaran belum ada di tablet — kasir yang memegang laci
  harus memanggil owner hanya untuk mencatat pengeluaran kecil.

**Next step**
Jalankan operator app ke server dan buktikan dashboard memuat 6 station.

---

### 2026-10-13 — Layar catat pengeluaran di tablet (DEC-046)

**Files changed** — `billing_repository.dart`, `api_billing_repository.dart`,
`fake_billing_repository.dart`, `shift_controller.dart`, `shift_screen.dart`,
`test/shift_test.dart`, `SYNC.md`.
**API** — memakai `POST /shifts/{id}/expenses` (sudah ada, belum dipakai klien).
**DB changes** — tidak ada.

**Kenapa ini dikerjakan**

Pintu satu-satunya untuk mencatat pengeluaran ada di Admin Web, padahal yang
memegang laci adalah kasir di tablet. Artinya kasir harus memanggil owner
hanya untuk mencatat beli galon Rp 20.000 — dan yang tidak dicatat akan
muncul sebagai selisih kas saat shift ditutup.

**Yang dibuat**

Tombol **Catat Pengeluaran** di layar Shift, di atas "Tutup Shift" dan
sengaja `outlined`: mencatat pengeluaran terjadi berkali-kali selama shift,
menutup shift sekali di akhir. Yang sering dipakai tidak boleh menyamar
sebagai yang mengakhiri.

Dialognya: nominal, kategori (dropdown), keterangan. Setelah tersimpan,
snackbar langsung menyebut **kas seharusnya yang baru** — itu angka yang
dicari kasir berikutnya.

Baris **Pengeluaran** juga ditambahkan ke kotak kas, dan **ditampilkan walau
nol**. Rumus kas yang terlihat separuh membuat kasir mengira layar dan server
berbeda, padahal yang hilang cuma barisnya.

**Keputusan yang diambil**

| | |
|---|---|
| Kategori dikunci ke daftar server | Di luar daftar ditolak 422, dan operator melihat error yang tidak bisa dia perbaiki |
| Validasi ditiru dari `StoreExpenseRequest` | Supaya form tidak terasa lolos di tablet lalu ditolak server di lokasi. Server tetap yang menegakkan |
| `Idempotency-Key` dibuat **sekali per niat**, bukan per percobaan kirim | Jaringan putus setelah server menerima → percobaan kedua dijawab dari catatan, bukan mengurangi laci dua kali |
| Hasil **menggantikan** shift di memori | `expected_cash` dihitung server; menjumlahkannya sendiri adalah persis bug yang baru diperbaiki hari ini |

**Diuji ke server sungguhan**, bukan hanya fake:

```
POST /shifts/{id}/expenses  {amount: 20000, category: "Galon & air", ...}
→ data.shift.expected_cash   = 180000   (200.000 + 0 − 20.000)
→ data.shift.summary.expense = 20000
```

Struktur `data.shift` cocok dengan yang diasumsikan `ApiBillingRepository`.

**Tests** — +7, total **248 lulus**, `analyze` bersih. Termasuk: idempotency
key yang sama tidak mencatat dua kali, keterangan < 3 huruf ditolak, kategori
karangan ditolak, dan daftar kategori klien sama persis dengan server.

**Known issues**
- Daftar pengeluaran yang sudah dicatat **belum bisa dilihat di tablet** —
  server hanya mengirim totalnya (`summary.expense`), tidak ada endpoint
  daftar. Kasir tidak bisa memeriksa ulang apa saja yang sudah dia catat,
  dan **tidak ada jalan membatalkan** entri yang salah.
- Di DB lokal kini ada satu shift terbuka + satu pengeluaran Rp 20.000 dari
  uji coba di atas.

**Next step**
Sisa pekerjaan Flutter tinggal tiga: `ServerConnector().connect()` otomatis,
klien Reverb, dan dengarkan `master.updated`.

---

### 2026-10-13 — connect() otomatis + audit UI vs aturan yang berlaku

**Files changed** — `auth_controller.dart`, `app.dart`, `models.dart`,
`countdown_text.dart`, `station_card.dart`, `session_detail_screen.dart`,
`fake_billing_repository.dart`, `billing_repository.dart`,
`test/auth_test.dart`, `test/billing_rules_test.dart`,
`test/shell_overflow_test.dart`, `SYNC.md`.
**DB changes** — tidak ada.

**1. Penemuan server otomatis saat startup (DEC-041)**

Dijalankan sebagai *preflight* di `AuthController.bootstrap()`, **bukan di
`main()`**. Alasannya: pemindaian bisa 2–5 detik, dan memblokir `main()`
selama itu memberi operator layar kosong yang terlihat seperti aplikasi
macet. Di dalam `bootstrap()` dia melihat spinner `checking` yang memang
sudah ada. Jalur normalnya murah — satu probe 600 ms ke alamat yang diingat.

Urutannya mengikat dan diuji: **preflight sebelum `/auth/me`**. Kalau
terbalik, pemeriksaan token gagal karena jaringan saat server pindah
alamat, dan operator dilempar ke layar masuk padahal yang salah alamatnya.

Kegagalan preflight **tidak** menggagalkan startup — alamat lama tetap
dipakai, dan layar masuk punya "Cari otomatis".

**2. Audit UI vs aturan yang berlaku — satu lubang besar ditemukan**

| Diperiksa | Hasil |
|---|---|
| `endAt!` di 7 tempat | **Semua terjaga** — tidak ada risiko crash untuk Postpaid |
| Timer Postpaid | **RUSAK** — lihat di bawah |
| Fake vs DEC-033/034 | **Usang** — masih grace 10 menit & Postpaid berbatas |
| Test billing | **Mengunci aturan yang dicabut** |

**Postpaid tidak punya timer sama sekali.** DEC-034 menyatakan Postpaid
menghitung **maju**; server bahkan menulisnya di `StationPresenter`
("client menghitung MAJU dari `started_at`") dan mengirim `mode`. Flutter
**membuang `mode` saat parsing**, dan `CountdownText` menampilkan
`--:--:--` untuk `end_at` kosong.

Akibatnya operator **tidak bisa melihat sudah berapa lama customer
bermain** — padahal justru itu yang menentukan tagihan Postpaid.

Diperbaiki: `mode` ikut di-parse, `StationSessionSummary.isOpenEnded` +
`elapsedAt()` ditambahkan, `CountdownText` dan `RemainingLabel` menghitung
maju saat tidak ada batas, label kartu berubah "Sisa Waktu" → "Berjalan",
dan bar proporsi disembunyikan (Postpaid tidak punya total, bar yang selalu
kosong hanya menyesatkan) dengan ruangnya dipertahankan supaya tinggi kartu
seragam.

**3. Fake dan test masih mengunci aturan yang dicabut**

`CLAUDE.md §4` memperingatkan ini, dan ternyata benar:

- Fake memberi Postpaid `end_at = now + durasi paket` — **DEC-034 mencabutnya**
- Fake menerapkan **grace extend 10 menit** — **DEC-033 mencabutnya**
- Empat test di `billing_rules_test` **melindungi** grace itu, dan memakai
  **Postpaid untuk menguji extend** — padahal Postpaid tidak bisa di-extend

Disamakan dengan server: batas extend = `end_at` (tepat di `end_at` masih
boleh), Postpaid ditolak `SESSION_STATUS_INVALID`, dan kode error untuk
waktu habis tetap `EXTEND_GRACE_EXPIRED` — server sengaja mempertahankannya
supaya client lama tidak patah.

Test extend sekarang memakai **Prepaid** (dibayar dulu, sesuai kontrak §7).
T15 dipertahankan tapi skenarionya dipindah ke **sebelum** waktu habis:
yang sebenarnya dilindungi test itu bukan grace-nya, melainkan bahwa
`end_at` baru dihitung dari `end_at` lama — dan prinsip itu tetap berlaku.
Satu test baru memastikan Postpaid ditolak saat di-extend.

Komentar yang masih menyebut grace juga dibersihkan.

**Tests** — **252 lulus** (+1 bersih setelah 4 ditulis ulang), `analyze`
bersih.

**Known issues**
- Sisa pekerjaan Flutter tinggal **dua**: klien Reverb, dan dengarkan
  `master.updated`.
- Saat Reverb masuk: `connect()` mengembalikan `addressChanged` — koneksi
  WebSocket yang sudah terbuka **harus dibangun ulang** di titik itu. Ia
  tidak akan error sendiri, hanya diam. Sudah ditandai `TODO(Reverb)` di
  `app.dart`.
- Tampilan Postpaid belum dilihat di perangkat.

**Next step**
Klien Reverb + reconnect.

---

### 2026-10-13 — Audit sinkronisasi Flutter ↔ backend: endpoint & bentuk data

**Files changed** — `models.dart`, `start_session_sheet.dart`,
`customer_picker.dart`; baru `test/package_console_test.dart`.
**DB changes** — tidak ada.

**Cara mengauditnya**

Bukan dibaca sepintas: 40 endpoint backend diekstrak dari `routes/api.php`
berikut izinnya, dibandingkan dengan yang benar-benar dipanggil Flutter, lalu
setiap presenter dibandingkan field-per-field dengan `fromJson` pasangannya.

**Endpoint: 24 dari 40 dipakai**

Yang tidak dipakai sebagian besar memang bukan tugas tablet — `devices/*`
milik TV Agent, `station.manage` dan `pricing.manage` milik owner. Yang
tersisa dan **operator punya izinnya**:

| Endpoint | Izin | Keadaan |
|---|---|---|
| `POST /customers` | `customer.create` ✅ | **tidak ada UI-nya** |
| `PATCH /customers/{id}` | `customer.create` ✅ | tidak ada UI-nya |
| `POST /customers/{id}/membership` | `customer.create` ✅ | tidak ada UI-nya |
| `PATCH /fnb/products/{id}` | `fnb.manage` ✅ | tidak ada UI-nya |

**Layar customer menyangkal keputusan yang sudah diambil**

`customer_picker.dart` menulis, ke operator dan di komentar kodenya:

> "Pendaftaran member baru dilakukan Admin."
> "Operator **tidak bisa mendaftarkan member baru**. PRD §6 … Lihat OD-014."

**DEC-027 (8 Okt) membalikkan itu** — "operator atau kasir boleh
mendaftarkan member baru" — dan OD-014 sudah tertutup. Role operator memang
punya `customer.create`.

Jadi tablet menolak sesuatu yang server izinkan, dan memberi tahu operator
alasan yang sudah tidak berlaku. Belum diperbaiki: butuh form, dan itu
pekerjaan tersendiri.

**Bentuk data: tiga penyimpangan**

**1. `Package` membuang `console_type` dan `station_type_id` — DIPERBAIKI.**

Ini yang paling mengganggu operator. Data asli punya **dua paket bernama
"1 Jam"**: PS3 Rp 8.000 dan PS4 Rp 10.000. Tablet menampilkan **semua**
paket tanpa pembeda, jadi di station PS4 ada dua tombol dengan tulisan sama
persis — dan yang salah ditolak server 422 "Tipe konsol paket dan station
berbeda", pesan yang tidak bisa dia perbaiki dari layar itu.

Bukan bug uang: server memang menolaknya (`SessionService` memeriksa
`station_type_id`). Tapi operator terhambat, dan peluang salah 50%.

Diperbaiki: kedua field di-parse, `Package.fitsConsole()` ditambahkan, dan
layar Start hanya menampilkan paket yang cocok. Kalau tidak ada yang cocok,
daftar penuh tetap ditampilkan — daftar kosong membuat station tidak bisa
dibuka sama sekali, dan itu lebih buruk daripada satu penolakan yang bisa
dibaca.

**2. `Customer` membuang `credit_balance` dan `phone_wa` — DIPERBAIKI.**

Saldo member (DEC-026) tidak pernah sampai ke layar. Komentar server
menjelaskan kenapa itu penting: operator perlu melihatnya **sebelum**
checkout untuk memutuskan memakainya; kalau baru muncul sesudah,
keputusannya sudah lewat.

Sekarang di-parse dan **ditampilkan di pemilih customer** saat member
dipilih. `phone_wa` (DEC-035) ikut di-parse untuk tautan `wa.me` nanti.
`membership.joined_at` juga.

> Koreksi atas pembacaan awal: `tier` dan `is_active` sempat terlihat hilang,
> padahal keduanya bersarang di `membership` dan sudah di-parse. Diff yang
> meratakan struktur melaporkan lebih banyak daripada yang sebenarnya.

**3. `Session.duration_minutes` tidak di-parse** — belum diperbaiki, dampaknya
kecil (durasi paket bisa dibaca dari `package`).

**Celah terbesar yang BELUM diperbaiki: bayar pakai saldo member**

Backend mendukung penuh (DEC-026): `use_credit` di `CheckoutSessionRequest`,
`applyCredit()` di `CheckoutService`, dan `credit_used`/`credit_earned`
tercatat di audit.

Flutter **tidak pernah mengirimnya**. Artinya saldo member hanya bisa
dipakai lewat Admin Web — padahal yang melayani checkout adalah kasir di
tablet. Ini bentuk yang sama persis dengan masalah pengeluaran kasir kemarin.

Yang dibutuhkan: parameter `useCredit` di repo + fake, dan checkbox di sheet
checkout yang menampilkan saldo. `Receipt` **tidak** perlu diubah — server
tidak mengirim `credit_used` di sana, hanya ke audit.

**Tests** — +8 (`package_console_test.dart`), total **260 lulus**,
`analyze` bersih.

**Known issues — berurutan menurut dampak**
1. Saldo member tidak bisa dipakai dari tablet (`use_credit`).
2. Operator tidak bisa mendaftarkan/mengubah member, padahal DEC-027
   mengizinkan — dan layarnya masih menyangkalnya.
3. Operator tidak bisa menandai produk F&B habis (`PATCH /fnb/products`).
4. `Session.duration_minutes` tidak di-parse.

**Next step**
Sisa pekerjaan Flutter dari `SYNC.md` tinggal dua: klien Reverb dan
`master.updated`. Empat temuan di atas adalah tambahan di luar daftar itu.

---

## SESI TV — diisi saat menguji

### Pairing
| ID | Hasil | Catatan |
|---|---|---|
| TV-01 kode + alamat tampil di TV | ⬚ | |
| TV-03 pemindaian menemukan TV | ⬚ | berapa detik: |
| TV-04 entri manual berhasil | ⬚ | |
| TV-05 pairing berhasil | ⬚ | |
| TV-06 kode salah ditolak | ⬚ | |
| TV-07 terkunci setelah 10× salah | ⬚ | |

### Kontrol billing
| ID | Hasil | Catatan |
|---|---|---|
| TV-10 timer TV sama dengan kartu | ⬚ | |
| TV-11 selisih < 2 detik | ⬚ | selisih: |
| TV-12 +30m sampai ke TV | ⬚ | berapa detik: |
| TV-13 +1j sampai ke TV | ⬚ | |
| TV-14 F&B TIDAK mengubah TV | ⬚ | |
| TV-15 checkout → TV idle | ⬚ | |
| TV-16 prepaid → menunggu bayar | ⬚ | |
| TV-17 bayar → timer | ⬚ | |
| TV-18 swap → TV lama idle | ⬚ | |

### Ketahanan
| ID | Hasil | Catatan |
|---|---|---|
| TV-20 WiFi mati, timer tetap jalan | ⬚ | |
| TV-21 WiFi hidup, tersambung lagi | ⬚ | |
| TV-22 operator menandai tidak merespons | ⬚ | |
| TV-23 kirim ulang menyusul | ⬚ | |
| TV-24 restart aplikasi, timer benar | ⬚ | |
| TV-25 restart TV, timer benar | ⬚ | |
| TV-26 idle 15 menit masih merespons | ⬚ | |
| TV-27 HOME keluar dari aplikasi | ⬚ | wajar pada kiosk lunak |
| TV-28 buka lagi, timer benar | ⬚ | |

### Fakta perangkat
| Yang dicatat | Hasil |
|---|---|
| Model + versi Android | |
| Tingkat kiosk | |
| Pemindaian berhasil atau manual | |
| Device Owner mungkin? (ada akun Google?) | |

---

### 2026-10-07 — [Backend] Tiga keputusan schema & RBAC sebelum migration pertama

**Dikerjakan** (dokumen saja, belum ada kode backend)
- OD-012 diputuskan → **DEC-018**: white-label **per-instance**, satu server satu rental. Schema tanpa `tenant_id`.
- OD-015 diputuskan → **DEC-019**: tarif **berbeda per tipe konsol**, dan **bisa diatur dari aplikasi kasir**.
- OD-017 diputuskan → **DEC-020**: **hanya owner** yang boleh mengubah tarif.
- OD-018 diputuskan → **DEC-021**: swap **hanya dalam tipe konsol yang sama**. Pindah tipe konsol = session baru dengan paket baru, bukan swap. Ini sekaligus mendefinisikan kata "kompatibel" di PRD §15.
- Open Decision baru: **OD-019** (owner ubah tarif lewat login owner atau PIN), **OD-020** (sisa waktu saat pindah tipe konsol).
- PRD-V2 §5, §6, §22 diberi catatan keputusan.

**Dampak paling besar: role jadi tiga, bukan dua**

`ROADMAP.md` Tahap 0 menulis "RBAC admin/operator". DEC-020 memaksa `owner`
jadi role tersendiri — hanya owner yang boleh ubah harga, admin biasa tidak.
Seeder Tahap 0 jadi 3 user: owner, admin, operator.

**Dampak untuk tim Flutter**
- Butuh layar **pengaturan tarif per tipe konsol** di aplikasi kasir (DEC-019), **hanya untuk login owner** (DEC-020). Tetap harus siap menerima 403 dari server — menyembunyikan tombol bukan kontrol keamanan.
- Endpoint ubah tarif belum ada di `contracts/API.md` — akan ditambahkan backend dan dicatat di `contracts/CHANGELOG.md`.
- Cara owner masuk (login sendiri vs PIN) masih OD-019.
- **Layar Station Swap:** daftar station tujuan harus **menyaring tipe konsol yang sama** (DEC-021). Server tetap menolak kalau tipenya beda — penyaringan di UI hanya supaya operator tidak memilih yang pasti gagal.

**Known issues**
- Pembagian kerja: backend (Laravel) dikerjakan pemilik backend; `operator-app/` dan `tv-agent/` oleh rekan tim.
- Status DEC-015 (Tahap 0 ditahan) perlu dikonfirmasi tim sebelum kode Laravel dimulai.

**Next step**
- Inisialisasi repo Laravel + migration pertama (dengan tipe konsol + 3 role). Tidak ada lagi Open Decision yang memblokirnya.

---

### 2026-10-07 — [Backend] Tahap 0 dimulai: kerangka Laravel berdiri

**Keputusan**
- **DEC-022**: penahanan Tahap 0 (DEC-015) **dicabut**. Laravel dimulai, paralel dengan SESI TV yang masih tertahan di jaringan.

**Prasyarat laptop dibereskan**
| | Sebelum | Sesudah |
|---|---|---|
| PHP 8.4.14 | `php.ini` **tidak ada** → semua extension mati | `php.ini` dibuat, `extension_dir` diarahkan ke `C:/php/ext`; `pdo_mysql` `mbstring` `openssl` `curl` `fileinfo` `zip` `intl` aktif |
| Composer | belum ada | 2.10.3 di `C:\composer` (**belum masuk PATH** — dipanggil lewat path penuh) |
| MySQL | belum ada | 8.0.46, service `MySQL80` jalan |

**Dikerjakan**
- `backend/` diisi **Laravel 13.35.0**.
- `laravel/sanctum` 4.3 terpasang + `php artisan install:api` → `routes/api.php` + migration `personal_access_tokens`.
- `.env` & `.env.example`: `DB_CONNECTION=mysql`, database `cempaka_billing`, `APP_NAME="Cempaka Smart Billing"`, locale `id`.
- `README.md` tim dikembalikan (sempat ditimpa README bawaan Laravel).
- Dihapus: `database/database.sqlite` (DEC-002 — MySQL yang jadi primary DB), serta `CLAUDE.md` + `AGENTS.md` bawaan scaffold Laravel — isinya instruksi generik "install PHP" yang bertabrakan dengan kontrak kerja di `CLAUDE.md` root.

**Catatan teknis — `APP_TIMEZONE=UTC`, bukan `Asia/Jakarta`**

DEC-005 menulis "timezone aplikasi `Asia/Jakarta`" tapi juga "disimpan **UTC** di DB, dikirim **UTC** di API, dikonversi di UI". Kalau `APP_TIMEZONE` diisi `Asia/Jakarta`, Eloquent justru menulis waktu Jakarta ke DB — melanggar kalimat kedua dan menggeser `end_at` 7 jam. Jadi `APP_TIMEZONE=UTC`; "Asia/Jakarta" diperlakukan sebagai timezone tampilan, bukan setelan Laravel. Alasannya ditulis sebagai komentar di `.env.example` supaya tidak diubah orang lain tanpa sengaja.

**Belum jalan**
- `php artisan migrate` **gagal**: database `cempaka_billing` belum dibuat dan `DB_PASSWORD` di `.env` masih kosong. Password root MySQL diisi user sendiri — tidak melewati agent.

**Next step**
- User membuat database + mengisi `DB_PASSWORD`, lalu **langkah 2**: lapisan dasar response (`{data, meta}`, header `X-Server-Time`, format error, middleware `Idempotency-Key`, ID UUID) — wajib sebelum endpoint fitur ditulis.

---

### 2026-10-07 — [Backend] Langkah 2: lapisan dasar response + idempotency

Fondasi yang dipakai semua endpoint. **Ditulis sebelum endpoint fitur apa pun** — kalau dikerjakan belakangan, setiap endpoint yang sudah jadi harus dibongkar ulang.

**Files changed**
| Berkas | Isi |
|---|---|
| `app/Support/Api/ApiResponse.php` | pembentuk `{data, meta}` dan `{error, meta}` (API.md §2) |
| `app/Support/Api/ErrorCode.php` | 23 error code dari API.md §11 sebagai konstanta |
| `app/Exceptions/ApiException.php` | exception pembawa `error.code` |
| `app/Http/Middleware/ServerTime.php` | header `X-Server-Time` + `meta.server_time` (DEC-003) |
| `app/Http/Middleware/EnforceIdempotency.php` | penegak `Idempotency-Key` (API.md §3) |
| `app/Models/Concerns/HasUuidKey.php` | primary key UUID v4 (API.md §1) |
| `app/Http/Controllers/Api/V1/HealthController.php` | `GET /health` (API.md §5) |
| `bootstrap/app.php` | prefix `api/v1`, middleware global, pemetaan exception → error code |
| `config/app.php` | `timezone` dari env + `api_version` |
| `phpunit.xml` | test memakai MySQL `cempaka_billing_test`, bukan SQLite |

**DB changes**
- `2026_10_07_140000_create_idempotency_keys_table` — `scope` + `key` unik, `request_hash`, response tersimpan, `expires_at` (retensi 24 jam).
- Database test terpisah `cempaka_billing_test` dibuat.

**API/Events**
- `GET /api/v1/health` — endpoint pertama yang hidup. Tanpa auth (dipakai tes jaringan N2/N3).
- `broadcast` dilaporkan `not_configured`, bukan `ok` — Reverb belum ada (langkah 12). Jangan melaporkan sehat untuk sesuatu yang belum dipasang.

**Tests — 15 lulus, 57 assertion**
- Bentuk `{data, meta}`, `server_time` sama di header dan body, format ISO-8601 `Z`.
- `server_time` tetap ada pada response error.
- Validasi gagal → `VALIDATION_FAILED` + `details` per field.
- Error tak terduga tidak membocorkan isi exception saat `APP_DEBUG=false`.
- Idempotency: header hilang → 400 · bukan UUID → 400 · key+body sama → replay, handler jalan **sekali** · key sama body beda → 409 · key beda → data baru · response gagal tidak dikunci · retensi 24 jam.

**Satu bug nyata ketemu dari test**

`X-Server-Time` awalnya dipasang di grup middleware `api`. Middleware grup **hanya jalan kalau route-nya ketemu** — jadi 404 dari URL salah ketik tidak membawa header, padahal DEC-003 meminta header ada di semua response. Client yang kehilangan offset ikut salah menampilkan timer. Dipindah jadi middleware **global** paling luar, dengan penjagaan supaya Admin Web (Tahap 3B) tidak ikut disentuh.

**Manual test**
```
php artisan serve --host=0.0.0.0 --port=8000
curl -i http://127.0.0.1:8000/api/v1/health      -> 200 + X-Server-Time + database:"ok"
curl -i http://127.0.0.1:8000/api/v1/salah       -> 404 {"error":{"code":"NOT_FOUND"}} + X-Server-Time
```

**Kontrak diperbarui — perlu dibaca tim Flutter**
- `CHANGELOG.md` **DRAFT 5**: `console_type` kini **memengaruhi harga** (DEC-019) — membalik catatan DRAFT 4.
- `CHANGELOG.md` **DRAFT 5b**: penegasan idempotency — hanya 2xx disimpan, key wajib UUID v4, key di-scope per pemakai, replay dapat `server_time` baru.

**Known issues**
- Composer belum masuk PATH; dipanggil lewat `php C:\composer\composer.phar`.
- Baris `idempotency_keys` kedaluwarsa belum dibersihkan — menyusul bersama scheduler (langkah 12).
- Error code untuk swap antar tipe konsol (DEC-021) belum ada di API.md §11.

**Next step**
- **Langkah 3**: migration semua entity (PRD §22) + tipe konsol (DEC-019) + 3 role (DEC-020), lalu seeder ST01–ST06.

---

### 2026-10-07 — [Backend] Langkah 3: schema + seeder Tahap 0

**Files changed**
- `app/Enums/` (7): `UserRole` `SessionStatus` `SessionMode` `SessionItemType` `PaymentMethod` `FnbOrderStatus` `StationStatus`
- `app/Models/` (14): `User` `StationType` `Station` `Package` `Customer` `Membership` `BillingSession` `SessionItem` `Payment` `FnbProduct` `FnbOrder` `FnbOrderItem` `Device` `Shift` `AuditLog`
- `app/Models/Concerns/HasUuidKey.php` ditulis ulang
- `database/seeders/`: `DatabaseSeeder` `UserSeeder` `MasterDataSeeder` `FnbSeeder`
- `database/factories/UserFactory.php` (email → username + role)
- `config/session.php`, `.env`/`.env.example` (`SEED_PASSWORD`)

**DB changes — 24 tabel, 16 entity Tahap 0**
| Migration | Isi |
|---|---|
| `0001_01_01_000000_create_users_table` (diubah) | `users` username/role/is_active + `web_sessions` |
| `2026_10_07_150000_create_master_data_tables` | `station_types` `stations` `packages` `customers` `memberships` |
| `2026_10_07_150100_create_session_tables` | `shifts` `sessions` `session_items` `payments` |
| `2026_10_07_150200_create_fnb_tables` | `fnb_products` `fnb_orders` `fnb_order_items` |
| `2026_10_07_150300_create_devices_table` | `devices` |
| `2026_10_07_150400_create_audit_logs_table` | `audit_logs` |

**Seed:** 3 user (owner/admin/operator1) · 2 tipe konsol · ST01–ST06 · 6 paket · 7 menu F&B · 1 member contoh. Aman dijalankan ulang (`updateOrCreate`) karena pindah VPS nanti memakai `migrate --seed` (DEC-002).

**Tests — 37 lulus, 129 assertion** (sebelumnya 15)
- `hourly_rate`: 1 jam, 2 jam, pembulatan ke atas 65000/3jam → 21667, paket 30 menit.
- DEC-020: hanya OWNER boleh ubah tarif; ADMIN tidak.
- `AVAILABLE` bukan status session · hanya ACTIVE/WARNING orderable (tutup ghost order T05) · EXPIRED masih extendable (grace DEC-007) · transisi status F&B.
- Schema: 16 entity ada · `sessions` milik billing · tidak ada pivot `session_customers` (DEC-008) · PK UUID v4 · tarif beda antar tipe konsol · paket nama sama boleh beda tipe · seeder idempoten.

---

### Tiga hal yang perlu diketahui tim

**1. Nama tabel `sessions` bentrok — Laravel vs PRD §22**

Laravel membuat tabel `sessions` untuk session login web. PRD §22 memakai nama `sessions` untuk session billing. Session web dipindah ke **`web_sessions`** (`config/session.php` ikut diubah); `sessions` tetap milik billing sesuai PRD. Model-nya diberi nama kelas **`BillingSession`** supaya tidak tertukar dengan `Session` milik Laravel — nama tabelnya tetap `sessions`.

**2. Harga dibekukan di `sessions`, tidak diambil ulang dari `packages`**

Kolom `package_name` `package_duration_minutes` `package_price` `hourly_rate` disalin ke baris session saat dibuat.

Alasannya DEC-019/020: owner boleh mengubah tarif kapan saja dari aplikasi kasir. Tanpa snapshot, mengubah harga paket akan mengubah tagihan session **yang sedang berjalan** — termasuk harga extend, karena rumus DEC-007 memakai `hourly_rate`. Customer sudah disebutkan harga di depan; harga itu tidak boleh bergerak di tengah sesi. Hal yang sama dilakukan pada `fnb_order_items` (nama + harga menu dibekukan).

**3. Entity yang sengaja BELUM dibuat**

PRD §22 menyebut `bookings` `expenses` `targets` `notifications` `backups`. Semuanya **tidak** dibuat sekarang, bukan karena terlupa:
- `bookings` butuh grace period, late arrival, cancellation/refund yang semuanya masih TBD di PRD §35 — kolomnya akan jadi tebakan.
- `expenses`/`targets` butuh formula profit/margin (OD-009).
- `notifications` butuh provider & consent (PRD §35), `backups` butuh retention (PRD §35).

Semuanya milik Tahap 3, dan menambah tabel lewat migration saat aturannya sudah jelas lebih murah daripada membongkar kolom yang salah tebak.

**Known issues**
- `enrollment_code` (pairing TV) belum ada tabelnya — alurnya wewenang Admin, Tahap 3B. `devices` sendiri sudah siap.
- Baris `idempotency_keys` kedaluwarsa belum dibersihkan (menyusul bersama scheduler).
- Error code swap antar tipe konsol (DEC-021) belum ada di API.md §11.
- Harga seed = **data test**, bukan tarif Amor Gaming Space.

**Manual test**
```
php artisan migrate:fresh --seed
php artisan test
```

**Next step**
- **Langkah 4**: auth + RBAC — `POST /auth/login`, `GET /auth/me`, `POST /auth/logout` dengan 3 role.

---

### 2026-10-07 — [Backend] Langkah 4: auth + RBAC tiga role

**Files changed**
- `app/Enums/Permission.php` (17 permission) + `UserRole::permissions()`
- `app/Http/Controllers/Api/V1/AuthController.php`
- `app/Http/Requests/Api/V1/LoginRequest.php`
- `app/Http/Middleware/EnsureUserIsActive.php` (alias `active.user`)
- `app/Providers/AuthServiceProvider.php` — Gate per permission + rate limiter
- `app/Support/Audit/AuditLogger.php` + `AuditAction.php`
- `app/Support/Presenters/UserPresenter.php`
- `app/Models/User.php` (HasFactory dikembalikan), `routes/api.php`, `bootstrap/app.php`, `bootstrap/providers.php`

**DB changes**
- `personal_access_tokens` diubah: `morphs` → **`uuidMorphs`** (lihat temuan di bawah).

**API/Events**
| Endpoint | Keterangan |
|---|---|
| `POST /api/v1/auth/login` | tanpa auth, throttle 5/menit/IP |
| `GET /api/v1/auth/me` | token + `active.user` + throttle 120/menit |
| `POST /api/v1/auth/logout` | mencabut token yang dipakai saja |

**Tests — 59 lulus, 239 assertion** (sebelumnya 37)
- Login: bentuk response lengkap · `active_shift` null dan terisi · password salah 401 · akun nonaktif 403 · validasi 422 · throttle 429.
- Token: `/auth/me` butuh token · bentuk `user` identik dengan login · logout mencabut token yang dipakai · logout **tidak** mematikan token perangkat lain · akun dinonaktifkan setelah login langsung kehilangan akses.
- Audit: login sukses & gagal tercatat · nama/role aktor dibekukan · percobaan login username tak terdaftar tetap tercatat.
- RBAC: setiap permission punya Gate · hanya OWNER lolos `pricing.manage` (ADMIN ditolak) · operator punya pekerjaan kasir · operator **belum** boleh daftar member (OD-014) · owner = admin + 1 permission · user nonaktif tidak lolos Gate apa pun.

---

### Empat bug nyata yang ketangkap test

**1. `personal_access_tokens` tidak kompatibel UUID**

`php artisan install:api` membuat kolom `tokenable_id` bertipe integer (`morphs`), sedangkan primary key `users` adalah UUID (API.md §1). Login 500 dengan *"Incorrect integer value"* tepat di baris pembuatan token. Diubah ke `uuidMorphs`.

**2. Login dengan username tak terdaftar → 500, bukan 401**

Untuk mencegah timing attack, `Hash::check` dijalankan juga saat user tidak ada, memakai hash pembanding. Hash pembanding yang saya tulis bukan bcrypt yang sah, dan `Hash::check` melempar *"This password does not use the Bcrypt algorithm"*. Akibatnya username yang tidak ada menjawab 500, sekaligus **tidak tercatat di audit** — percobaan login gagal justru yang paling perlu tercatat. Sekarang hash pembanding dibuat `Hash::make(Str::random(32))` dengan cost yang sama seperti hash asli.

**3. `can:` middleware menghasilkan `SERVER_ERROR`, bukan `FORBIDDEN`**

Middleware `can:` melempar `AccessDeniedHttpException`, bukan `AuthorizationException`, jadi pemetaan exception per-kelas melewatkannya. Client menerima `SERVER_ERROR` untuk penolakan permission yang wajar — padahal kontrak §11 mewajibkan client menangani `FORBIDDEN`. Pemetaan diubah berdasarkan **status HTTP**, bukan kelas, sehingga 401/403/404/429 dari sumber mana pun tetap memakai error code kontrak.

**4. Test lolos padahal token sudah dicabut (false negative)**

Guard menyimpan user yang sudah di-resolve, dan dalam test satu container dipakai beberapa request. Akibatnya token yang sudah dicabut tampak masih sah, dan dua test lolos padahal seharusnya gagal. Ditambah `forgetGuards()` antar request. Di produksi tidak ada masalah ini karena setiap request punya container sendiri.

---

### Keputusan implementasi

- **Permission diturunkan dari role, bukan ditempel ke token.** Kalau permission dibekukan di token Sanctum, operator yang dinaikkan jadi owner harus logout dulu, dan yang diturunkan tetap punya akses lama sampai token kedaluwarsa.
- **`active.user` dipasang bersama `auth:sanctum` di grup route**, bukan per endpoint — route yang lupa memasangnya akan jadi celah.
- **Pesan error login sama** untuk username salah dan password salah, supaya tidak bisa dipakai memetakan username yang terdaftar.
- **Logout hanya mencabut token yang dipakai.** Operator bisa pakai tablet dan laptop bersamaan saat pengujian.
- **`permissions` di response hanya untuk menyembunyikan tombol.** Penolakan tetap di server (PRD §24).

**Known issues**
- Rate limit 120/menit/user dipasang di `/auth/me` dan `/auth/logout`; endpoint lain menyusul saat ditulis.
- `Permission::AUDIT_READ` dan `PRICING_MANAGE` sudah ada Gate-nya tapi belum ada endpoint yang memakainya.

**Manual test**
```
POST /api/v1/auth/login {"username":"owner","password":"password"}      -> token + 17 permission
GET  /api/v1/auth/me (Bearer)                                           -> user + active_shift null
POST /api/v1/auth/login {"username":"operator1","password":"password"}  -> 14 permission, tanpa pricing.manage
```

**Next step**
- **Langkah 5**: master data read-only — `GET /stations`, `GET /packages`, `GET /customers`.

---

### 2026-10-08 — [Backend] Langkah 5: mesin state + billing engine + extend + payment

**Keputusan yang dibuka lebih dulu** (dua OD lama dijawab user, tiga DEC baru)

| | |
|---|---|
| **DEC-023** | Overstay Prepaid: timer jalan terus, kelebihan ditagih saat checkout. **`EXPIRED` jadi penanda, bukan penghenti** |
| **DEC-024** | Sisa waktu Prepaid hangus; hanya member yang bisa menyimpannya |
| **DEC-025** | Sisa waktu member saat pindah tipe konsol dikonversi senilai rupiah ke menit tarif baru |

OD-001 dan OD-020 ditutup. Dua OD baru dibuka: **OD-021** (toleransi pembulatan
overstay) dan **OD-022** (biaya & alur daftar member).

**Dikerjakan**
- `SessionStatus` dapat `allowedNext()` / `canTransitionTo()` / `isFinal()` / `isRunning()` —
  satu tempat yang tahu urutan status, pola sama dengan `FnbOrderStatus`
- `app/Support/Billing/`: `DurationRounding` (DEC-009), `HalfHourPricing`,
  `ExtendPolicy` (DEC-007), `OverstayPolicy` (DEC-023), `SessionTotals`, `DocumentNumber`
- `BillingSession` dapat `transitionTo()`, `totals()`, `entitledMinutes()`,
  `actualMinutes()`, `overstayPrice()`, `isExtendable()`, `extendDeadlineAt()`
- `app/Services/`: `SessionService`, `PaymentService`, `ExtendService` — semuanya
  dalam transaksi dengan `lockForUpdate` pada baris yang diperebutkan
- `SessionPresenter` — satu bentuk objek `session` untuk semua response & event
- Endpoint baru: `GET /sessions`, `GET /sessions/{id}`, `POST /sessions`,
  `POST /sessions/{id}/payments`, `POST /sessions/{id}/extend` (4 → 9 endpoint)

**Keputusan teknis yang perlu diingat**
- **Harga extend dan harga overstay memakai rumus yang sama** (`HalfHourPricing`).
  Kalau dipisah, 30 menit yang sama bisa beda tagihan lewat dua jalur, dan
  operator tidak akan bisa menjelaskannya ke customer.
- **Rental selalu jadi item Open Tab**, termasuk Prepaid. Kalau rental hanya hidup
  sebagai kolom di sesi, `balance_due` tidak punya apa pun untuk ditagih saat
  pembayaran pertama.
- **Paket divalidasi harus setipe konsol dengan station** (DEC-019). Paket PS4 di
  station PS5 akan membekukan tarif yang salah untuk seluruh sesi.
- **`transitionTo()` satu-satunya pintu ubah status.** Menulis `$session->status = ...`
  langsung melewati penjagaan PRD §11 dan sesi bisa selesai tanpa pernah dibayar.
- **Overstay tidak memakai lantai 30 menit**, beda dengan rounding Postpaid —
  kelebihan 2 menit tidak boleh ditagih setengah jam (OD-021).

**Tests**
- **54 unit test lulus, 125 assertion** (sebelumnya 36) — rounding DEC-009 termasuk
  empat contoh wajib 35→30, 63→60, 70→90, 95→90; grace DEC-007 termasuk penolakan
  di menit ke-11; overstay DEC-023; transisi status; totals Open Tab
- **36 feature test baru BELUM dijalankan** — lihat Known issues

**Known issues**
- **Feature test belum terbukti.** Worktree ini tidak punya `.env` dengan password
  MySQL, jadi `cempaka_billing_test` tidak bisa diakses. `AuthTest` lama (15 test)
  ikut gagal dengan error yang sama, jadi ini soal lingkungan, bukan kode. Perbaikannya
  satu baris: `cp ../../../backend/.env backend/.env` dari root worktree.
- Scheduler yang memindahkan ACTIVE → WARNING → EXPIRED belum ada, jadi status
  tidak bergerak sendiri. `extendable` tetap benar karena dihitung dari `end_at`.
- Overstay sudah dihitung dan diuji, tapi belum dipasang ke checkout (checkout
  belum ditulis).
- Belum ada broadcast Reverb — `session.started` / `updated` / `extended` menyusul.

**Manual test**
```
POST /api/v1/sessions           {station_id, package_id, mode:"PREPAID"}   -> 201 PENDING_PAYMENT, end_at null
POST /api/v1/sessions/{id}/payments {method:"CASH", amount:20000}          -> 201 ACTIVE, end_at terisi
POST /api/v1/sessions/{id}/extend   {duration_minutes:30}                  -> 200 price 10000, end_at +30
POST /api/v1/sessions/{id}/extend   {duration_minutes:45}                  -> 422 EXTEND_DURATION_INVALID
(tunggu 11 menit lewat end_at) POST .../extend                             -> 409 EXTEND_GRACE_EXPIRED
```
Semua POST wajib header `Idempotency-Key: <uuid v4>`.

**Next step**
- Jalankan 36 feature test setelah `.env` tersedia, perbaiki yang gagal.
- **Langkah 6**: master data read-only — `GET /stations`, `GET /packages`, `GET /customers`.

---

### 2026-10-08 — [Backend] Langkah 6: F&B, Swap, Checkout, Reverb, Scheduler, Golden Path

**Keputusan baru**

**DEC-026** — saldo member. User melengkapi OD-022: *"sisa waktu berapapun
disimpan di akunnya, nanti bisa dipakai dan digabungkan dengan tambahan biling
lainnya."* Tiga hal yang dikunci: tidak ada minimum, saldo melekat ke customer
(bukan sesi), dan saldo mengurangi **seluruh** Open Tab — bukan hanya rental.
Disimpan dalam **rupiah** (DEC-019 membuat menit tidak punya nilai tetap) sebagai
**buku besar** `customer_credits`, bukan satu kolom saldo (PRD §24 butuh jejak).

**Dikerjakan**
- Migration `customer_credits` + `CustomerCredit` + `CustomerCreditType` (entity ke-17)
- `FnbService` + 4 endpoint: `GET /fnb/products`, `GET /fnb/orders`,
  `POST /sessions/{id}/fnb/orders`, `POST /fnb/orders/{id}/status`
- `SwapService` + `POST /sessions/{id}/swap` — atomic, dua station dikunci
- `CheckoutService` + `POST /sessions/{id}/checkout` — overstay, saldo member, struk
- `CheckoutBilling` (murni, bisa diuji tanpa DB)
- Laravel Reverb terpasang; 8 event + 3 channel + `POST /broadcasting/auth`
- `sessions:reconcile` + jadwal tiap menit
- Koleksi Postman golden path: `docs/postman/cempaka-tahap0.postman_collection.json`
- Endpoint 9 → 15

**Keputusan teknis yang perlu diingat**
- **Rental Postpaid dikurangi menit extend.** Postpaid menagih dari durasi aktual
  (DEC-009) sementara extend tetap item sendiri (PRD §12) — dua aturan itu tumpang
  tindih dan akan menagih 30 menit yang sama dua kali. Totalnya sekarang tetap
  `rounded(aktual)`, hanya dibagi antara rental dan extend. **Ini turunan, bukan
  keputusan user** — kalau salah baca, yang berubah angka tagihan.
- **Overstay hanya untuk Prepaid.** Postpaid sudah menagih durasi aktual, jadi
  tidak ada kelebihan yang belum tertagih.
- **`use_credit` default `false`.** Memakai saldo harus keputusan sadar operator
  di depan customer, bukan perilaku diam-diam.
- **Pembayaran checkout harus persis `balance_due`.** Kurang dan lebih sama-sama
  ditolak — V1 tidak mencatat kembalian.
- **Order F&B yang dibatalkan menghapus `session_item`-nya** kalau belum dibayar.
  Kalau sudah dibayar, barisnya dibiarkan: V1 tidak punya refund.
- **`broadcasting/auth` pakai `auth:sanctum`**, bukan parameter `channels:` di
  `withRouting` — parameter itu memakai guard `web`, dan Flutter/Kotlin datang
  dengan Bearer token.

**Tests**
- **66 unit test lulus, 156 assertion** (sebelumnya 54). Tambahan: `CheckoutBillingTest`
  — termasuk kasus yang membuktikan menit extend tidak tertagih dua kali.
- **36 feature test baru ditulis** (F&B 11, Swap 10, Checkout 13, Golden Path 2),
  total 118 di repo. **Semuanya belum dijalankan.**

**Known issues**
- **Semua feature test masih belum terbukti.** Worktree ini tidak punya `.env`
  berisi password MySQL. Perbaikannya: `cp ../../../backend/.env backend/.env`
  dari root worktree, lalu `php artisan migrate:fresh --seed`.
- **Golden path Postman belum dijalankan** — sama, menunggu DB.
- `device.heartbeat` punya kelas event dan payload, tapi belum ada yang memicunya:
  `POST /devices/heartbeat` milik Tahap 2.
- Channel `private-station.{code}` belum bisa di-subscribe TV — guard
  `X-Device-Token` menyusul di Tahap 2.
- Throttle broadcast REALTIME.md §7 (debounce `session.updated` 500 ms) belum dipasang.
- **`shift_id` selalu NULL di semua payment dan session.** Endpoint `POST /shifts/open`
  belum ada, jadi `activeShift()` tidak pernah mengembalikan apa pun. Akibatnya
  rekonsiliasi kas per shift (PRD §20) belum bisa dijalankan sama sekali, padahal
  kolomnya sudah terisi di schema. Harus beres sebelum dipakai untuk uang nyata.

**Manual test**
```
php artisan migrate:fresh --seed
php artisan serve --host 0.0.0.0
php artisan schedule:work          # terminal lain
php artisan reverb:start           # terminal lain, kalau ingin melihat event
```
Lalu import `docs/postman/cempaka-tahap0.postman_collection.json`, isi `base_url`,
`station_id`, `package_id`, `product_id`, jalankan Collection Runner berurutan.

**Next step**
1. Isi `.env`, jalankan 118 feature test, perbaiki yang gagal.
2. Jalankan golden path dari Postman — ini exit criteria Tahap 0.
3. Master data read-only: `GET /stations`, `GET /packages`, `GET /customers`.

---

### 2026-10-08 — [Backend] Verifikasi: seluruh test dijalankan, golden path lulus

Sesi sebelumnya menulis kode tanpa bisa membuktikannya — worktree tidak punya
`.env`. Ternyata file-nya ada di folder kerja utama; tinggal disalin.

**Hasil**

| | |
|---|---|
| Unit | **66 lulus** |
| Feature | **118 lulus** |
| Total | **184 lulus, 640 assertion, 12 detik** |
| Golden path HTTP | **33/33 lulus** |

**Tiga bug ditemukan — semuanya di test, bukan di aplikasi**

1. `FnbOrderTest::session()` dan `SessionPaymentTest::session()` menabrak
   `session()` milik `Illuminate\Foundation\Testing\TestCase` yang bersifat
   public. PHP menolak menurunkan visibility-nya → fatal error sebelum satu
   test pun jalan. Diganti `makeSession()`.
2. `SessionSwapTest::swap()` menabrak `swap()` milik TestCase (protected,
   dari `InteractsWithContainer`). Diganti `doSwap()`.
3. `SessionPaymentTest::test_tanpa_idempotency_key_ditolak` dapat 409 bukan
   400. Penyebabnya `withHeaders()` Laravel **bertahan antar request dalam
   satu test**, jadi `Idempotency-Key` dari pembuatan sesi masih menempel dan
   yang teruji justru "key dipakai ulang". Ditambah `flushHeaders()`.

Tidak ada satu pun kode aplikasi yang berubah untuk membuat test hijau.

**Golden path dijalankan dari luar**

`php artisan serve` pada database terpisah (`cempaka_billing_golden`, dibuat
dan dihapus lagi supaya data dev tidak tersentuh), lalu 33 pemeriksaan lewat
HTTP sungguhan:

```
start Prepaid -> tolak tanpa Idempotency-Key -> tolak station terpakai
-> bayar -> tolak bayar lebih -> F&B -> antrian PENDING..DELIVERED
-> tolak lompat status -> tolak extend 45 menit -> extend 30 menit
-> swap ST01->ST02 (end_at & session_id tidak berubah) -> tolak kurang bayar
-> checkout -> tolak checkout ulang
```

Struk `INV-20261008-0001`, grand total 47.500 (rental 25.000 + F&B 10.000 +
extend 12.500). Angkanya cocok dengan hitungan manual.

**Yang masih BELUM terbukti lewat HTTP:** perpindahan `WARNING` dan `EXPIRED`,
karena curl tidak bisa memajukan jam satu jam. Keduanya terbukti di
`GoldenPathTest` yang memakai `travelTo()`, dan `sessions:reconcile` ikut
dipanggil di sana.

**Known issues**
- `shift_id` masih selalu NULL — `POST /shifts/open` belum ada.
- `GET /stations` dan `GET /packages` belum ada, jadi golden path HTTP masih
  mengambil `station_id`/`package_id` langsung dari database. Exit criteria
  ROADMAP menuntut "tanpa sentuh DB manual" — baru terpenuhi penuh setelah
  master data read-only selesai.
- Throttle broadcast (REALTIME.md §7) belum dipasang.

**Next step**
1. `POST /shifts/open` + `close` + `GET /shifts/current` — supaya uang bisa
   dihubungkan ke yang jaga.
2. Master data read-only: `GET /stations`, `GET /packages`, `GET /customers`.

---

### 2026-10-08 — [Backend] Langkah 7: shift kasir + customer + membership

**Lima keputusan user sekaligus**

| | |
|---|---|
| **DEC-027** | Operator **boleh** mendaftarkan member di kasir (menjawab OD-014) |
| **DEC-028** | Diskon **hanya owner** (menjawab OD-006 bagian diskon) |
| **DEC-029** | Biaya daftar member **Rp 10.000**, sementara |
| **DEC-030** | Warning di TV = **overlay kanan atas** (menjawab OD-004 → membuka Tahap 2) |
| **DEC-031** | Struk: layar + cetak opsional + kirim WA untuk member (menjawab OD-010) |

DEC-027 membuka jalan buntu yang ditemukan kemarin: DEC-024 meminta operator
menawarkan membership saat checkout, tapi operator tidak punya permission-nya.

**Dikerjakan**
- `ShiftService` + `POST /shifts/open`, `POST /shifts/{id}/close`, `GET /shifts/current`
- `MembershipService` + `GET /customers`, `POST /customers`,
  `POST /customers/{id}/membership`
- `config/billing.php` — `membership_fee`, supaya angkanya tidak dipatri di kode
- Permission: `CUSTOMER_CREATE` pindah ke operator; `DISCOUNT_MANAGE` baru, owner saja
- Error code baru: `SHIFT_ALREADY_OPEN`, `SHIFT_NOT_OPEN`, `CUSTOMER_ALREADY_MEMBER`
- Endpoint 15 → 21

**Keputusan teknis yang perlu diingat**
- **Selisih kas tidak menghalangi penutupan shift.** Shift yang tidak bisa
  ditutup karena selisih akan membuat operator mengarang angka supaya bisa
  pulang. Selisihnya dicatat di audit, bukan dipaksa nol.
- **Selisih kas tidak disimpan sebagai kolom** — nilainya turunan
  (`closing − opening − cash masuk`), dan menyimpannya berarti ada dua angka
  yang bisa berbeda. Yang perlu bertahan adalah jejaknya di `audit_logs`.
- **Shift orang lain hanya boleh ditutup admin ke atas.** Operator yang lupa
  menutup shift harus bisa dibereskan tanpa menunggu dia kembali, tapi bukan
  oleh sesama operator.
- **Mendaftar member sekalian menautkan sesi Walk-in ke customer itu.** Tanpa
  penautan, sesi tetap tanpa `customer_id` dan sisa waktunya tidak masuk ke akun
  siapa pun saat checkout — persis masalah yang DEC-024 ingin selesaikan.
- **Biaya member masuk Open Tab sesi berjalan**, bukan transaksi terpisah.
  Customer sudah berdiri di meja kasir dengan satu tagihan di depan mata.
- **`summary.rental` termasuk extend** — keduanya penjualan waktu bermain.
  Dasar `rental`/`fnb` memakai nilai transaksi; itu masih OD-013.

**Tests**
- **208 lulus, 721 assertion** (sebelumnya 184). Tambahan: `ShiftTest` 12,
  `CustomerMembershipTest` 11, plus `RbacTest` disesuaikan DEC-027/028.
- `test_alur_lengkap_jadi_member_lalu_sisa_waktu_tersimpan` membuktikan alur
  yang kemarin buntu: Walk-in bayar 1 jam, berhenti menit ke-40, daftar member
  Rp 10.000, checkout — sisa 20 menit senilai 6.666 masuk saldo, tidak hangus.

**Known issues**
- `GET /stations` dan `GET /packages` masih belum ada, jadi golden path HTTP
  masih mengambil id dari database. Exit criteria ROADMAP ("tanpa sentuh DB
  manual") baru terpenuhi penuh setelah itu.
- `DISCOUNT_MANAGE` sudah ada Gate-nya tapi belum ada endpoint diskon.
- Throttle broadcast (REALTIME.md §7) belum dipasang.
- Pengiriman struk ke WA (DEC-031) belum dikerjakan — caranya masih OD-023.

**Next step**
- `GET /stations` + `GET /packages` — menutup butir terakhir master data dan
  membuat golden path benar-benar bebas dari database.

---

### 2026-10-08 — [Backend] DEC-033: waktu habis berarti berhenti (pembatalan DEC-023)

**Keputusan user berbalik dalam satu hari.** Pagi: *"timer jalan terus,
kelebihan ditagih di checkout"* (DEC-023). Sore: *"kalau jamnya sudah selesai ya
TV-nya mati... tidak ada toleransi, kalau dia bayar 1 jam bisa lebih mainnya,
tidak bisa."* Ditanyakan ulang karena bertentangan; user menegaskan yang baru,
dan menambahkan bahwa extend setelah habis juga tidak boleh.

**Yang dicabut**
- **DEC-023 seluruhnya.** `OverstayPolicy` dan `OverstayPolicyTest` **dihapus**,
  bukan dimatikan. Cabang overstay di `CheckoutBilling` dan item `ADJUSTMENT`
  "Kelebihan waktu" di `CheckoutService` ikut hilang.
- **Grace 10 menit DEC-007.** Extend sekarang hanya boleh `now ≤ end_at`.
  Rumus harga, kelipatan 30 menit, dan `end_at_baru = end_at_lama + durasi`
  **tetap berlaku**.
- **OD-021** (toleransi pembulatan overstay) kehilangan objeknya dan ditutup.

**Perubahan kode**
- `SessionStatus`: `EXPIRED` tidak lagi `isExtendable()` maupun `isRunning()`,
  dan satu-satunya transisi keluarnya sekarang `CHECKOUT`.
- `ExtendPolicy`: `isWithinGrace()` → `isWithinWindow()`; `deadlineFor()`
  mengembalikan `end_at` apa adanya.
- `DurationRounding`: parameter `applyMinimum` dihapus — hanya overstay yang
  memakainya, dan parameter yang tidak dipakai siapa pun mengundang
  pemakaian yang salah.
- `CheckoutBilling`: `billable_minutes` Prepaid = hak waktu (paket + extend),
  tidak lagi ditambah menit kelebihan.
- Error code `EXTEND_GRACE_EXPIRED` **dipertahankan namanya** walau artinya
  berubah jadi "waktunya sudah lewat" — mengganti nama akan memaksa client
  membongkar daftar error yang sudah disalin.

**Tests**
- **200 lulus, 707 assertion** (sebelumnya 208/721). Turun karena 8 test
  overstay dihapus, bukan karena ada yang dilewati.
- 20 test gagal saat pertama dijalankan — semuanya memang mengunci aturan lama.
  Diperbaiki satu per satu, bukan dilonggarkan.

**Biaya yang perlu dicatat**
Instruksi ke Kotlin TV Agent berbalik dua kali dalam satu hari: CHANGELOG
DRAFT 6 bilang TV **tidak boleh** mati saat waktu habis; DRAFT 9 bilang TV
**harus** mati. Kalau rekan yang memegang Kotlin sudah mengerjakan yang pertama,
pekerjaan itu terbuang — akibat perubahan keputusan, bukan kesalahan
implementasi. Lebih murah berubah sekarang daripada setelah dipakai di lokasi.

**Yang jadi lebih sederhana**
Mesin billing kehilangan satu cabang penuh. `EXPIRED` kembali punya satu arti
tunggal dan tidak perlu lagi dijelaskan sebagai "penanda, bukan penghenti" di
setiap tempat.

**Known issues**
- Sisa waktu member dihitung dari kapan sesi **ditutup**, bukan kapan customer
  benar-benar berhenti. Operator yang menunda checkout mengurangi saldo member.
  Sudah ada testnya (`test_checkout_terlambat_tidak_menghapus_sisa_waktu`)
  sebagai catatan batas, belum diputuskan apakah perlu diperbaiki.

**Next step**
- `GET /stations` + `GET /packages`.

---

### 2026-10-08 — [Backend] DEC-034: Postpaid tidak punya batas waktu

**Ditemukan dari pertanyaan user**, bukan dari test: *"apakah sudah diterapkan
kalau orang main dulu berapapun, lalu kalau mau bayar baru TV-nya mati?"*

Jawabannya **belum**. Kontrak menulis Postpaid mendapat
`end_at = now + durasi paket`, jadi Postpaid ikut dipotong persis seperti
Prepaid dan bedanya cuma kapan membayar. Kalimat itu ditulis sebelum maksud
Postpaid dijelaskan — salah tangkap dari awal, bukan keputusan yang pernah
diambil. User memilih **tanpa batas**.

**Yang berubah**
- `end_at` Postpaid sekarang `null`. Scheduler melewatinya, jadi tidak pernah
  `WARNING` maupun `EXPIRED`. TV baru berhenti saat operator menutup sesi.
- Baris `RENTAL` Postpaid **tidak dibuat saat start**. Lahir saat checkout
  dengan angka final.
- `totals.rental` Postpaid dihitung **berjalan** dari waktu terpakai, memakai
  `CheckoutBilling` yang sama dengan checkout — satu rumus, bukan dua.
- Extend tidak berlaku untuk Postpaid: tidak ada `end_at` yang bisa digeser.

**Kenapa baris rental tidak dibuat di awal**

Kalau dibuat dengan harga paket, operator akan melihat tagihan 25.000 untuk
customer yang baru main 5 menit — dan menagihkannya. Angka yang ditampilkan
harus angka yang benar saat itu juga, bukan angka yang kebetulan tersimpan.

**Tests**
- **208 lulus, 761 assertion.** `PostpaidOpenEndedTest` (8 test) menguji hal
  yang paling mudah salah: sesi tidak pernah berhenti sendiri walau scheduler
  dijalankan 6 jam kemudian, dan tagihan berjalan benar-benar bertambah
  (10.000 di menit 0 → 20.000 di menit 45 → 30.000 di menit 90).
- 14 test lama disesuaikan. `SessionExtendTest` dan `SessionSwapTest` sekarang
  memakai sesi **Prepaid yang sudah dibayar** sebagai sesi bertimer, karena
  Postpaid tidak punya `end_at` lagi.

**Known issues**
- **OD-002 naik jadi mendesak.** Tanpa batas waktu, kerugian kalau customer
  kabur tidak terbatas lagi. Dulu paling banyak sebesar durasi paket.
- Sisa waktu member masih dihitung dari kapan sesi ditutup, bukan kapan customer
  berhenti (catatan dari entry sebelumnya, belum diperbaiki).

**Next step**
- `GET /stations` + `GET /packages`.

---

### 2026-10-09 — [Backend] DEC-035: struk ke WhatsApp lewat tautan `wa.me`

User memilih yang gratis. Operator menekan tombol di tablet, WhatsApp terbuka
dengan pesan sudah terisi, operator menekan kirim.

**Pekerjaan backend-nya hampir nol — kecuali satu hal.** Tautan dibentuk Flutter
dari objek `receipt` yang sudah lengkap. Yang tetap perlu server adalah bentuk
nomornya: operator mengetik `0812-3456-7890`, tautan `wa.me` butuh
`6281234567890`.

**Dikerjakan**
- `App\Support\Phone::toWhatsApp()` + 6 unit test
- `customer.phone_wa` di response — `null` kalau nomor kosong atau terlalu pendek
- `phone` yang tersimpan tidak diubah: nomor yang sudah "dirapikan" membuat
  pencarian gagal saat operator mengetik ulang bentuk yang sama

**Kenapa di server, bukan di Flutter:** Admin Web (Tahap 3B) akan butuh aturan
yang sama. Satu tempat yang tahu caranya, bukan dua yang bisa berbeda.

**Konsekuensi yang perlu diketahui pemilik:** pengirimannya manual, dan sistem
tidak menyimpan bukti bahwa struknya terkirim. Kalau nanti butuh otomatis atau
butuh jejak terkirim, pindah ke WhatsApp Business API adalah keputusan baru —
bukan perbaikan.

**Tests** — 214 lulus, 774 assertion.

**Next step** — tiga endpoint terakhir Tahap 0: `GET /stations`, `GET /packages`,
`POST /sessions/{id}/cancel`.

---

### 2026-10-09 — [Backend] Tiga endpoint terakhir — TAHAP 0 SELESAI

**Dikerjakan**
- `GET /stations` — dashboard dalam satu panggilan: station, sesi aktif, status
  TV. `meta.offline_threshold_seconds` ikut dikirim.
- `GET /packages` — filter `station_id` / `station_type_id` / `only_active`,
  plus `station_type_id` + `console_type` di tiap paket.
- `POST /sessions/{id}/cancel` — batal dari `PENDING_PAYMENT`.
- Endpoint 21 → 24. Error code baru `SESSION_HAS_PAYMENT`.

**Exit criteria ROADMAP akhirnya terpenuhi penuh**

Golden path dijalankan ulang dari luar lewat HTTP — **38 pemeriksaan, nol
gagal**, dan kali ini **tanpa satu pun id diambil dari database**. Semuanya dari
`GET /stations`, `GET /packages?station_id=`, dan `GET /fnb/products`, persis
seperti yang akan dilakukan tablet.

Alurnya: login → buka shift → baca station & paket → start Prepaid → **batal** →
start lagi di station yang sama → bayar → daftar member → F&B → antrian dapur →
extend → swap → checkout → cek saldo member → tutup shift → station kosong.

**Satu bug ditemukan — oleh golden path, bukan oleh test**

`CancelService` memeriksa pembayaran **sebelum** status. Akibatnya sesi yang
sudah berjalan ditolak dengan "sesi ini sudah menerima pembayaran" padahal
alasan sebenarnya "sesi sudah berjalan, selesaikan lewat checkout". Operator
akan mencari uangnya alih-alih menekan tombol yang benar.

Lolos dari test karena test memakai sesi Postpaid yang belum dibayar — di sana
kedua pemeriksaan memberi jawaban yang sama. Urutannya dibalik dan test
regresinya ditambahkan.

**Throttle broadcast sengaja ditunda — ini keputusan, bukan kelalaian**

`REALTIME.md` §7 meminta `session.updated` di-*debounce* 500 ms per sesi.
Implementasi naif (buang event yang datang dalam 500 ms terakhir) adalah
**throttle**, bukan debounce, dan bisa membuang event **terakhir** — dashboard
operator lalu menampilkan tagihan basi sampai ada event berikutnya. Itu lebih
berbahaya daripada rebuild berlebihan.

Debounce yang benar butuh job tertunda yang membaca state terbaru saat berjalan,
dan itu butuh queue worker yang belum ada di Tahap 0 (DEC-002 — semuanya lokal).
Ditunda sampai Reverb benar-benar jalan di bawah beban nyata dan queue worker
sudah ada.

**Tests** — 233 lulus, 838 assertion. Tambahan: `MasterDataTest` (10),
`SessionCancelTest` (10).

**Yang tersisa dari Tahap 0** — hanya throttle di atas, dan itu ditunda sadar.

**Next step**
- Keputusan **OD-002** (Postpaid kabur) sebelum sistem dipakai untuk uang nyata.
- Tarif dan menu asli menggantikan data uji di seeder.
- Setelah itu: Tahap 2 (`/devices/*`) atau Tahap 1 menyambung Flutter ke API.

---

### 2026-10-10 — [Backend] Tarif asli masuk; dua hal yang belum bisa ditangani

User mengirim catatan harga dari lapangan. Empat hal diklarifikasi lewat
tanya-jawab sebelum apa pun dimasukkan ke sistem — semuanya menyangkut uang.

**Masuk ke seeder (DEC-036)**

| Tipe | Per jam | 3 jam + 1 jam gratis |
|---|---|---|
| PS4 | 10.000 | 35.000 (240 menit) |
| PS3 | 8.000 | 30.000 (240 menit) |

Nama tipe konsol berubah dari karangan (`PS5 VIP` / `PS4 Slim`) jadi `PS4` dan
`PS3`. Biaya member 10.000 di catatan **cocok** dengan DEC-029 yang sudah ada.

**Konsekuensi yang dikunci test, bukan ditemukan belakangan**

Paket "3 jam gratis 1 jam" = 240 menit, jadi tarif per jamnya **di bawah**
tarif normal (PS3 7.500 vs 8.000). Harga extend memakai angka itu, jadi extend
di paket promo lebih murah daripada extend biasa. Ada unit test khusus yang
mengunci angkanya supaya kalau terasa janggal di laporan, jelas ini akibat yang
sudah diketahui.

**Dua hal dari catatan yang BELUM bisa dimasukkan**

1. **Paket 3 jam PS3 20.000 / PS4 25.000** — user menegaskan ini harga **jam
   sepi**. Harga berdasarkan waktu belum ada sama sekali → **OD-025**.
2. **Paket "free 2 minuman"** — sistem tidak punya konsep paket yang berisi
   F&B, jadi minumannya tetap akan tertagih. User memilih penanganan
   **otomatis** (sistem tahu jatahnya) → **DEC-037**, belum dibuat. Durasinya
   juga belum disebut → **OD-026**.

**Masih asumsi:** pembagian station per tipe (ST01–03 PS4, ST04–06 PS3).
Catatan tidak menyebut berapa unit masing-masing. Ditandai di berkas seeder.

**Tests** — 234 lulus. Tambahan: tarif asli dikunci di `SchemaAndSeedTest`,
plus test tarif paket bonus waktu.

**Next step** — tidak berubah: keputusan **OD-002** sebelum dipakai untuk uang
nyata. Setelah itu DEC-037 (paket berisi F&B) kalau paket minuman mau dijual.

---

### 2026-10-10 — [Backend] Audit Tahap 0: satu bug realtime yang tidak tertangkap test

User minta diperiksa ulang apakah Tahap 0 benar-benar selesai. Diaudit butir
per butir terhadap scope ROADMAP, bukan dari ingatan. **Hasilnya: satu bug
nyata ditemukan.**

**Reverb tidak pernah benar-benar dijalankan sampai hari ini**

Seluruh test memakai `BROADCAST_CONNECTION=null`, jadi 234 test bisa hijau
tanpa satu event pun benar-benar terkirim. Saat dicoba sungguhan dengan
`reverb:start` + `queue:work`, hasilnya:

```
App\Events\SessionStarted .. FAIL
cURL error 7: Failed to connect to 0.0.0.0 port 8080
```

**Penyebabnya saya sendiri.** Laravel punya DUA variabel host yang berbeda:

| Variabel | Artinya | Nilai benar |
|---|---|---|
| `REVERB_SERVER_HOST` | alamat yang **didengarkan** Reverb | `0.0.0.0` |
| `REVERB_HOST` | alamat yang **dihubungi Laravel** saat mengirim event | `127.0.0.1` |

Saat memulihkan konfigurasi Reverb 8 Okt, saya menulis `REVERB_HOST=0.0.0.0`.
Itu bukan alamat tujuan yang sah. Setiap broadcast gagal dan masuk
`failed_jobs` **tanpa tanda apa pun di sisi operator** — API tetap membalas
201, sesi tetap dibuat, hanya tabletnya yang tidak pernah dapat kabar.

Setelah diperbaiki, broadcast berhasil (`DONE`) dan Reverb menerimanya.

**Temuan kedua: `queue:work` tidak pernah didokumentasikan**

`queue.default = database`, jadi event broadcast masuk antrean. Tanpa worker,
event menumpuk diam-diam di tabel `jobs` dan tidak pernah terkirim. README dan
koleksi Postman hanya menyebut `serve`, `reverb:start`, dan `schedule:work` —
`queue:work` tidak ada di mana pun.

Desain antreannya sendiri **benar** dan tidak diubah: REALTIME.md §1 menyatakan
realtime adalah optimasi, bukan sumber kebenaran, jadi Reverb yang mati tidak
boleh membuat permintaan HTTP gagal. Yang salah dokumentasinya.

README sekarang memuat keempat proses beserta akibat kalau tidak dijalankan,
penjelasan dua host Reverb, dan satu perintah untuk memeriksa apakah realtime
benar-benar jalan.

**Sisa audit: bersih**

Seluruh scope Tahap 0 di ROADMAP tercentang. Endpoint PRD §23 lengkap kecuali
`/api/bookings` (Tahap 3) dan `/api/devices/heartbeat` (Tahap 2), keduanya
memang di luar Tahap 0. Delapan event terdaftar, 19 aksi audit, 24 endpoint.

**Yang masih belum terbukti:** sisi *subscribe* — apakah tablet dan TV benar-
benar menerima event. Tidak bisa dibuktikan sekarang karena belum ada client
yang menyambung; itu Tahap 1 dan 2.

**Tests** — 234 lulus, 843 assertion.

---

### 2026-10-10 — [Backend] Throttle broadcast + sisi subscribe akhirnya terbukti

Dua butir terakhir yang kemarin masih menggantung. Checklist Tahap 0 sekarang
**tercentang seluruhnya**.

## 1. Debounce `session.updated` — dikerjakan dengan benar, bukan yang mudah

Kemarin ini ditunda dengan alasan: cara mudahnya (buang event yang datang
dalam 500 ms terakhir) adalah **throttle**, dan bisa membuang event
**terakhir** — tablet lalu menampilkan tagihan basi.

Yang dipasang sekarang debounce sungguhan:

- Perubahan pertama **menjadwalkan** satu job tertunda; perubahan berikutnya
  dalam jendela yang sama tidak menambah job apa pun.
- Job membawa **id**, bukan objek sesi. Saat berjalan ia **membaca ulang sesi
  dari database** — jadi yang terkirim selalu keadaan terbaru. Tidak ada
  perubahan yang bisa hilang.
- Penanda dilepas **sebelum** broadcast dikirim. Kalau dilepas sesudahnya,
  perubahan yang terjadi selama pengiriman dianggap masih dalam jendela dan
  tidak dijadwalkan — persis kehilangan event terakhir yang ingin dihindari.
- Penanda punya TTL 60 detik, supaya satu job yang tidak pernah jalan tidak
  memblokir broadcast sesi itu selamanya.

`SessionUpdated` jadi `ShouldBroadcastNow` dan **hanya boleh dipicu dari job
itu**. Lima pemanggil langsung di service dan scheduler dialihkan ke
`SessionUpdateBroadcaster::schedule()`.

**Batas ketelitian:** queue database menyimpan waktu dalam detik, jadi jendela
500 ms praktisnya 0–1 detik. Tidak mengubah sifatnya — tujuannya mengurangi
jumlah broadcast saat ramai, bukan presisi waktu.

7 test baru. Yang terpenting `test_broadcast_membawa_keadaan_terbaru_bukan_
potret_lama`: menjadwalkan, lalu mengubah tagihan, baru menjalankan job — dan
yang terkirim harus angka yang baru.

## 2. Sisi subscribe akhirnya dibuktikan

Kemarin tertulis "belum bisa diuji karena belum ada client". Sekarang ada:
`php artisan realtime:listen`, client WebSocket sungguhan yang menempuh jalur
persis sama dengan Flutter dan Kotlin nanti:

```
login -> handshake WebSocket -> POST /broadcasting/auth -> pusher:subscribe
```

Dijalankan dengan Reverb + serve + queue:work hidup, lalu sesi dibuat dan
dibayar lewat curl. Hasilnya:

```
Tersambung. socket_id = 199399351.639203837
Otorisasi channel private-operator berhasil.
Berhasil subscribe ke private-operator.

EVENT #1: session.started
EVENT #2: payment.confirmed
EVENT #3: session.updated
```

Tiga event asli diterima client. Ini sekaligus membuktikan debounce-nya jalan
di jalur sungguhan, bukan hanya di test.

Perintahnya ditulis dengan soket mentah, tanpa menambah dependensi, dan tetap
berguna di lapangan: kalau operator bilang tabletnya tidak update, jalankan ini
untuk tahu masalahnya di client atau di server.

**Tests** — 241 lulus, 852 assertion.

**Checklist Tahap 0: selesai seluruhnya.**

**Next step** — keputusan **OD-002** sebelum dipakai untuk uang nyata, lalu
DEC-037 (paket berisi F&B) kalau paket minuman mau dijual.

---

### 2026-10-10 — [Backend] Endpoint `/devices/*` — Tahap 2 terbuka

User memilih tetap di backend. Dipilih `/devices/*` karena itu yang paling
membuka jalan: tanpanya Tahap 2 tidak bisa dimulai sama sekali (TV tidak bisa
mendaftar), event `device.heartbeat` tidak punya pemicu, dan **TV belum bisa
subscribe ke channel-nya** — celah yang dicatat 9 Okt.

**Empat endpoint**
- `POST /devices/register` — tanpa auth, dijaga kode pendaftaran + rate limit
- `POST /devices/heartbeat` — `X-Device-Token`, 2/menit/device
- `GET /devices/me/state` — endpoint reconcile
- `GET /devices` — Bearer, untuk layar Status TV

Endpoint 24 → 28. Semua endpoint di kontrak kini ada kecuali `/bookings`
(Tahap 3).

**Dua keputusan teknis yang perlu diingat**

**DEC-038** — kode pendaftaran tinggal di `stations.enrollment_code`, bukan
tabel tersendiri. Tabel tersendiri memungkinkan kode sekali pakai, tapi selama
Tahap 2 teknisi mendaftarkan ulang TV berkali-kali, dan kode sekali pakai tanpa
UI Admin akan buntu setelah percobaan pertama. Konsekuensinya kode berumur
panjang → **OD-027**.

**DEC-039** — `display.mode: LOCKED` akhirnya dipakai. Penahannya (OD-001 &
OD-004) sudah diputuskan. `IDLE` dan `LOCKED` sengaja dipisah: keduanya
"tidak bisa main", tapi `IDLE` berarti belum disewa, `LOCKED` berarti waktunya
habis dan customer perlu ke kasir.

**Keamanan yang ditegakkan**
- Token disimpan sebagai **hash**; mentahnya dikembalikan sekali saja.
- Mendaftar ulang TV yang sama **mematikan token lama**.
- Station yang sudah dipegang TV lain **ditolak**, bukan diambil alih —
  teknisi yang salah membacakan kode akan mematikan TV yang sedang jalan.
- TV tidak bisa menyentuh satu pun endpoint operator (diuji eksplisit).
- TV hanya boleh channel station-nya sendiri; `private-operator` tertutup
  untuk device.

**Guard `device`**

Dibuat lewat `Auth::viaRequest`, jadi guard Laravel sungguhan — bukan jalur
autentikasi buatan sendiri. Akibatnya `auth:device` dan otorisasi channel
memakai mesin yang sama dengan user, dan tidak ada jalur kedua yang harus
diingat saat menambah endpoint.

`POST /broadcasting/auth` sekarang menerima **dua guard**: `auth:sanctum,device`.

**Dibuktikan jalan, bukan diasumsikan**

TV didaftarkan lewat API sungguhan, menyambung ke Reverb lewat WebSocket,
diotorisasi dengan `X-Device-Token`, lalu menerima event:

```
Otorisasi channel private-station.ST01 berhasil.
Berhasil subscribe ke private-station.ST01.

EVENT #1: session.extended
EVENT #2: session.updated   (status COMPLETED)
```

`realtime:listen` ditambahi opsi `--device-token` supaya bisa meniru TV Agent.
Teman yang memegang Kotlin bisa memakainya untuk membandingkan: kalau event
muncul di sana tapi tidak di APK, masalahnya di APK.

**Tests** — 262 lulus, 918 assertion. `DeviceTest` 21 test, lulus di percobaan
pertama.

**Next step** — keputusan **OD-002** sebelum uang nyata. Sisa backend:
DEC-037 (paket berisi F&B) kalau paket minuman mau dijual.

---

### 2026-10-10 — [Backend] Menyiapkan server untuk tablet; data lama ditemukan kotor

User minta Laravel dikonfigurasikan supaya aplikasi operator bisa menarik
datanya.

**Temuan: tipe konsol lama masih ada di database**

Seeder memakai `updateOrCreate`. Saat nama tipe berubah pada DEC-036 — `PS5
VIP`/`PS4 Slim` jadi `PS4`/`PS3` — yang lama **tidak ikut terhapus**.
`GET /packages` mengembalikan 10 paket, 6 di antaranya karangan lama yang tidak
pernah dijual. Operator akan melihatnya di layar Start Session.

Diperiksa dulu sebelum dihapus: kedua tipe lama tidak dipakai station mana pun,
dan tidak ada sesi yang memakai paketnya. Aman dibuang.

Seeder sekarang membuang tipe konsol yang tidak ada lagi di daftarnya — tapi
**hanya yang benar-benar tidak terpakai** (tanpa station, tanpa sesi yang
memakai paketnya). Dengan begitu tipe yang nanti dibuat owner lewat aplikasi
(DEC-019/020) tidak ikut hilang setiap kali seeder dijalankan.

Hasil sekarang: 2 tipe konsol, 4 paket, semuanya tarif asli.

**Server terbukti bisa dihubungi dari jaringan**

`php artisan serve --host=0.0.0.0` lalu diuji lewat IP LAN laptop
(`192.168.100.11:8000`): login, `GET /stations`, dan
`GET /packages?station_id=` semuanya menjawab benar. Windows Firewall tidak
memblokir.

**Yang menghalangi, dan bukan di sisi Laravel**

`operator-app/` **belum punya klien API sama sekali**. Yang ada hanya
`fake_billing_repository.dart`; `ApiBillingRepository` yang disebut di
checklist Tahap 1 belum dibuat, dan tidak ada satu pun panggilan HTTP ke API di
`lib/` (satu-satunya pemakaian `package:http` adalah `tv_agent_client.dart`,
untuk kontrol TV langsung).

Artinya: berapa pun benarnya konfigurasi server, aplikasi operator tetap
menampilkan data palsu sampai repository itu ditulis. Itu pekerjaan Flutter,
milik rekan tim — dijelaskan ke user, tidak dikerjakan sendiri.

**Tests** — 262 lulus.

---

### 2026-10-10 — [Backend] Sinkronisasi master data: ubah harga, semua ikut ter-update

User minta: *"ketika saya update harga atau apapun itu, yang lain ikut
ter-update."* Ternyata **dua** hal yang belum ada, bukan satu.

**1. Tidak ada cara mengubah harga lewat API sama sekali**

`Permission::PRICING_MANAGE` sudah ada sejak DEC-020 tapi **tidak dipakai
endpoint mana pun** — harga hanya bisa diubah lewat seeder atau SQL langsung.
Izinnya ada, pintunya tidak.

**2. Tidak ada cara memberi tahu client**

Delapan event yang ada semuanya tentang sesi. Tidak ada satu pun untuk master
data, jadi owner yang menaikkan harga di satu tablet tidak punya cara memberi
tahu tablet lain.

**Dikerjakan (DEC-040)**

| Endpoint | Siapa |
|---|---|
| `POST /packages` · `PATCH /packages/{id}` | owner saja |
| `PATCH /fnb/products/{id}` | `fnb.manage`, **kecuali `price` butuh owner** |

Plus event ke-9: `master.updated`, hanya ke `private-operator`.

**Dua keputusan yang perlu diingat**

**Menu dipisah per field.** "Mie Goreng habis" adalah kejadian harian. Kalau
seluruh endpoint dikunci owner, operator menunggu owner hanya untuk mematikan
satu menu — di lapangan itu berarti menu habis tetap muncul di tablet sampai
ada yang mengangkat telepon.

**Payload `master.updated` ringan, bukan objek penuh.** Master data dibaca
sebagai daftar; mengirim satu paket memaksa client menyisipkannya ke daftar
yang sudah dipegang dan mengurus sendiri urutan, penyaringan, serta paket yang
baru dibuat atau dinonaktifkan. Memuat ulang daftarnya jauh lebih sulit salah.

**Yang paling penting, dan dijaga dua test**

Mengubah harga **tidak** mengubah tagihan sesi yang sedang berjalan. Harga dan
tarif per jam dibekukan ke baris sesi saat dibuat — termasuk untuk menghitung
extend. Customer sudah disebutkan harganya di depan; harga itu tidak boleh
bergerak setelah dia duduk.

`test_harga_naik_tidak_mengubah_tagihan_sesi_berjalan` dan
`test_harga_extend_juga_memakai_tarif_yang_dibekukan` menjaganya.

Sesi berikutnya memakai harga baru — itu memang gunanya mengubah harga.

**Jejak** — setiap perubahan masuk `audit_logs` dengan nilai sebelum dan
sesudah (PRD §24). "Kenapa tagihan Senin beda dengan hari ini" hanya bisa
dijawab kalau harga lamanya tercatat.

**Belum tercakup** — station (nama, status MAINTENANCE) dan tipe konsol belum
punya endpoint ubah. Keduanya bukan harga, jadi perlu keputusan siapa yang
boleh → **OD-028**.

**Tests** — 280 lulus, 967 assertion. `MasterDataUpdateTest` 18 test.

---

### 2026-10-10 — [Flutter + Kotlin] Tablet & TV menemukan server sendiri (DEC-041)

User bertanya: *"bisa gak waktu teman saya udah ada apinya lalu ini langsung
bisa otomatis konek?"* Jawabannya saat itu **tidak**, dan alasannya lebih
buruk dari sekadar "harus diketik sekali": IP laptop datang dari DHCP, jadi
menyambung ulang WiFi bisa menggantinya dan **memutus seluruh tablet dan TV
sekaligus** — biasanya di jam operasional, tanpa gejala yang menunjuk ke
penyebabnya. Perangkat hanya berhenti memuat data.

User memilih **"pindai otomatis + ingat yang terakhir"**. Dikerjakan di
Flutter dan Kotlin, menutup **OD-011** Bagian A.

**Urutannya**

```
1. ketuk alamat tersimpan            (±600 ms, satu request)
2. kalau diam → pindai x.y.z.1–254   (32 paralel, ±2–5 detik)
3. terima HANYA kalau /api/v1/health menjawab app = "cempaka-smart-billing"
4. simpan; lebih dari satu temuan → manusia memilih
```

**Empat keputusan yang menentukan apakah ini berguna atau berbahaya**

| Keputusan | Kalau dibuat terbalik |
|---|---|
| Cocokkan `app`, bukan sekadar "ada yang menjawab 200" | Printer, router, atau dashboard lain di port 8000 diterima sebagai server billing. Tidak ada gejala — layar hanya diam |
| Coba alamat tersimpan **dulu** | Menunggu 2–5 detik setiap buka aplikasi, demi masalah yang muncul sebulan sekali |
| Tidak ketemu → alamat lama **dipertahankan** | Mematikan laptop sebentar membuat setiap perangkat lupa alamatnya dan harus diisi ulang manual |
| Lebih dari satu temuan → **jangan tebak** | Laptop cadangan yang lupa dimatikan menerima transaksi. Baru ketahuan saat laporan tidak cocok |

**Yang sengaja tidak dipakai** — mDNS (butuh responder yang tidak ada bawaannya
di Windows, dan AP murah men-drop multicast), port 80 (tidak dipakai di LAN,
tapi justru paling sering dijawab router dan printer), IPv6 (subnet terlalu
besar untuk ditebak).

**Files changed**

| | |
|---|---|
| Flutter | `lib/data/api/server_discovery.dart` (baru), `server_connector.dart` (baru), `lib/core/config/api_config.dart`, `lib/ui/settings/settings_screen.dart` |
| Kotlin | `ServerDiscovery.kt` (baru), `ServerConnector.kt` (baru), `AgentPorts.kt`, `StateStore.kt`, `Json.kt`, `app/build.gradle.kts`, `gradle/libs.versions.toml` |
| Docs | `DECISION-LOG.md` (DEC-041, OD-011 ditutup), `contracts/API.md` §5, `contracts/CHANGELOG.md` DRAFT 16, `SYNC.md` |

**DB changes** — tidak ada. Backend tidak berubah sama sekali di entry ini.

**API/Events** — tidak ada endpoint baru. Tapi `GET /health` resmi menjadi
**kontrak**: `data.app` = `cempaka-smart-billing` tidak boleh diubah, dan
`/health` harus tetap tanpa auth. Dicatat sebagai DRAFT 16.

> Catatan untuk entry sebelumnya: field `app`/`instance` pada `/health`
> sendiri sudah ditambahkan di commit `fc4f509` (283 test backend lulus),
> tapi belum tercatat di `API.md`. Sekarang sudah.

**Tests** — Flutter **225 lulus** (+23: 16 discovery/connector, 7
`normalizeBaseUrl`). Kotlin **47 lulus** (+16).

**Dua bug nyata yang ketangkap saat menulis test**

1. **`ApiConfig.normalizeBaseUrl` merusak alamat berport 80/443.**
   `Uri.hasPort` bernilai `false` untuk port default skemanya, jadi
   `http://192.168.0.50:80` dianggap belum punya port dan diubah menjadi
   `192.168.0.50:80:8000` — alamat yang tidak bisa dihubungi, dengan pesan
   error yang tidak menjelaskan apa pun. Bug ini **sudah ada sebelumnya** dan
   bisa dipicu operator yang mengetik tangan; ketemu karena scanner sempat
   mencoba port 80. Diperbaiki + 7 test.
2. **`PairingTest` flaky ±1 dari 16 kali.** `token.dropLast(1) + "0"`
   menghasilkan token yang **identik** dengan aslinya kalau karakter terakhir
   token hex acak itu memang sudah `0`. Diperbaiki supaya karakternya pasti
   berbeda.

**Manual test**

1. Jalankan `php artisan serve --host=0.0.0.0 --port=8000`.
2. Di tablet, buka **Pengaturan**, kosongkan alamat atau isi yang salah.
3. Tekan **Cari otomatis** → nama rental muncul, alamat terisi sendiri.
4. Ubah IP laptop (sambung ulang WiFi), tekan lagi → alamat baru ketemu.
5. Matikan server, tekan lagi → peringatan muncul, alamat lama **tetap ada**.

**Known issues**

- `ServerConnector` **belum dipanggil otomatis** di kedua client. Di Flutter
  baru jalan kalau tombol **Cari otomatis** ditekan; di Kotlin kelasnya ada
  tapi `AgentService` belum memakainya. Memanggilnya butuh keputusan UX
  (apa yang ditampilkan selama 2–5 detik memindai) dan di Flutter bergantung
  pada layar login yang belum ada.
- Saat alamat berganti, koneksi WebSocket yang sudah terbuka **tidak** akan
  error sendiri — ia hanya diam. `ConnectResult.addressChanged` disediakan
  untuk itu, tapi belum ada klien Reverb yang membacanya.
- Pemindaian hanya menjangkau subnet `/24` perangkat sendiri. Jaringan dengan
  netmask lain tidak tercakup; sejauh ini semua lokasi memakai `/24`.

**Next step** — layar login Flutter + simpan token, lalu alihkan `main.dart`
dari `FakeBillingRepository` ke `ApiBillingRepository`. Setelah itu
`ServerConnector().connect()` bisa dipanggil di `main()` sekaligus.

---

### 2026-10-11 — [Admin Web] Dashboard pertama; design system dari referensi user

User memberi `backend/resources/uireference.html` — dashboard SaaS "Boltshift"
— dan meminta design system-nya dipelajari *"agar nantinya konsisten baik
warna atau shape nya, dan fontnya menggunakan Plus Jakarta Sans."*

**Bentrokan yang ditemukan sebelum menulis kode**

Referensi itu melanggar hampir seluruh daftar larangan di `UI-UX-SPEC.md` §1:
gradasi, shadow pada kartu, ikon di dalam lingkaran berwarna, radius besar
seragam, `backdrop-blur`. Dan larangan itu bukan sekadar dokumen —
`theme_discipline_test.dart` membaca source `lib/` dan menolaknya.

Ditanyakan ke user, bukan diputuskan sendiri. Pilihannya: **teal Amor dengan
bentuk referensi**, dan **dashboard dengan data contoh dulu**. Dicatat sebagai
**DEC-042**; tablet dan TV **tidak disentuh sama sekali**.

**Temuan yang membuat pemetaan warnanya bersih**

Teal Amor ternyata persis skala `cyan` Tailwind — `AppColors.primary #0E7490`
= `cyan-700`, `primaryFixedDim #155E75` = `cyan-800`. Jadi setiap biru di
referensi bisa diganti satu-per-satu tanpa menebak warna antara.

**Kontras dihitung sebelum warna ditetapkan, bukan sesudah**

15 pasangan dihitung dengan rumus WCAG. Satu gagal: `#8e9caa`, nada label
redup yang dipakai referensi untuk SEMUA label kecilnya, hanya **2,81:1**.
Dipertahankan sebagai `ink-faint` untuk dekorasi (gridline, tick sumbu), dan
semua label yang dibaca manusia memakai `ink-soft #5b6472` (5,98:1).

**Files changed**

| | |
|---|---|
| CSS | `resources/css/app.css` — `@theme` Tailwind v4 penuh |
| Layout | `resources/views/components/layouts/app.blade.php` |
| Komponen | `card`, `metric`, `icon-chip`, `icon`, `badge`, `pill`, `status-pill`, `gauge`, `rupiah`, `sample-banner` |
| Halaman | `resources/views/admin/dashboard.blade.php` |
| Data | `app/Support/Web/DashboardSampleData.php` |
| Rute | `routes/web.php` — `/admin` |
| Build | `vite.config.js` — font Instrument Sans → Plus Jakarta Sans 400–800 |
| Docs | `UI-UX-SPEC-WEB.md` (baru), `DECISION-LOG.md` DEC-042, `CLAUDE.md` urutan baca, `SYNC.md` |

**DB changes** — tidak ada.
**API/Events** — tidak ada. Tahap 0 tidak tersentuh.

**Tests** — backend **306 lulus** (+23), 1.060 assertion.
`WebDesignTokensTest` adalah padanan `theme_discipline_test.dart`: menolak
kelas warna bawaan Tailwind di Blade, hex mentah, `@fonts` yang hilang, 17
pasangan kontras, dan **web yang menyimpang warna dari Flutter** (test itu
membaca `tokens.dart` langsung).

Test-nya dibuktikan bisa gagal: `bg-blue-600` disisipkan sementara ke
`badge.blade.php` → gagal menyebut kelasnya; dipulihkan → lulus. Test yang
tidak pernah dibuktikan gagal tidak menjaga apa pun.

**Tiga bug nyata yang ketangkap saat memverifikasi di browser**

1. **Gauge tidak tergambar** — hanya dua ujung busur yang muncul. Referensi
   menggambar lingkaran PENUH, memutarnya 180°, lalu memotong separuhnya
   dengan container yang lebih pendek dari SVG-nya; begitu tingginya berbeda
   sedikit, puncak busur ikut terpotong. `viewBox` dipaskan ke setengah
   lingkaran.
2. **Angka gauge menimpa blok di bawahnya** — teks absolut tidak punya tinggi
   di tata letak. Dipindah ke aliran normal dengan margin atas negatif.
3. **Font tidak termuat sama sekali** — `@vite` TIDAK menautkan CSS font;
   berkas itu punya manifest sendiri dan hanya keluar lewat direktif
   `@fonts`. Halaman tetap tampil wajar dengan font sistem, jadi ini nyaris
   tidak terlihat. Sekarang dikunci test.

Satu dugaan yang **salah** dan tidak jadi "diperbaiki": label sumbu terlihat
terpotong di screenshot. Pengukuran DOM menunjukkan `scrollWidth` =
`clientWidth` dan teksnya utuh — itu artefak kompresi pada skala 0,59×.
Memperbaiki yang tidak rusak akan menambah lebar gutter tanpa alasan.

**Manual test**

```bash
cd backend && npm install && npm run build
php artisan serve
```

Buka `http://localhost:8000/admin`.

**Known issues**

- **Belum ada login web.** Sanctum adalah token API untuk tablet, bukan
  session web. Aman selama halamannya masih data contoh — tidak ada data asli
  yang bocor karena tidak ada yang dibaca — tapi **wajib ada sebelum query
  nyatanya masuk**.
- Nav "Sesi / F&B / Harga & Paket / Laporan" sengaja diredupkan dan tidak
  bisa diklik. Tautan mati lebih membingungkan daripada tombol yang jelas
  belum aktif.
- Responsif ponsel belum diuji di perangkat; tata letaknya menyusut sampai
  satu kolom tapi itu baru diperiksa lewat emulasi lebar.

**Next step** — login web berbasis session, lalu ganti `DashboardSampleData`
dengan query nyata. Urutannya tidak boleh dibalik.

---

### 2026-10-11 — [Admin Web] Login — DEC-043

DEC-042 meninggalkan `/admin` **tanpa auth sama sekali**. Itu hanya aman
selama isinya data contoh. Ini menutupnya sebelum ada satu pun query nyata.

**Yang paling penting: pemeriksa kredensial dibagi, bukan ditulis dua kali**

Login API sudah punya tiga aturan yang mudah terlihat seperti detail yang
bisa disederhanakan saat seseorang menulis login kedua:

| Aturan | Kalau hilang di salinan kedua |
|---|---|
| `Hash::check` tetap jalan untuk username tak dikenal, pakai hash dummy | Username salah menjawab jauh lebih cepat — cukup untuk menebak username mana yang terdaftar |
| Pesan sama untuk username salah dan password salah | Separuh pekerjaan penebak password selesai |
| Akun nonaktif ditolak | Orang yang baru diberhentikan masih bisa masuk |

Ketiganya dipindah ke `App\Support\Auth\CredentialCheck`, dipakai API dan
web. Sengaja **tidak melempar exception** — API perlu `ApiException`, web
perlu kembali ke form. Kalau pemeriksanya sudah melempar, salah satu
permukaan terpaksa menangkap exception milik permukaan lain.

15 test auth API tetap hijau sesudah ekstraksi, dijalankan sebelum lanjut.

**Keputusan akses: Owner dan Admin saja**

Operator memakai tablet. Dashboard ini menampilkan pendapatan seluruh usaha.
Rolenya diperiksa **sebelum** `Auth::login` — kalau sesudah, cookie login
yang sah sudah terbentuk dan halaman yang lupa dipasangi middleware akan
menerimanya. Ada test terpisah yang membuktikan tidak ada sesi tertinggal.

**Yang diperiksa ulang setiap request**

Session bertahan berhari-hari, jadi `admin.web` memeriksa role + status aktif
di setiap request. Akun yang diturunkan atau dinonaktifkan di tengah jalan
langsung kehilangan akses. Login menjawab "boleh masuk?"; middleware menjawab
"masih boleh?" — dua pertanyaan berbeda, keduanya perlu.

**Pembatasan percobaan sengaja beda dari API**

API: `throttle:login`, 5/menit/IP, jawabannya halaman 429 telanjang.
Web: 5/menit per **username + IP**, pesannya muncul di tempat yang sama
dengan error lain dan menyebut sisa detik. Per IP saja berarti beberapa admin
di satu jaringan rental bisa saling mengunci.

Blokirnya berlaku pada **kredensialnya**: password benar pun tertahan selama
terblokir. Kalau tidak, pembatasnya tidak memperlambat penebakan sama sekali.

**Files changed**

| | |
|---|---|
| Baru | `Support/Auth/{CredentialCheck,CredentialOutcome,CredentialResult}.php`, `Http/Controllers/Web/LoginController.php`, `Http/Middleware/EnsureWebAdmin.php`, `views/auth/login.blade.php`, `tests/Feature/Web/LoginTest.php` |
| Diubah | `Api/V1/AuthController.php` (pakai CredentialCheck), `AuditAction` (+`LOGIN_BLOCKED_ROLE`), `AuthServiceProvider` (arah redirect guest), `bootstrap/app.php` (alias `admin.web`), `routes/web.php`, layout (user asli + tombol keluar), `icon` (+logout), `sample-banner` (teksnya sudah usang) |
| Dihapus | `tests/Feature/ExampleTest.php` — scaffold Laravel yang menguji `GET /` = 200; `/` sekarang mengarah ke `/admin`, dan `LoginTest` sudah mengujinya |

**DB changes** — tidak ada.
**API/Events** — tidak ada yang berubah untuk tablet. `POST /api/v1/auth/login`
berperilaku persis sama; hanya isi perutnya yang dipindah.

**Tests** — **328 lulus** (+22 bersih), 1.125 assertion. `LoginTest` 23 test.

**Satu temuan saat menulis test**

Pemeriksaan "sudah login" di `LoginController::show()` ternyata **dead code** —
middleware `guest` sudah melempar user yang login sebelum controller jalan.
Dibuang, dan arah lemparannya diatur ke dashboard (bawaannya `/`, yang cuma
melompat sekali lagi). Cabang yang tidak pernah dijalankan akan membusuk
tanpa ketahuan.

**Manual test** — dibuktikan di browser, alur penuh:

```
tamu /admin  → dilempar /login
password salah → "Username atau password salah."
owner + password seed → dashboard, header menampilkan "Owner / OWNER"
tombol keluar → kembali ke /login, /admin tidak bisa dibuka lagi
```

**Known issues**

- Dashboard masih `DashboardSampleData`. Penghalangnya sudah hilang.
- Belum ada "lupa password" maupun ganti password dari web — akun dibuat
  lewat seeder. Manajemen user adalah Tahap 3B.
- Belum ada "ingat saya". Session berakhir saat browser ditutup.

**Next step** — ganti `DashboardSampleData` dengan query nyata.

---

### 2026-10-11 — [Admin Web] Dashboard memakai data nyata; audit fitur kasir

**Audit dulu, baru kode**

User mengirim katalog lengkap modul kasir dan meminta UI-nya dibuat. Sebelum
menulis apa pun, seluruh backend ditelusuri — endpoint, model, enum, kolom
tabel — dan dibandingkan dengan katalog itu. Hasilnya: **sekitar separuh
fitur di katalog belum punya backend sama sekali** (pause, booking, chat,
approval, top-up saldo, poin, pengeluaran kasir, sewa aksesori).

User memilih **"UI untuk yang sudah ada saja"**. Tiga prioritas backend yang
hilang dicatat sebagai **OD-029** (pengeluaran kasir), **OD-030** (F&B
walk-in), **OD-031** (kendali TV manual).

**Catatan arah: katalog itu PRD §18, bukan §19**

Katalog kasir = `Flutter Operator` (PRD §18), dan aplikasinya sudah ada.
Laravel = `Admin Web` (PRD §19), 13 modul. Ketiga prioritas user ternyata
memang milik §19: Expense/Profit, F&B/Inventory, Station & Device. Jadi
mengikuti PRD tidak membuang keinginan user — hanya menaruhnya di tempat
yang benar.

**Yang dikerjakan: `DashboardSampleData` → `DashboardData`**

**Jebakan zona waktu, dan kenapa ia berbahaya**

DEC-005 menyimpan semua timestamp UTC. Akibatnya `whereDate(..., today())`
memotong hari pada **00:00 UTC = 07:00 WIB** — jam paling salah untuk rental
PS, karena sesi tengah malam sampai subuh justru yang paling ramai. Omzet jam
00:00–07:00 akan tercatat di hari sebelumnya.

Kesalahannya **tidak terlihat dari layar**: angkanya tetap wajar, hanya di
kolom yang salah, dan baru ketahuan saat laporan harian tidak cocok dengan
isi laci.

`App\Support\Time\BusinessDay` memegang batas itu di satu tempat, dan
`test_pembayaran_jam_dua_pagi_masuk_hari_ini_bukan_kemarin` menguncinya.
Test itu dibuktikan bisa gagal: zona waktunya diubah ke UTC sementara → test
gagal; dipulihkan → lulus.

**Dua kebohongan yang dibongkar justru oleh data nyata**

Badge `↑ 12,5%` dan `↑ 6m` di kartu gauge adalah teks **mati** peninggalan
data contoh. Begitu datanya nyata, keduanya tetap mengklaim pertumbuhan di
atas **nol sesi**. Bentuknya meyakinkan — itulah yang membuatnya berbahaya.

Diganti komponen `<x-delta>` yang **diam kalau pembandingnya nol**: persentase
perubahan dari nol tidak punya arti, tapi badge-nya tetap terlihat sah.
`x-metric` sekarang menerima badge lewat **slot**, bukan string — slot
memaksa angkanya dihitung, bukan dituliskan.

Dua test menguncinya dari dua arah: halaman kosong tidak boleh memuat `↑`
maupun `↓` sama sekali, dan halaman dengan data kemarin **wajib**
memuatnya — kalau tidak, test pertama lulus hanya karena badge-nya mati.

**Keputusan kecil yang dicatat**

- **Pendapatan = uang yang benar-benar diterima** (`payments` CONFIRMED),
  bukan nilai transaksi. Dasar yang sama dengan `ShiftService::summary()`.
- **Okupansi = sekarang**, bukan rata-rata harian. Yang dicari owner saat
  membuka halaman adalah "berapa meja terisi detik ini".
- **Total di tabel dari `session_items`**, bukan dari pembayaran — sesi yang
  masih berjalan belum dibayar, dan Rp 0 akan terbaca sebagai fakta.
- Diskon (subtotal negatif) dikeluarkan dari penjumlahan total.
- Grafik 7 hari: satu query `GROUP BY`, bukan tujuh query berurutan.

**Files changed**

| | |
|---|---|
| Baru | `Support/Time/BusinessDay.php`, `Support/Web/DashboardData.php`, `views/components/delta.blade.php`, `tests/Feature/Web/DashboardDataTest.php` |
| Diubah | `config/app.php` (+`display_timezone`), `routes/web.php`, `views/admin/dashboard.blade.php`, `views/components/metric.blade.php` |
| Dihapus | `DashboardSampleData.php`, `components/sample-banner.blade.php` |

**DB changes** — tidak ada.
**API/Events** — tidak ada. Tahap 0 tidak tersentuh.

**Tests** — **342 lulus** (+14), 1.158 assertion.

**Known issues**

- Database dev masih kosong transaksi, jadi dashboard menampilkan nol
  semuanya. Itu **benar**, bukan rusak — keadaan kosongnya sudah dibuat
  terlihat disengaja ("Belum ada sesi").
- **Batas hari dipotong tengah malam WIB.** Kalau rental tutup jam 02:00,
  sesi yang selesai 01:30 masuk ke hari berikutnya padahal bagi operator itu
  masih shift yang sama. Belum pernah ditanyakan ke user; jawabannya hanya
  mengubah `BusinessDay`. Untuk pertanyaan "berapa yang saya terima saat
  jaga", `Shift` sudah menjawab benar tanpa bergantung batas hari.
- `CONVERT_TZ` dipanggil dengan offset angka (`+07:00`), bukan nama zona,
  karena tabel zona waktu MySQL sering belum diisi di Windows. DST tidak
  ditangani — tidak relevan untuk WIB.

**Next step** — modul §19 berikutnya yang backend-nya sudah ada: Station &
Device, Harga & Paket, atau F&B/Inventory.

---

### 2026-10-11 — [Admin Web] Delapan halaman, semuanya responsif

User: *"sekarang semua fitur yang sudah ada, kamu buatkan UI-nya. dan
usahakan semua halamannya untuk yang operator itu bisa di sesuaikan
ukurannya."*

**Navigasi sebelumnya HILANG di tablet**

Nav memakai `hidden lg:flex` — di bawah 1024px tidak ada navigasi sama
sekali, dan satu-satunya jalan antar halaman adalah tombol Back browser.
Tablet operator justru hidup di lebar itu. Sekarang nav menggeser mendatar,
dipilih daripada menu hamburger karena tidak butuh JavaScript, tidak punya
keadaan terbuka/tertutup yang bisa macet, dan halaman aktifnya tetap
terlihat tanpa membuka apa pun.

**Tabel jadi kartu bertumpuk di bawah 48rem**

Tabel delapan kolom di lebar 375px hanya punya dua jalan keluar: menggeser
ke samping (kolom Total hilang dari pandangan — justru yang dicari) atau
meremas teks sampai tidak terbaca. Jalan ketiga: `@utility table-stacked` —
tiap baris jadi blok, nama kolom pindah ke kiri tiap nilai lewat
`data-label`. Tanpa JavaScript, tanpa markup kedua yang harus dijaga sinkron.

Konsekuensinya setiap `<td>` wajib punya `data-label`, dan yang lupa hanya
rusak **di layar sempit** — lolos dari siapa pun yang mengujinya di laptop.
Karena itu ada test yang memindai Blade dan menolak sel tanpa label.
Dibuktikan bisa gagal: satu `data-label` dihapus → test gagal menyebut
berkasnya; dipulihkan → lulus.

**Delapan halaman**

| Halaman | Isi |
|---|---|
| Dashboard | sudah ada |
| Sesi | 50 terbaru + chip filter per status, hitungannya dari seluruh riwayat |
| Station & TV | kartu per station, **tiga** keadaan TV |
| F&B | antrean pesanan + menu & stok per kategori |
| Harga & Paket | paket per tipe konsol + harga F&B dengan margin |
| Customer | daftar + pencarian + saldo member |
| Shift | shift berjalan + riwayat 30 terakhir |
| Audit | 100 terbaru + filter aksi, hanya field yang BERUBAH |

**Keputusan yang menghindari salah baca**

- **TV punya tiga keadaan, bukan dua.** "Belum didaftarkan" ≠ "Offline":
  yang pertama berarti TV-nya belum pernah dipasang, yang kedua berarti ada
  yang rusak. Menggabungkannya membuat teknisi mencari kabel pada TV yang
  memang belum ada.
- **Stok `null` = tidak dilacak**, bukan nol. "0" akan terbaca sebagai habis.
- **HPP kosong → margin "—"**, bukan "0%" yang terbaca sebagai rugi.
- **Halaman Shift menyebut OD-029 terang-terangan.** Kas seharusnya belum
  dikurangi pengeluaran kasir; kalau tidak dikatakan, kasir jujur yang
  mengambil uang untuk beli galon akan terlihat seperti mencuri.
- **Audit hanya menampilkan field yang berubah**, maksimal 4. Menumpahkan
  seluruh `before`/`after` membuat kolom setinggi layar dan justru
  menyembunyikan satu angka yang dicari.
- Kelas warna **ditulis utuh**, tidak dirangkai dari nama nada: Tailwind v4
  memindai kelas literal, jadi `bg-{$nada}-surface` tidak pernah dibuat dan
  badge-nya tampil tanpa warna — hanya di produksi.

**Kenapa query langsung, bukan memanggil API sendiri**

Admin Web berjalan di proses Laravel yang sama. Memanggil `GET /api/v1/...`
dari sini berarti satu request HTTP ke diri sendiri untuk data yang sudah
ada satu lapisan di bawah. Aturan "client tidak boleh akses DB langsung"
berlaku untuk Flutter dan Kotlin yang memang terpisah mesin; Blade bukan
client. Yang tidak ditiru: menulis aturan bisnis — halaman ini hanya membaca.

**Files changed**

| | |
|---|---|
| Baru | `Web/AdminController.php`, 7 view `admin/*.blade.php`, komponen `page-header`/`empty`/`stat`, `tests/Feature/Web/AdminPagesTest.php` |
| Diubah | `app.css` (+`table-stacked`), `layouts/app.blade.php` (nav responsif), `routes/web.php`, `WebDesignTokensTest` (+aturan `data-label`) |

**DB changes** — tidak ada.
**API/Events** — tidak ada. Tahap 0 tidak tersentuh.

**Tests** — **381 lulus** (+39), 1.222 assertion. `AdminPagesTest` membuka
setiap halaman **empat kali**: database kosong, database terisi, sebagai
tamu, sebagai operator. Halaman yang lulus hanya saat kosong tidak pernah
melewati perulangan isinya; yang lulus hanya saat terisi akan meledak di
instalasi baru.

**Manual test** — kedelapan halaman diperiksa di 1280px, 768px, dan 375px.
Tidak ada satu pun yang meluber mendatar di 375px (diukur
`scrollWidth` vs `clientWidth`, bukan dilihat).

**Known issues**

- Semua halaman **hanya membaca**. Mengubah harga, menutup shift, atau
  mengubah status pesanan belum bisa dari web — endpoint-nya ada, formnya
  belum.
- Laporan, Booking, Target, Backup belum ada (backend-nya juga belum).
- Halaman Shift memanggil `ShiftService::summary()` untuk shift berjalan;
  riwayat tidak, karena itu satu query per baris. Selisih kas tiap shift
  dibaca dari audit log.

**Next step** — form ubah harga (owner-only, endpoint sudah ada), atau
OD-029 supaya rekonsiliasi laci berhenti berbohong.

---

### 2026-10-11 — [Admin Web] Tata letak penuh layar

User: *"ubah tampilan dashboard agar menjadi full screen (penuh 100% dari
ujung ke ujung layar) dan responsif… tidak tertahan di tengah atau
terpotong sebagian."*

**Yang menahannya**

`max-w-[1240px] mx-auto` — pola "kartu melayang" dari referensi. Wajar untuk
satu halaman contoh, salah untuk alat kerja: di monitor 1920px, **680px
dibiarkan kosong** di kiri-kanan sementara tabel di tengah tetap harus
digeser.

**Yang menggantikannya**

Bukan sekadar membuang pagarnya. Lebar tanpa batas saja akan merentangkan
empat kartu metrik jadi masing-masing 450px di layar lebar.

| Pengganti | Guna |
|---|---|
| Padding bertingkat `px-4 → sm:px-6 → lg:px-8 → 2xl:px-12` | ruang baca ikut membesar, bukan dipatok |
| `grid-cols-[repeat(auto-fit,minmax(15rem,1fr))]` | grid **menambah kolom**, bukan merentangkan kartu |
| Header `sticky top-0` | tabel bisa 50 baris; tanpa ini, pindah halaman dari baris terbawah berarti menggulir balik ke puncak lebih dulu |
| Nav dua tingkat | sebaris mulai `xl`, baris sendiri di bawahnya. Dipaksa sebaris di 1024px membuat merek, sembilan menu, dan blok akun berebut ruang — dan yang kalah selalu menunya |

`<x-nav-link>` diekstrak karena nav sekarang dirender **dua kali**. Dua
salinan akan melenceng pada perubahan pertama, dan yang melenceng adalah
yang jarang dilihat.

**Diukur, bukan dilihat**

8 halaman × 5 lebar (375 · 768 · 1024 · 1440 · 2560) = **40 kombinasi**.
Dua hal diperiksa di tiap kombinasi: tidak ada yang meluber mendatar
(`scrollWidth` vs `clientWidth`), **dan** `<main>` benar-benar memakai
≥90% lebar layar. Keduanya lolos semua.

Pemeriksaan kedua itu yang penting — tanpanya, halaman yang masih terkunci
di tengah tetap "lulus" karena memang tidak meluber.

**Files changed** — `layouts/app.blade.php` (ditulis ulang),
`components/nav-link.blade.php` (baru), grid di `dashboard` dan `stations`,
`WebDesignTokensTest` (+`test_layout_penuh_tidak_dikunci_lebar_tetap`).

**DB changes** — tidak ada. **API/Events** — tidak ada.

**Tests** — **383 lulus** (+1), 1.225 assertion.

Test barunya sempat gagal oleh **komentarnya sendiri**: kalimat yang
menjelaskan kenapa `max-w-[1240px]` dibuang ikut terbaca sebagai kelas.
Komentar Blade sekarang dibuang dulu sebelum diperiksa — kalau tidak,
perbaikan yang terlihat paling mudah adalah menghapus penjelasannya.

**Known issues** — halaman login sengaja TETAP di tengah; form selebar layar
tidak membuatnya lebih mudah diisi.

**Next step** — form ubah: harga, shift, status pesanan. Permintaan user
berikutnya, dan endpoint-nya sebagian sudah ada.

---

### 2026-10-11 — [Admin Web] Bisa mengubah, dan menyegarkan diri sendiri

User menegaskan pembagian peran: **Laravel yang mengatur semuanya**, Flutter
hanya melayani customer dan mendaftarkan member. Dicatat sebagai **DEC-044**.

**Lubang keamanan yang ditemukan test, bukan pembacaan kode**

Route aksi web versi pertama **tidak punya gerbang izin sama sekali**. Saya
menulis di komentarnya bahwa "izin per field ditentukan Service" — itu benar
untuk produk F&B, dan **salah untuk paket**:

| Sumber daya | Gerbangnya |
|---|---|
| Produk F&B | `can:fnb.manage` di route, lalu **Service** menolak `price` dari non-owner |
| **Paket** | `can:pricing.manage` **di route**. Service tidak memeriksa apa pun |

Akibatnya **admin bisa mengubah seluruh tarif rental** lewat web. Izinnya
sekarang disalin persis dari `routes/api.php` — dua pintu ke service yang
sama harus dijaga sama ketatnya.

**Realtime: polling, bukan Reverb**

Reverb sudah ada dan menyiarkan sembilan event. Tapi dua kali minggu ini
realtime-nya mati diam-diam — `REVERB_HOST` salah, lalu `queue:work` tidak
jalan. Keduanya tanpa error yang terlihat.

Halaman admin yang bergantung padanya akan membeku dengan cara yang sama:
menampilkan angka lama sambil terlihat normal. Itu **lebih buruk** daripada
tidak realtime, karena owner mengambil keputusan dari angka yang dia kira
baru. Polling tidak bisa gagal diam-diam — penanda waktunya berhenti maju.

Dua aturan yang menyertainya, keduanya soal tidak merusak pekerjaan orang:

- penyegaran **dilewati** kalau fokus ada di dalam form, atau ada form yang
  sudah disentuh tapi belum dikirim;
- diperiksa **dua kali** — sebelum meminta dan sesudah jawabannya datang,
  karena orangnya bisa mulai mengetik di tengah jalan.

Berhenti setelah tiga kegagalan berturut-turut, lanjut lagi saat tab dibuka.

**Yang sekarang bisa diubah dari web**

| | Siapa |
|---|---|
| Harga, durasi, nama, aktif/nonaktif paket | owner |
| Tambah paket baru | owner |
| Harga F&B | owner |
| **Stok & ketersediaan F&B** | admin — "Mie Goreng habis" kejadian harian |
| Status pesanan F&B (satu langkah maju, atau batal) | admin |
| Tutup shift + catatan | pemilik shift / admin |

**Keputusan kecil yang menghindari jebakan**

- `price` hanya dikirim kalau **berubah**. Form selalu memuat kolom harga;
  meneruskannya apa adanya membuat Service menolak admin yang hanya
  mengubah stok — padahal itu justru pekerjaan hariannya.
- `$request->boolean()` untuk checkbox. Browser **tidak mengirim** checkbox
  yang tidak dicentang; tanpa itu, menonaktifkan paket mustahil.
- Stok kosong = **tidak dilacak**, bukan nol.
- Status F&B hanya menawarkan **satu langkah maju**, bukan lima pilihan.
  Dropdown penuh mengundang lompatan yang pasti ditolak — tapi baru setelah
  ditekan.
- `<form>` ditaruh di luar tabel lewat atribut `form=`; `<form>` tidak boleh
  jadi anak langsung `<tr>` dan browser akan memindahkannya diam-diam.
- Pesan hasil aksi ada di **luar** `#live`, supaya tidak ikut terhapus saat
  halaman menyegarkan diri beberapa detik kemudian.

**Files changed**

| | |
|---|---|
| Baru | `Web/AdminActionController.php`, `components/{field,money-input,nav-link}.blade.php`, `resources/js/app.js`, `tests/Feature/Web/AdminActionsTest.php` |
| Diubah | `routes/web.php` (+5 rute aksi, +izin), `layouts/app.blade.php` (`#live`, pesan aksi, penanda segar), `admin/{pricing,fnb,shifts}.blade.php`, `Web/AdminController.php` |

**DB changes** — tidak ada. **API/Events** — tidak ada. Tahap 0 tidak tersentuh.

**Tests** — **399 lulus** (+16), 1.265 assertion.

`AdminActionsTest` membuktikan web memakai Service yang sama lewat
**akibatnya**, bukan dengan membaca kode: izin per field ditegakkan, dan
audit log terisi `before.price → after.price`. Keduanya hilang diam-diam
kalau suatu saat ada yang mengganti panggilan Service dengan
`$model->update()`.

**Manual test** — harga PS3 1 Jam diubah 8.000 → 9.000 lewat browser;
tersimpan, "Setara / jam" ikut berubah, dan audit mencatat `8000 → 9000`
atas nama Owner. Seeder dijalankan ulang untuk mengembalikannya.

**Known issues**

- **Pengeluaran kasir belum ada** (OD-029) — rekonsiliasi laci masih kurang
  satu suku, dan halaman Shift mengatakannya terang-terangan.
- **Promo belum ada sama sekali** di backend → **OD-032** (baru).
- HPP belum bisa diubah; `UpdateFnbProductRequest` belum menerima field itu.
- Station & tipe konsol belum bisa diubah (OD-028).
- Halaman Customer dan Audit belum punya aksi apa pun — keduanya memang
  hanya untuk dibaca.

**Next step** — OD-029 (pengeluaran kasir). Satu tabel, satu endpoint, satu
form, dan setelah itu angka "kas seharusnya" berhenti berbohong.

---

### 2026-10-11 — [Admin Web] Tujuh dari sembilan celah "backend ada, UI belum"

User meminta seluruh daftar celah dikerjakan. Tujuh item Laravel selesai;
dua sisanya (Reverb di client, Kotlin ke Laravel) **sengaja tidak
dikerjakan** — alasannya di bawah.

**Yang selesai**

| | Cara |
|---|---|
| Detail sesi | halaman baru `/admin/sesi/{id}` — tiap baris item, tiap pembayaran, jejak audit |
| Struk + kirim WA | di halaman detail, tautan `wa.me` (DEC-035) |
| Daftar pembayaran | halaman baru `/admin/pembayaran`, per hari |
| Daftar member dari web | form di halaman Customer, + tombol "jadikan member" per baris |
| Tambah produk F&B | endpoint **API baru** `POST /fnb/products` + form |
| Ubah HPP | field baru di `PATCH /fnb/products/{id}` + kolom di form |
| Kelola user | ❌ **tidak dikerjakan** — lihat "Yang tidak dikerjakan" |

**Keputusan yang paling berpengaruh: siapa boleh apa**

- **Tambah menu = owner**, bukan `fnb.manage`. Menambah produk berarti
  menetapkan harganya; membolehkan admin akan membuka jalan memutar yang
  persis sama dengan mengubah harga produk lama (DEC-020).
- **HPP = owner** juga. Ia bukan harga yang dibayar customer, tapi ia
  menentukan margin di setiap laporan laba. Dipilih yang lebih ketat dulu —
  melonggarkan nanti jauh lebih murah daripada menarik kembali akses.
  Dicatat **OD-033**.

**Satu bug yang nyaris lolos, ketahuan karena memeriksa database**

Daftar kategori F&B hampir saya tulis `['MAKANAN', 'MINUMAN', 'SNACK']`.
Isi database ternyata `Makanan, Minuman, Snack`. Daftar karangan itu akan
menciptakan kategori kembar yang hanya berbeda huruf besar — persis bug
yang saya tulis peringatannya di komentar beberapa baris di atasnya.

Sekarang kategorinya **dibaca dari database**, dan `StoreFnbProductRequest::kategori()`
dipakai dropdown maupun validator. Dropdown dan validator yang punya daftar
sendiri-sendiri akan berbeda pada perubahan pertama.

**Detail sesi: yang sengaja ditampilkan**

Halaman ini punya satu tugas — menjawab "kenapa tagihannya segitu".

- **Durasi sebenarnya dan durasi ditagih berdampingan.** "Kenapa 63 menit
  ditagih 60" pasti ditanyakan, dan jawabannya harus ada di layar yang sama,
  bukan di dokumen yang tidak akan dibuka saat customer menunggu (DEC-009).
- **Tarif yang dibekukan.** Angka ini yang menjelaskan kenapa tagihan tidak
  ikut berubah setelah owner menaikkan harga (DEC-040).
- **Kelebihan bayar.** `balanceDue()` dijaga tidak negatif supaya tablet
  tidak menampilkan tagihan minus (API.md §7) — tapi di halaman audit,
  kelebihan itu justru yang perlu terlihat: ia berarti ada yang salah.
- Baris total bernilai nol **disembunyikan**: lima baris "Rp 0" membuat satu
  angka yang penting jadi sulit ditemukan.

**Halaman pembayaran: yang belum dikonfirmasi tampil, tapi tidak dijumlahkan**

Menyembunyikannya membuat selisih laci jadi misteri; ikut menjumlahkannya
membuat omzet terlihat lebih besar dari uang yang benar-benar ada. Keduanya
salah.

**Files changed**

| | |
|---|---|
| Baru | `admin/{session,payments}.blade.php`, `StoreFnbProductRequest.php`, `tests/Feature/Web/AdminDetailTest.php` |
| Diubah | `MasterDataService` (+`createFnbProduct`, HPP dikunci, HPP di snapshot audit), `FnbController` (+`storeProduct`), `UpdateFnbProductRequest` (+`hpp`), `AuditAction` (+`FNB_PRODUCT_CREATED`), `Web/Admin{,Action}Controller`, `routes/{api,web}.php`, 4 view |

**DB changes** — tidak ada.
**API/Events** — `POST /fnb/products` (baru, owner), `hpp` di `PATCH /fnb/products/{id}`. **CHANGELOG DRAFT 17.**

**Tests** — **423 lulus** (+24), 1.327 assertion.

**Satu kesalahan saya sendiri**

Menyisipkan komentar lewat `php -r` dengan `*\/` — itu escape JavaScript,
bukan PHP. Komentarnya jadi tidak tertutup dan **seluruh suite gagal**
dengan parse error. Ketahuan langsung oleh test, bukan oleh pembacaan.

**Yang TIDAK dikerjakan, dan kenapa**

| | Alasan |
|---|---|
| **Kelola user** | Butuh endpoint baru yang menangani **password**. Itu permukaan paling sensitif di sistem ini dan pantas dikerjakan sendirian, bukan ditempel di akhir batch tujuh item. Juga belum jelas: boleh reset password orang lain? wajib ganti saat pertama login? |
| **Reverb di Flutter** | Flutter **masih memakai `FakeBillingRepository`** dan belum punya layar login. Memasang klien realtime sebelum aplikasinya tersambung ke API berarti membangun atap sebelum dindingnya ada |
| **Kotlin ke Laravel** | Urutannya sama: `ServerConnector` sudah ada tapi belum dipanggil `AgentService`. Menyambung ke `/devices/*` adalah langkah sesudah itu, dan keduanya milik Tahap 2 |

**Next step** — OD-029 (pengeluaran kasir), atau kelola user kalau akun
produksi sudah dibutuhkan.

---

### 2026-10-11 — [Admin Web] Semua operasi sesi masuk — DEC-045

User membalik DEC-044: Laravel adalah **owner dari semua fitur** dan harus
punya setiap akses, walaupun bukan dia yang berhadapan dengan customer.

**Delapan operasi baru dari web**

mulai sesi · catat pembayaran · extend · pindah station · pesan F&B ·
checkout · batalkan sesi · buka shift

Semuanya memanggil Service yang sama dengan API. Izin di `routes/web.php`
**disalin persis** dari `routes/api.php` — dua pintu dengan gerbang berbeda
sama saja dengan satu pintu tanpa gerbang.

**Tiga bug nyata, ketiganya ketemu dengan mencoba, bukan membaca**

1. **Validasi `min:1` pada qty F&B menolak setiap pesanan.** Form
   menampilkan seluruh menu dengan kolom jumlah, jadi menu yang TIDAK
   dipesan ikut terkirim bernilai 0 — dan validasi berjalan sebelum
   penyaringan. Ditemukan test.

2. **Penyegaran otomatis menghapus isian panel sebelum sempat dikirim.**
   Penjaganya hanya aktif setelah ada yang diketik; membuka panel lalu
   membaca pilihan paketnya sepuluh detik sudah cukup kehilangan. Sekarang
   penyegaran dilewati selama ada `<details open>`. **Test tidak menemukan
   ini** — test tidak menunggu sepuluh detik. Ketemu saat menjalankan
   alurnya sungguhan di browser.

3. **"Open Tab — tanpa batas" muncul pada sesi Prepaid.** `end_at` null
   punya dua arti: Postpaid memang tanpa batas, Prepaid yang belum dibayar
   timernya belum mulai. Menyamakannya membuat sesi menunggu bayar terbaca
   seolah boleh main sepuasnya.

**Tata letak: diukur, bukan dilihat**

10 halaman × 5 lebar (375–1920), dengan **semua panel aksi dibuka** supaya
form-nya ikut diukur. Tiga elemen terdeteksi keluar batas; dua di antaranya
memang di dalam area geser yang disengaja (chip filter).

Yang ketiga nyata: **tabel dashboard satu-satunya yang tidak memakai
`table-stacked`** — di ponsel ia digeser menyamping sementara semua tabel
lain jadi kartu. Sudah disamakan.

**Keputusan yang sengaja berbeda dari API**

| | Web | Kenapa |
|---|---|---|
| `Idempotency-Key` | tidak dipakai | Di browser, form yang dikirim dua kali adalah dua niat berbeda. Pengamannya state machine |
| Alasan pembatalan | **wajib** | Membatalkan dari belakang meja tanpa alasan adalah persis yang perlu dijelaskan saat laporan tidak cocok |
| Split payment | satu pembayaran | Split dipakai tablet tempat customer berdiri membagi tunai dan QRIS |
| Extend | pilihan, bukan kolom bebas | Kolom bebas mengundang "45 menit" yang pasti ditolak DEC-007 |
| Station tujuan swap | disaring di server | Dropdown yang menawarkan pilihan lalu ditolak setelah ditekan membuat orang mengira sistemnya rusak |

**Files changed**

| | |
|---|---|
| Baru | `Web/SessionActionController.php`, `components/{action-panel,action-submit,select-field}.blade.php`, `tests/Feature/Web/SessionActionTest.php` |
| Diubah | `routes/web.php` (+8 rute), `admin/{session,stations,shifts,dashboard}.blade.php`, `Web/AdminController.php`, `resources/js/app.js` |

**DB changes** — tidak ada. **API/Events** — tidak ada yang berubah.

**Tests** — **436 lulus** (+13), 1.375 assertion. `SessionActionTest`
menjalankan golden path lewat web: mulai → bayar → F&B → extend → checkout,
dan memeriksa harga extend **dihitung server** (30 menit pada tarif 10.000
= 5.000) apa pun yang dikirim form.

**Manual test** — alur nyata di browser: panel dibuka, bertahan melewati
siklus penyegaran, sesi `S-20261011-0001` terbentuk di ST01 dengan baris
RENTAL dan jejak audit. Sesi ujinya lalu dibatalkan supaya ST01 kembali
kosong.

**Known issues** — katalog kasir masih jauh dari lengkap: pause, booking,
chat/approval, promo, pengeluaran kasir, F&B walk-in, kendali TV, top-up,
poin, aksesori, mode offline. Semuanya **belum punya backend**, bukan
sekadar belum punya UI.

**Next step** — OD-029 (pengeluaran kasir).

---

## 12 Okt 2026 — Pengeluaran kasir (DEC-046) + tabel menu dirapikan

**Satu kalimat:** rekonsiliasi laci berhenti menuduh kasir jujur.

### Yang diperbaiki, dan kenapa itu penting

Rumusnya seharusnya `Modal + Tunai − Pengeluaran`. Suku terakhirnya tidak
pernah dibangun, jadi kasir yang mengambil Rp 20.000 dari laci untuk beli
galon membuat sistem melaporkan kas **kurang** Rp 20.000 — dan selisih itu
masuk audit log dengan namanya tertera. Fitur anti-bocor yang justru jadi
sumber tuduhan palsu.

Sekarang satu rumus di satu tempat: `ShiftService::expectedCash()`, dipakai
`close()`, `ShiftPresenter` (tablet), **dan** halaman Shift. Yang penting
bukan kerapiannya — rumus yang disalin ke layar akan melenceng dari rumus
yang dipakai saat tutup shift, dan kasir yang menyetor uang sesuai angka di
layar justru tercatat punya selisih yang tidak bisa dijelaskan siapa pun.

Halaman Shift menampilkan sukunya satu per satu dengan angkanya
(`Rp 200.000 modal awal + Rp 0 tunai masuk − Rp 67.000 pengeluaran`), supaya
kasir bisa mengulang hitungannya di kertas.

### Keputusan yang diambil (jawaban atas OD-029)

Menempel ke **shift**, bukan tanggal. Boleh dicatat **pemegang shift atau
admin** — aturan yang sama dengan menutup shift. **Tanpa** persetujuan owner
per belanja: menunggu balasan membuat pencatatan ditunda, dan pengeluaran
yang diingat belakangan selalu lebih kecil dari yang sebenarnya. **Tanpa**
batas nominal: batas hanya memindahkan belanja besar ke luar catatan.
Keterangan **wajib, minimal 3 huruf**. Kategori daftar tertutup, karena
teks bebas membuat "es batu" dan "Es Batu" jadi dua kelompok di laporan.
**Tidak bisa dihapus**, dan tidak bisa ditambahkan ke shift yang sudah
ditutup — keduanya pintu belakang untuk menutupi selisih setelah ketahuan.

### Bug tata letak yang ketemu sambil jalan

**Seluruh halaman bisa digeser ke samping di laptop 1366px.** Bukan di
halaman Shift saja — di **setiap** halaman, sejak header dibuat. Nav sebaris
menyala mulai `xl` (1280px), padahal isinya butuh 1428px: merek 215 + sembilan
menu 896 + blok akun 293. Diukur di browser, bukan ditebak.

Titik tukarnya dipindah ke `2xl` (1536px), dan nav sebarisnya diberi
`justify-center-safe` + geser internal supaya menu pertama tetap terjangkau
kalau suatu saat menunya bertambah lagi. Nama panjang di blok akun dibatasi
`max-w-36 truncate` — pemiliknya tidak akan pernah melaporkan namanya sendiri
sebagai bug tata letak.

Test barunya tidak memeriksa pikselnya (PHPUnit tidak bisa), tapi memeriksa
bahwa **kedua nav bertukar di lebar yang sama**. Kalau tidak, ada rentang
lebar yang muncul tanpa navigasi sama sekali.

### Tabel Menu & Stok

Tiga tabel per kategori diganti satu tabel `table-fixed` + `<colgroup>` +
baris pemisah kategori. Sebelumnya tiap kategori punya header sendiri dan
lebar kolomnya ditentukan isinya masing-masing, jadi tidak ada satu pun
kolom yang lurus antar kategori.

**Files changed**

| | |
|---|---|
| Baru | `CashExpense.php`, `StoreExpenseRequest.php`, migrasi `cash_expenses`, `admin/partials/menu-stok.blade.php`, `tests/Feature/Api/CashExpenseTest.php` |
| Diubah | `ShiftService.php` (+`expectedCash`, +`recordExpense`, `summary.expense`), `ShiftController.php`, `ShiftPresenter.php`, `AuditAction.php`, `Shift.php`, `Web/AdminActionController.php`, `Web/AdminController.php`, `routes/{api,web}.php`, `admin/{shifts,fnb}.blade.php`, `layouts/app.blade.php` |

**DB changes** — migrasi `2026_10_11_143642_create_cash_expenses_table`:
`shift_id` (cascade), `amount` unsigned int, `category` varchar(32), `note`
varchar(255) **NOT NULL**, `actor_id` (restrict), index `[shift_id, created_at]`.

**API/Events** — `POST /shifts/{id}/expenses` baru. Objek `shift` bertambah
`summary.expense` dan `expected_cash`. Tidak ada event baru. CHANGELOG
DRAFT 18.

**Tests** — **450 lulus** (+14), 1.420 assertion. Yang diperiksa bukan
"pengeluaran tersimpan" melainkan **angkanya ikut dalam hitungan**: rumus
tiga suku dengan nilai berbeda-beda, dan selisih saat `close()` yang
memakai rumus yang sama. Test lama
`test_shift_menyebut_pengeluaran_kasir_belum_ada` dihapus — isinya sudah
tidak benar.

**Manual test** — form diisi lewat browser di 1366px: `Rp 5.000 /
Perbaikan / "lem stik rusak"` → pengeluaran 67.000 → 72.000, kas seharusnya
133.000 → 128.000, baris baru muncul paling atas. Lebar 320/375/768/1366/
1536/1920 diperiksa: tidak ada yang meluber.

**Known issues** — pengeluaran belum masuk laporan laba (HPP dan biaya
operasional bulanan masih kosong). F&B walk-in (**OD-030**) masih terbuka:
pembeli yang cuma beli rokok belum bisa dilayani sama sekali.

**Next step** — OD-030 (F&B walk-in), lalu station & tipe konsol yang bisa
ditambah-ubah dari halaman owner (OD-028).

---

## 12 Okt 2026 (lanjutan) — Station & tipe konsol bisa diurus sendiri (DEC-048)

**Satu kalimat:** menambah PS baru tidak lagi butuh seeder atau SQL.

User: *"aku mau kamu buat untuk edit di owner ini lebih flexsibel atau bisa
custom sesuai hati. kayak tambah ps. nah ini bisa custome namanya,
tipenya, dll."*

### Apa yang sekarang bisa dilakukan dari halaman Station & TV

Tambah station (kode, nama, tipe konsol, urutan). Ubah nama, status, kode,
tipe. Tambah tipe konsol dengan nama bebas — "PS5 Pro", "VIP Room",
"Simulator Balap". Nonaktifkan tipe yang tidak dipakai lagi.

Kode pendaftaran TV sekarang **terlihat di kartu station**, selama belum ada
TV yang memakainya. Sebelum ini kodenya cuma ada di database — station yang
baru dibuat tidak punya cara dipasangkan ke TV sama sekali.

### Izinnya dua tingkat, bukan satu

Permission baru `station.manage` dipegang **admin ke atas**: menandai "PS3
nomor 4 rusak" adalah kejadian harian, dan menguncinya untuk owner berarti
station rusak tetap ditawarkan ke customer sampai owner sempat membuka
laptopnya.

Yang tetap owner, ditegakkan **Service** bukan route: membuat station,
mengubah `code`, mengubah tipe konsol, dan seluruh urusan tipe konsol.
Polanya sama persis dengan menu F&B — route longgar, field dikunci.

### Tiga kunci yang mencegah kerusakan diam

Ketiganya ada karena akibatnya **tidak menimbulkan error apa pun**:

1. **Kode terkunci selama TV terdaftar.** TV berlangganan
   `private-station.{code}` saat boot; kode yang berubah membuatnya diam
   selamanya. Tidak ada yang tahu sampai seseorang menyadari layarnya tidak
   pernah berganti.
2. **Tipe terkunci selama ada sesi berjalan.** Sesi berjalan akan menunjuk
   tarif yang bukan dasar harganya.
3. **Tipe tidak bisa dinonaktifkan selagi dipakai station aktif.** Station-nya
   tetap terlihat kosong dan bisa diklik, lalu tidak ada satu pun paket yang
   bisa dipilih — kasir akan mengira sistemnya rusak.

Yang sengaja DIBOLEHKAN: mengubah nama station yang TV-nya sudah terdaftar.
Yang berbahaya kodenya, bukan namanya.

Kode station juga tidak boleh mengandung titik — `private-station.{code}`
memakai titik sebagai pemisah segmen.

### Tidak ada hapus

Station dan tipe dipegang setiap sesi yang pernah berjalan di atasnya.
Menghapusnya membuang dasar harga dari riwayat yang sudah dibayar. Yang
pensiun: `DISABLED` untuk station, `is_active: false` untuk tipe.

### Satu test dibuktikan dengan merusak kodenya

`test_mengirim_kode_yang_sama_bukan_perubahan` lulus sejak pertama, dan itu
mencurigakan — 26 test baru yang semuanya hijau tanpa satu pun merah dulu
biasanya berarti ada yang tidak benar-benar diuji. Perbandingan "nilai baru
≠ nilai lama" dihapus sementara: test-nya langsung gagal dengan 403. Aturan
itu nyata, bukan hiasan — form web mengirim seluruh field termasuk yang
tidak disentuh, jadi tanpa perbandingan itu admin tidak akan bisa menyimpan
perubahan nama sama sekali.

**Files changed**

| | |
|---|---|
| Baru | `StationTypeController.php`, `Store/UpdateStationRequest.php`, `Store/UpdateStationTypeRequest.php`, `admin/partials/tipe-konsol.blade.php`, `tests/Feature/Api/StationManageTest.php` |
| Diubah | `MasterDataService.php` (+4 method), `Permission.php`, `UserRole.php`, `AuditAction.php` (+4), `StationController.php`, `MasterDataUpdated.php`, `Web/AdminActionController.php`, `Web/AdminController.php`, `routes/{api,web}.php`, `admin/stations.blade.php` |

**DB changes** — **tidak ada**. Skema `stations` dan `station_types` sudah
mendukung semuanya sejak awal; yang hilang cuma jalannya.

**API/Events** — `POST/PATCH /stations`, `GET/POST/PATCH /station-types`.
Permission baru `station.manage` di `data.user.permissions` (additive).
`master.updated` sekarang bisa membawa `resource: station | station_type`.
`master.updated` akhirnya didokumentasikan di REALTIME.md — selama ini cuma
ada di CHANGELOG, padahal API.md sudah menunjuk ke sana. CHANGELOG DRAFT 19.

**Tests** — **484 lulus** (+34), 1.512 assertion.

**Manual test** — station ST07 dibuat lewat form di browser: pesan suksesnya
menyebut kode pendaftaran `YSVEJP`, jumlah station pada tipe PS4 naik dari 3
ke 4, kartunya muncul di grid. Station ujinya lalu dihapus dari database dev.
Lebar 375/768/1366 diperiksa dengan semua panel terbuka: tidak ada yang
meluber.

**Known issues** — Flutter belum tahu apa-apa soal ini: ia tidak punya layar
pengaturan station, dan `master.updated` dengan `resource: station` akan
diabaikan begitu saja (itu perilaku yang benar, tapi berarti daftar station
di tablet baru ikut berubah setelah dimuat ulang).

**Next step** — master data sisanya yang belum bisa diubah dari web: paket
belum bisa dinonaktifkan per tipe secara massal, dan customer belum bisa
diedit sama sekali (hanya ditambah).

---

## 12 Okt 2026 (lanjutan 2) — Data customer bisa diperbaiki (DEC-049)

**Satu kalimat:** nama salah ketik tidak lagi permanen — dan jalur web
akhirnya ikut tercatat di audit.

### Dua hal, satu perbaikan

**Yang diminta:** customer hanya bisa dibuat, tidak pernah bisa diubah.
Nama salah ketik dan nomor HP yang kurang satu angka permanen, dan keduanya
baru ketahuan saat struk gagal terkirim atau saat orangnya datang lagi dan
tidak ditemukan di pencarian.

**Yang ditemukan sambil mengerjakannya:**
`AdminActionController::storeCustomer()` memanggil `Customer::create()`
sendiri. Jalur API mencatat audit setelahnya; jalur web **tidak mencatat
apa pun**. Customer yang ditambahkan dari Admin Web tidak punya jejak siapa
yang menambahkannya — tanpa error, hanya pertanyaan yang tidak bisa dijawab
berbulan-bulan kemudian.

Keduanya ditutup `CustomerService`: satu pintu, satu jejak. Ini kejadian
**kedua** di repo ini — yang pertama izin paket yang hilang di jalur web
(DEC-044). Polanya sama persis: controller yang menulis ke model sendiri
melewatkan sesuatu yang tidak kelihatan hilang.

### Form ubah di atas daftar, bukan di dalam barisnya

Panel di dalam sel tabel akan terjepit selebar kolomnya, dan di bawah 768px
tabel ini berubah jadi kartu bertumpuk — panel mengambang di dalamnya tidak
punya tempat.

Yang dipakai: tombol "Ubah" tiap baris adalah tautan GET ke `?edit=<id>`,
dan halaman menampilkan satu form di atas daftar. Tanpa JavaScript, bekerja
sama di setiap lebar, tidak ada keadaan buka/tutup yang bisa macet. Setelah
disimpan, redirect tanpa `?edit=` supaya formnya tertutup sendiri.

### Satu test yang ada bukan karena kodenya meragukan

`test_mengubah_nama_tidak_memindahkan_saldo_atau_membership`. Pertanyaannya
pantas muncul — "kalau nama bisa diubah, saldonya ikut pindah tidak?" — dan
pertanyaan seperti itu tidak boleh dijawab dengan tebakan oleh orang
berikutnya yang membaca kode ini.

**Files changed**

| | |
|---|---|
| Baru | `CustomerService.php`, `UpdateCustomerRequest.php` |
| Diubah | `Api/V1/CustomerController.php`, `Web/AdminActionController.php`, `Web/AdminController.php`, `AuditAction.php` (+`customer.updated`), `routes/{api,web}.php`, `admin/customers.blade.php` |

**DB changes** — tidak ada.

**API/Events** — `PATCH /customers/{id}` (tanpa `Idempotency-Key`: bukan
pembuatan data). Audit action baru `customer.updated`. CHANGELOG DRAFT 20.

**Tests** — **495 lulus** (+11), 1.541 assertion.

**Manual test** — nama diubah lewat form di browser 1366px: tersimpan,
`?edit=` hilang dari URL, form tertutup sendiri, membership SILVER dan
saldo tidak berubah. Data dev dikembalikan setelahnya.

**Known issues** — membership masih tidak bisa dinonaktifkan dari mana pun.
Itu bukan sekadar UI: perlu keputusan apa yang terjadi pada saldo yang
tersisa, dan belum pernah dibahas.

**Next step** — tanya user soal nonaktif membership + saldo, atau lanjut ke
sisa katalog kasir yang belum punya backend sama sekali (promo OD-032,
pause, booking, top-up, poin).

---

## 12 Okt 2026 (lanjutan 3) — Halaman Laporan + perapian seluruh halaman (DEC-050)

**Satu kalimat:** menu Laporan berhenti diredupkan, dan sebelas halaman
akhirnya memakai ukuran yang sama.

### 1. Halaman Laporan

Uang diterima · rental · F&B dengan modalnya · kas bersih · grafik per
jam/hari · metode bayar · performa per station · pengeluaran per kategori ·
menu terlaris · uang masuk per operator. Periode: hari ini, 7 hari, 30
hari, bulan ini, atau rentang tanggal bebas — pilihannya ikut di URL, jadi
bisa di-bookmark dan dikirim ke orang lain.

Grafiknya batang CSS, bukan pustaka: satu halaman tidak sebanding dengan
70 KB JavaScript, dan batang yang digambar browser tetap tampil saat skrip
gagal dimuat.

### 2. Bug yang ketemu karena dua halaman dibandingkan

**Dashboard Rp 346.000, Laporan Rp 394.000 — hari yang sama.**

`whereBetween` inklusif di kedua ujungnya, dipakai di dua belas tempat.
Transaksi tepat tengah malam terhitung di hari ini **dan** besok. Tidak ada
error, tidak ada yang ganjil di layar; hanya dua halaman yang tidak
sepakat. `BusinessDay::range()` sudah memperingatkan ini di komentarnya
sendiri, dan saya tetap melakukannya.

Ada test yang membandingkan Dashboard dan Laporan untuk hari yang sama, dan
satu lagi khusus transaksi tepat di batas hari. Keduanya dibuktikan dengan
mengembalikan `whereBetween` sebentar — langsung merah.

### 3. Tabel yang tidak menjumlah ke totalnya sendiri

Performa Station memakai "sesi yang berakhir" sementara angka besar di
atasnya memakai "item yang dibuat". Kolom Omzet tidak sama dengan Rental +
F&B. Sekarang satu dasar, dijaga test.

### 4. HPP dibekukan (`fnb_order_items.unit_hpp`)

Es teh dijual 5.000 modal 1.500 di Januari; Februari HPP diubah jadi 2.500;
laporan laba Januari **ikut berubah sendirinya**. Kolomnya nullable dan
tidak diisi mundur — halaman menyebutkan berapa porsi yang belum punya HPP,
karena laba dari sebagian data bukan laba.

### 5. Perapian sebelas halaman

| Yang berbeda-beda | Sekarang |
|---|---|
| Lima varian padding kartu (`p-6`, `p-5`, `p-4 sm:p-5`, `p-4 sm:p-6`, bawaan) | satu bawaan `p-4 sm:p-6`, prop `padding` tidak dipakai lagi |
| Jarak antar blok `mb-4`/`mb-6`/`mb-8`/`mb-6 sm:mb-8` | `mb-4`; `mb-6` hanya milik `x-page-header` |
| Dashboard menyusun judulnya sendiri | `x-page-header`, sama dengan sepuluh halaman lain |
| `gap-6` dan `xl:gap-6` di tiga halaman | `gap-4` |
| Satu `<h2 class="... mb-3">` | `mb-4` |

Tiga test baru menjaga ketiganya. Tanpa itu, konvensi ini akan melenceng
lagi pada halaman berikutnya yang ditulis.

**Tiga tombol mati di dashboard dihapus** — "Bulan ini", "Ekspor", "Filter"
tidak pernah melakukan apa pun sejak disalin dari berkas referensi. Tombol
yang tidak bekerja lebih buruk daripada tombol yang tidak ada: orang
menekannya, tidak terjadi apa-apa, dan yang disalahkan sistemnya. Diganti
satu tautan yang bekerja: **Laporan lengkap**.

### Font

Plus Jakarta Sans memang **sudah** terpasang dan terpakai di semua halaman
— diperiksa di browser: lima bobot termuat, `font-family` terhitung Plus
Jakarta Sans di `body` dan heading. Yang kurang adalah penjaganya: test
`@fonts` hanya memeriksa layout admin, padahal halaman login punya
`<html>` sendiri dan bisa kehilangan fontnya tanpa satu pun halaman admin
ikut berubah. Sekarang semua berkas ber-`<html>` diperiksa.

**Files changed**

| | |
|---|---|
| Baru | `ReportData.php`, `admin/reports.blade.php`, `tests/Feature/Web/ReportTest.php`, migrasi `unit_hpp` |
| Diubah | `Web/AdminController.php`, `routes/web.php`, `layouts/app.blade.php` (nav Laporan hidup), `icon.blade.php` (+`chart`), `card.blade.php` (bawaan padding), `FnbService.php`, `FnbOrderItem.php`, 11 berkas halaman admin, `WebDesignTokensTest.php` |

**DB changes** — `fnb_order_items.unit_hpp` nullable unsigned int.

**API/Events** — **tidak ada**. Laporan khusus web; `unit_hpp` tidak pernah
dikirim ke client. Kontrak tetap DRAFT 20.

**Tests** — **520 lulus** (+25), 1.627 assertion. Dua test dibuktikan
dengan merusak kodenya dulu.

**Manual test** — 10 halaman × lebar 375 diperiksa dengan semua panel
terbuka: tidak ada yang meluber. Laporan diperiksa di 375 dan 1366. Dua
belas sesi demo dibuat di database dev supaya angkanya tidak nol.

**Known issues** — **Ada 12 sesi demo berkode `S-DEMO-…` di database dev**,
beserta pembayaran dan order F&B-nya. Dibuat supaya halaman Laporan bisa
dilihat berisi. Hapus dengan:
`App\Models\BillingSession::where('code','like','S-DEMO-%')->delete();`

Target omzet (PRD §27) belum ada — tidak ada tabelnya, dan belum pernah
dibahas. Laba bersih juga belum: biaya operasional bulanan belum punya
tempat.

**Next step** — tanya user soal target omzet & biaya bulanan, atau lanjut
ke katalog kasir yang belum punya backend (promo OD-032, pause, booking).

---

### 2026-11-15 — DEC-051 pusat satu arah · spesifikasi LXC · folder kerja disinkronkan

**Catatan penting soal sesi ini.** Pekerjaan hari ini dimulai di folder yang
ternyata **snapshot 11 Okt**, tertinggal 60 commit dari `origin/main`, dengan
**nol** commit yang tidak ada di remote. Akibatnya sebagian besar sesi
mengerjakan ulang yang sudah ada sejak Oktober: layar login Flutter,
`ApiBillingRepository`, filter paket per tipe konsol, dan pemanggilan
`ServerConnector` di `main()`. `git status` diperiksa di awal sesi, `git log`
terhadap remote tidak. Semuanya tersimpan di branch `wip/sesi-2026-11-15`
sebagai arsip — **jangan di-merge apa adanya**.

Yang di bawah ini adalah bagian yang benar-benar baru, ditulis ulang di atas
`origin/main`.

**Keputusan baru — DEC-051: server lokasi pemegang kebenaran, pusat satu arah**

User: *"Pusat satu arah saja."* Laravel di lokasi satu-satunya penulis; pusat
hanya menerima dan tidak pernah menulis balik. Yang mengirim adalah **Laravel
lokasi**, bukan tablet — jadi **DEC-004 tetap berlaku** dan risiko double
payment (R06) tidak dihidupkan kembali. Admin Web tetap di lokasi karena ia
menulis (DEC-045). Sisa pertanyaan → **OD-034**.

**ROADMAP 3A ditulis ulang.** Isinya sebelumnya memindahkan satu-satunya
server ke VPS — ISP mati berarti rental berhenti, yang membatalkan DEC-051.
Sekarang **3A-1** menaikkan server lokasi ke produksi (LXC) dengan exit
criteria "cabut internet, semua tetap jalan", dan **3A-2** menambahkan pusat.

**Files changed**
- baru: `docs/DEPLOY-LXC.md`
- `docs/DECISION-LOG.md` — DEC-051 + OD-034
- `docs/ROADMAP.md` — Tahap 3 ditulis ulang
- `CLAUDE.md` — §3 tahap + dua aturan client baru di §4
- `SYNC.md` — bagian arsitektur + bagian pindah ke Proxmox
- `backend/config/database.php` — fallback `sqlite` → `mysql`

**`docs/DEPLOY-LXC.md`** — spesifikasi LXC dibaca dari node `pve` yang
sebenarnya lewat `ssh pve`: PVE 9.2.21, 8 core, 9,8 GiB RAM tersisa (7
container sudah dialokasikan ~17,9 GiB, jadi node overcommit), VMID 108 bebas,
template `debian-13-standard` ada di storage `backup`. Hasilnya: **VMID 108 ·
Debian 13 (PHP 8.4 di repo resmi) · 2 vCPU · 2048 MB · 16 GB di `data-ssd` ·
static 192.168.0.108**. Yang paling mudah salah: **nginx harus `listen 8000`**,
karena tablet dan TV memindai subnet hanya di port itu (DEC-041).

**`config/database.php`** — bawaan Laravel `'sqlite'` diganti `'mysql'`. Kalau
`DB_CONNECTION` lupa diisi saat deploy ke LXC, Laravel diam-diam membuat
`database/database.sqlite` kosong: server menyala, `/health` menjawab, login
gagal tanpa sebab yang jelas, dan transaksi hari itu masuk ke berkas yang
tidak pernah di-backup.

**⚠️ Database lokal `cempaka_billing` tanggal 11 Okt terhapus.** Folder
`C:\xampp\mysql\data\cempaka_billing` dibuat 11 Okt 2026 10:02, jadi database
itu sudah ada sebelum sesi ini. `migrate:fresh --seed` dijalankan pada 15 Nov
04:50 untuk memperbaiki test yang gagal, dan `migrate:fresh` menghapus seluruh
tabel lebih dulu. Tidak bisa dipulihkan: `log_bin = OFF`, tidak ada dump
`*cempaka*.sql` di mesin itu. Yang hilang adalah data pengembangan — skema
dibangun sepenuhnya dari migration + seeder (DEC-002), dan sistem belum pernah
dipakai untuk uang nyata. **Pelajaran: `SELECT COUNT(*)` dulu sebelum
`migrate:fresh`, termasuk di database yang "cuma" lokal.**

**DB changes / API / Events** — tidak ada. Tidak ada kode yang ditulis untuk
DEC-051; pengiriman ke pusat baru berguna setelah ada transaksi nyata.

**Known issues**
- Pengiriman lokasi→pusat belum ada kodenya sama sekali (3A-2).
- OD-034 belum dijawab: pusat perlu UI laporan read-only sendiri atau tidak,
  dan apa yang dikirim ke sana.

**Next step** — jalankan ulang seluruh test di basis ini, lalu lanjut ke
pekerjaan Tahap 1/2 yang tersisa di `SYNC.md`.

---

### 2026-11-15 — Admin Web tidak bisa di-build: pengambilan font saat build dimatikan

**Gejala** — setiap halaman `/admin` menjawab 500:

```
ViteManifestNotFoundException: Vite manifest not found at: backend/public/build/manifest.json
```

**Sebab** — `npm run build` gagal, bukan karena kode:

```
[plugin laravel:fonts] TypeError: fetch failed ... AggregateError [ETIMEDOUT]
```

`vite.config.js` memakai `bunny('Plus Jakarta Sans', ...)`, yang mengunduh font
dari fonts.bunny.net **saat build** lalu men-self-host hasilnya. Niatnya benar
(DEC-002: halaman tidak boleh menarik font dari CDN saat dibuka), tapi
build-nya sendiri jadi menuntut internet.

Diuji dari shell user sendiri, bukan dari sandbox:

```
Test-NetConnection fonts.bunny.net -Port 443
WARNING: TCP connect to (156.146.56.170 : 443) failed
WARNING: TCP connect to (2400:52e0:1500::1173:1 : 443) failed
```

Gagal di IPv4 **dan** IPv6. `raw.githubusercontent.com` juga tidak terjangkau,
jadi mengunduh fontnya dari sumber lain pun tidak bisa saat ini.

**Kenapa ini lebih dari gangguan lokal** — `backend/public/build` ada di
`.gitignore`, jadi aset tidak pernah ikut repo dan **setiap mesin wajib
menjalankan `npm run build` sendiri**, termasuk LXC di lokasi. Build yang
menuntut internet bertentangan langsung dengan DEC-051, yang justru menuntut
lokasi tetap jalan tanpa internet.

**Yang dikerjakan** — entri `fonts:` dihapus dari `vite.config.js`, diganti
komentar yang menjelaskan sebabnya dan cara mengembalikan fontnya tanpa
mengorbankan build offline: taruh `.woff2` di `resources/fonts/`, commit
(OFL), tulis `@font-face` di `app.css`. Dicatat sebagai **OD-035**.

Build sekarang tidak menyentuh jaringan sama sekali:

```
✓ 3 modules transformed.
public/build/manifest.json             0.33 kB
public/build/assets/app-U2XLXMU9.css  81.18 kB
public/build/assets/app-Cj5RjCJ0.js    1.26 kB
✓ built in 945ms
```

**Files changed** — `backend/vite.config.js`, `SYNC.md`, `docs/DECISION-LOG.md`
(OD-035), `docs/PROGRESS.md`.

**Tests** — backend **520/520 lulus** (sebelumnya 474/520; 46 kegagalan
seluruhnya `ViteManifestNotFound`, nol dari sebab lain).

**Manual test**
1. `npm.cmd run build` → manifest terbentuk.
2. `curl` alur web: `/` → 302 `/admin` → 302 `/login` → 200.
3. Login `owner` di browser → Dashboard tampil penuh: 11 menu (Dashboard, Sesi,
   Station & TV, F&B, Harga & Paket, Pembayaran, Customer, Shift, Audit,
   Laporan), data nyata (Rp 0, 0/6 station), penyegaran otomatis tiap 10 detik.
   Tata letak utuh dengan font sistem.

**Known issues**
- Tampilan memakai `ui-sans-serif, system-ui`, bukan Plus Jakarta Sans. Bobot
  800 pada angka metrik besar akan dipalsukan browser (OD-035).
- `npm.ps1` diblokir Execution Policy PowerShell di mesin ini; pakai
  `npm.cmd run build`.

**Next step** — jawab OD-035 saat ada jaringan yang bisa mengunduh fontnya.

---

### 2026-11-15 — Admin Web memakai merek Amor Gaming Space

**Permintaan user:** sesuaikan UI admin/owner dengan logo Amor Gaming —
ikon maupun logo navbar.

**Sebelumnya** navbar dan layar login memakai ikon petir dalam lingkaran
`bg-brand-600`, dengan tulisan `config('app.name')` → "Cempaka Smart Billing".
Itu nama **sistem**, bukan nama rental. DEC-017 menetapkan mereknya **Amor
Gaming Space**, dengan Cempaka sebagai atribusi pembuat.

**Files changed**
- baru: `backend/config/brand.php`, `backend/resources/views/components/brand-mark.blade.php`,
  `backend/tests/Feature/Web/BrandingTest.php`, `backend/public/images/*`
- `backend/resources/views/components/layouts/app.blade.php` — lencana merek
  di navbar, `<link rel="icon">`, judul halaman memakai nama rental
- `backend/resources/views/auth/login.blade.php` — lencana merek bertumpuk + favicon
- `backend/resources/views/admin/session.blade.php` — pesan struk WhatsApp

**`config/brand.php`** — cermin dari `operator-app/lib/core/brand.dart`.
Alasannya sama: tidak boleh ada nama merek yang diketik di Blade, supaya
memasang aplikasi ini untuk rental lain (OD-012) berarti mengubah satu berkas.
Sengaja **tidak** memakai `config('app.name')` — nilai itu milik instalasi
Laravel dan ikut muncul di log, antrian, serta field `instance` pada
`/api/v1/health`. Menyamakannya membuat mengganti satu berarti mengganti yang
lain tanpa sengaja.

**Logo yang dipakai `mark`, bukan `full`.** Tulisan "AMOR GAMING SPACE" pada
logo penuh berwarna putih-perak; di atas latar terang Admin Web ia nyaris
tidak terbaca. Lencananya memakai gambar gamepad saja, lalu namanya ditulis
dengan CSS dua baris — "Amor" tebal, "GAMING SPACE" kecil berjarak lebar —
persis seperti `BrandMark` di Flutter. Kontrasnya jadi mengikuti token tema.

**Aset di `public/images/`, bukan `resources/`.** Aset Vite menuntut
`npm run build` berhasil lebih dulu, dan build itu baru saja terbukti bisa
gagal total di mesin tanpa internet. Logo yang hilang karena build gagal
membuat halaman terlihat rusak padahal yang salah cuma asetnya.

**Ikon tab** dibuat persegi dari logo gamepad (512, 180, 32 px) dengan PIL —
aslinya 256×137, dan browser memipihkannya kalau dipakai apa adanya.
Sebelumnya tidak ada `<link rel="icon">` sama sekali, jadi tab menampilkan
`favicon.ico` bawaan Laravel.

**Struk WhatsApp** ikut diperbaiki: pesannya memakai nama rental, bukan nama
sistem. Yang menerima struk itu customer, dan dia mengenal "Amor Gaming
Space".

**Tests** — backend **525/525 lulus** (dari 520; +5 `BrandingTest`).
Yang dijaga: berkas logo yang ditunjuk config benar-benar ada di `public/`,
layar login dan navbar memakai nama rental, `<link rel="icon">` terpasang, dan
**tidak ada nama merek yang diketik langsung di Blade** — yang terakhir itu
penjaga OD-012.

**Manual test** — diperiksa di browser pada lebar desktop dan ponsel (375px):
navbar menampilkan logo + "Amor / GAMING SPACE", di bawah `sm` menyusut jadi
logo saja tanpa merusak baris; layar login menampilkan logo bertumpuk; judul
tab "Dashboard — Amor Gaming Space".

**Known issues**
- Komentar `@fonts` di layout diperbarui: direktifnya sekarang tidak
  mengeluarkan apa-apa (lihat OD-035), tapi sengaja dibiarkan supaya langsung
  berfungsi lagi begitu fontnya dikembalikan.
- `welcome.blade.php` bawaan Laravel masih ada tapi sudah tidak terpakai —
  `/` dialihkan ke `/admin`.

**Next step** — OD-035 (kembalikan Plus Jakarta Sans) saat ada jaringan yang
bisa mengunduh fontnya.

---

### 2026-11-15 — TV Agent: idle berlogo, video pembuka, serah terima HDMI (DEC-052)

**Permintaan user:** TV yang menyala tanpa perintah operator menampilkan logo
dan nomor station; saat operator memulai, diputar video pembuka sampai selesai,
lalu layar menunggu input HDMI, dan begitu sinyalnya masuk layar diserahkan ke
konsol. User menegaskan TV-nya Android di atas 10.

**Files changed**
- baru: `HdmiInput.kt`, `res/raw/intro_tvagent.mp4`,
  `res/drawable-nodpi/logo_amor_full.png`
- `AgentState.kt` — `StartupPhase` + field `phase`
- `CommandSource.kt` — perintah `IntroFinished`, `HdmiSignalDetected`, dan
  aturan transisinya di `CommandApplier`
- `StateStore.kt` — tahap ikut disimpan & dipulihkan
- `KioskActivity.kt` — pemutar video, pemantau sinyal, serah terima, idle berlogo
- `AgentService.kt` — merebut layar kembali saat sesi berakhir
- `AndroidManifest.xml` — `USE_FULL_SCREEN_INTENT`
- `activity_kiosk.xml`, `strings.xml`

**Tests** — TV Agent **55/55 lulus** (dari 47; +8 test tahap pembukaan).
Yang dikunci: video sekali per sesi, sinyal HDMI tidak memotong video, tahap
tidak mundur, dan sesi baru memutar video lagi.

**Manual test** — emulator, APK dipasang, dipasangkan lewat HTTP lokal:
1. Idle → **logo Amor Gaming Space + ST01 + "Hubungi operator untuk memulai"**.
2. `POST /session` → **video pembuka memenuhi layar**, baris diagnostik dan
   titik koneksi hilang selama video.
3. Video selesai → **"Menunggu konsol"** + logo + kode station.
4. Emulator tidak punya input HDMI, jadi serah terima tidak pernah terjadi —
   dan setelah 12 detik layar berganti ke **"Tekan tombol SOURCE di remote"**.
   Itu persis jalur fallback yang akan dipakai kalau TV menolak.

APK debug sekarang **11 MB** (dari 4,2 MB) — video 6,8 MB ikut dibundel supaya
tidak pernah bergantung jaringan.

**Yang diperbaiki saat pengujian**
- Padding overscan dipindah dari root ke tiap pane. Sebelumnya video mewarisi
  padding dan menyisakan bingkai hitam yang terlihat seperti video gagal.
- Baris diagnostik dan titik koneksi disembunyikan selama video — di atas
  video keduanya terbaca sebagai cacat tampilan.

**Known issues — belum diuji di TV aktual (OD-036)**
- **Serah terima HDMI belum terbukti.** `HdmiInput` memakai `TvInputManager`
  (satu-satunya jalan yang didokumentasikan) dan tidak pernah mengklaim
  berhasil; kalau ditolak, tahap kembali ke menunggu dan layar menampilkan
  petunjuk manual. PRD §5/R01 melarang menjanjikannya sebelum dicoba.
- **Merebut layar saat waktu habis juga belum terbukti.** Sejak Android 10 app
  background tidak boleh memulai Activity; dipakai notifikasi
  `setFullScreenIntent()`. Sampai diuji, **jangan janjikan TV mati sendiri**
  saat waktu habis (DEC-033).
- Setelah serah terima, **timer tidak terlihat** selama bermain. Itu
  konsekuensi yang diminta, bukan bug.

**Next step** — pasang APK ini di TV `192.168.0.100`, lalu jawab OD-036:
apakah serah terima dan perebutan layar benar-benar jalan di sana.


---

### 2026-11-15 — Operator app bisa dijalankan di Chrome

**Permintaan user:** jalankan aplikasi operator di Chrome saja.

**Penghalangnya satu baris.** `lib/data/api/server_discovery.dart` meng-import
`dart:io` hanya untuk `NetworkInterface.list()` — dan satu import itu membuat
**seluruh** aplikasi gagal dikompilasi untuk web, bukan cuma fitur
pemindaiannya.

Fasadnya sudah ada sejak awal (`lib/data/tv/local_ip.dart`, conditional export
`dart:io` vs stub), tinggal dipakai. Ditambahkan `localIpv4All()` di kedua
implementasi — versi `dart:io` mengembalikan semua alamat (TV dan tablet bisa
punya WiFi dan Ethernet sekaligus, jadi satu alamat tidak cukup untuk
menurunkan prefix subnet), versi web mengembalikan daftar kosong.

**Files changed** — `lib/data/api/server_discovery.dart`,
`lib/data/tv/local_ip_io.dart`, `lib/data/tv/local_ip_stub.dart`.

**Tests** — Flutter **260/260 lulus**, `flutter analyze` bersih.

**Manual test**

```bash
cd operator-app
flutter run -d chrome --web-port=5000   --dart-define=API_BASE_URL=http://127.0.0.1:8000   --dart-define=WS_HOST=127.0.0.1 --dart-define=WS_PORT=8080
```

Layar masuk tampil di `http://localhost:5000` dengan merek Amor dan alamat
server `http://127.0.0.1:8000`. CORS tidak perlu disentuh: Laravel memasang
`HandleCors` di stack global dan default-nya sudah membuka `api/*` untuk semua
origin, method, dan header — termasuk preflight yang dipicu login.

**Known issues**
- Tombol **Cari otomatis** tidak berfungsi di Chrome. Browser tidak
  mengizinkan aplikasi membaca IP lokalnya, jadi subnet tidak bisa diturunkan.
  Di web alamat server diisi manual — dan default `127.0.0.1:8000` sudah benar
  untuk backend yang jalan di mesin yang sama.
- Kontrol TV langsung (DEC-015) juga tidak akan jalan dari Chrome dengan
  alasan yang sama.

**Next step** — tidak ada yang tertahan; Chrome dipakai untuk menguji alur
kasir tanpa emulator.

---

### 2026-11-15 — Tiga bug ditemukan saat pairing TV dari Chrome

**Laporan user:** operator bilang TV belum terpasang padahal agen sudah
terhubung, dan ada keterangan "waktu belum sinkron".

**1. `X-Server-Time` tidak terlihat di browser** — `backend/config/cors.php`
(baru).

Browser hanya memberikan segelintir header response kepada JavaScript; header
kustom **disembunyikan** kecuali disebut di `Access-Control-Expose-Headers`.
Laravel memasang `HandleCors` global, tapi tanpa `config/cors.php` daftar
`exposed_headers` kosong. Akibatnya `response.headers['x-server-time']`
selalu null di Chrome, `ServerTime` tidak pernah menghitung offset, dan
Pengaturan menulis "jam belum sinkron" selamanya.

Bukan kosmetik: DEC-003 dan CLAUDE.md §5 mewajibkan sisa waktu dihitung dari
`end_at` dikurangi (jam perangkat + offset). Tanpa offset client diam-diam
jatuh ke jam perangkat mentah — laptop yang jamnya meleset dua menit menagih
customer dua menit lebih cepat. Di Android tidak pernah terlihat karena
`dart:io` membaca header apa adanya.

**2. Diagnostik "Data billing" berbohong** — `settings_screen.dart`.

Barisnya mencetak `'Data contoh — belum dari server'` sebagai **teks mati**,
peninggalan masa fake repository. Aplikasi sudah memakai `ApiBillingRepository`
sejak 11 Okt, jadi operator yang membuka Pengaturan untuk memastikan datanya
nyata justru diberi tahu sebaliknya. Sekarang dibaca dari
`BillingRepository.isSample` — getter yang memang ada untuk itu.

**3. Pairing buntu kalau gagal tersimpan di sisi operator** —
`tv_pair_sheet.dart`.

Kode pairing **sekali pakai**: `Pairing.tryPair()` memanggil `regenerate()`
setelah berhasil, dan layar TV berhenti menampilkan kode begitu terpasang.
Kalau pemasangan berhasil di TV tapi gagal tersimpan di operator — koneksi
putus, sheet tertutup, atau kode yang sama dicoba dua kali — hasilnya buntu:
TV mengaku terpasang, operator tidak punya tokennya, dan tidak ada kode yang
bisa dibaca. Satu-satunya petunjuk sebelumnya adalah "Kode pairing salah",
yang menyesatkan.

Sheet sekarang memeriksa `requiresPairing` dari hasil probe: kalau TV sudah
terpasang, kolom kode **tidak ditampilkan** dan muncul penjelasan keadaannya
berikut jalan keluarnya. Perilaku agen tidak diubah — menampilkan kode secara
permanen akan melemahkan pairing, dan itu keputusan produk (OD-037).

**Tests** — Flutter **260/260 lulus**, analyze bersih. Backend tidak berubah
selain config baru.

**Manual test** — `curl -i /api/v1/health -H "Origin: http://localhost:5000"`
kini menjawab `Access-Control-Expose-Headers: X-Server-Time`.

**Known issues**
- Agen tetap tidak punya cara memulihkan diri dari pairing yatim selain
  hapus data aplikasi → **OD-037**.
- Tombol **Cari otomatis** dan **Pindai** tetap tidak berfungsi di Chrome.

**Next step** — jawab OD-037 kalau ini terjadi lagi di lapangan.

---

### 2026-11-15 — `ERR_INVALID_HTTP_RESPONSE` saat pairing: keep-alive basi

**Laporan user** — konsol Chrome saat menekan "Pasangkan":

```
POST http://127.0.0.1:8787/pair net::ERR_INVALID_HTTP_RESPONSE
```

**Bukan response yang rusak.** Diperiksa mentah-mentah dengan `curl -i`:
status line, header, dan `Content-Length` semuanya benar, dan `fetch()` dari
browser ke endpoint yang sama **berhasil** kalau dipanggil langsung.

**Yang rusak koneksinya.** NanoHTTPD dijalankan dengan `SOCKET_READ_TIMEOUT`
5 detik, tapi setiap response menulis `Connection: keep-alive`. Browser
menyimpan koneksi itu di pool jauh lebih lama daripada 5 detik.

Direproduksi persis di browser:

```js
await fetch('/health');                  // 200, koneksi masuk pool
await new Promise(r => setTimeout(r, 7000));   // operator mengetik kode
await fetch('/pair', {method:'POST', ...});    // TypeError: Failed to fetch
```

Urutan di lapangan sama: tekan **Cek** → ketik kode (lebih dari 5 detik) →
tekan **Pasangkan**, lewat koneksi yang sudah ditutup server.

**Kenapa ini yang membuat pairing buntu.** POST tidak idempotent, jadi Chrome
**tidak** mengulanginya di koneksi baru. Tapi request-nya kadang sempat sampai
dan TV benar-benar terpasang — menghasilkan persis keadaan "TV terhubung tapi
operator bilang belum" yang dilaporkan sebelumnya. Lalu buntu, karena kode
pairing sekali pakai.

**Files changed** — `LocalHttpCommandSource.kt` (`cors()`).

`setKeepAlive(false)` saja **tidak cukup**: NanoHTTPD menimpa nilai itu dari
header `Connection` milik request tepat sebelum mengirim, dan hanya
menghormati header yang sudah ada. Jadi header-nya ditulis eksplisit.
Diverifikasi: tepat satu `Connection: close` di response.

Keep-alive tidak memberi manfaat di sini — ini kanal kendali dengan beberapa
request pendek, bukan halaman berisi puluhan aset.

**Tests** — TV Agent **55/55 lulus**.

**Manual test** — skenario di atas diulang setelah perbaikan: `health: 200`
lalu `pair: 200` dengan `device_token` terbaca utuh.

**Next step** — OD-037 (pemulihan pairing yatim) jadi jauh lebih jarang
terpicu, tapi belum hilang: koneksi putus di tengah tetap mungkin.

---

### 2026-11-15 — 500 di `/shifts/current`: migration tertinggal setelah pull

**Gejala** — operator app berhenti memuat, konsol Chrome:

```
GET /api/v1/shifts/current 500
SQLSTATE[42S02]: Table 'cempaka_billing.cash_expenses' doesn't exist
```

**Sebab** — kelalaian saat sinkronisasi 15 Nov. `migrate:fresh --seed`
dijalankan **sebelum** folder ini di-fast-forward ke `origin/main`, dan dua
migration yang ikut tertarik tidak pernah dijalankan:
`create_cash_expenses_table` (DEC-046) dan `add_unit_hpp_to_fnb_order_items`
(DEC-050).

**Kenapa test tidak menangkapnya** — `phpunit.xml` memakai
`cempaka_billing_test` dengan `RefreshDatabase`, jadi skema test selalu
dibangun ulang dari berkas migration. 525 test lulus sementara database kerja
ketinggalan dua tabel. Ini kelas bug yang **tidak bisa** ditangkap test, dan
akan terulang setiap orang menarik perubahan skema.

**Yang dikerjakan** — `php artisan migrate` (bukan `migrate:fresh`: ada shift
berjalan dan pairing TV yang tidak boleh hilang). Lalu diverifikasi sembilan
endpoint API menjawab 200 dan aplikasi operator di Chrome memuat 6 station.

`SYNC.md` diberi peringatan di bagian atas: wajib `migrate` setiap habis
`git pull`, dengan gejalanya dicantumkan supaya dikenali tanpa menebak.

**Tests** — backend **525/525 lulus**.

**Ikut terbukti di browser** — status bar operator app kini menulis
**"jam: sinkron"**, bukan "belum sinkron". Perbaikan
`Access-Control-Expose-Headers` benar-benar sampai ke client.

**Next step** — tidak ada yang tertahan.

---

### 2026-11-15 — Sesi lunas tidak bisa ditutup: 422 di checkout

**Laporan user** — customer non-member pulang sebelum waktunya habis, sesi mau
diselesaikan:

```
POST /api/v1/sessions/{id}/checkout 422 (Unprocessable Content)
```

**Sebab — di sisi Flutter, bukan server.** `_CheckoutDialog._submit()` selalu
mengirim **tepat satu** baris pembayaran berisi `balanceDue`. Untuk Prepaid
yang sudah lunas di depan nilainya **0**, dan `CheckoutRequest` menolaknya:
`payments.*.amount` wajib `min:1`.

Dibuktikan dengan memanggil endpoint yang sama lewat curl memakai
`{"payments":[]}` — **berhasil**, sesi langsung `COMPLETED`. Server memang
mengizinkan daftar kosong; pesan validasinya sendiri berbunyi "boleh kosong".

Ini bukan kasus pinggiran: Prepaid dibayar di depan, dan customer yang pulang
lebih awal tidak menyisakan tagihan apa pun — sisa waktunya hangus, bukan
ditagih (DEC-024). Jadi **setiap** sesi Prepaid yang selesai tanpa tambahan
F&B akan menabraknya.

**Files changed** — `lib/ui/session/session_actions.dart`,
`test/checkout_lunas_test.dart` (baru).

Perbaikannya: tanpa sisa tagihan, daftar pembayaran dikirim kosong. Pemilih
metode dan validasi referensi QRIS juga disembunyikan — meminta operator
memilih "Tunai" untuk menerima Rp 0 adalah pertanyaan yang tidak punya
jawaban benar. Diganti satu baris: "Tidak ada sisa tagihan. Sesi tinggal
ditutup."

**Tests** — Flutter **262/262 lulus** (dari 260; +2). Test barunya memakai
`FakeBillingRepository` untuk membuat sesi Prepaid, membayarnya penuh, lalu
memompa dialog dan **merekam apa yang benar-benar dikirim** ke `checkout`.

Dua jebakan yang ditemukan saat menulisnya, dicatat sebagai komentar di test:
`pumpAndSettle()` menggantung selamanya karena `AsyncButton` memutar
`CircularProgressIndicator` yang animasinya tidak pernah berhenti; dan setup
repository wajib dibungkus `tester.runAsync()` karena `testWidgets` berjalan
di zona FakeAsync sementara fake repository memakai `Future.delayed`.

**Next step** — tidak ada yang tertahan.

---

### 2026-11-15 — TV tertinggal di "Menunggu pembayaran" setelah customer bayar

**Laporan user** — sudah membayar, tapi operator terlihat macet dan TV masih
menampilkan keadaan lama. Layar TV dipotret: **"Menunggu pembayaran · Walk-in"
di ST01**, padahal `sessions` di backend sudah `ACTIVE`.

**Sebab** — hanya `DashboardController` yang punya `TvSyncService`, dan
pendorongan ke TV hanya terjadi di dalam `refresh()`. `SessionDetailController`
tidak punya akses sama sekali.

Jadi setiap mutasi dari layar detail — **bayar, extend, swap, F&B, checkout** —
baru sampai ke TV ketika operator kebetulan kembali ke dashboard dan memicu
`refresh()`. Operator yang tetap di layar detail melihat TV diam, dan dari
sisi customer itu terbaca sebagai macet. Padahal uangnya sudah masuk.

**Files changed**
- `lib/data/tv/tv_sync_service.dart` — `pushSession(Session)` baru
- `lib/ui/session/session_detail_controller.dart` — menerima `TvSyncService`,
  mendorong di `_apply()`
- `lib/ui/dashboard/dashboard_screen.dart`, `lib/ui/session/session_detail_screen.dart`
  — menyuntikkan `TvSyncService`
- `tv-agent/.../CommandApplierTest.kt` — test transisi

`pushSession(Session)` ada karena `syncAll` butuh daftar `Station` yang hanya
dipegang dashboard, sementara layar detail memegang `Session`. Di dalamnya
`Session` dibungkus jadi `Station` seadanya supaya memakai **ulang**
`_syncStation` — pembandingan sidik, penandaan in-flight, dan pemetaan error
tetap tinggal di satu tempat.

Pendorongan dipasang di `_apply()`, satu-satunya corong hasil mutasi, jadi
semua aksi tercakup tanpa ada yang bisa terlewat. **Tidak di-`await`**: TV
yang lambat atau mati tidak boleh menahan layar operator; kegagalannya muncul
di layar Status TV.

**Tests** — Flutter **262/262 lulus**. TV Agent **56/56** (dari 55).

Test TV Agent baru mengunci transisi yang persis dialami user: sesi dibuat
menunggu bayar, lalu dibayar, dengan `session_id` **yang sama**. Kalau aturan
"jangan putar ulang video untuk sesi yang sama" ditulis terlalu longgar,
pembayaran tidak memicu apa pun dan TV tertinggal di layar menunggu.

**Known issues** — tidak ada yang baru.

**Next step** — tidak ada yang tertahan.

---

### 2026-11-25 — TV Agent berjalan di emulator lewat localhost

APK debug berhasil dipasang dan dijalankan pada AVD `Pixel_Tablet` (Android
15). `adb forward tcp:8787 tcp:8787` membuat endpoint kontrol emulator
tersedia dari host melalui `http://127.0.0.1:8787`; `GET /health` menjawab
identitas `cempaka-tv-agent`, dan `AgentService` terverifikasi berjalan
sebagai foreground service.

**Files changed** — dokumentasi ini saja; tidak ada perubahan aplikasi.

**DB changes** — tidak ada. **API/Events** — tidak berubah.

**Tests** — `:app:assembleDebug` berhasil; pemeriksaan manual
`http://127.0.0.1:8787/health` berhasil.

**Known issues** — AVD yang tersedia adalah Pixel Tablet, bukan Android TV.
Agent masih memakai kontrol HTTP lokal dan belum berkomunikasi dengan Laravel.

**Next step** — implementasikan registrasi device, heartbeat, dan state
recovery Laravel sesuai urutan di `SYNC.md`.

### 2026-11-25 — Enrollment TV Agent ke Laravel

**Dikerjakan**
- Operator memasukkan enrollment code station dari Laravel Admin; TV memanggil
  `POST /devices/register` dengan `device_uid` stabil dan `Idempotency-Key`.
- Laravel memeriksa bahwa enrollment code cocok dengan station yang dipilih.
  TV menyimpan token server, membaca `GET /devices/me/state`, lalu mengirim
  heartbeat tiap 30 detik dengan state lokal untuk rekonsiliasi.
- Status TV Operator sekarang juga menampilkan status dan heartbeat dari
  Laravel, terpisah dari status koneksi lokal.
- APK baru dibangun dan dipasang di AVD. `GET /health` teruji sebelum dan
  sesudah proses aplikasi dimulai ulang; `device_uid` tetap sama.

**Files changed** — request/service/test dan kontrak enrollment Laravel;
`BackendDeviceClient`, `AgentService`, pairing/state storage dan layar kiosk
TV; pairing/status Operator; README dan catatan ini.

**DB changes** — tidak ada migration. Emulator belum didaftarkan ke database
kerja karena pendaftaran mengikat device ke station yang dipilih.

**API/Events** — `POST /devices/register` menerima pemeriksaan silang
`station_code` opsional dan dapat membalas
`ENROLLMENT_CODE_STATION_MISMATCH`. TV kini memakai register, state, dan
heartbeat yang sudah tersedia; tidak ada event baru.

**Tests** — backend `DeviceTest` 22/22; Flutter target 38/38 dan
`flutter analyze` bersih; TV Agent unit tests dan `assembleDebug` lulus
(50 unit tests).

**Manual test** — APK terpasang dan berjalan di AVD Pixel Tablet;
`http://127.0.0.1:8787/health` menjawab, `device_uid` stabil setelah restart.
Laravel `/api/v1/health` juga menjawab. Enrollment dan heartbeat live belum
dijalankan karena kode enrollment akan mengikat emulator ke station database.

**Known issues** — Reverb belum digunakan; pemulihan token jika data operator
hilang membutuhkan reset pemetaan device oleh Admin; pairing fisik di Android
TV belum diuji. AVD ini Pixel Tablet, bukan Android TV.

**Next step** — pilih station dan gunakan enrollment code dari Laravel Admin
untuk mendaftarkan TV, lalu verifikasi ONLINE di layar Status TV setelah boot.

### 2026-11-25 — Verifikasi heartbeat TV setelah reboot

**Dikerjakan**
- Emulator terdaftar di ST01 dengan `device_uid` yang sama. Setelah `adb reboot`,
  `BootReceiver` otomatis memulai `AgentService`; token dan URL Laravel tetap
  tersimpan, jadi tidak perlu pairing ulang.
- Heartbeat pertama gagal karena AVD melaporkan Wi-Fi tersambung tetapi belum
  memasang default route ke gateway `10.0.2.2`. Setelah Wi-Fi emulator
  disambungkan ulang, koneksi ke Laravel berhasil dan service mengirim heartbeat
  pada siklus retry berikutnya.
- Laravel mencatat `last_seen_at=2026-11-25 09:04:29`; device kembali terdeteksi
  tanpa membuka ulang aplikasi atau mendaftarkan ulang device.

**Files changed** — `SYNC.md` dan catatan ini.

**DB changes** — tidak ada migration.

**API/Events** — tidak berubah; heartbeat tetap memakai `POST /devices/heartbeat`.

**Tests** — tidak ada test kode baru; verifikasi manual pascareboot berhasil
setelah route jaringan AVD pulih.

**Manual test** — `adb reboot`; pastikan log `AgentBoot`/`AgentService`
menunjukkan service berjalan; periksa `last_seen_at` Laravel setelah jaringan
emulator tersedia. Pada AVD ini route harus dipulihkan dengan menyambungkan
ulang Wi-Fi.

**Known issues** — AVD Pixel Tablet Android 15 tidak memasang default route
secara otomatis pada reboot yang diuji; TV fisik belum diuji. Reverb belum
digunakan.

**Next step** — ulangi uji boot dan heartbeat pada TV fisik dengan Wi-Fi lokasi.

### 2026-12-11 — Kerja 25 Nov di-commit; LXC 108 ternyata kosong

**Dikerjakan**
- Memverifikasi ulang klaim test 25 Nov sebelum commit. `DeviceTest` **22/22
  lulus, 69 assertion, 23,4 detik**.
- Pekerjaan enrollment TV 25 Nov (28 file) di-commit sebagai `b8a5340`.
  `tv-agent/video-tvagent.mp4` (6,8 MB) **sengaja tidak di-commit** — tidak
  dirujuk kode apa pun; asset yang dipakai aplikasi adalah
  `res/raw/intro_tvagent.mp4` yang sudah ada di repo.
- `SYNC.md` dirapikan: versi kontrak masih `DRAFT 20` padahal CHANGELOG sudah
  menambah DRAFT 21, dan tabel riwayat belum punya baris 25 Nov.

**Temuan — LXC 108 sudah ada tapi kosong.** `pct list` di node `pve`
menunjukkan VMID 108 `cempaka-smartbiling` **running**, dibuat 14 Nov 22:28
persis sesuai `docs/DEPLOY-LXC.md` §2 (2 core, 2048 MB, `data-ssd` 16 GB,
static `192.168.0.108/24`, `onboot 1`). Tapi isinya masih Debian 13 telanjang:
`/var/www` kosong, php/nginx/mariadb/composer/git belum terpasang, tidak ada
service jalan. Jangan mengira backend sudah hidup di sana.

**Temuan — MariaDB XAMPP tidak terpasang sebagai service Windows.** Setelah
laptop reboot, `mysqld` mati dan 22 test gagal dengan
`SQLSTATE[HY000] [2002] target machine actively refused it` (bukan `[1045]
Access denied` yang sudah tercatat sebelumnya — penyebabnya beda, gejalanya
mirip). Nyalakan dengan:

```bash
/c/xampp/mysql/bin/mysqld.exe --defaults-file=C:/xampp/mysql/bin/my.ini --standalone
```

**Files changed** — `SYNC.md`, catatan ini. Tidak ada perubahan kode.

**DB changes** — tidak ada. **API/Events** — tidak berubah.

**Tests** — backend `DeviceTest` 22/22 (69 assertion). Flutter dan TV Agent
belum dijalankan ulang di sesi ini; angkanya masih dari 25 Nov.

**Known issues** — Reverb belum ada di Flutter maupun Kotlin; TV fisik belum
diuji; LXC 108 masih kosong.

**Next step** — isi LXC 108 per `docs/DEPLOY-LXC.md` §3 sebagai server uji di
lokasi (PHP 8.4, MariaDB, nginx **:8000**, 4 systemd unit), supaya uji boot +
heartbeat TV fisik tidak bergantung pada laptop yang tidur dan IP DHCP.

### 2026-12-11 — Skrip deploy backend ke container lokasi

**Dikerjakan** — `deploy/install.sh` + `deploy/nginx/smartbilling.conf` + tiga
unit systemd + `deploy/README.md`. Satu perintah memasang backend dari GitHub
sampai jalan, dan aman diulang sehingga sekaligus jadi cara memperbarui.

**Temuan yang mengubah rencana**

| Hal | Keadaan |
|---|---|
| Container 108 **dibangun ulang** | Bukan lagi Debian 13 di `192.168.0.108` seperti `DEPLOY-LXC.md` §2, tapi **Ubuntu 26.04.1 di `192.168.0.138`** (disk 18 GB, swap 0, hostname `cempaka-biling`) |
| **Ubuntu 26.04 tidak punya `php8.4-*`** | Arsip resminya memberi PHP **8.5**. Baris `apt install` di §3 gagal di langkah pertama kalau diketik apa adanya. Skrip memilih versinya sendiri |
| **sshd mati** | `openssh-server` terpasang di template tapi `inactive`. SSH ke `.138` belum bisa sampai dinyalakan dari node |
| **Bug di `DEPLOY-LXC.md`** | Dokumennya menyuruh `REVERB_HOST=<ip LAN>` "yang diberikan ke client". Salah: itu alamat yang **dihubungi Laravel**, harus `127.0.0.1`. Diisi IP LAN, broadcast gagal **diam-diam** ke `failed_jobs`. `backend/.env.example` sudah menjelaskan ini dan dokumen deploy-nya bertentangan dengannya |

**Files changed** — `deploy/` (6 file baru), `docs/DEPLOY-LXC.md`, catatan ini.

**DB changes** — tidak ada. **API/Events** — tidak berubah.

**Tests** — tidak ada test baru; skrip diperiksa dengan `bash -n` dan
line-ending blob-nya dipastikan LF (CRLF akan membuat shebang gagal di Linux).

**Known issues** — **520 test backend belum pernah jalan di PHP 8.5**;
jalankan `php artisan test` di dalam container sekali sebelum dipercaya.
Push ke GitHub masih tertahan kredensial (Git Credential Manager tidak bisa
menampilkan prompt dari sesi non-interaktif). Backup belum diatur skrip.

**Next step** — user push, lalu nyalakan sshd dari node, buat deploy key
read-only di container, dan jalankan `deploy/install.sh --seed`.

### 2026-12-11 — Backend JALAN di container lokasi (192.168.0.138:8000)

**Hasil** — backend hidup di LXC 108. Keenam service `active`:
`php8.5-fpm`, `nginx`, `mariadb`, `smartbilling-reverb`, `-queue`, `-schedule`.

| Diuji dari laptop | Hasil |
|---|---|
| `GET /api/v1/health` | `app: cempaka-smart-billing`, `database: ok`, `broadcast: reverb` |
| Header `X-Server-Time` | ada — dipakai server-time offset (CLAUDE.md §5) |
| `POST /api/v1/auth/login` | token terbit untuk `operator1`, 14 permission benar |
| `GET /packages` / `/stations` | 4 paket · 6 station (ST01–ST06) |
| `GET /shifts/current` | `null` — benar, belum ada yang membuka shift |
| `GET /devices` | 0 — benar, belum ada TV terdaftar |
| `/admin` | 302 ke `/login`, dan `/login` 200 — **bukan 500**, berarti aset Vite ter-build |
| TCP 8080 | terbuka (Reverb) |

**PHP 8.5 terbukti menjalankan kode bisnisnya.** Risiko yang dicatat 11 Des
pagi turun, tapi belum nol: 520 test backend masih belum pernah dijalankan di
8.5 karena `composer install --no-dev` tidak memasang PHPUnit.

**Dipasang tanpa GitHub.** Push masih tertahan kredensial, jadi kode dikirim
manual (tar → `pct push`) dan skrip dijalankan dengan `SKIP_GIT=1`. Jalur git
tetap utuh untuk update nanti.

**Dua bug di `deploy/install.sh`, ditemukan saat dipakai sungguhan**

1. **`composer: command not found`** padahal Composer baru terpasang benar.
   `pct exec` memberi `PATH=/sbin:/bin:/usr/sbin:/usr/bin` — **tanpa
   `/usr/local/bin`**. Diperbaiki dengan `export PATH` di awal skrip.
2. **`.env` laptop ikut tersalin** karena tar hanya mengecualikan
   `.git`/`vendor`/`node_modules`. Isinya `APP_ENV=local`, `APP_DEBUG=true`,
   `DB_USERNAME=root` tanpa password, dan kunci Reverb laptop — dan karena
   skrip tidak menimpa `.env` yang ada, konfigurasi produksinya tidak pernah
   dibuat. `APP_DEBUG=true` di server membocorkan seluruh isi `.env` di
   halaman error. Skrip sekarang **menolak jalan** kalau menemukan `.env`
   dengan `APP_ENV=local` atau `APP_DEBUG=true`.

**Files changed** — `deploy/install.sh`, catatan ini.

**DB changes** — `migrate --force` + `db:seed --force` dijalankan di container
(database baru, bukan perubahan skema).

**Known issues** — password tiga user seeder masih `password` di server yang
terjangkau LAN; **ganti sebelum dipakai**. sshd di container masih `inactive`.
Push ke GitHub belum jalan. Backup belum diatur. Test suite belum jalan di 8.5.

**Next step** — matikan `php artisan serve` di laptop (dua server menjawab
`/health` di satu subnet membuat penemuan otomatis ambigu — DEC-041), lalu
setel operator app, lalu TV agent per station.

### 2026-12-11 — Golden path LULUS di server + auto-deploy dari GitHub (pull)

**Golden path lulus lewat HTTP ke `192.168.0.138:8000`**, di PHP 8.5:

```
mulai PREPAID -> PENDING_PAYMENT (end_at null, rental 10.000)
bayar 10.000  -> ACTIVE, end_at 10:01Z        timer mundur mulai
F&B 1x        -> fnb 12.000, grand 22.000
extend 30 mnt -> end_at 10:31Z, grand 27.000  (+5.000)
bayar 17.000  -> sisa 0
checkout      -> COMPLETED
```

Dua hal yang terbukti benar dan tadinya hanya tertulis di dokumen:

- **`end_at` extend dihitung dari `end_at` lama**, bukan dari waktu approve
  (10:01 → 10:31). Sesuai DEC-007.
- **Harga extend dihitung server**: 5.000 = `ceil(10.000 ÷ 2 × 30/30)`.

Juga terkonfirmasi: PREPAID **lahir `PENDING_PAYMENT` dengan `end_at` null**;
`end_at` baru terisi setelah pembayaran. Bayar dulu, timer kemudian.

**Auto-deploy dibuat — pola PULL, bukan webhook.** Server ada di LAN privat di
belakang NAT; GitHub tidak bisa menjangkaunya, dan membuka port masuk ke mesin
yang memegang transaksi bertentangan dengan DEC-051. Jadi
`smartbilling-autodeploy.timer` menanyakan GitHub tiap 2 menit dan memanggil
`install.sh` kalau branch bergerak. Deploy **ditunda** kalau ada sesi `ACTIVE`.

**Files changed** — `deploy/autodeploy.sh` (baru), dua unit systemd baru,
`deploy/install.sh`, `deploy/README.md` §8, `docs/DEPLOY-LXC.md`, catatan ini.

**DB changes** — tidak ada migration.

**Tests** — golden path lewat HTTP: lulus. Test suite backend masih belum
pernah jalan di PHP 8.5 (`--no-dev` tidak memasang PHPUnit).

**Dokumen yang diperbaiki** — `DEPLOY-LXC.md` §4 menyuruh menjalankan
`operator-app/test/live_api_test.dart`. **File itu tidak ada dan belum pernah
ditulis.** Rujukannya dihapus di dua tempat. Akibatnya: golden path yang
terbukti adalah **sisi server**, bukan parsing di klien Flutter.

**Known issues** — auto-deploy **belum aktif**: butuh deploy key ditempel ke
GitHub dan branch di-push, lalu `/var/www/smartbilling` diubah dari salinan
manual menjadi git clone. Password user seeder masih `password`. sshd container
masih `inactive`. Reverb client di Flutter/Kotlin masih belum ada, jadi realtime
ke klien belum jalan meski Reverb di server aktif.

**Data uji yang tertinggal di server** — 1 shift terbuka (`opening_cash` 0),
1 sesi `CANCELLED`, 1 sesi `COMPLETED` senilai 27.000. Hapus dengan
`php artisan migrate:fresh --seed` di container kalau mau mulai bersih.

**Next step** — tempel deploy key, push branch, lalu arahkan operator app ke
`192.168.0.138:8000` dan daftarkan TV per station.

### 2026-12-11 — Auto-deploy terbukti jalan, dan tiga bug yang hanya muncul saat dipakai

Deploy key ditempel user dan 11 commit di-push. Server diubah dari salinan
manual menjadi **git clone** (`/var/www/smartbilling`, branch
`chore/sinkron-2026-11-15`), `.env` dipertahankan.

**Auto-deploy diuji tanpa push baru**: HEAD server dimundurkan satu commit
(`3543c48` → `34abe21`), timer dipicu, dan server **menyusul sendiri kembali
ke `3543c48`**. Mekanismenya bekerja.

**Tiga bug, semuanya ketemu karena diuji sungguhan — bukan karena dibaca ulang**

| # | Bug | Akar masalah |
|---|---|---|
| 1 | `git` menolak: *detected dubious ownership* | `install.sh` men-`chown -R www-data` **seluruh** direktori termasuk `.git`. Git yang jalan sebagai root menolak repo milik user lain. Diperbaiki bukan dengan `safe.directory` (itu menutupi gejala) tapi dengan memisahkan kepemilikan: kode milik `root`, hanya `storage/` + `bootstrap/cache` milik `www-data`, `.env` jadi `root:www-data 640` supaya tetap terbaca php-fpm. **Proses web sekarang tidak bisa menulis ulang kodenya sendiri** |
| 2 | Ownership salah **sebelum** git dipakai | `chown` ada di tahap 5, `git` di tahap 2 — skrip tidak pernah mencapai perbaikannya sendiri. Sekarang ownership dibetulkan sebelum git disentuh |
| 3 | systemd gagal `203/EXEC` | `core.filemode=false` (normal di Windows) → bit executable **tidak terekam di git**, server menerima mode 644. Diperbaiki dua lapis: `git update-index --chmod=+x`, **dan** unit memanggil `/bin/bash <path>` supaya tidak bergantung pada bit itu |

**Bahaya yang ditutup sekalian:** `install.sh` menjalankan `git reset --hard`,
yang **menimpa berkas skrip itu sendiri saat sedang berjalan**. Bash membaca
skrip sambil mengeksekusi, jadi bash bisa melanjutkan dari offset byte yang
sama di isi yang berbeda — gagal dengan cara yang tidak bisa dijelaskan dan
tidak bisa diulang. Skrip sekarang menjalankan ulang dirinya dari salinan di
`/tmp` sebelum menyentuh git.

**Pelajaran yang berlaku terus:** begitu server jadi git clone, **berkas yang
diubah langsung di server akan tertimpa deploy berikutnya**. Perbaikan skrip
harus di-commit lalu di-push; `pct push` hanya bertahan sampai deploy
berikutnya. Itu sebabnya ketiga bug di atas sempat "kembali" setelah
diperbaiki.

**Files changed** — `deploy/install.sh`, `deploy/systemd/smartbilling-autodeploy.service`,
`deploy/README.md`, catatan ini. Mode `deploy/install.sh` dan
`deploy/autodeploy.sh` jadi 100755 di index.

**DB changes** — tidak ada. **API/Events** — tidak berubah.

**Tests** — auto-deploy end-to-end: lulus (mundur satu commit → menyusul
sendiri). `/health`, `/login` tetap 200 sepanjang proses; aplikasi tidak
pernah ikut mati saat jalur deploy-nya gagal.

**Known issues** — perbaikan di atas **belum aktif di server** sampai di-push:
server masih menjalankan `install.sh` dari commit, yang masih men-chown ke
`www-data`. Jadi deploy berikutnya akan mematahkan ownership lagi sampai
commit ini sampai ke GitHub.

**Next step** — push, pastikan satu siklus deploy bersih, lalu arahkan
operator app dan TV agent ke `192.168.0.138:8000`.

### 2026-12-11 — Auto-deploy AKTIF dan bertahan melewati deploy

11 commit + `7fcf515` di-push user. Server menarik sendiri:

```
09:38:35Z  DEPLOY 3543c48 -> 7fcf515 (branch chore/sinkron-2026-11-15)
09:38:47Z  DEPLOY OK  -> 7fcf515          (12 detik)
```

**Satu kegagalan di antaranya, dan sebabnya layak diingat.** Pantauan 20 menit
pertama tidak menemukan apa pun: HEAD tetap `3543c48`, log tidak bertambah,
tapi timer `active`. Ternyata deploy yang **berhasil** pada 09:11 menjalankan
`install.sh` versi commit, yang **menulis ulang unit systemd dari template
lama** — menghapus perbaikan `ExecStart=/bin/bash` yang dipasang manual. Sejak
itu timer gagal `203/EXEC` tiap 2 menit, jadi push tidak pernah terdeteksi.

Jadi mekanisme deploy **menimpa perbaikan atas dirinya sendiri**, dan
perbaikannya ada di commit yang hanya bisa diambil oleh mekanisme yang rusak
itu. Lingkaran itu diputus sekali secara manual (`chmod +x` + unit diperbaiki),
lalu deploy berikutnya membuatnya permanen dari commit.

**Yang diperiksa SETELAH deploy — bukan hanya "HEAD pindah":**

| | Hasil |
|---|---|
| `ExecStart` | tetap `/bin/bash …/autodeploy.sh` (template baru) |
| mode `autodeploy.sh` | **755** (index git sekarang 100755) |
| pemilik `$APP_DIR` dan `.git` | `root:root` — proses web tidak bisa menulis ulang kodenya |
| `backend/.env` | `root:www-data 640` — terbaca php-fpm, tidak oleh yang lain |
| `backend/storage` | `www-data:www-data` |
| 5 service + timer | semua `active` |
| `/health`, `/login` | 200 dari laptop |
| jalan kedua (tanpa perubahan) | `success`, **0 baris log** — no-op tanpa kebisingan |

**Files changed** — catatan ini saja.

**DB changes** — tidak ada. **API/Events** — tidak berubah.

**Tests** — auto-deploy end-to-end dengan push sungguhan: **lulus**.

**Known issues** — password `owner`/`admin`/`operator1` masih `password` di
server yang terjangkau LAN; **belum diganti**. sshd container masih `inactive`.
Test suite backend belum pernah jalan di PHP 8.5. Reverb client di Flutter dan
Kotlin masih belum ada.

**Next step** — ganti password owner/admin, lalu arahkan operator app dan TV
agent ke `192.168.0.138:8000`.

---

## 11 Des 2026 — Dua app diuji ke server, dan identitas TV yang hilang

### Password owner/admin diganti, dan satu kesalahan proses

`owner` dan `admin` kini memakai password acak; `operator1` **tidak** diubah
karena dipakai di tablet. Diverifikasi lewat `POST /auth/login`: keduanya
masuk dengan role benar, password lama ditolak.

Catatan jujur: percobaan pertama **berhasil mengganti password tapi
outputnya hilang**, jadi sempat ada beberapa menit di mana `owner` punya
password acak yang tidak diketahui siapa pun. Penyebabnya
`php artisan tinker <file>` tidak menjalankan file itu dan gagal tanpa pesan.
Diganti dengan boot Laravel langsung lewat skrip shell yang dikirim ke
container — pola yang sudah terbukti di sesi ini.

### Operator app di web: bekerja

Dijalankan `flutter run -d web-server` dengan `--dart-define` ke
`192.168.0.138:8000`. Log nginx membuktikan interaksinya nyata: preflight
`OPTIONS` 204 lalu `GET /stations`, `/packages`, `/shifts/current`,
`/fnb/orders` semuanya 200, dengan `Referer: http://127.0.0.1:5173/`.

Penemuan otomatis **tidak dipakai di web** — pemindaian subnet tidak bisa
dilakukan dari dalam browser.

### TV agent di emulator: tersambung lewat domain (DEC-053)

Emulator ada di subnet NAT-nya sendiri (10.0.2.x), jadi pemindaian LAN
mustahil berhasil. Yang membuatnya jalan adalah alamat publik cadangan.
Terbukti dari sisi server: request datang dari `192.168.0.110` — **IP proxy**,
bukan emulator.

Lingkaran lengkap lulus: `POST /pair` (butuh `enrollment_code`,
`station_code`, `idempotency_key`) → token terbit → heartbeat 200 → device
`ONLINE` di `GET /devices`, station ST01.

Satu flake emulator yang perlu diingat: AVD yang dipulihkan dari snapshot
boot **tanpa konektivitas**. `-no-snapshot-load` (cold boot) memperbaikinya.
Isi `ip -4 route` bukan alat diagnosa yang bisa dipercaya di Android —
default route ada di tabel routing terpisah (policy routing).

### Kredensial TV: dugaan awal salah, akar masalahnya identitas

| Kejadian | Kredensial bertahan? |
|---|---|
| force-stop | **ya** |
| reboot perangkat | **ya** — aplikasi hidup sendiri (`BOOT_COMPLETED`) |
| APK diperbarui (data utuh) | **ya** — uid dan pairing tidak berubah |
| data aplikasi terhapus | **tidak** |

Bukan mati listrik. `device_uid` dulu UUID acak yang hanya hidup di
SharedPreferences dengan `allowBackup="false"`. Sekali data hilang, TV fisik
yang sama menjadi perangkat **baru** — dan `DeviceService` menolak station
yang sudah dipegang device lain dengan `409 STATION_HAS_DEVICE`. Server
dirancang dengan asumsi uid stabil; klien tidak pernah memenuhinya.
Diperbaiki di DEC-054.

### Regresi yang saya sebabkan sendiri, lalu diperbaiki

Versi pertama DEC-053 sengaja tidak menyimpan alamat publik. Akibatnya
setiap siklus heartbeat menyapu 254 alamat LAN. Gejalanya menipu: aplikasi
hidup, `AgentService` jalan, jam tersinkron — tapi heartbeat **berhenti** dan
server menandai TV `OFFLINE`. Satu siklus jadi lebih lama daripada selang
heartbeat. Sekarang waktu "alamat publik terbukti hidup" dicatat, dan
pemindaian hanya diulang setiap 5 menit.

**Files changed** — `backend/`: `TrustLocationProxy.php`, `config/proxy.php`,
`bootstrap/app.php`, `.env.example`, `tests/Feature/TrustLocationProxyTest.php`.
`operator-app/`: `api_config.dart` + test. `tv-agent/`: `DeviceUid.kt`,
`AgentPorts.kt`, `ServerConnector.kt`, `StateStore.kt`, `build.gradle.kts`,
2 file test. `docs/`: DEC-053, DEC-054.

**DB changes** — tidak ada.

**API/Events** — tidak ada endpoint baru. Semua request kini membawa skema
dan IP klien yang benar saat lewat proxy (`TRUSTED_PROXIES`).

**Tests** — backend 4/4 proxy (tanpa DB, 0,6 s) · TV agent **64/64** ·
Flutter `api_config` 11/11.

**Known issues**
- **OD-041** — tidak ada cara mencabut device dari station: tidak ada di API,
  Admin Web, maupun artisan. Pesan 409 menyuruh "cabut dulu yang lama",
  tindakan yang tidak ada di sistem. TV yang kehilangan identitas membuat
  station tidak bisa dipulihkan tanpa membedah database.
- **OD-039** Reverb belum lewat domain · **OD-040** jalur domain masih
  menjawab HTTP polos.
- `operator1` masih `password`, dan server terjangkau dari internet.
- Test suite backend belum pernah jalan di PHP 8.5.

### Registry TV di operator: `GET /devices` ternyata kode mati

Keluhan "TV tidak terkontrol di operator, token kontrol tidak tersedia di
tablet" ternyata **laporan yang benar**, bukan bug: pairing dijalankan dengan
`curl`, dan TV menyerahkan `device_token` kepada pemanggil `/pair`.

Yang memang rusak: `fetchDevices()` ada, izin `can:device.read` sudah
mencakup OPERATOR, model lengkap — tapi tidak ada pemanggilnya. Jadi
`GET /stations` menjadi satu-satunya sumber, dan payload itu membawa `device`
tanpa `device_uid`: operator hanya tahu "station ini punya TV", bukan TV yang
mana. Diperbaiki di DEC-055, lengkap dengan peringatan kalau tablet memegang
TV yang tidak diakui server untuk station itu.

Masih terbuka **OD-042**: wewenang kontrol TV masih lokal di tablet. Token
kontrol endpoint lokal TV **adalah** token device Laravel, jadi hanya tablet
yang melakukan pairing bisa mengendalikan TV — tablet kedua tidak akan pernah
bisa. `TvLinkStore` sendiri menandai ini sebagai utang.

**Next step** — putuskan OD-041 (pencabutan device) dan OD-042 (wewenang
kontrol TV), lalu ganti password `operator1`.
