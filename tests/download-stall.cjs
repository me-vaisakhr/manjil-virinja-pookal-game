// Deterministic, no network. Exercise the same fetch function used by the
// engine, the three pack pieces and the optional lobby illustration.
const fs = require('node:fs')
const assert = require('node:assert/strict')
const vm = require('node:vm')
const code = fs.readFileSync(__dirname+'/../docs/graphics.js','utf8')
function make(fetch) {
  const timers=new Set(), changes=new Set()
  const w={fetch,AbortController,ReadableStream,Response,URL,
    setTimeout(f,ms) {assert.equal(ms,60000);timers.add(f);return f},
    clearTimeout(f) {timers.delete(f)},
    navigator:{userAgent:'iPhone'},document:{
      getElementById(){return {}},
      addEventListener(k,f) {if(k==='visibilitychange')changes.add(f)},
      removeEventListener(k,f) {changes.delete(f)}
    },location:{href:'https://local.invalid/'}}
  w.window=w
  vm.runInNewContext(code,w)
  return {api:w.KadavuGraphics, timers, changes,
    hidden(val) {w.document.hidden=val;for(const f of changes)f()},
    stall() {assert.equal(timers.size,1);for(const f of timers)f()}}
}
async function test() {
  const never=(_, {signal})=>new Promise((_,reject)=>signal.addEventListener('abort',()=>reject(signal.reason)))
  const first=make(never)
  const response=first.api.fetchAsset('engine')
  first.hidden(true)
  assert.equal(first.timers.size,0)
  first.hidden(false)
  first.stall()
  await assert.rejects(response,/Download stalled/)
  assert.equal(first.changes.size,0)
  const w=make(async (_, {signal})=>new Response(new ReadableStream({
    start(c) {
      c.enqueue(new Uint8Array([1,2,3]))
      signal.addEventListener('abort',()=>c.error(signal.reason))
    }
  })))
  const reader=(await w.api.fetchAsset('village')).body.getReader()
  assert.equal(w.timers.size,0)
  assert.deepEqual(Array.from((await reader.read()).value),[1,2,3])
  assert.equal(w.timers.size,0,'no timeout while decompressor is busy')
  const more=reader.read()
  await new Promise(resolve=>setImmediate(resolve))
  w.stall()
  await assert.rejects(more,/Download stalled/)
  assert.equal(w.changes.size,0)
  const paused=make(never)
  const aborted=paused.api.fetchAsset('engine')
  paused.api.stopDownloads()
  await assert.rejects(aborted,{name:'AbortError'})
  assert.equal(paused.timers.size,0)
  console.log('PASS stalled headers, paused background tabs, stalled body, backpressure and abort')
}
test().catch(e=>{console.error(e);process.exitCode=1})
