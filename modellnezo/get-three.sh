#!/usr/bin/env bash
# A three.js 3D motor letöltése az app assets mappájába (a GitHub build ezt futtatja).
set -euo pipefail
VER=0.170.0
cd "$(dirname "$0")"
DST=app/src/main/assets/web/three
TMP=$(mktemp -d)
( cd "$TMP" && npm pack "three@$VER" -q >/dev/null && tar xzf "three-$VER.tgz" )
P="$TMP/package"
rm -rf "$DST"; mkdir -p "$DST/build" "$DST/jsm/libs/draco"
cp "$P/build/three.module.js" "$DST/build/"
for d in loaders controls curves utils environments math; do cp -r "$P/examples/jsm/$d" "$DST/jsm/"; done
for f in chevrotain.module.min.js fflate.module.js ktx-parse.module.js zstddec.module.js meshopt_decoder.module.js; do
  cp "$P/examples/jsm/libs/$f" "$DST/jsm/libs/"
done
cp -r "$P/examples/jsm/libs/draco/gltf" "$DST/jsm/libs/draco/"
cp -r "$P/examples/jsm/libs/basis" "$DST/jsm/libs/"
cp "$P/LICENSE" "$DST/"
rm -rf "$TMP"
echo "three.js $VER -> $DST ($(du -sh "$DST" | cut -f1))"
