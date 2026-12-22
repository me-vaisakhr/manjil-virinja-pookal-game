#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
target="${WEB_TARGET:-$(pwd)/docs}"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
godot --headless --import
# Stage the project so web-only assets cannot replace the editable source
# or accidentally ship alongside the corresponding raw meshes.
project="$stage/project"
mkdir -p "$project/fleet"
godot --headless --script web/bake_fleet.gd -- "$project/fleet"
cp ./*.gd ./*.uid ./*.gdshader ./*.gdshaderinc ./*.tscn project.godot export_presets.cfg "$project/"
cp -R branding fonts web "$project/"
# Loaded directly from the gallery by the web shell.
rm "$project/branding/chayakada.webp" "$project/branding/chayakada.webp.import"
for asset in fleet/*.kv; do
    test -e "$project/${asset%.kv}.res" || cp "$asset" "$project/fleet/"
done
godot --headless --path "$project" --import
godot --headless --path "$project" --export-release Web "$stage/index.html"
test -s "$stage/index.wasm"
test -s "$stage/index.pck"
cp fonts/NotoSansMalayalam-OFL.txt web/bus.svg branding/hibiscus.svg branding/postcards/*.webp branding/chayakada.webp "$stage/"
cwebp -quiet -q 90 -resize 780 0 branding/manjil-virinja-pookal.png -o "$stage/title.webp"
python3 - "$stage" <<'PY'
import gzip, hashlib, pathlib, shutil, sys
root=pathlib.Path(sys.argv[1])
def compress(name, prefix):
    target=root/(prefix+'.bin')
    with (root/name).open('rb') as src, gzip.GzipFile(filename=str(target), mode='wb',compresslevel=6,mtime=0) as dst:
        shutil.copyfileobj(src, dst)
    digest=hashlib.sha256(target.read_bytes()).hexdigest()[:16]
    return target.rename(root/(prefix+'-'+digest+'.bin'))

pack=compress('index.pck','assets')
engine=compress('index.wasm','engine')
# Keep streaming compilation and Godot's progress/retry handling, including on
# static hosts without Content-Encoding. Only adapt the generated wasm request.
js=root/'index.js'
code=js.read_text()
fetch='return fetch(file).then(function (response) {'
raw='return Promise.resolve(tr);'
assert code.count(fetch)==1 and code.count(raw)==1, "Review Godot web preloader"
code=code.replace(fetch, "const packedWasm = file === 'index.wasm';\n"
    + "return fetch(packedWasm ? '"+engine.name+"' : file).then(function (response) {")
code=code.replace(raw, """if (packedWasm) return Promise.resolve(new Response(
                tr.body.pipeThrough(new DecompressionStream('gzip')),
                { headers: {'Content-Type': 'application/wasm'} }));
            return Promise.resolve(tr);""")
# Our loader gives up its immutable pack buffer at preload. Allow MEMFS
# to retain that buffer instead of allocating another full-size copy.
write='FS.writeFile(path,new Uint8Array(buffer))'
assert code.count(write)==1 and 'if(canOwn){node.contents=buffer.subarray(' in code, 'Review Godot MEMFS ownership'
code=code.replace(write,'FS.writeFile(path,new Uint8Array(buffer),{canOwn:(path==="index.pck"||path==="/tmp/kadavu-vehicle.res")&&buffer instanceof ArrayBuffer})')
js.write_text(code)
html=root/'index.html'
version=next(row.split('"')[1] for row in pathlib.Path('project.godot').read_text().splitlines() if row.startswith('config/version='))
text=html.read_text().replace('MVP_RELEASE',version)
text=text.replace('FEATURE_DATA',pathlib.Path('branding/postcards/features.json').read_text())
text=text.replace('GALLERY_CODE',pathlib.Path('web/gallery.js').read_text())
assert 'PACK_URL' in text and 'PACK_BYTES' in text and 'ENGINE_BYTES' in text
text=text.replace('PACK_URL',pack.name).replace('PACK_BYTES',str(pack.stat().st_size))
text=text.replace('ENGINE_BYTES',str(engine.stat().st_size))
html.write_text(text.replace('src="index.js"', 'src="index.js?v='+hashlib.sha256(js.read_bytes()).hexdigest()[:16]+'"'))
PY
mkdir -p "$target"
touch "$target/.gdignore" "$target/.nojekyll"
rm -f "$target"/assets-*.bin "$target"/engine-*.bin "$target"/index.wasm
cp "$stage"/NotoSansMalayalam-OFL.txt "$stage"/index*.js "$stage"/engine-*.bin "$stage"/*.svg "$stage"/*.webp "$stage"/assets-*.bin "$stage"/index.html "$target/"
