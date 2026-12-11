#!/bin/sh
# Bir oyunun tarayıcı demosunu yeniden üretir.
# Kullanım (Git Bash, site klasöründe):  sh araclar/demo_guncelle.sh <proje klasörü> <oyun id> [en fazla piksel oranı]
# Örnek: sh araclar/demo_guncelle.sh ../kedi-blok patipat
# Piksel oranı verilmezse sınır yok (tam netlik). Kullanıcı sınırlı hali "çok pikselli" buldu (2026-12-11).
# Projede "Web" dışa aktarma ayarı olmalı. Motor (motor/godot.*) bütün oyunlarda ortaktır;
# Godot sürümü değişirse motor klasörünü de yeni dışa aktarmadan kopyala.
set -e
PROJE="$1"; ID="$2"; DPR="${3:-0}"
SITE="$(cd "$(dirname "$0")/.." && pwd)"
HEDEF="$SITE/oyunlar/$ID"
mkdir -p "$HEDEF"
timeout 900 godot --headless --path "$PROJE" --export-release "Web" "$(cygpath -w "$HEDEF/oyun.html")" > "$HEDEF.log" 2>&1
rm -f "$HEDEF.log"
for f in oyun.wasm oyun.js oyun.audio.worklet.js oyun.audio.position.worklet.js oyun.apple-touch-icon.png; do rm -f "$HEDEF/$f"; done
python - "$HEDEF/oyun.html" "$DPR" <<'EOF'
import sys, re, json
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
dpr = sys.argv[2]
# telefonlarda piksel oranı 3'e çıkar: oyun 9 kat piksel çizer ve takılır. Oranı sınırla.
kisit = '<script>(function(){var o=window.devicePixelRatio||1;Object.defineProperty(window,"devicePixelRatio",{get:function(){return Math.min(o,%s);}});})();</script>' % dpr
s = s.replace('<script src="oyun.js"></script>', (kisit + '\n' if float(dpr) > 0 else '') + '<script src="../../motor/godot.js"></script>')
m = re.search(r'const GODOT_CONFIG = (\{.*?\});', s)
c = json.loads(m.group(1))
c['executable'] = '../../motor/godot'; c['mainPack'] = 'oyun.pck'; c['ensureCrossOriginIsolationHeaders'] = False
c['fileSizes'] = {'oyun.pck': c['fileSizes']['oyun.pck'], '../../motor/godot.wasm': c['fileSizes']['oyun.wasm']}
s = s.replace(m.group(1), json.dumps(c, separators=(',', ':')))
open(p, 'w', encoding='utf-8').write(s)
EOF
ls -la "$HEDEF/oyun.pck"
