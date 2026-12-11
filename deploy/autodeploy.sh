#!/usr/bin/env bash
# Dijalankan systemd timer tiap 2 menit. Kalau branch yang dilacak sudah
# bergerak di GitHub, jalankan install.sh.
#
# POLA PULL, BUKAN WEBHOOK. Server ini ada di LAN privat di belakang NAT —
# GitHub tidak bisa menjangkaunya. Membuka port masuk dari internet ke server
# yang memegang transaksi bertentangan dengan DEC-051 (pusat tidak pernah
# menulis ke lokasi). Jadi server yang bertanya, bukan sebaliknya.
set -euo pipefail

APP_DIR="${APP_DIR:-/var/www/smartbilling}"
BRANCH="$(cat /etc/smartbilling-branch 2>/dev/null || echo main)"
LOG=/var/log/smartbilling-deploy.log
export PATH="/usr/local/bin:$PATH"

log() { printf '%s  %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" >> "$LOG"; }

cd "$APP_DIR" 2>/dev/null || { log "FATAL $APP_DIR tidak ada"; exit 1; }
[ -d .git ] || { log "FATAL $APP_DIR bukan git clone — autodeploy tidak bisa jalan"; exit 1; }

if ! git fetch --quiet origin "$BRANCH" 2>>"$LOG"; then
  log "fetch gagal (jaringan/deploy key?) — dicoba lagi siklus berikutnya"
  exit 0            # exit 0 supaya timer tidak dianggap rusak
fi

LOCAL="$(git rev-parse HEAD)"
REMOTE="$(git rev-parse "origin/$BRANCH")"
[ "$LOCAL" = "$REMOTE" ] && exit 0

# Jangan deploy di tengah sesi yang sedang berjalan. install.sh menjalankan
# migrate, config:cache, dan merestart reverb + queue — kalau itu terjadi saat
# ada yang main, event bisa hilang dan timer di TV bisa tersentak. Tundanya
# cukup 2 menit, jadi tidak ada yang hilang selain kesabaran.
if [ "${AUTODEPLOY_FORCE:-0}" != "1" ] && [ -f backend/.env ]; then
  DB_D="$(sed -n 's/^DB_DATABASE=//p' backend/.env | head -1)"
  DB_U="$(sed -n 's/^DB_USERNAME=//p' backend/.env | head -1)"
  DB_P="$(sed -n 's/^DB_PASSWORD=//p' backend/.env | head -1)"
  BUSY="$(MYSQL_PWD="$DB_P" mysql -N -B -h 127.0.0.1 -u "$DB_U" "$DB_D" \
            -e "SELECT COUNT(*) FROM sessions WHERE status='ACTIVE'" 2>/dev/null || echo 0)"
  if [ "${BUSY:-0}" != "0" ]; then
    log "DITUNDA — ada $BUSY sesi ACTIVE. ${LOCAL:0:7} -> ${REMOTE:0:7}"
    exit 0
  fi
fi

log "DEPLOY ${LOCAL:0:7} -> ${REMOTE:0:7} (branch $BRANCH)"
if BRANCH="$BRANCH" bash "$APP_DIR/deploy/install.sh" >>"$LOG" 2>&1; then
  log "DEPLOY OK  -> $(git rev-parse --short HEAD)"
else
  log "DEPLOY GAGAL — server tetap jalan dengan versi sebelumnya. Lihat log di atas."
  exit 1
fi
