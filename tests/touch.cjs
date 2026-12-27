const assert=require('node:assert/strict'),fs=require('fs'),vm=require('vm')
const source=fs.readFileSync('docs/touch.js','utf8')
class Element {
  constructor(key){this.dataset={key};this.listeners={};this.style={};this.classList={toggle(){},remove(){},add(){}}}
  addEventListener(name,fn,options){this.listeners[name]=fn;(this.options??={})[name]=options}
  emit(type,pointerId,target=this,clientX=0,clientY=0){
    this.listeners[type]({type,pointerId,target,clientX,clientY,preventDefault(){},stopPropagation(){}})
  }
  setAttribute(){}
  setPointerCapture(){}
  contains(el){return [choice,visits,calendar,director,lens,frame,guide].includes(el)}
  getBoundingClientRect(){return {width:100,left:0,top:0}}
  closest(){return this}
}
const win=new Element(),doc=new Element(),pad=new Element(),stick=new Element()
const ignition=new Element(),jumpLabel=new Element();
const canvas=new Element(),panel=new Element(),more=new Element(),knob=new Element()
const calendar=new Element('F8'),visits=new Element('F6'),choice=new Element('2'),use=new Element('E'),jump=new Element('Space')
const director=new Element('F10'),lens=new Element('C'),frame=new Element('B'),guide=new Element('H')
panel.hidden=true // Mirrors the initial hidden attribute in the markup
const log=[]
canvas.dispatchEvent=e=>log.push(e)
doc.body={append(){}}
doc.getElementById=()=>canvas
doc.createElement=()=>pad
panel.querySelector=s=>({'[data-key="I"]':ignition,'[data-key="C"]':lens,'[data-key="B"]':frame,'[data-key="H"]':guide,'[data-key="F10"]':director})[s];
use.lastChild=new Element();
const actions=new Element(),hint=new Element()
pad.querySelector=s=>({'.use':use,'.jump span':jumpLabel,'.actions':actions,'.hint':hint,'#stick':stick,'#more':more,aside:panel})[s]
stick.querySelector=()=>knob
win.KadavuGraphics={lost:false}
class Input {constructor(type,p){Object.assign(this,{type},p)}}
const env={window:win,document:doc,navigator:{maxTouchPoints:0},location:{href:'https://example.test/'},URL,KeyboardEvent:Input,MouseEvent:Input,PointerEvent:Input}
vm.runInNewContext(source,env)
assert(!win.KadavuTouch)
// On desktop Godot receives events only on its canvas. A fullscreen
// button, a window switch or a shortcut may take the eventual keyup.
canvas.id='canvas'
const press=(code,key,extra={})=>win.listeners.keydown({code,key,target:canvas,...extra})
const sprint=()=>{press('ShiftLeft','Shift');press('KeyW','W')}
for (const cause of ['blur','kadavu-reset','pagehide','visibilitychange','command']) {
  sprint()
  if (cause==='command') press('MetaLeft','Meta',{metaKey:true})
  else if (cause==='visibilitychange') doc.emit(cause)
  else win.emit(cause,0,canvas)
  assert.deepEqual(log.splice(0).map(e=>[e.type,e.code]),[['keyup','ShiftLeft'],['keyup','KeyW']])
  let blocked=false
  press('KeyW','w',{repeat:true,stopImmediatePropagation(){blocked=true}})
  assert(blocked)
}
press('KeyW','w')
win.listeners.keyup({code:'KeyW',key:'w',target:more})
assert.deepEqual(log.splice(0).map(e=>[e.type,e.code]),[['keyup','KeyW']])
press('KeyW','w')
win.listeners.keyup({code:'KeyW',key:'w',target:canvas})
win.emit('blur',0,canvas)
assert.equal(log.length,0)
console.log('Passed desktop sprint release on blur, reset, shortcuts and redirected keyup')
env.navigator.maxTouchPoints=5
vm.runInNewContext(source,env)
assert(pad.hidden)
// A failed graphics attempt can replace the canvas before entering the village.
const liveCanvas=new Element()
liveCanvas.dispatchEvent=canvas.dispatchEvent
canvas.dispatchEvent=()=>assert.fail('Input dispatched to the discarded canvas')
doc.getElementById=()=>liveCanvas
win.KadavuTouch.start()
assert(!pad.hidden)
// Two taps must both reach the game. Only the competing browser gesture
// should be cancelled, even while a different finger holds the joystick.
for(const type of ['touchstart','touchend']){
  assert.equal(pad.options[type].passive,false)
  assert.equal(pad.options[type].capture,true)
  assert.equal(doc.listeners[type],undefined)
  assert.equal(win.listeners[type],undefined)
  pad.listeners[type]({cancelable:false,preventDefault(){assert.fail('Cannot cancel this event')}})
}
function tap(id,target) {
  const touch=type=>{
    let cancelled=false
    pad.listeners[type]({target,cancelable:true,preventDefault(){cancelled=true}})
    assert(cancelled)
  }
  pad.emit('pointerdown',id,target,180,90)
  touch('touchstart')
  win.emit('pointerup',id,target,180,90)
  pad.emit('pointerup',id,target,180,90)
  touch('touchend')
}
pad.emit('pointerdown',41,stick,50,2)
tap(42,use)
tap(43,use)
pad.emit('pointerup',41,stick)
assert.deepEqual(log.splice(0).map(e=>e.type+'/'+e.code),[
  'keydown/KeyW','keydown/ShiftLeft','keydown/KeyE','keyup/KeyE',
  'keydown/KeyE','keyup/KeyE','keyup/KeyW','keyup/ShiftLeft'
])
win.KadavuTouch.mode('map')
tap(44,pad)
tap(45,pad)
assert.deepEqual(log.splice(0).map(e=>e.type),['mousedown','mouseup','mousedown','mouseup'])
win.KadavuTouch.mode('foot')
const shell=fs.readFileSync('docs/index.html','utf8')
const digest=require('node:crypto').createHash('sha256').update(source).digest('hex').slice(0,16)
assert(shell.includes('touch.js?v='+digest))
for(const page of [shell,fs.readFileSync('web/shell.html','utf8')]){
  assert(page.includes('html,body,button,dialog{touch-action:manipulation}'))
  assert(page.includes('body[data-scene="playing"] :is(#expand,#graphics-open){touch-action:none}'))
  assert.doesNotMatch(page,/user-scalable=no|maximum-scale=1/)
}
console.log('Passed rapid Use and map taps without native zoom, lost input or a stuck joystick')
pad.emit('pointerdown',1,stick,50,2)
assert.deepEqual(log.map(e=>e.code),['KeyW','ShiftLeft'])
pad.emit('pointerdown',2,pad,110,110)
pad.emit('pointermove',2,pad,131,124)
assert.equal(log.at(-1).movementX,21)
assert.equal(log.at(-1).movementY,14)
pad.emit('pointerup',2)
assert.equal(log.at(-1).type,'mouseup')
pad.emit('pointerdown',3,jump)
assert.equal(log.at(-1).code,'Space')
pad.emit('pointercancel',3)
assert.equal(log.at(-1).type,'keyup')
pad.emit('pointermove',1,pad,90,80)
assert(log.some(e=>e.code==='KeyS'))
assert(log.some(e=>e.code==='KeyD'))
pad.emit('pointerdown',4,use)
assert.equal(log.at(-1).code,'KeyE')
win.emit('blur')
for(const code of new Set(log.map(e=>e.code).filter(Boolean))){
 assert.deepEqual(log.filter(e=>e.code===code).map(e=>e.type),['keydown','keyup'])
}
pad.emit('pointerdown',5,more)
assert(!panel.hidden)
pad.emit('pointerdown',6,choice)
pad.emit('pointerup',6)
assert(panel.hidden)
assert.equal(log.at(-1).code,'Digit2')
assert.match(panel.innerHTML,/data-key="F6">New Year & village visits/)
assert.match(panel.innerHTML,/data-key="F8">Village calendar/)
pad.emit('pointerdown',18,more)
pad.emit('pointerdown',19,calendar)
pad.emit('pointerup',19)
assert(panel.hidden)
assert.deepEqual(log.slice(-2).map(e=>[e.type,e.code]),[['keydown','F8'],['keyup','F8']])
pad.emit('pointerdown',15,more)
pad.emit('pointerdown',16,visits)
pad.emit('pointerup',16)
assert(panel.hidden)
assert.deepEqual(log.slice(-2).map(e=>[e.type,e.code]),[['keydown','F6'],['keyup','F6']])
pad.emit('pointerdown',7,stick,0,50)
pad.emit('lostpointercapture',7)
assert.equal(log.findLast(e=>e.code==='KeyA').type,'keyup')
assert.equal(log.at(-1).type,'keyup')
pad.emit('pointerdown',8,stick,50,2)
win.emit('pointerup',8,canvas)
assert.deepEqual(log.slice(-2).map(e=>[e.type,e.code]),[['keyup','KeyW'],['keyup','ShiftLeft']])
pad.emit('pointerdown',9,stick,50,2)
win.KadavuTouch.mode('inspection')
assert.equal(stick.style.display,'none')
assert.deepEqual(log.slice(-2).map(e=>[e.type,e.code]),[['keyup','KeyW'],['keyup','ShiftLeft']])
win.KadavuTouch.mode('foot')
win.KadavuTouch.stop()
assert(pad.hidden)
console.log('Passed desktop, mobile start, movement, sprint, steering, camera, actions, dialogue, interruption and release checks')

// Run mobile HUD output through the same pointer handler as the joystick.
const nodes=[];
doc.getElementById=id=>id==='pad'?pad:liveCanvas;
doc.createElement=()=>{
 const node=new Element();
 node.children=[];
 node.append=el=>{node.children.push(el);el.parent=node};
 node.remove=()=>{if(node.parent) node.parent.children.splice(node.parent.children.indexOf(node),1)};
 nodes.push(node);
 return node;
};
pad.append=()=>{};
vm.runInNewContext(fs.readFileSync('docs/mobile-hud.js','utf8'),env);
const paint=(action,notice='')=>win.KadavuHUD.paint(JSON.stringify([1970,900,
 ['I  Bag & shops    M  Map    H  Help    Y  Garage','5   Follow Mani','Shift N  Audio','N'].map((s,i)=>[50,119+i*20,s,16,'ffffffff',false]),action,notice]));
paint('Weed · Heading 61%','I   Bag, shops & animals     E   Interact     J   Paper     H   Help');
const [type,tray,info,options,follow]=nodes;
assert.deepEqual(type.children.map(n=>n.textContent),['More · Bag, map & garage','Follow Mani','Sound','N']);
assert.equal(info.textContent,''); // No duplicate welcome notice above the action
const weed=options.children[0];
assert.deepEqual(weed.children.map(n=>n.textContent),['Weed','Heading 61%']);
paint('Weed · Heading 62%','Harvest in 5 hours');
assert.equal(options.children[0],weed);
assert.equal(weed.children[1].textContent,'Heading 62%');
assert.equal(info.textContent,'Harvest in 5 hours');
paint('', 'F6   New Year & village visits     E   Interact     I   Bag     H   Help');
assert.equal(info.textContent,'More · New Year & village visits');
for (const [action,code] of [['Weed · Heading 61%','KeyE'],['Q   Hail a passing driver','KeyQ'],['SPACE    Brake','Space'],['4  Umbrella','Digit4']]) {
 paint(action);
 pad.emit('pointerdown',10,options.children[0]);
 pad.emit('pointerup',10);
 assert.equal(log.at(-1).code,code);
 assert.equal(log.at(-1).type,'keyup');
}
paint('Drive   ·   X   Door    O   Bonnet    U   Repair');
assert.deepEqual(options.children.map(n=>n.children[0].textContent),['Drive','Door','Bonnet','Repair']);
const journal=(labels)=>win.KadavuHUD.paint(JSON.stringify([1970,900,
 labels.map(([x,y,s])=>[x,y,s,16,'ffffffff',false]),'','']));
journal([[46,173,'5'],[71,173,'Follow Mani'],[1676,59,'KADAVU   /   DAY 01'],[1676,121,'Overcast · Day'],[50,853,'Energy']]);
assert.equal(options.children.length,0);
assert.equal(follow.hidden,false);
assert.equal(follow.textContent,'Follow Mani');
assert.deepEqual(type.children.map(n=>n.textContent),['','','KADAVU · 01','Overcast','Energy']);
assert(parseFloat(type.children[4].style.maxWidth) < 72*100/1970);
pad.emit('pointerdown',11,follow);
pad.emit('pointerup',11);
assert.equal(log.at(-1).code,'Digit5');
journal([[316,174,'M   Map    5   Stop']]);
assert.equal(follow.textContent,'Stop');
journal([]);
assert.equal(follow.hidden,true);
// A landscape cutout must shift the task and Follow/Stop with their
// backing cards without displacing the meter or the world-space marker.
env.innerWidth=784;
env.getComputedStyle=el=>{assert.equal(el,pad);return {paddingLeft:'59px'}};
const hud=win.KadavuHUD;
assert.equal(hud.leftInset(),59/784);
const cutout=Math.ceil(1970*hud.leftInset())-29;
const safePaint=(inset,following=false)=>hud.paint(JSON.stringify([1970,900,[
  [50,57,'TEA RUN',15,'ffffffff',false],[50,93,'Meet Rajan',23,'ffffffff',false],
  [50,119,'I  Bag & shops  Y  Garage',16,'ffffffff',false],[50,853,'Energy',15,'ffffffff',false],
  [200,232,'8 m',16,'ffffffff',true],
  following?[316,174,'M   Map    5   Stop',15,'ffffffff',false]:[71,173,'Follow Rajan · Saloon',16,'ffffffff',false],
  [49,204,'Making tea',18,'ffffffff',false]
],'','','foot',null,inset]));
const left=x=>x*100/1970+'%';
safePaint(cutout);
assert.equal(follow.textContent,'Follow Rajan');
assert.equal(follow.style.left,left(29+cutout));
assert.deepEqual(type.children.slice(0,5).map(n=>n.style.left),[
  left(50+cutout),left(50+cutout),left(50+cutout),left(50),left(200)]);
safePaint(cutout,true);
assert.equal(follow.style.left,left(310+cutout));
assert.equal(type.children[6].style.left,left(49+cutout));
safePaint(0,true);
assert.equal(type.children[0].style.left,left(50));
assert.equal(follow.style.left,left(310));
journal([]);
win.KadavuHUD.paint(JSON.stringify([1970,900,[],'Park and step out',
 'V   Cabin     W S   Drive     Space   Brake     I   Ignition     T   Auto/manual     J K   Shift     L   Lights','jeep']));
assert.equal(ignition.textContent,'Ignition');
assert.equal(jumpLabel.textContent,'Brake');
assert.equal(knob.textContent,'Drive');
assert.equal(info.textContent,'Use the stick to drive · More for ignition & gears');
paint('');
assert.equal(ignition.textContent,'Bag');
assert.equal(jumpLabel.textContent,'Jump');
assert.equal(knob.textContent,'Move');
// Phase 17 director controls have independent menu elements, not the
// ignition button. Ensure entering and exiting never leaves its labels.
win.KadavuHUD.paint(JSON.stringify([1970,900,[],'','','cinema']));
assert.equal(knob.textContent,'Orbit');
assert.equal(jumpLabel.textContent,'Pan');
assert.equal(use.lastChild.textContent,'Grade');
assert.equal(lens.textContent,'Lens');
assert.equal(frame.textContent,'Frame');
assert.equal(guide.textContent,'Guide');
assert.equal(director.textContent,'Exit director');
pad.emit('pointerdown',31,jump);
pad.emit('pointerup',31);
assert.deepEqual(log.slice(-2).map(e=>[e.type,e.code]),[['keydown','Space'],['keyup','Space']]);
pad.emit('pointerdown',32,more);
pad.emit('pointerdown',33,director);
pad.emit('pointerup',33);
assert(panel.hidden);
assert.deepEqual(log.slice(-2).map(e=>[e.type,e.code]),[['keydown','F10'],['keyup','F10']]);
paint('');
assert.equal(ignition.textContent,'Bag');
assert.equal(lens.textContent,'Zoom');
assert.equal(frame.textContent,'Horn');
assert.equal(guide.textContent,'Help');
assert.equal(director.textContent,'Director camera');
assert.equal(knob.textContent,'Move');
console.log('Passed director touch controls, distinct labels, pan and exit');
win.KadavuHUD.paint(JSON.stringify([1970,900,[],'','','swim']));
assert.equal(jumpLabel.textContent,'Look');
pad.emit('pointerdown',12,jump);
assert.equal(log.at(-1).code,'ControlLeft');
assert.equal(log.at(-1).ctrlKey,true);
paint('');
assert.equal(jumpLabel.textContent,'Jump');
pad.emit('pointerup',12);
assert.equal(log.at(-1).code,'ControlLeft');
assert.equal(log.at(-1).type,'keyup');
assert.equal(log.at(-1).ctrlKey,false);
const css=fs.readFileSync('docs/touch.css','utf8');
assert.match(css,/#pad\{padding-left:env\(safe-area-inset-left\)/);
assert.match(css,/#phone-follow\{[^}]*display:flex[^}]*align-items:center/);
assert.match(css,/#loading :is\(header,footer,\.caption\)\{left:max\(var\(--edge\),var\(--left\)\)/);
const buttonStyle=css.match(/#pad #phone-options button\{([^}]+)\}/)[1];
assert.match(buttonStyle,/\bwidth:auto/);
assert.match(buttonStyle,/\bheight:auto/);
assert.match(buttonStyle,/overflow-wrap:anywhere/);
console.log('Passed touch HUD, notifications, contextual actions and driving shortcuts');

// The evening slate fills all twelve slots. Test the same pointer and key
// translation used for both the hot dishes and the last two rows.
const menuView=items=>win.KadavuHUD.paint(JSON.stringify([1970,900,[],'','','foot',
  ['Rajan’s chayakada','Evening tea',50,items]]));
const dishes=Array.from({length:12},(_,i)=>({label:'Item '+i,price:1,enabled:true}));
dishes[2]={label:'Puttu & kadala',price:3,enabled:true};
dishes[8]={label:'Biscuit',price:1,enabled:false,stock:0};
menuView(dishes);
const slate=nodes.find(n=>n.id==='tea-slate'),grid=nodes.find(n=>n.id==='tea-options');
assert(!slate.hidden);
assert.equal(grid.children.length,12);
assert.deepEqual(grid.children[2].children.map(n=>n.textContent),['Puttu & kadala','₹3']);
assert(grid.children[8].disabled);
assert.equal(grid.children[8].dataset.key,'');
assert.equal(grid.children[8].children[1].textContent,'Sold out');
for(const [i,key] of [[2,'Digit3'],[9,'Digit0'],[10,'KeyA'],[11,'KeyB']]){
  pad.emit('pointerdown',12,grid.children[i]);
  pad.emit('pointerup',12);
  assert.equal(log.at(-1).code,key);
  assert.equal(log.at(-1).type,'keyup');
}
menuView(dishes.slice(0,2));
assert.equal(grid.children.length,2);
paint('Space  Skip cooking · Esc  Cancel order','Pouring the batter');
assert(slate.hidden);
assert.deepEqual(options.children.map(el=>el.dataset.key),['Space','Escape']);
assert.equal(info.textContent,'Pouring the batter');
console.log('Passed touch chayakada menu, prices, stock and cooking actions');

for(const [mode,main,secondary] of [['cricket','Swing','Run'],['football','Kick','Pass'],['foot','Use','Jump']]){
  win.KadavuTouch.mode(mode)
  assert.equal(use.lastChild.textContent,main)
  assert.equal(jumpLabel.textContent,secondary)
}
console.log('Passed playground keys and touch label restoration')

// The optional meter receives completed windows from Godot. It must work on
// both layouts without a second animation loop or a duplicate text layer.
assert(!win.KadavuMeter);
for (const touch of [false,true]) {
  const host=touch?pad:doc.body;
  const appended=[];
  host.append=node=>appended.push(node);
  const page={KadavuTouch:touch};
  vm.runInNewContext(fs.readFileSync('docs/mobile-hud.js','utf8'),
    {...env,window:page,location:{href:'https://example.test/?stats=1'}});
  const meters=appended.filter(node=>node.id==='frame-meter');
  assert.equal(meters.length,1);
  const text='48.4 FPS  ·  p95 28.1ms  ·  peak 42.0ms\n3D 65%  ·  112 draws';
  page.KadavuMeter.paint(text);
  assert.equal(meters[0].textContent,text);
  page.KadavuMeter.paint('');
  assert.equal(meters[0].textContent,'');
}
console.log('Passed opt-in desktop and touch frame telemetry')
