# deploy — memasang backend di container lokasi

Satu skrip, dijalankan **di dalam container**, memasang backend dari GitHub
sampai jalan: paket, database, `.env`, migration, aset Admin Web, nginx di
port 8000, dan tiga unit systemd.

```bash
bash /var/www/smartbilling/deploy/install.sh
```

Aman dijalankan berulang — itu juga cara memperbarui setelah ada commit baru.

> Spesifikasi container ada di `docs/DEPLOY-LXC.md`. File ini hanya soal
> **isinya**, bukan pembuatannya.

---

## 0. Yang harus beres sebelum skrip dijalankan

| # | Hal | Kenapa |
|---|---|---|
| 1 | **SSH ke container hidup** | `openssh-server` terpasang di template, tapi servicenya **inactive**. Tanpa ini tidak ada jalan masuk selain `pct enter` dari node |
| 2 | **Deploy key GitHub** | repo ini privat. Tanpa kunci, `git clone` gagal dengan "Repository not found" — bukan pesan izin yang jelas |
| 3 | **DNS jalan** | container memakai `nameserver` dari node. Kalau container DNS di LAN mati, `apt` dan `git` gagal padahal jaringan terlihat normal |

### 1 — nyalakan SSH (dari shell node Proxmox, sekali saja)

```bash
pct exec 108 -- systemctl enable --now ssh
pct exec 108 -- mkdir -p /root/.ssh
pct exec 108 -- bash -c 'echo "<isi id_ed25519.pub Anda>" >> /root/.ssh/authorized_keys'
pct exec 108 -- chmod 600 /root/.ssh/authorized_keys
```

Pakai kunci, bukan password: `PermitRootLogin` dengan password di server yang
memegang transaksi tidak sebanding dengan kenyamanannya.

### 2 — deploy key GitHub (di dalam container)

```bash
ssh-keygen -t ed25519 -C "smartbilling-lokasi" -f /root/.ssh/id_ed25519 -N ""
cat /root/.ssh/id_ed25519.pub
```

Tempel isinya ke **GitHub → repo → Settings → Deploy keys → Add deploy key**.
Biarkan **"Allow write access" TIDAK dicentang** — server lokasi tidak pernah
perlu menulis ke repo, dan kunci yang hanya bisa membaca tidak bisa dipakai
merusak riwayat kalau container jatuh ke tangan lain.

Uji: `ssh -T git@github.com` harus menjawab nama repo, bukan "Permission denied".

---

## 2. Jalankan

Pertama kali, kodenya belum ada di container — jadi clone dulu, lalu panggil
skrip dari dalam hasil clone:

```bash
git clone git@github.com:rizzdev31/cempaka-smartbiling.git /var/www/smartbilling
bash /var/www/smartbilling/deploy/install.sh --seed
```

| Pilihan | Arti |
|---|---|
| `--seed` | jalankan seeder: ST01–ST06, tipe konsol, paket, F&B contoh, dan **tiga user** (owner/admin/operator1). **Hanya untuk server uji** — jangan di server yang sudah memegang uang nyata |
| `BRANCH=<nama>` | pasang dari branch lain. Default `main`. Selama pekerjaan masih di branch sinkron, sebutkan branch itu |
| `APP_DIR=<path>` | lokasi lain. Default `/var/www/smartbilling` |

Contoh dari branch yang belum di-merge:

```bash
BRANCH=chore/sinkron-2026-11-15 bash /var/www/smartbilling/deploy/install.sh --seed
```

Password tiga user seeder diambil dari `SEED_PASSWORD` di `.env`
(default `password` — **ganti sebelum dipakai di lokasi**).

---

## 3. Yang dilakukan skrip

1. `apt` — nginx, MariaDB, git, Node, dan PHP. **Versi PHP tidak di-hardcode**:
   dicari 8.4 lebih dulu, lalu 8.5, lalu 8.3. Debian 13 memberi 8.4; Ubuntu
   26.04 memberi 8.5. `composer.json` meminta `php ^8.3`, jadi ketiganya sah.
2. Composer, lalu `composer install --no-dev --optimize-autoloader`.
3. Database `cempaka_billing` + user `cempaka` dengan **password acak**.
   Bukan `root` — aplikasi tidak perlu bisa menghapus database lain.
4. `.env` produksi: `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL` dari IP
   container yang **dideteksi sendiri** (tidak ada IP di dalam repo), kunci
   Reverb **dibuat baru**, `APP_TIMEZONE=UTC` (DEC-005).
   **`.env` yang sudah ada tidak pernah ditimpa.**
5. `npm install && npm run build` — `public/build` di-gitignore, jadi wajib
   dibangun di tiap mesin. Tanpa ini setiap halaman `/admin` menjawab 500.
6. `migrate --force` (bukan `migrate:fresh`), lalu `config:cache route:cache
   view:cache`.
7. nginx `listen 8000` + php-fpm.
8. Tiga unit systemd: `smartbilling-reverb`, `-queue`, `-schedule`.
9. Memeriksa `/api/v1/health` dan status keenam service.

---

## 4. Tiga hal yang paling mudah salah

**Port 8000, bukan 80.** Tablet dan TV memindai subnet hanya di port itu
(DEC-041). Di port 80, penemuan otomatis mati tanpa gejala yang menunjuk ke
penyebabnya — dan port 80 justru paling sering dijawab router dan printer.

**`REVERB_HOST` bukan alamat untuk client.** Itu alamat yang **dihubungi
Laravel** saat mengirim event, jadi `127.0.0.1`. Mengisinya dengan IP LAN
membuat broadcast gagal diam-diam: job masuk `failed_jobs`, tidak ada error di
layar operator. Yang didengarkan untuk LAN adalah `REVERB_SERVER_HOST=0.0.0.0`.

**Sesudah `config:cache`, mengubah `.env` tidak berpengaruh** sampai
`php artisan config:clear` dijalankan. Ini sumber bingung paling mahal saat
memperbaiki alamat di lokasi.

---

## 5. Memperbarui setelah ada commit baru

```bash
bash /var/www/smartbilling/deploy/install.sh
```

Skrip `fetch` + `reset --hard origin/<branch>` — **perubahan lokal di container
akan hilang**, kecuali `.env` yang tidak pernah disentuh. Itu disengaja:
container bukan tempat mengedit kode.

---

## 6. Memeriksa setelah selesai

```bash
curl -s http://<ip>:8000/api/v1/health      # harus memuat "cempaka-smart-billing"
systemctl status smartbilling-queue         # paling sering mati tanpa ketahuan
php artisan realtime:listen --seconds=30    # lalu buat sesi dari tablet
php artisan queue:monitor database
```

Dari tablet: **Pengaturan → Cari otomatis**. Kalau container tidak ketemu
padahal `curl` dari laptop berhasil, hampir selalu nginx tidak di port 8000,
atau tablet berada di SSID/VLAN berbeda.

Golden path penuh (mulai -> bayar -> F&B -> extend -> bayar -> checkout) sudah
diuji lewat HTTP terhadap container ini dan **lulus** pada 11 Des 2026.

> `test/live_api_test.dart` **tidak ada**. `docs/DEPLOY-LXC.md` pernah
> menyuruh menjalankannya; test itu belum pernah ditulis. Untuk sekarang
> golden path diuji lewat HTTP, bukan lewat klien Flutter asli — jadi yang
> terbukti adalah servernya, bukan parsing di sisi klien.

---

## 7. Risiko yang belum tertutup

| Risiko | Keadaan |
|---|---|
| **PHP 8.5** | 520 test backend **hanya pernah jalan di PHP 8.4**. Kalau container memberi 8.5, jalankan `php artisan test` di dalam container sekali sebelum dipercaya. Kalau ada yang pecah, pasang 8.4 dari repo Sury dan ulangi skrip |
| **Seeder di produksi** | `--seed` memasukkan user dengan password yang ada di `.env`. Server yang sudah memegang uang nyata jangan di-seed |
| **Backup** | belum diatur skrip ini. `docs/DEPLOY-LXC.md` §5: snapshot container harian + `mysqldump` sebelum jam buka |
| **HTTPS** | selama di LAN dan flavor dev, HTTP cukup. Flavor prod Flutter wajib HTTPS-only (CLAUDE.md §4) |

---

## 8. Deploy otomatis dari GitHub

Tujuannya: perbaikan di laptop → `git push` → server ikut terbarui sendiri.

### Kenapa pull, bukan webhook

Server ini ada di **LAN privat di belakang NAT** — GitHub tidak bisa
menjangkaunya, jadi webhook mati sejak awal. Memaksakannya berarti membuka
port masuk dari internet ke mesin yang memegang transaksi, dan itu
bertentangan dengan **DEC-051**: pusat tidak pernah menulis ke lokasi.

Jadi arahnya dibalik. `smartbilling-autodeploy.timer` menanyakan GitHub tiap
**2 menit**; kalau branch yang dilacak sudah bergerak, `install.sh` dijalankan.
Tidak ada port masuk, tidak ada kredensial di internet, dan server tetap jalan
kalau internet mati — ia cuma berhenti memeriksa.

| | |
|---|---|
| Jeda | sampai 2 menit. Kalau mau segera: `systemctl start smartbilling-autodeploy` |
| Branch yang dilacak | isi `/etc/smartbilling-branch` (ditulis `install.sh` dari `BRANCH`) |
| Log | `/var/log/smartbilling-deploy.log` |
| Deploy gagal | server **tetap jalan dengan versi sebelumnya**; kegagalan tercatat di log |
| Ada sesi `ACTIVE` | deploy **ditunda** sampai siklus berikutnya. `install.sh` menjalankan `migrate` dan merestart Reverb + queue — melakukannya saat ada yang main bisa menghilangkan event dan menyentak timer TV. Paksa dengan `AUTODEPLOY_FORCE=1` |

### Syarat: kode di server harus git clone

Kalau server dipasang dengan `SKIP_GIT=1` (repo dikirim manual), tidak ada
`origin` untuk ditanya, dan `install.sh` sengaja **tidak** memasang timer-nya.
Ubah dulu jadi clone sungguhan — `.env` dan `public/build` dipertahankan:

```bash
cd /var/www
mv smartbilling smartbilling.lama
git clone --branch <branch> git@github.com:rizzdev31/cempaka-smartbiling.git smartbilling
cp smartbilling.lama/backend/.env smartbilling/backend/.env
BRANCH=<branch> bash /var/www/smartbilling/deploy/install.sh
# kalau sudah yakin: rm -rf /var/www/smartbilling.lama
```

Deploy key-nya harus sudah terpasang di GitHub lebih dulu — lihat §2.

### Kenapa perbaikan skrip harus di-push, bukan dikirim manual

Begitu server jadi git clone, `install.sh` menjalankan `git reset --hard` —
jadi **berkas apa pun yang Anda ubah langsung di server akan tertimpa** pada
deploy berikutnya, termasuk `install.sh` dan unit systemd itu sendiri. Satu-
satunya cara perbaikan bertahan adalah commit lalu push.

Skrip juga menjalankan ulang dirinya dari salinan di `/tmp` sebelum menyentuh
git. Tanpa itu, `git reset --hard` mengganti berkas yang sedang dibaca bash
dan eksekusinya bisa melanjutkan dari offset byte yang sama di isi yang
berbeda — gagal dengan cara yang tidak bisa dijelaskan maupun diulang.

### Memeriksa

```bash
systemctl list-timers smartbilling-autodeploy    # kapan periksa berikutnya
tail -f /var/log/smartbilling-deploy.log
systemctl start smartbilling-autodeploy          # paksa sekarang
```

> ⚠️ `install.sh` menjalankan `migrate --force`. Di server uji itu yang
> diinginkan. Begitu server ini memegang uang nyata, pertimbangkan memisahkan
> migration dari deploy — migration yang salah tidak bisa dibatalkan oleh
> `git revert`.
