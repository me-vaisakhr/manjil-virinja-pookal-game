const assert = require('node:assert/strict')
const fs = require('node:fs')
const vm = require('node:vm')
const {gzipSync} = require('node:zlib')
const {setImmediate: tick} = require('node:timers/promises')

const source = fs.readFileSync(__dirname + '/../docs/vehicle-stream.js', 'utf8')
const model = Buffer.concat([Buffer.from('RSRC'), Buffer.alloc(128 * 1024), Buffer.from('RSRC')])
const packed = gzipSync(model)
const files = {
  jeep: ['jeep.bin', model.length],
  bus: ['bus.bin', model.length],
  tooLarge: ['bad.bin', 1e9]
}
const writes = [], requests = []
let respond, expire
const stop = new AbortController()
const window = {
  KadavuVehicleFiles: files,
  KadavuGraphics: {signal:stop.signal, engine:{copyToFS(path, bytes) {
    writes.push({path, bytes})
  }}}
}
vm.runInNewContext(source, {
  window, AbortController, DecompressionStream, ArrayBuffer, Uint8Array,
  console: {warn() {}},
  setTimeout(fn) {expire = fn; return fn},
  clearTimeout(fn) {assert.equal(expire, fn); expire = null},
  fetch(url, {signal, cache}) {
    assert.equal(cache, 'force-cache')
    requests.push(url)
    return respond(signal)
  }
})
const api = window.KadavuVehicles

async function waitForResult(expected) {
  const deadline = Date.now() + 3000
  do {await tick()} while (expire && Date.now() < deadline)
  assert.equal(expire, null)
  assert.equal(api.request('bus'), false, 'An unread result owns the temporary slot')
  assert.equal(api.poll(), expected)
  assert.equal(api.poll(), '')
}

async function test() {
  assert.equal(api.request('missing'), false)
  assert.equal(api.request('constructor'), false)
  assert.deepEqual(requests, [])
  respond = () => new Response(new ReadableStream({
    start(controller) {
      controller.enqueue(packed.subarray(0, 13))
      controller.enqueue(packed.subarray(13))
      controller.close()
    }
  }))
  assert.equal(api.request('jeep'), true)
  assert.equal(api.poll(), '')
  assert.equal(api.request('jeep'), false)
  assert.equal(api.request('bus'), false)
  await waitForResult('jeep')
  assert.deepEqual(requests, ['jeep.bin'])
  assert.equal(writes[0].path, '/tmp/kadavu-vehicle.res')
  assert.ok(writes[0].bytes instanceof ArrayBuffer)
  assert.deepEqual(Buffer.from(writes[0].bytes), model)

  assert.equal(api.request('tooLarge'), true)
  await waitForResult('!tooLarge')
  assert.equal(requests.length, 1)
  for (const response of [
    new Response(null, {status:404}),
    new Response(packed.subarray(0, -4)),
    new Response(gzipSync(model.subarray(1))),
    new Response(gzipSync(Buffer.alloc(model.length + 1))),
    new Response(gzipSync(Buffer.alloc(model.length)))
  ]) {
    respond = () => response
    assert.equal(api.request('bus'), true)
    await waitForResult('!bus')
  }
  respond = signal => new Promise((_, reject) => {
    signal.addEventListener('abort', () => reject(signal.reason))
  })
  assert.equal(api.request('bus'), true)
  expire()
  await waitForResult('!bus')
  assert.equal(writes.length, 1, 'Invalid responses must not reach Godot')
  respond = () => new Response(packed)
  assert.equal(api.request('bus'), true)
  await waitForResult('bus')
  assert.equal(writes.length, 2)
  respond = signal => new Promise((_, reject) => {
    signal.addEventListener('abort', () => reject(signal.reason))
  })
  assert.equal(api.request('jeep'), true)
  stop.abort()
  await waitForResult('!jeep')
  assert.equal(api.request('bus'), false)
  assert.equal(writes.length, 2)
  console.log('PASS cancellation of vehicle download on graphics loss')
  console.log('PASS sequential vehicle loading, bounds, corruption, timeout and retry')
}
test().catch(error => {console.error(error); process.exitCode = 1})
