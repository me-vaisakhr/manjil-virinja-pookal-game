// Exercise the browser half of the settings bridge without creating a GPU context.
const assert = require('node:assert/strict')
const vm = require('node:vm')
const fs = require('node:fs')
const path = require('node:path')
const read = name => fs.readFileSync(path.join(__dirname, '..', 'docs', name), 'utf8')
const page = read('index.html'), source = read('settings.js')
const store = new Map()
function load(args = [], storage = store, device = {}) {
  const events = {}, timers = new Map(), messages = []
  const el = () => ({
    classList:{add(){},remove(){}}, dataset:{}, style:{setProperty(){}}, focus(){},
    setAttribute(k,v){this[k] = v}, showModal(){this.open = true}, close(){this.open = false}
  })
  const buttons = Object.fromEntries([...page.matchAll(/data-preset="([^"]+)"/g)]
    .map(([,preset]) => [preset,{...el(),dataset:{preset}}]))
  const elements = Object.fromEntries([...page.matchAll(/id="([^"]+)"/g)].map(([,id]) => [id,el()]))
  const control = name => elements['settings-' + name]
  control('scale').min = control('distance').min = 50
  control('presets').querySelectorAll = () => Object.values(buttons)
  Object.assign(elements.canvas,{width:1920,height:1080})
  const dialog = elements['graphics-settings']
  dialog.querySelector = el
  const document = {body:el(),getElementById:id=>elements[id]}
  const graphics = {
    args, ...device, setQuality(options){this.mode = options.mode},
    canvasSize(options){return options.mode === 'high' || options.highDensity ? [3024,1712] : [1920,1080]}
  }
  const window = {KadavuGraphics:graphics,addEventListener(k,f){events[k]=f},dispatchEvent(){}}
  vm.runInNewContext(source,{
    document,window,Event,
    localStorage:{ getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v) },
    setTimeout(f,ms){timers.set(ms,f);return ms},clearTimeout:id=>timers.delete(id)
  })
  const ui = window.KadavuSettings
  ui.scene('lobby')
  const open = () => elements['graphics-open'].onclick()
  const connect = () => JSON.parse(ui.connectEngine((action, json) => messages.push([action,JSON.parse(json)])))
  const key = key => events.keydown({key,stopImmediatePropagation(){},preventDefault(){}})
  return {body:document.body,ui,open,connect,key,control,buttons,dialog,elements,messages,timers,graphics}
}
const lobby = load()
lobby.open()
assert.equal(lobby.buttons.auto['aria-pressed'],'true')
lobby.buttons.smooth.onclick()
lobby.control('fps').checked = true
lobby.control('fps').oninput()
lobby.control('apply').onclick()
assert.equal(lobby.dialog.open,false)

const game = load()
const initial = game.connect()
assert.deepEqual(initial,{mode:'smooth',scale:65,distance:80,adaptive:true,shadows:false,fps:true})
game.ui.scene('playing')
game.ui.frameRate(57)
assert.equal(game.elements['graphics-fps'].textContent,'57 FPS')
// The studio occupies the whole canvas, including Shuffle look at the top right.
for (const phone of [false,true]) {
  const editor = load([],store,{phone})
  editor.connect()
  editor.ui.scene('playing')
  for (let pass=0;pass<2;pass++) {
    editor.ui.studio(true)
    editor.ui.frameRate(55)
    assert.equal(editor.body.dataset.studio,'open')
    assert(editor.elements['graphics-open'].hidden && editor.elements['graphics-fps'].hidden)
    editor.key('F2')
    assert(!editor.dialog.open)
    editor.ui.studio(false)
    assert.equal(editor.body.dataset.studio,'closed')
    assert(!editor.elements['graphics-open'].hidden)
  }
  editor.ui.studio(true)
  editor.ui.disconnectEngine()
  assert.equal(editor.body.dataset.studio,'closed')
}
game.key('F2')
assert(game.dialog.open)
game.buttons.high.onclick()
assert.match(game.control('percent').textContent,/3024 × 1712/)
assert.equal(game.graphics.mode, 'smooth')
game.control('distance').value = 146
game.control('distance').oninput()
assert.equal(game.messages.length,1)
game.timers.get(150)()
assert.deepEqual(game.messages.at(-1),['preview',{mode:'custom',highDensity:true,scale:100,distance:146,adaptive:false,shadows:true,fps:true}])
assert.equal(game.graphics.mode,'custom')
game.key('Escape')
assert.equal(game.graphics.mode,'smooth')
assert.deepEqual(game.messages.at(-1),['close',initial])
assert(!game.timers.has(150))
assert.deepEqual(load().connect(),initial)
game.open()
game.buttons.high.onclick()
game.control('apply').onclick()
assert.equal(load().graphics.mode, 'high')
game.open()
game.control('scale').value = 95
game.control('scale').oninput()
game.control('apply').onclick()
assert.equal(load().connect().highDensity, true)
game.open()
game.control('defaults').onclick()
game.control('apply').onclick()
assert.equal(load().connect().mode,'auto')
assert.equal(game.elements['graphics-fps'].hidden,true)

const phone = ['--','--phone']
const mobileDefault = {mode:'smooth',scale:65,distance:80,adaptive:true,shadows:false,fps:false}
assert.deepEqual(load(phone).connect(),mobileDefault)
assert.deepEqual(load(phone,null).connect(),mobileDefault)
assert.deepEqual(load(phone,{get:()=>'{'}).connect(),mobileDefault)
const compatibility = ['--', '--safe-gpu']
const mobileSafe = {phone:true}
const safeDefault = {...mobileDefault, distance:50}
assert.deepEqual(load(compatibility, null, mobileSafe).connect(),safeDefault)
assert.equal(load(['--safe-gpu','--desktop-safe']).connect().mode,'auto')
const manualSafe = load(compatibility,store,mobileSafe)
manualSafe.open()
manualSafe.buttons.high.onclick()
manualSafe.control('apply').onclick()
assert.equal(load(compatibility,store,mobileSafe).connect().mode,'high')
assert.deepEqual(load(compatibility,store,{phone:true,recovering:true}).connect(),safeDefault)
assert.equal(load(compatibility,store,mobileSafe).connect().mode,'high')
assert.deepEqual(load(phone).connect(),mobileDefault)
for (const args of [['--phone'],['--safe-gpu'],['--safe-gpu','--desktop-safe']]) {
  const profile = load(args)
  profile.open()
  profile.buttons.high.onclick()
  profile.control('apply').onclick()
  const options = profile.connect()
  assert.deepEqual(load(args).connect(),options)
  profile.ui.scene('playing')
  assert(!options.shadows)
  assert.equal(options.distance,args.includes('--phone')?140:72)
  if (args.includes('--safe-gpu')) {
    assert(options.adaptive && options.scale<=85)
    assert(profile.control('shadows').disabled && profile.control('adaptive').disabled)
  }
  assert.equal(load().connect().mode,'auto')
  profile.open()
  profile.buttons.smooth.onclick()
  profile.ui.stop()
  assert(!profile.dialog.open && !profile.timers.has(150))
  assert.equal(profile.messages.length,1)
}
const savedPhone = load(phone)
assert.equal(savedPhone.connect().mode,'high')
savedPhone.open()
savedPhone.control('defaults').onclick()
assert.equal(savedPhone.buttons.smooth['aria-pressed'],'true')
savedPhone.control('apply').onclick()
assert.deepEqual(load(phone).connect(),mobileDefault)
savedPhone.open()
savedPhone.buttons.auto.onclick()
savedPhone.control('apply').onclick()
assert.equal(load(phone).connect().mode,'auto')
assert.equal(load([],{get:()=>'{'}).connect().mode,'auto')
const blocked = load([],null)
blocked.open()
blocked.buttons.balanced.onclick()
blocked.control('apply').onclick()
assert.match(blocked.elements['graphics-feedback'].textContent,/session only/)
assert.equal(blocked.connect().mode,'balanced')
console.log('Passed graphics presets, reload, preview, rollback, FPS, defaults, mobile caps, context loss and blocked storage')

const iosFlags=['--','--safe-gpu','--iphone-start']
const ios=load(iosFlags,store,{phone:true})
assert.deepEqual(ios.connect(),{...safeDefault,scale:60,distance:32})
assert.equal(ios.control('distance').min,22)
assert.equal(ios.control('distance').max,42)
assert.equal(ios.control('scale').max,72)
const iosRetry=load(iosFlags,store,{phone:true,recovering:true})
assert.deepEqual(iosRetry.connect(),{...safeDefault,scale:52,distance:22})
console.log('PASS iPhone first launch and lighter recovery')
