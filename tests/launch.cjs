// Exercise the shipped entry controls across a simulated browser process loss.
const assert = require('node:assert/strict')
const vm = require('node:vm')
const fs = require('node:fs')
const html = fs.readFileSync(__dirname + '/../docs/index.html', 'utf8')
const gallery = html.split('<script id="gallery-code">')[1].split('</script>')[0]
const boot = html.split('function startEngine() {')[1].split('</script>')[0]
const storage = new Map()
function openPage(args = [], iphone = false) {
  const nodes = {}
  const images = []
  const element = () => ({
    style:{setProperty() {}}, setAttribute(){}, appendChild(){}, focus(){},
    querySelector:element, animate:()=>({play(){},pause(){}}),
    set src(url) { images.push(url) }
  })
  const byId = id => nodes[id] ??= element()
  byId('features').textContent = html.split('id="features" type="application/json">')[1].split('</script>')[0]
  const state = {boots:0, safe:false}
  let now=0
  const window = {addEventListener(){}, KadavuGraphics:{args,iphone,useCompatibility(){state.safe=true}}}
  vm.runInNewContext(gallery+'\nfunction startEngine() {'+boot, {
    window, document:{getElementById:byId,createElement:element},
    performance:{now:()=>now},matchMedia:()=>({matches:true}), clearInterval(){},
    sessionStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)},
    boot(){state.boots++;return Promise.resolve()}
  })
  return {state,nodes,images,loader:window.KadavuLoading,window,
    frame(text='30 FPS'){now+=2000;window.KadavuMeter.paint(text)}}
}
assert.deepEqual(openPage(['--','--phone']).images,['chayakada.webp'])
assert.deepEqual(openPage(['--','--safe-gpu']).images,['chayakada.webp'])
const first = openPage()
assert.equal(first.images.length,4)
assert.equal(first.state.boots,1)
first.nodes['play-now'].onclick()
assert.equal(storage.get('kadavu.pendingStart'),'Downloading game')
first.loader.finishBoot()
assert.ok(first.loader.quickPlay())
first.loader.show(false)
first.loader.progress('Preparing vehicles',.08)
const retry = openPage()
assert.deepEqual(retry.images,['chayakada.webp'])
assert.equal(retry.state.boots,0)
assert.match(retry.nodes['entry-progress'].textContent,/Preparing vehicles/)
retry.nodes['play-now'].onclick()
retry.nodes['play-now'].onclick()
assert.deepEqual(retry.state,{boots:1,safe:true})
retry.loader.finishBoot()
retry.loader.show(false)
retry.loader.progress('Welcome to Kadavu',1)
retry.loader.hide()
assert.equal(storage.size,0)
assert.equal(openPage().state.boots,1)
console.log('PASS interrupted startup, single lighter retry, normal next launch')

const flags=['--','--safe-gpu','--iphone-start']
const mobile=openPage(flags,true)
assert.equal(mobile.state.boots,0)
mobile.nodes['play-now'].onclick()
mobile.nodes['play-now'].onclick()
assert.equal(mobile.state.boots,1)
assert.equal(mobile.state.safe,false)
mobile.loader.finishBoot()
mobile.loader.show(false)
mobile.loader.progress('Preparing nearby terrain',.97)
assert.equal(mobile.nodes.percent.textContent,'4 / 6')
mobile.loader.progress('Opening the tea shop view',.998)
assert.equal(mobile.nodes.percent.textContent,'5 / 6')
mobile.loader.progress('Welcome to Kadavu',1)
mobile.loader.hide()
for (let i=0;i<4;i++) mobile.frame()
assert.equal(storage.get('kadavu.pendingStart'),'First gameplay frames')
const killed=openPage(flags,true)
assert.equal(killed.state.boots,0)
killed.nodes['play-now'].onclick()
assert.equal(killed.state.safe,true)
killed.loader.finishBoot()
killed.loader.show(false)
killed.loader.progress('Welcome to Kadavu',1)
killed.loader.hide()
killed.frame()
killed.frame('')
for(let i=0;i<4;i++) killed.frame()
assert.ok(storage.has('kadavu.pendingStart'))
killed.frame()
assert.equal(storage.size,0)
const loss=openPage(flags,true)
loss.nodes['play-now'].onclick()
loss.loader.finishBoot()
loss.loader.show(false)
loss.loader.progress('Getting traffic ready',.988)
loss.window.KadavuGraphics.lost=true
loss.loader.hide()
assert.equal(storage.get('kadavu.pendingStart'),'Getting traffic ready')
console.log('PASS iPhone launch gate, stage display, early loss, paused meter, confirmed draw windows')
