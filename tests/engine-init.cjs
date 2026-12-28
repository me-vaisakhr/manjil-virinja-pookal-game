// Run using Node 22+ from the game directory. Test the shipped loader with
// a minimal valid gzip Wasm module and simulated failure paths. No network.
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const assert = require('node:assert/strict')
const {gzipSync}=require('node:zlib')
const code = fs.readFileSync(path.resolve(__dirname,'../docs/index.js'),'utf8')
const good = gzipSync(Buffer.from([0,97,115,109,1,0,0,0]))

async function check(mode, expected) {
  let calls = 0, clones = 0
  class TraceResponse extends Response {
    clone() { clones++; return super.clone() }
  }
  const sandbox = {
    console, navigator: {}, document: {}, Uint8Array, ArrayBuffer, TextDecoder, TextEncoder,
    Response: TraceResponse, ReadableStream, TransformStream, DecompressionStream,
    setTimeout: f => queueMicrotask(f), requestAnimationFrame() {},
    WebAssembly: mode.includes('fallback') ? {instantiate:WebAssembly.instantiate} : WebAssembly,
    async fetch() {
      calls++
      if (mode==='offline') throw new Error('offline')
      if (mode==='stream') return new TraceResponse(new ReadableStream({
        start(controller) {controller.error(new Error('cut connection'))}
      }))
      if (mode==='gzip') return new TraceResponse(good.subarray(0,10))
      if (mode.includes('invalid')) return new TraceResponse(gzipSync(Buffer.from([1,2])))
      return new TraceResponse(good)
    }
  }
  sandbox.window = sandbox
  vm.createContext(sandbox)
  vm.runInContext(code, sandbox)
  // Model Emscripten's callback contract. It resolves only on Wasm success.
  sandbox.Godot = function(cfg) {
    if(mode==='module') return Promise.reject(new Error('module failure'))
    return new Promise((resolve,reject)=>cfg.instantiateWasm({}, (instance,module)=>{
      if(mode==='callback') throw new Error('callback failed')
      assert.ok(instance instanceof WebAssembly.Instance)
      assert.ok(module instanceof WebAssembly.Module)
      resolve({async initFS() {
        if(mode==='fs') throw new Error('filesystem failure')
        if(mode==='volatile') return new Error('IndexedDB unavailable')
      }})
    }))
  }
  const engine = new sandbox.Engine({executable:'index',unloadAfterInit:mode!=='retain'})
  let timer
  try {
    const task=Promise.race([
      engine.init('index'),
      new Promise((_,reject)=>{timer=setTimeout(()=>reject(new Error('hung')),3000)})
    ])
    if (expected) await assert.rejects(task, err=>err.message!=='hung' && expected.test(String(err)))
    else await task
    assert.equal(calls, mode==='offline' ? 4 : 1)
    assert.equal(clones, mode==='retain' ? 1 : 0)
    console.log('PASS '+mode)
  } finally { clearTimeout(timer) }
}
;(async()=>{
  for(const mode of ['streaming','fallback','retain','volatile']) await check(mode)
  for(const [mode,re] of [
    ['offline',/offline/],['stream',/cut connection/],['gzip',/decompres|unexpected|invalid|TypeError/i],
    ['invalid',/CompileError/],['invalid-fallback',/CompileError/],['fs',/filesystem failure/],
    ['module',/module failure/],['callback',/callback failed/]
  ]) await check(mode,re)
})().catch(err=>{ console.error(err); process.exitCode=1 })
