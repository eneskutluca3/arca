#!/bin/bash
# Arca yerleştirme servisini Mac'te başlatır.
# Kullanım (Terminal'de):   bash ~/Developer/arca/server/run_server.sh
# İlk çalıştırmada sanal ortamı kurar (1–2 dk), sonra her seferinde doğrudan başlar.
set -e
cd "$(dirname "$0")"

if ! command -v python3 >/dev/null 2>&1; then
  echo "HATA: python3 bulunamadı. Terminal'de 'xcode-select --install' çalıştırıp tekrar deneyin."; exit 1
fi
PYV=$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')
echo "Python $PYV bulundu."
python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' || { echo "HATA: Python 3.9 veya üstü gerekli."; exit 1; }

if [ ! -d .venv ]; then
  echo "Sanal ortam kuruluyor (yalnızca ilk sefer)..."
  python3 -m venv .venv
  ./.venv/bin/pip install --upgrade pip -q
  ./.venv/bin/pip install -r requirements.txt -q
fi
# her başlatışta eksik paket varsa tamamlanır (zaten kuruluysa birkaç saniye sürer)
echo "Gerekli paketler kontrol ediliyor..."
./.venv/bin/pip install -r requirements.txt -q --disable-pip-version-check || echo "UYARI: paket kurulamadı (internet?) — servis yine başlıyor."

IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "BULUNAMADI")
HOSTN=$(scutil --get LocalHostName 2>/dev/null || hostname -s)
echo ""
echo "=============================================================="
echo "  Arca servisi başlıyor."
echo "  iPhone'daki uygulamada Ayarlar > Sunucu adresi olarak şunu girin:"
echo ""
echo "      http://$HOSTN.local:8000"
echo ""
echo "  Bu çalışmazsa şunu deneyin:   http://$IP:8000"
echo ""
echo "  (iPhone ve Mac aynı Wi-Fi ağında olmalı.)"
echo "  Durdurmak için: Control + C"
echo "=============================================================="
echo ""
# --reload: arca/ klasöründe kod değişince servis kendini yeniden başlatır (elle kapat-aç gerekmez)
exec ./.venv/bin/uvicorn arca.api:app --host 0.0.0.0 --port 8000 --reload --reload-dir arca
