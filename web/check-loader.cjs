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
let part = 0, packedBytes = 0, pendingParts = 0, peakParts = 0
const digest = require('node:crypto').createHash('sha256')
const scope = {
  requestAnimationFrame: () => {}, setTimeout, console, Response, ReadableStream, TransformStream, DecompressionStream, Uint8Array, ArrayBuffer,
  TextDecoder, TextEncoder, navigator: {userAgent: process.env.TEST_UA || ""}, document: { querySelector: () => ({}) },
  fetch: async file => {
    assert.match(file, /^(?:(?:assets-[a-f0-9]{16}-[012]|engine-[a-f0-9]{16})\.bin|chayakada\.webp)$/)
    const bytes = read(file)
    if (file.startsWith('engine-')) assert.equal(bytes.length, scope.expectedWasm)
    if (file.startsWith('assets-')) {
      assert.equal(file, scope.expectedURL.replace('.bin', '-' + part++ + '.bin'))
      packedBytes += bytes.length
      digest.update(bytes)
      peakParts = Math.max(peakParts, ++pendingParts)
      return new Response(new ReadableStream({
        pull(controller) {
          controller.enqueue(bytes)
          controller.close()
          pendingParts--
        }
      }, {highWaterMark: 0}))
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
const engineCode = read('index.js').toString()
const engineVersion = require('node:crypto').createHash('sha256').update(engineCode).digest('hex').slice(0, 16)
assert.ok(read('index.html').toString().includes('src="index.js?v=' + engineVersion + '"'))
// Exercise the shipped Godot bridge and MEMFS writer, including their
// choice of retaining a view or copying into a new ArrayBuffer.
const bridge = engineCode.match(/copy_to_fs:(function\(path,buffer\).*?)(?=};var GodotOS)/)
const writer = engineCode.match(/write\(stream,buffer,offset,length,position,canOwn\)\{if\(buffer.buffer===HEAP8.buffer\).*?(?=,llseek\()/)
assert.ok(bridge && writer, 'Review the exported filesystem bridge')
const mem = {Uint8Array, ArrayBuffer, HEAP8: new Uint8Array(1)}
const write = vm.runInNewContext('({' + writer[0] + '}).write', mem)
let stored
mem.FS = {
  stat() {},
  writeFile(path, data, options = {}) {
    const node = {usedBytes: 0}
    write({node}, data, 0, data.length, 0, options.canOwn)
    stored = node.contents
  }
}
const copy = vm.runInNewContext('(' + bridge[1] + ')', mem)
const sample = new Uint8Array([1,2,3]).buffer
copy('index.pck', sample)
assert.equal(stored.buffer, sample, 'The pack must be mounted without a second allocation')
copy('other.bin', sample)
assert.notEqual(stored.buffer, sample, 'Ordinary files must retain copy semantics')
vm.runInContext(engineCode, scope)
let gl = null
scope.document.createElement = () => ({getContext: () => gl})
assert.equal(scope.Engine.isWebGLAvailable(2), false)
gl = {isContextLost: () => true, getContextAttributes: () => ({})}
assert.equal(scope.Engine.isWebGLAvailable(2), false)
gl = {isContextLost: () => false, getContextAttributes: () => null}
assert.equal(scope.Engine.isWebGLAvailable(2), false)
gl = {isContextLost: () => false, getContextAttributes: () => ({})}
assert.equal(scope.Engine.isWebGLAvailable(2), true)
// Both the loader and the WASM display driver must reuse the reserved
// canvas. A second context may be unavailable even when the first is fine.
const canvas = {width: 16, height: 16, getContext: type => type === 'webgl2' ? gl : null}
let extraCanvases = 0
scope.document.createElement = () => {extraCanvases++; return {getContext: () => null}}
scope.GodotConfig = {canvas}
const driver = engineCode.match(/function _godot_js_display_has_webgl\(p_version\).*?(?=function _godot_js_display_)/)
assert.ok(driver, 'Review the WebGL preflight when updating the Godot runtime')
const hasWebGL = vm.runInContext('(' + driver[0] + ')', scope)
const missingGraphics = () => scope.Engine.getMissingFeatures({threads:false, canvas}).some(item => item.includes('WebGL'))
assert.equal(missingGraphics(), false)
assert.equal(hasWebGL(2), true)
assert.equal(canvas.width, 16)
gl = {isContextLost: () => true}
assert.equal(missingGraphics(), true)
assert.equal(hasWebGL(2), false)
assert.equal(extraCanvases, 0)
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
    if (scope.navigator.userAgent.includes("iPhone")) assert.equal(peakParts, 1)
    assert.equal(packedBytes, scope.expectedPack)
    assert.equal(scope.expectedURL, 'assets-' + digest.digest('hex').slice(0, 16) + '.bin')
    console.log('Godot accepted the game pack and lobby at 100%. The streamed engine compiled.')
  })
  .catch(error => { console.error(error); process.exitCode = 1 })
