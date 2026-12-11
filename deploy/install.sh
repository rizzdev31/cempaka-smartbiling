#!/usr/bin/env bash
# Pasang / perbarui backend Cempaka Smart Billing di satu container Linux.
#
#   bash install.sh                      # pasang atau perbarui
#   BRANCH=nama-branch bash install.sh   # dari branch selain main
#   bash install.sh --seed               # ikut jalankan seeder (HANYA server uji)
#   SKIP_GIT=1 bash install.sh           # kode sudah ada di APP_DIR, jangan ambil
#                                        # dari GitHub (dipakai saat deploy key
#                                        # belum dibuat / repo dikirim manual)
#
# Dijalankan sebagai root DI DALAM container, bukan di node Proxmox.
# Aman dijalankan berulang: yang sudah ada tidak dibuat ulang, .env tidak ditimpa.
set -euo pipefail

REPO_SSH="${REPO_SSH:-git@github.com:rizzdev31/cempaka-smartbiling.git}"
BRANCH="${BRANCH:-main}"
APP_DIR="${APP_DIR:-/var/www/smartbilling}"
BACKEND="$APP_DIR/backend"
HTTP_PORT=8000          # DEC-041: tablet & TV memindai HANYA port ini
REVERB_PORT=8080
DO_SEED=0
[ "${1:-}" = "--seed" ] && DO_SEED=1

say()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!!  %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31mXX  %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" = "0" ] || die "jalankan sebagai root"

# Skrip ini menjalankan `git reset --hard`, yang menimpa BERKAS SKRIP INI
# SENDIRI saat ia sedang berjalan. Bash membaca skrip sambil mengeksekusinya,
# jadi file yang berubah di tengah jalan bisa membuat bash melanjutkan dari
# offset byte yang sama di isi yang berbeda — perintah terpotong, blok if
# tanpa fi, kegagalan yang tidak bisa dijelaskan dan tidak bisa diulang.
# Karena itu: langsung jalankan ulang dari salinan di /tmp, lalu git bebas
# mengganti berkas aslinya.
if [ "${SB_SELF_EXEC:-0}" != "1" ]; then
  _self="$(mktemp /tmp/sb-install.XXXXXX)"
  cat "$0" > "$_self"
  export SB_SELF_EXEC=1
  exec bash "$_self" "$@"
fi
trap 'rm -f -- "$0"' EXIT

# `pct exec` memberi PATH minimal (/sbin:/bin:/usr/sbin:/usr/bin) tanpa
# /usr/local/bin — tempat Composer dipasang. Tanpa baris ini, `composer install`
# gagal "command not found" padahal Composer baru saja terpasang dengan benar.
export PATH="/usr/local/bin:$PATH"

# ---------------------------------------------------------------- 1. paket
say "Memperbarui indeks paket"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq

# Versi PHP tidak di-hardcode. Debian 13 membawa 8.4; Ubuntu 26.04 membawa 8.5.
# composer.json meminta php ^8.3, jadi keduanya sah — yang penting konsisten
# dipakai oleh fpm, cli, nginx, dan unit systemd di bawah.
say "Mencari versi PHP yang tersedia"
PHPV=""
for v in 8.4 8.5 8.3; do
  if apt-cache show "php${v}-fpm" >/dev/null 2>&1; then PHPV="$v"; break; fi
done
[ -n "$PHPV" ] || die "tidak ada php8.3/8.4/8.5-fpm di arsip. Tambahkan repo Sury lalu ulangi."
say "PHP ${PHPV} dipakai"

apt-get install -y -qq \
  nginx mariadb-server git unzip curl ca-certificates \
  "php${PHPV}-fpm" "php${PHPV}-cli" "php${PHPV}-mysql" "php${PHPV}-mbstring" \
  "php${PHPV}-xml" "php${PHPV}-curl" "php${PHPV}-zip" "php${PHPV}-bcmath" \
  "php${PHPV}-intl" "php${PHPV}-gd" \
  nodejs npm
PHP="/usr/bin/php${PHPV}"

if ! command -v composer >/dev/null 2>&1; then
  say "Memasang Composer"
  curl -sS https://getcomposer.org/installer -o /tmp/composer-setup.php
  "$PHP" /tmp/composer-setup.php --install-dir=/usr/local/bin --filename=composer
  rm -f /tmp/composer-setup.php
fi

# ---------------------------------------------------------------- 2. kode
# Git menolak bekerja di repo milik user lain ("detected dubious ownership").
# Skrip ini jalan sebagai root, jadi kepemilikan harus sudah benar SEBELUM git
# dipakai — bukan di tahap 5. Versi awal skrip ini men-chown seluruh direktori
# ke www-data, lalu mogok di sini pada jalan berikutnya: git gagal di tahap 2
# dan chown yang membetulkannya tidak pernah tercapai.
# Jangan ganti dengan `git config --global safe.directory` — itu menutupi
# gejala dan membiarkan proses web tetap bisa menulis ulang kodenya sendiri.
if [ -d "$APP_DIR" ] && [ "$(stat -c %U "$APP_DIR")" != "root" ]; then
  say "Membetulkan kepemilikan $APP_DIR ke root sebelum memakai git"
  chown -R root:root "$APP_DIR"
fi

if [ "${SKIP_GIT:-0}" = "1" ]; then
  say "SKIP_GIT=1 — memakai kode yang sudah ada di $APP_DIR"
  [ -d "$BACKEND" ] || die "$BACKEND tidak ada. Kirim dulu kodenya ke $APP_DIR."
elif [ -d "$APP_DIR/.git" ]; then
  say "Memperbarui kode dari $BRANCH"
  git -C "$APP_DIR" fetch --prune origin
  git -C "$APP_DIR" checkout "$BRANCH"
  git -C "$APP_DIR" reset --hard "origin/$BRANCH"
else
  say "Mengambil kode dari GitHub ($BRANCH)"
  [ -f /root/.ssh/id_ed25519 ] || die "deploy key belum ada. Lihat deploy/README.md §1."
  mkdir -p /root/.ssh && chmod 700 /root/.ssh
  grep -q github.com /root/.ssh/known_hosts 2>/dev/null || ssh-keyscan -H github.com >> /root/.ssh/known_hosts 2>/dev/null
  mkdir -p "$(dirname "$APP_DIR")"
  git clone --branch "$BRANCH" "$REPO_SSH" "$APP_DIR"
fi
[ -d "$BACKEND" ] || die "$BACKEND tidak ada — repo salah?"

# ---------------------------------------------------------------- 3. database
say "Menyiapkan MariaDB"
systemctl enable --now mariadb
DB_NAME=cempaka_billing
DB_USER=cempaka
if [ -f "$BACKEND/.env" ] && grep -q '^DB_PASSWORD=.\+' "$BACKEND/.env"; then
  DB_PASS="$(sed -n 's/^DB_PASSWORD=//p' "$BACKEND/.env" | head -1)"
  say "Memakai DB_PASSWORD dari .env yang sudah ada"
else
  DB_PASS="$(openssl rand -base64 24 | tr -d '/+=' | cut -c1-24)"
fi
mysql <<SQL
CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';
ALTER USER '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';
GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'127.0.0.1';
FLUSH PRIVILEGES;
SQL

# ---------------------------------------------------------------- 4. .env
# Alamat tidak di-hardcode: diambil dari interface container sendiri.
IP="$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.*src \([0-9.]*\).*/\1/p' | head -1)"
[ -n "$IP" ] || IP="$(hostname -I | awk '{print $1}')"
say "Alamat server terdeteksi: $IP"

if [ -f "$BACKEND/.env" ]; then
  # .env dev yang ikut tersalin (mis. saat repo dikirim manual dengan tar) adalah
  # kesalahan yang berbahaya dan tidak kelihatan: APP_DEBUG=true membocorkan
  # seluruh isi .env di halaman error, dan DB_USERNAME=root tanpa password tidak
  # akan cocok dengan user yang dibuat skrip ini.
  if grep -qE '^APP_ENV=local|^APP_DEBUG=true' "$BACKEND/.env"; then
    die ".env di $BACKEND adalah .env DEVELOPMENT (APP_ENV=local / APP_DEBUG=true).
    Server tidak boleh dijalankan dengan itu. Hapus dulu:
      rm $BACKEND/.env
    lalu ulangi skrip ini — .env produksi akan dibuat otomatis.
    Kalau Anda mengirim repo manual, kecualikan .env: tar --exclude=.env ..."
  fi
  warn ".env sudah ada — TIDAK ditimpa. Hapus manual kalau mau dibuat ulang."
else
  say "Membuat .env produksi"
  cp "$BACKEND/.env.example" "$BACKEND/.env"
  set_env() { # set_env KEY VALUE
    if grep -q "^${1}=" "$BACKEND/.env"; then
      sed -i "s|^${1}=.*|${1}=${2}|" "$BACKEND/.env"
    else
      printf '%s=%s\n' "$1" "$2" >> "$BACKEND/.env"
    fi
  }
  set_env APP_ENV production
  set_env APP_DEBUG false          # debug=true membocorkan isi .env di halaman error
  set_env APP_URL "http://${IP}:${HTTP_PORT}"
  set_env APP_TIMEZONE UTC         # DEC-005 — jangan diubah
  set_env LOG_LEVEL warning
  set_env DB_USERNAME "$DB_USER"
  set_env DB_PASSWORD "$DB_PASS"
  set_env BROADCAST_CONNECTION reverb
  set_env REVERB_APP_ID "$(openssl rand -hex 4 | tr -dc '0-9' | cut -c1-6)"
  set_env REVERB_APP_KEY "$(openssl rand -hex 16)"
  set_env REVERB_APP_SECRET "$(openssl rand -hex 16)"
  set_env REVERB_SERVER_HOST 0.0.0.0     # didengarkan: LAN harus bisa masuk
  set_env REVERB_SERVER_PORT "$REVERB_PORT"
  # REVERB_HOST = alamat yang DIHUBUNGI Laravel saat mengirim event. Laravel dan
  # Reverb satu mesin, jadi 127.0.0.1. Mengisinya dengan IP LAN atau 0.0.0.0
  # membuat broadcast gagal diam-diam ke failed_jobs (lihat .env.example).
  set_env REVERB_HOST 127.0.0.1
  set_env REVERB_PORT "$REVERB_PORT"
  set_env REVERB_SCHEME http
  chmod 600 "$BACKEND/.env"
fi

# ---------------------------------------------------------------- 5. aplikasi
say "composer install"
cd "$BACKEND"
COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction

grep -q '^APP_KEY=.\+' .env || { say "key:generate"; "$PHP" artisan key:generate --force; }

say "Membangun aset Admin Web"   # public/build di-gitignore, wajib dibangun di tiap mesin
npm install --no-audit --no-fund
npm run build

say "Migration"
"$PHP" artisan migrate --force   # migrate, BUKAN migrate:fresh

if [ "$DO_SEED" = "1" ]; then
  warn "Menjalankan seeder — hanya sah di server uji, jangan di server berisi uang nyata"
  "$PHP" artisan db:seed --force
fi

say "Cache config/route/view"
"$PHP" artisan config:cache
"$PHP" artisan route:cache
"$PHP" artisan view:cache
# Ingat: sesudah config:cache, mengubah .env tidak berpengaruh sampai config:clear

# Kepemilikan file sengaja dipisah, bukan `chown -R www-data` ke semuanya:
#
#   1. Kode aplikasi milik root. Proses web TIDAK boleh bisa menulis ulang
#      kodenya sendiri — satu celah upload jadi jauh lebih mahal kalau bisa.
#   2. `.git` milik root juga. Kalau ia milik www-data, git yang berjalan
#      sebagai root menolaknya dengan "detected dubious ownership" dan
#      auto-deploy mati total.
#   3. Yang benar-benar perlu ditulis Laravel hanya storage/ dan
#      bootstrap/cache.
#   4. `.env` harus tetap terbaca php-fpm (www-data) tapi tidak oleh yang lain
#      — jadi root:www-data 640, bukan 600 milik root.
chown -R root:root "$APP_DIR"
chown -R www-data:www-data "$BACKEND/storage" "$BACKEND/bootstrap/cache"
chmod -R u+rwX,g+rwX "$BACKEND/storage" "$BACKEND/bootstrap/cache"
chown root:www-data "$BACKEND/.env"
chmod 640 "$BACKEND/.env"

# ---------------------------------------------------------------- 6. nginx
say "Memasang nginx di port ${HTTP_PORT}"
sed -e "s|__ROOT__|${BACKEND}/public|g" \
    -e "s|__PHPV__|${PHPV}|g" \
    -e "s|__PORT__|${HTTP_PORT}|g" \
    "$APP_DIR/deploy/nginx/smartbilling.conf" > /etc/nginx/sites-available/smartbilling
ln -sf /etc/nginx/sites-available/smartbilling /etc/nginx/sites-enabled/smartbilling
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable --now "php${PHPV}-fpm"
systemctl reload-or-restart nginx

# ---------------------------------------------------------------- 7. systemd
say "Memasang tiga unit systemd"
for unit in reverb queue schedule; do
  sed -e "s|__BACKEND__|${BACKEND}|g" -e "s|__PHP__|${PHP}|g" \
      "$APP_DIR/deploy/systemd/smartbilling-${unit}.service" \
      > "/etc/systemd/system/smartbilling-${unit}.service"
done
systemctl daemon-reload
systemctl enable --now smartbilling-reverb smartbilling-queue smartbilling-schedule

# Deploy otomatis: hanya masuk akal kalau kode di server benar-benar git clone.
# Dipasang dengan SKIP_GIT (repo dikirim manual), tidak ada origin untuk ditanya.
if [ -d "$APP_DIR/.git" ]; then
  say "Memasang timer deploy otomatis (pull tiap 2 menit)"
  echo "$BRANCH" > /etc/smartbilling-branch
  sed -e "s|__APP_DIR__|${APP_DIR}|g"       "$APP_DIR/deploy/systemd/smartbilling-autodeploy.service"       > /etc/systemd/system/smartbilling-autodeploy.service
  cp "$APP_DIR/deploy/systemd/smartbilling-autodeploy.timer"      /etc/systemd/system/smartbilling-autodeploy.timer
  systemctl daemon-reload
  systemctl enable --now smartbilling-autodeploy.timer
else
  warn "Deploy otomatis TIDAK dipasang: $APP_DIR bukan git clone."
  warn "Ubah jadi clone dulu (deploy/README.md §8), lalu ulangi skrip ini."
fi

# ---------------------------------------------------------------- 8. periksa
say "Memeriksa hasil"
sleep 2
HEALTH="$(curl -fsS "http://127.0.0.1:${HTTP_PORT}/api/v1/health" || echo FAIL)"
echo "$HEALTH" | grep -q 'cempaka-smart-billing' \
  && echo "  /health OK  → $HEALTH" \
  || warn "/health TIDAK menjawab identitas yang benar: $HEALTH"

for u in "php${PHPV}-fpm" nginx mariadb smartbilling-reverb smartbilling-queue smartbilling-schedule; do
  printf '  %-26s %s\n' "$u" "$(systemctl is-active "$u")"
done

cat <<DONE

Selesai.

  API        http://${IP}:${HTTP_PORT}
  Admin Web  http://${IP}:${HTTP_PORT}/admin
  Reverb     ws://${IP}:${REVERB_PORT}

Dari tablet: Pengaturan -> Cari otomatis (memindai port ${HTTP_PORT} saja).

Kalau --seed tidak dipakai, belum ada user sama sekali. Buat owner dengan:
  cd ${BACKEND} && ${PHP} artisan tinker
DONE
