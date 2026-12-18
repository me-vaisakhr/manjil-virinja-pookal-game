// Node 22+. Run the deployed loader against Godot's own JavaScript preloader.
// Passing a large typed array instead of its ArrayBuffer triggers a string
// conversion in the engine's fileSizes lookup before the file reaches WASM.
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const assert = require('node:assert/strict')

const read = file => fs.readFileSync(path.join(__dirname, '..', 'docs', file))
const shell = read('index.html').toString().split('<script>')[1].split('async function boot()')[0]
const scope = {
  console, Response, TransformStream, DecompressionStream, Uint8Array, ArrayBuffer,
  TextDecoder, TextEncoder, navigator: {}, document: { querySelector: () => ({}) },
  fetch: async file => {
    assert.match(file, /^assets-[a-f0-9]{16}\.bin$/)
    return new Response(read(file))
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
vm.runInContext(shell + 'engineBytes=config.fileSizes["index.wasm"];loadVillage(new Engine(config))', scope)
  .then(() => {
    assert.equal(progress, 1)
    console.log('Godot accepted the complete game pack at 100% progress.')
  })
  .catch(error => { console.error(error); process.exitCode = 1 })
