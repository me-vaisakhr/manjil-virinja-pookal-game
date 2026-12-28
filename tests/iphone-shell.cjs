// Run the shipped iPhone loader in a DOM harness. Stub only the graphics
// context, engine boundary and browser APIs. Inflate all 3 real PCK pieces.
const fs=require('node:fs'), path=require('node:path'), vm=require('node:vm')
const assert=require('node:assert/strict')
const read=name=>fs.readFileSync(path.join(__dirname,'..','docs',name))
const html=read('index.html').toString()
const gallery=html.split('<script id="gallery-code">')[1].split('</script>')[0]
const bootstrap=html.split('<script>').find(s=>s.includes('const packURL =')).split('</script>')[0]
async function test(mode) {
  const events={}, nodes={}, memory=new Map(), requests=[], actions=[]
  function element(){return {style:{setProperty(){}},setAttribute(){},appendChild(){},focus(){},
    addEventListener(t,f){events[t]=f}, removeEventListener(t){delete events[t]},
    querySelector:element, getContext(){return {isContextLost:()=>false,getContextAttributes:()=>({})}}
  }}
  const byId=id=>nodes[id]??=element()
  byId('features').textContent=html.split('id="features" type="application/json">')[1].split('</script>')[0]
  function lose(){events.webglcontextlost({preventDefault(){},stopImmediatePropagation(){}})}
  class Engine {
    constructor(config){this.config=config}
    static getMissingFeatures(){
      return mode==='silent' || mode==='http' ? ['Secure Context - Check web server configuration (use HTTPS)'] : []
    }
    static isWebGLAvailable(){return true}
    async init(){
      actions.push('init')
      if(mode==='reject') throw Error('init rejected')
      this.config.onProgress(this.config.fileSizes['index.wasm'])
      if(mode==='lost')lose()
    }
    async preloadFile(buffer,name){
      actions.push(name)
      if(name==='index.pck'){
        assert.equal(buffer.byteLength,this.config.fileSizes[name])
        assert.equal(Buffer.from(buffer,0,4).toString(),'GDPC')
      }
    }
    async start(options){
      actions.push('start')
      assert.deepEqual(Array.from(options.args),['--main-pack','index.pck',...(mode==='silent'?['--audio-driver','Dummy']:[]),'--','--safe-gpu','--iphone-start'])
    }
    requestQuit(){actions.push('quit')}
  }
  const w={Engine,performance,URL,console:{warn(){},error(){}},queueMicrotask,setTimeout,clearTimeout,clearInterval,AbortController,ReadableStream,
    navigator:{maxTouchPoints:5,userAgent:'iPhone CriOS'},location:{href:'https://local.invalid/'},innerWidth:725,innerHeight:331,
    document:{documentElement:{dataset:{localTest:mode==='silent'?'silent':undefined}},getElementById:byId,createElement:element},matchMedia:()=>({matches:true}),addEventListener(){},
    KadavuSettings:{prepare(){},scene(){},stop(){}},KadavuTouch:{start(){actions.push('touch')},stop(){actions.push('stop')}},
    sessionStorage:{getItem:k=>memory.get(k),setItem:(k,v)=>memory.set(k,v),removeItem:k=>memory.delete(k)},
    TransformStream,DecompressionStream,Response,Uint8Array,ArrayBuffer,
    async fetch(file,opt){
      requests.push(file)
      assert.equal(opt.cache,'force-cache')
      if(mode==='fetch')return new Response(null,{status:503})
      return new Response(read(file))
    }}
  w.window=w
  vm.createContext(w)
  for(const code of [read('graphics.js').toString(),gallery,bootstrap])vm.runInContext(code,w)
  assert.equal(requests.length,0)
  assert.equal(actions.length,0)
  const action=byId(mode==='lobby'?'open-lobby':'play-now')
  action.onclick()
  action.onclick()
  await w.startEngine.task
  assert.equal(actions.filter(a=>a==='init').length,mode==='http'?0:1)
  if(mode==='http'){
    assert.match(nodes.status.textContent,/HTTPS/)
    assert.equal(requests.length,0)
  }else if(mode==='reject'||mode==='fetch'){
    assert.equal(nodes.retry.hidden,false)
    assert.match(nodes.status.textContent,mode==='reject'?/init rejected/:/503/)
    assert.ok(!actions.includes('start'))
  }else if(mode==='lost'){
    assert.equal(requests.length,0)
    assert.ok(!actions.includes('touch'))
    assert.equal(nodes['graphics-lost'].hidden,false)
  }else if(mode==='lobby'){
    assert.equal(requests.length,4)
    assert.deepEqual(actions,['init','index.pck','/lobby.webp','start'])
    assert.equal(w.KadavuLoading.quickPlay(),false)
  }else{
    assert.equal(requests.length,3)
    assert.ok(!requests.includes('chayakada.webp'))
    assert.deepEqual(actions,['init','index.pck','start'])
    const ui=w.KadavuLoading
    assert.ok(ui.quickPlay())
    ui.show(false)
    ui.progress('Welcome to Kadavu',1)
    ui.hide()
    assert.equal(actions.at(-1),'touch')
    lose()
    assert.equal(actions.at(-1),'stop')
    assert.equal(memory.get('kadavu.pendingStart'),'First gameplay frames')
  }
  console.log('PASS iPhone browser harness',mode)
}
;(async()=>{for(const mode of ['reject','lost','fetch','lobby','gameplay','silent','http'])await test(mode)})().catch(error=>{console.error(error);process.exitCode=1})
