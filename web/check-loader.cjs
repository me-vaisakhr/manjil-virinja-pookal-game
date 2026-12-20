// Node 22+. Run the deployed loader against Godot's own JavaScript preloader.
// Passing a large typed array instead of its ArrayBuffer triggers a string
// conversion in the engine's fileSizes lookup before the file reaches WASM.
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const assert = require('node:assert/strict')

const read = file => fs.readFileSync(path.join(__dirname, '..', 'docs', file))
const shell = read('index.html').toString().split('<script>')
  .find(block => block.includes('const packURL =')).split('async function boot()')[0]
let part = 0, packedBytes = 0
const digest = require('node:crypto').createHash('sha256')
const scope = {
  requestAnimationFrame: () => {}, setTimeout, console, Response, ReadableStream, TransformStream, DecompressionStream, Uint8Array, ArrayBuffer,
  TextDecoder, TextEncoder, navigator: {}, document: { querySelector: () => ({}) },
  fetch: async file => {
    assert.match(file, /^(?:(?:assets-[a-f0-9]{16}-[012]|engine-[a-f0-9]{16})\.bin|chayakada\.webp)$/)
    const bytes = read(file)
    if (file.startsWith('engine-')) assert.equal(bytes.length, scope.expectedWasm)
    if (file.startsWith('assets-')) {
      assert.equal(file, scope.expectedURL.replace('.bin', '-' + part++ + '.bin'))
      packedBytes += bytes.length
      digest.update(bytes)
    }
    return new Response(bytes)
  }
}
scope.window = scope
let progress = 0
scope.KadavuLoading = {
  progress(label, fraction) {
    assert.ok(fraction >= progress && fraction <= 1)
    progress = fraction
  }
}
vm.createContext(scope)
vm.runInContext(read('index.js').toString(), scope)
vm.runInContext(shell + `
  window.expectedWasm = config.fileSizes['index.wasm'];
  window.expectedPack = compressedSize;
  window.expectedURL = packURL;
  const engine = new Engine(config);
  engineBytes = expectedWasm;
  Promise.all([Engine.load(config.executable, expectedWasm), loadVillage(engine), loadLobby(engine)])
`, scope)
  .then(async ([response]) => {
    assert.equal(response.headers.get('content-type'), 'application/wasm')
    await WebAssembly.compileStreaming(response)
    assert.equal(progress, 1)
    assert.equal(part, 3)
    assert.equal(packedBytes, scope.expectedPack)
    assert.equal(scope.expectedURL, 'assets-' + digest.digest('hex').slice(0, 16) + '.bin')
    console.log('Godot accepted the game pack and lobby at 100%. The streamed engine compiled.')
  })
  .catch(error => { console.error(error); process.exitCode = 1 })
