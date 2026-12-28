// Exercise the browser recovery contract without losing a real user's WebGL context.
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { join } = require('node:path')
const vm = require('node:vm')
const read = name => readFileSync(join(__dirname, '..', 'docs', name), 'utf8')
const graphics = read('graphics.js')
const start = 'http://127.0.0.1:8216/?touch=1'
const safe = start + '&graphics=safe'
const storage = new Map()
const session = {
  getItem: key => storage.get(key),
  setItem: (key, value) => storage.set(key, value),
  removeItem: key => storage.delete(key),
}
function boot(href, phone = false, sessionStorage = session, attempts = ['ok'], screen = [760,798,3], userAgent = '') {
  const [innerWidth, innerHeight, devicePixelRatio] = screen
  const requests = [], delays = []
  function createCanvas() {
    const listeners = {}
    return {
      addEventListener(name, fn) {listeners[name] = fn},
      removeEventListener(name, fn) {
        assert.equal(listeners[name], fn)
        delete listeners[name]
      },
      cloneNode: createCanvas,
      replaceWith(next) {elements.canvas = next},
      lose() {listeners.webglcontextlost?.({preventDefault() {}, stopImmediatePropagation() {}})},
      getContext(type, attrs) {
        const result = attempts[requests.length]
        requests.push({canvas: this, type, attrs})
        if (result === 'throw') throw Error('GPU reset')
        if (result === 'disabled') listeners.webglcontextcreationerror({statusMessage: 'GL_RENDERER = Disabled, Sandboxed = yes'})
        if (!result || result === 'null' || result === 'disabled') return null
        return {
          isContextLost: () => result === 'lost',
          getContextAttributes: () => result === 'no-attrs' ? null : attrs
        }
      }
    }
  }
  const canvas = createCanvas()
  const details = {}
  const panel = {hidden: true, querySelector: selector => details[selector] ??= {}}
  const retry = {focus() {}}
  const elements = {canvas, 'graphics-lost': panel, 'graphics-retry': retry}
  const state = {
    clock: 0,
    quits: 0, stops: 0, panel, retry, requests, delays,
    get args() {return Array.from(api.args)},
    get recovering() {return api.recovering},
    get phone() {return api.phone},
    useCompatibility() {api.useCompatibility()},
    get pixels() {return innerWidth * innerHeight * api.pixelRatio() ** 2},
    setQuality(options) {api.setQuality(options)},
    size(options) {return Array.from(api.canvasSize(options))},
    get needsBrowser() {return api.needsBrowser}
  }
  const tasks = []
  const window = {devicePixelRatio, KadavuTouch: {stop() {state.stops++}}}
  vm.runInNewContext(graphics, {
    performance: {now: () => state.clock},
    queueMicrotask: fn => tasks.push(fn), console: {error() {}, warn() {}},
    setTimeout(fn, ms) {delays.push(ms); fn()},
    URL, window, document: {getElementById: id => elements[id]},
    navigator: {userAgent, maxTouchPoints: phone ? 5 : 0}, matchMedia: () => ({matches: phone}),
    innerWidth, innerHeight, sessionStorage,
    location: {href, reload() {state.next = href}, replace(url) {state.next = url}}
  })
  const api = window.KadavuGraphics
  api.engine = {requestQuit() {state.quits++}}
  state.prepared = api.prepare()
  state.ready = api.ready
  state.report = api.onPrintError
  state.flush = () => tasks.splice(0).forEach(fn => fn())
  state.interrupt = () => elements.canvas.lose()
  return state
}
function testDesktopText() {
  let layer
  const window = {KadavuTouch: {}}
  const document = {
    createElementNS(ns, name) {
      assert.equal(ns, 'http://www.w3.org/2000/svg')
      return {
        name, style: {}, attrs: {}, children: [],
        setAttribute(key, value) {this.attrs[key] = String(value)},
        append(child) {this.children.push(child)},
        replaceChildren() {this.children.length = 0}
      }
    },
    getElementById(id) {
      assert.equal(id, 'canvas')
      return {after(node) {layer = node}}
    }
  }
  const script = read('desktop-hud.js')
  vm.runInNewContext(script, {window, document})
  assert.equal(layer, undefined)
  delete window.KadavuTouch
  vm.runInNewContext(script, {window, document})
  assert.match(layer.style.cssText, /stroke:none/)
  assert.match(layer.style.cssText, /pointer-events:none/)
  const line = [321, 120, 'Puttu & kadala  ₹3', 18, 'ffcd71ff', 'middle']
  window.KadavuType.paint(JSON.stringify([1600, 900, [line]]))
  const label = layer.children[0]
  assert.equal(label.textContent, line[2])
  assert.equal(label.attrs.fill, '#ffcd71ff')
  assert.equal(label.attrs['font-size'], '18')
  assert.equal(label.attrs['text-anchor'], 'middle')
  line[2] = 'Choose a free bench'
  window.KadavuType.paint(JSON.stringify([1280, 720, [line]]))
  assert.equal(layer.attrs.viewBox, '0 0 1280 720')
  assert.equal(layer.children[0], label)
  assert.equal(label.textContent, line[2])
  window.KadavuType.clear()
  assert.equal(layer.children.length, 0)
}
async function test() {
  testDesktopText()
  const game = boot(start)
  assert.equal(await game.prepared, game.requests[0].canvas)
  assert.equal(game.requests.length, 1)
  assert.equal(game.requests[0].type, 'webgl2')
  assert.equal(game.requests[0].attrs.powerPreference, 'default')
  assert.equal(game.requests[0].attrs.antialias, false)
  assert.equal(game.requests[0].attrs.preserveDrawingBuffer, true)
  assert.deepEqual(game.args, [])
  assert.ok(Math.round(game.pixels) === 1920 * 1080)
  assert.ok(Math.round(boot(start, true).pixels) === 900000)
  assert.deepEqual(boot(safe).args, ['--', '--safe-gpu', '--desktop-safe'])
  assert.equal(Math.round(boot(safe).pixels), 1600000)
  assert.equal(Math.round(boot(safe, true).pixels), 500000)
  const high = {mode:'high', scale:100}
  const retina = boot(start, false, session, ['ok'], [1512,856,2])
  assert.deepEqual(retina.size(high), [3024,1712])
  assert.equal(Math.round(retina.pixels), 1920 * 1080, 'Reading the target must not resize the preview')
  retina.setQuality(high)
  assert.equal(retina.pixels, 3024 * 1712)
  retina.setQuality({mode:'custom',scale:96,highDensity:true})
  assert.equal(retina.pixels, 3024 * 1712)
  retina.setQuality({mode:'auto'})
  assert.equal(Math.round(retina.pixels), 1920 * 1080)
  const large = boot(start, false, session, ['ok'], [2560,1440,2])
  large.setQuality(high)
  assert.equal(Math.round(large.pixels), 5500000)
  const mobile = boot(start, true, session, ['ok'], [852,393,3])
  mobile.setQuality(high)
  assert.equal(mobile.pixels, 1704 * 786)
  const phoneRetry = boot(start, true, session, ['null','ok'])
  await phoneRetry.prepared
  assert.ok(phoneRetry.phone && phoneRetry.recovering)
  const interrupted = boot(start,true)
  interrupted.useCompatibility()
  assert.ok(interrupted.phone && interrupted.recovering)
  assert.deepEqual(interrupted.args, ['--','--safe-gpu'])
  phoneRetry.setQuality(high)
  assert.deepEqual(phoneRetry.args, ['--','--safe-gpu'])
  assert.equal(Math.round(phoneRetry.pixels), 500000)
  game.interrupt()
  game.interrupt()
  assert.equal(game.quits, 0)
  game.flush()
  assert.equal(game.quits, 1)
  assert.equal(game.stops, 1)
  assert.equal(game.panel.hidden, false)
  assert.match(game.panel.querySelector('small').textContent,/WebGL context lost .*Loading/)
  game.retry.onclick()
  assert.equal(game.next, safe)
  const recovery = boot(safe)
  await recovery.prepared
  recovery.setQuality(high)
  assert.deepEqual(recovery.args, ['--','--safe-gpu','--restore-table'])
  assert.equal(Math.round(recovery.pixels), 500000)
  for (let i = 0; i < 2; i++) {
    const attempt = boot(safe, true, session, ['lost', 'ok'])
    await attempt.prepared
    assert.ok(attempt.phone && attempt.recovering)
    assert.deepEqual(attempt.requests.map(r => r.attrs.powerPreference), ['low-power', 'low-power'])
    assert.deepEqual(attempt.args, ['--', '--safe-gpu', '--restore-table'])
    assert.equal(Math.round(attempt.pixels), 500000)
    if (i === 1) attempt.ready()
  }
  const done = boot(safe)
  assert.deepEqual(done.args, ['--', '--safe-gpu', '--desktop-safe'])
  done.interrupt()
  done.retry.onclick()
  assert.equal(done.next, safe)
  assert.deepEqual(boot(start, true).args, ['--', '--phone'])
  assert.deepEqual(boot(safe).args, ['--', '--safe-gpu', '--desktop-safe'])
  const blocked = boot(safe, true, new Proxy({}, {get() {throw Error('Storage unavailable')}}))
  blocked.interrupt()
  blocked.retry.onclick()
  assert.equal(blocked.next, safe)
  assert.deepEqual(blocked.args, ['--', '--safe-gpu'])
  const stalled = boot(start)
  stalled.report('WARNING: unrelated renderer message')
  assert.equal(stalled.panel.hidden, true)
  stalled.report('WARNING: Could not create 3D internal buffers, status: 0')
  assert.equal(stalled.panel.hidden, false)
  assert.match(stalled.panel.querySelector('small').textContent,/3D buffer creation failed/)
  stalled.interrupt()
  stalled.flush()
  assert.equal(stalled.quits, 1)
  const broken = boot(start)
  broken.report('ERROR: ParticlesCopyShaderGLES3: Vertex shader compilation failed:')
  broken.report('ERROR: SceneShaderGLES3: Vertex shader compilation failed:')
  broken.report('ERROR: SceneShaderGLES3: Vertex shader compilation failed:')
  assert.equal(broken.panel.hidden, true)
  const playing = boot(safe,true)
  await playing.prepared
  playing.ready()
  playing.setQuality({mode:'smooth'})
  playing.interrupt()
  assert.match(playing.panel.querySelector('small').textContent,/WebGL context lost · Compatibility · smooth .*s in game/)
  broken.report('ERROR: SkeletonShaderGLES3: Vertex shader compilation failed:')
  assert.match(broken.panel.querySelector('small').textContent,/Shader compilation failed/)
  broken.flush()
  assert.equal(broken.panel.hidden, false)
  assert.equal(broken.quits, 1)
  const longSession = boot(start, true)
  await longSession.prepared
  longSession.ready()
  longSession.clock = 1000
  longSession.report('ERROR: SceneShaderGLES3: Vertex shader compilation failed:')
  longSession.clock = 600000
  longSession.report('ERROR: SkeletonShaderGLES3: Vertex shader compilation failed:')
  longSession.flush()
  assert.equal(longSession.quits, 0, 'Unrelated errors minutes apart should not stop a playable game')
  assert.equal(longSession.panel.hidden, true)
  longSession.clock += 50
  longSession.report('ERROR: SceneShaderGLES3: Vertex shader compilation failed:')
  longSession.flush()
  assert.equal(longSession.quits, 1, 'Paired core failures should still stop the engine')
  assert.match(longSession.panel.querySelector('small').textContent, /Shader compilation failed/)
  for (const failure of ['lost', 'no-attrs', 'null', 'throw']) {
    const fallback = boot(start, false, session, [failure, 'ok'])
    const active = await fallback.prepared
    assert.equal(active, fallback.requests[1].canvas)
    assert.notEqual(active, fallback.requests[0].canvas)
    assert.deepEqual(fallback.requests.map(r => r.attrs.powerPreference), ['default', 'low-power'])
    assert.deepEqual(fallback.args, [])
    assert.equal(Math.round(fallback.pixels), 1600000)
    fallback.setQuality(high)
    assert.equal(fallback.pixels, 760 * 798 * 4)
    fallback.requests[0].canvas.lose()
    assert.equal(fallback.panel.hidden, true)
    active.lose()
    fallback.flush()
    assert.equal(fallback.quits, 1)
    assert.equal(fallback.stops, 1)
  }
  const reduced = boot(safe, false, session, ['lost', 'ok'])
  await reduced.prepared
  assert.deepEqual(reduced.args, ['--', '--safe-gpu'])
  assert.equal(Math.round(reduced.pixels), 500000)
  const disabled = boot(safe, false, session, ['disabled'])
  await assert.rejects(disabled.prepared, /disabled here/)
  assert.equal(disabled.needsBrowser, true)
  assert.equal(disabled.requests.length, 1)
  assert.equal(disabled.next, undefined)
  const exhausted = boot(start, true, session, ['lost', 'lost', 'lost'])
  await assert.rejects(exhausted.prepared, /dropped during startup/)
  assert.equal(exhausted.needsBrowser, false)
  assert.equal(exhausted.requests.length, 3)
  assert.deepEqual(exhausted.delays, [180, 550])
  assert.equal(exhausted.next, undefined)
  const unavailable = boot(safe, false, session, [])
  await assert.rejects(unavailable.prepared, /couldn’t start WebGL 2/)
  assert.equal(unavailable.needsBrowser, true)
  assert.equal(unavailable.requests.length, 3)
  console.log('Desktop text, canvas reuse, bounded graphics retries, disabled WebGL, pixel budgets, loss and table recovery passed.')
}
test().catch(error => { console.error(error); process.exitCode = 1 })

{
  const iPhone=(url, data)=>boot(url,true,data,['ok'],[852,393,3],'Mozilla/5.0 (iPhone; CPU iPhone OS) CriOS')
  const items=new Map()
  const session={setItem:(k,v)=>items.set(k,v),getItem:k=>items.get(k),removeItem:k=>items.delete(k)}
  const phone=iPhone(start,session)
  assert.deepEqual(phone.args,['--','--safe-gpu','--iphone-start'])
  assert.deepEqual(phone.size({mode:'smooth'}),[852,393])
  assert.equal(phone.recovering,false)
  phone.interrupt()
  assert.equal(phone.retry.textContent,'Choose lighter settings')
  phone.retry.onclick()
  const recovery=iPhone(phone.next,session)
  assert.equal(recovery.recovering,true)
  assert.ok(recovery.args.includes('--restore-table'))
  recovery.ready()
  recovery.interrupt()
  assert.equal(recovery.retry.textContent,'Return to start')
  assert.deepEqual(iPhone(start+'&graphics=standard',session).args,['--','--phone'])
  console.log('PASS iPhone graphics default, explicit table recovery, repeated loss, comparison mode')
}
