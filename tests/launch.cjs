// Exercise the shipped entry controls across a simulated browser process loss.
const assert = require('node:assert/strict')
const vm = require('node:vm')
const fs = require('node:fs')
const html = fs.readFileSync(__dirname + '/../docs/index.html', 'utf8')
const gallery = html.split('<script id="gallery-code">')[1].split('</script>')[0]
const boot = html.split('function startEngine() {')[1].split('</script>')[0]
const storage = new Map()
function openPage(args = []) {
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
  const window = {addEventListener(){}, KadavuGraphics:{args,useCompatibility(){state.safe=true}}}
  vm.runInNewContext(gallery+'\nfunction startEngine() {'+boot, {
    window, document:{getElementById:byId,createElement:element},
    matchMedia:()=>({matches:true}), clearInterval(){},
    sessionStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)},
    boot(){state.boots++;return Promise.resolve()}
  })
  return {state,nodes,images,loader:window.KadavuLoading}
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
