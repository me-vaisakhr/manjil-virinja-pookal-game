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
vm.createContext(scope)
vm.runInContext(read('index.js').toString(), scope)
vm.runInContext(shell + 'loadVillage(new Engine(config))', scope)
  .then(() => console.log('Godot accepted the complete game pack.'))
  .catch(error => { console.error(error); process.exitCode = 1 })
