#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
target="$(pwd)/docs"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
godot --headless --import
godot --headless --export-release Web "$stage/index.html"
test -s "$stage/index.wasm"
test -s "$stage/index.pck"
cp fonts/NotoSansMalayalam-OFL.txt web/bus.svg branding/hibiscus.svg branding/postcards/*.webp branding/chayakada.webp "$stage/"
cwebp -quiet -q 90 -resize 780 0 branding/manjil-virinja-pookal.png -o "$stage/title.webp"
python3 - "$stage" <<'PY'
import gzip, hashlib, pathlib, shutil, sys
root=pathlib.Path(sys.argv[1])
with (root/'index.pck').open('rb') as src, gzip.GzipFile(filename=str(root/'assets.bin'), mode='wb',compresslevel=6,mtime=0) as dst:
    shutil.copyfileobj(src, dst)
pack=root/'assets.bin'
digest=hashlib.sha256(pack.read_bytes()).hexdigest()[:16]
html=root/'index.html'
version=next(row.split('"')[1] for row in pathlib.Path('project.godot').read_text().splitlines() if row.startswith('config/version='))
text=html.read_text().replace('MVP_RELEASE',version)
text=text.replace('FEATURE_DATA',pathlib.Path('branding/postcards/features.json').read_text())
text=text.replace('GALLERY_CODE',pathlib.Path('web/gallery.js').read_text())
assert 'PACK_HASH' in text and 'PACK_BYTES' in text
assert pack.stat().st_size < 100*1024**2
html.write_text(text.replace('PACK_HASH',digest).replace('PACK_BYTES',str(pack.stat().st_size)))
pack.rename(root/('assets-'+digest+'.bin'))
PY
mkdir -p "$target"
touch "$target/.gdignore" "$target/.nojekyll"
rm -f "$target"/assets-*.bin
cp "$stage"/NotoSansMalayalam-OFL.txt "$stage"/index*.js "$stage"/index.wasm "$stage"/*.svg "$stage"/*.webp "$stage"/assets-*.bin "$stage"/index.html "$target/"
