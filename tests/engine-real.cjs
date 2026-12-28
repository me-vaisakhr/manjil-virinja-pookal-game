// Node 22+ smoke test of the actual compressed Godot engine and initFS.
// No game, WebGL, IndexedDB or network is required for this check.
const fs = require('node:fs')
const vm = require('node:vm')
const path = require('node:path')
const assert = require('node:assert/strict')
const docs = path.join(__dirname, '..', 'docs')
const src = fs.readFileSync(path.join(docs, 'index.js'), 'utf8')
const traces = {clones: 0, requests: 0}
class ResponseProbe extends Response {
  clone() { traces.clones++; return super.clone() }
}
const sandbox = {
  console, navigator: {userAgent:'iPhone'}, document:{getElementById(){return {}}}, location:{href:'https://local.invalid/index.html'},
  performance, crypto, AbortController, Response:ResponseProbe, ReadableStream, TransformStream, DecompressionStream,
  setTimeout, clearTimeout, WebAssembly, Uint8Array, ArrayBuffer, TextDecoder, TextEncoder, URL,
  requestAnimationFrame(){}, atob, btoa,
  async fetch(file, options) {
    assert.equal(options.cache, 'force-cache')
    assert.match(file, /^engine-[a-f0-9]{16}\.bin$/)
    traces.requests++
    return new ResponseProbe(fs.readFileSync(path.join(docs, file)))
  }
}
sandbox.window = sandbox.self = sandbox
vm.createContext(sandbox)
vm.runInContext(fs.readFileSync(path.join(docs, 'graphics.js'), 'utf8'),sandbox)
vm.runInContext(src, sandbox)
const engine = new sandbox.Engine({executable:'index', persistentPaths:[]})
const timer = setTimeout(()=>{console.error('Engine initialization stalled');process.exit(1)},30000)
engine.init('index').then(()=>{
  assert.ok(engine.rtenv)
  assert.equal(typeof engine.rtenv.callMain, 'function')
  assert.deepEqual(traces, {clones:0, requests:1})
  console.log('PASS actual Godot Wasm initialized with one request and zero response clones')
}).catch(e=>{console.error(e);process.exitCode=1}).finally(()=>clearTimeout(timer))
