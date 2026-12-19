#!/usr/bin/env bash
# Linux paketi dumanı testi (headless).
#
# Derlenmiş paketi sanal bir X ekranında başlatır, açılış izlerini okur ve
# sürecin ayakta kaldığını doğrular. libmpv'li ve libmpv'siz iki kipte çalışır.
#
#   ./smoke.sh <paket-dizini> ready    # libmpv var: oynatıcı kurulmalı
#   ./smoke.sh <paket-dizini> missing  # libmpv yok: ileti gösterilmeli, çökme yok
#
# Çıkış kodu 0 ise paket bu ortamda gerçekten çalışıyor demektir.
set -uo pipefail

BUNDLE="${1:?kullanım: smoke.sh <paket-dizini> [ready|missing]}"
EXPECT="${2:-ready}"
PORT="${SMOKE_PORT:-8123}"
RUN_SECONDS="${SMOKE_SECONDS:-30}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$(mktemp)"
SERVER_LOG="$(mktemp)"

fail() {
  echo "::error::$*"
  echo "----- uygulama çıktısı -----"
  cat "$LOG" 2>/dev/null || true
  exit 1
}

# Artefakt indirmesi paketi bir alt klasöre açabilir: iki seviyeye kadar in.
for _ in 1 2; do
  if [ -f "$BUNDLE/frek-tv" ]; then break; fi
  if [ -f "$BUNDLE/bundle/frek-tv" ]; then BUNDLE="$BUNDLE/bundle"; fi
done
[ -f "$BUNDLE/frek-tv" ] || fail "$BUNDLE/frek-tv bulunamadı; paket derlenmemiş olabilir"
# Artefakt zip'i çalıştırma iznini taşımaz.
chmod +x "$BUNDLE/frek-tv"

# libmpv sabit bağlıysa libmpv olmayan sistemde süreç hiç başlamaz.
if readelf -d "$BUNDLE/lib/libmedia_kit_video_plugin.so" | grep -qi 'libmpv'; then
  fail "libmedia_kit_video_plugin.so hâlâ libmpv'ye sabit bağlı (DT_NEEDED)"
fi
echo "ok: plugin libmpv'ye sabit bağlı değil"

python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$HERE/../smoke" \
  >"$SERVER_LOG" 2>&1 &
SERVER_PID=$!
trap 'kill "$SERVER_PID" 2>/dev/null' EXIT

for _ in $(seq 1 40); do
  if curl -fsS "http://127.0.0.1:$PORT/sample.m3u" >/dev/null 2>&1; then break; fi
  sleep 0.25
done
curl -fsS "http://127.0.0.1:$PORT/sample.m3u" >/dev/null 2>&1 || fail "örnek liste sunucusu açılmadı"

# Son izlenen kanalı tohumla: uygulama açılışta onu açar, böylece video
# çıkışının (libmpv render bağlamı) gerçekten kurulduğu da doğrulanır.
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/org.frek.tv"
mkdir -p "$DATA_DIR"
RECENT='["TRT 1||http://127.0.0.1:'"$PORT"'/streams/trt1.m3u8"]'
RECENT_JSON="$(printf '%s' "$RECENT" | sed 's/"/\\"/g')"
cat >"$DATA_DIR/shared_preferences.json" <<JSON
{
  "flutter.frek-tv:recent:v2": "$RECENT_JSON",
  "frek-tv:recent:v2": "$RECENT_JSON"
}
JSON

echo "koşum: $BUNDLE/frek-tv (beklenti: $EXPECT, ${RUN_SECONDS}s)"
cd "$BUNDLE" || fail "paket dizinine girilemedi"
FREK_TV_PLAYLIST_URL="http://127.0.0.1:$PORT/sample.m3u" \
  timeout -k 5 -s TERM "$RUN_SECONDS" \
  xvfb-run -a -s "-screen 0 1280x800x24" ./frek-tv >"$LOG" 2>&1
CODE=$?

echo "----- uygulama çıktısı -----"
cat "$LOG"
echo "----------------------------"

# 124: süreç zaman aşımında hâlâ ayaktaydı (beklenen). Diğer kodlar erken çıkış.
[ "$CODE" -eq 124 ] || fail "uygulama ayakta kalmadı (çıkış kodu $CODE)"

grep -q '\[frek-tv\] boot platform=' "$LOG" || fail "açılış izi yok"
grep -q '\[frek-tv\] library channels=[1-9]' "$LOG" ||
  fail "kanal kütüphanesi yüklenmedi"

if grep -qE 'error while loading shared libraries|Segmentation fault|Unhandled exception|Lost connection to device' "$LOG"; then
  fail "çıktıda çökme izi var"
fi

if [ "$EXPECT" = "missing" ]; then
  grep -q '\[frek-tv\] boot platform=linux libmpv=missing' "$LOG" ||
    fail "libmpv eksikliği algılanmadı"
  grep -q '\[frek-tv\] player engine=none reason=libmpv-missing' "$LOG" ||
    fail "oynatıcı kapatılmadı"
  grep -q '\[frek-tv\] libmpv dialog=shown' "$LOG" ||
    fail "libmpv iletisi gösterilmedi"
  grep -q 'hint="sudo apt install libmpv2"' "$LOG" ||
    fail "dağıtıma uygun kurulum ipucu yok"
  if grep -q 'player open=' "$LOG"; then
    fail "libmpv yokken oynatıcı açılmaya çalışıldı"
  fi
  echo "ok: libmpv yokken ileti gösterildi, oynatıcı hiç kurulmadı, uygulama ayakta"
else
  grep -q '\[frek-tv\] boot platform=linux libmpv=libmpv.so' "$LOG" ||
    fail "libmpv yüklenmedi"
  grep -q '\[frek-tv\] player engine=media_kit' "$LOG" ||
    fail "media_kit oynatıcısı başlatılmadı"
  if grep -q 'dialog=shown' "$LOG"; then
    fail "libmpv varken eksiklik iletisi gösterildi"
  fi
  grep -q '\[frek-tv\] player open=' "$LOG" ||
    fail "video çıkışı kurulamadı (libmpv render bağlamı açılmadı)"
  echo "ok: libmpv ile oynatıcı ve video çıkışı kuruldu, kütüphane yüklendi"
fi

echo "PASS: $EXPECT"
