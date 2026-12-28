// Node 22+. Run the real entry screen and graphics policy against a
// deterministic clock. Test the JS handoff, not WebGL rendering or iOS.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const read = name => fs.readFileSync(__dirname+'/../docs/'+name,'utf8');
const html = read('index.html');
const cards = html.split('id="features" type="application/json">')[1].split('</script>')[0];
const gallery = html.split('<script id="gallery-code">')[1].split('</script>')[0];

function harness(options={}) {
  const memory=options.memory || new Map();
  const flags={boots:0,starts:0,quits:0,reloads:0,restores:0,clock:0,clipboard:''};
  const tickers=new Set(), elements=new Map();
  function target() {
    const handlers = {};
    return {
      on(type,value) {for (const fn of handlers[type] || []) fn({type,...value});},
      addEventListener(type,fn) {(handlers[type]??=new Set()).add(fn);},
      removeEventListener(type,fn) {handlers[type]?.delete(fn);}
    };
  }
  function make() {
    const children=new Map();
    return Object.assign(target(), {
      style:{setProperty(){}}, setAttribute(){}, appendChild(){}, focus(){}, select(){},
      animate() {return {play(){},pause(){assert.equal(this.cancelled,undefined);},cancel(){this.cancelled=true;}};},
      querySelector(selector) {
        if (!children.has(selector)) children.set(selector,make());
        return children.get(selector);
      },
      getContext() {return {isContextLost:()=>false,getContextAttributes:()=>({})};}
    });
  }
  function el(id) {
    if (!elements.has(id)) elements.set(id,Object.assign(make(),{id}));
    return elements.get(id);
  }
  el('features').textContent=cards;
  const w=Object.assign(target(),{
    URL, console:{warn:console.warn,error(){}}, WebAssembly, AbortController, queueMicrotask, performance:{now:()=>flags.clock},
    document:{getElementById:el,createElement:make},
    setInterval(fn) {tickers.add(fn);return fn;},
    clearInterval(fn) {tickers.delete(fn);},
    sessionStorage: {
      getItem:k=>memory.get(k),
      setItem:(k,v)=>memory.set(k,v),
      removeItem:k=>memory.delete(k)
    },
    navigator:{maxTouchPoints:options.desktop ? 0 : 5,userAgent:options.desktop ? 'Desktop' : 'iPhone CriOS',clipboard:options.offline ? undefined : {
      async writeText(value) {flags.clipboard=value;}
    }},
    innerWidth:725, innerHeight:331, matchMedia:()=>({matches:true}),
    location:{href:'https://local.invalid/',reload() {flags.reloads++;},replace() {flags.reloads++;}},
    KadavuSettings:{scene(){},stop(){}}, KadavuVehicles:{playable:false},
    KadavuTouch:{stop(){},start(){flags.starts++;}},
    startEngine(){flags.boots++;}
  });
  w.window=w;
  vm.createContext(w);
  vm.runInContext(read('graphics.js'),w);
  vm.runInContext(gallery,w);
  const g=w.KadavuGraphics;
  g.engine={requestQuit() {flags.quits++;}};
  function lose() {
    el('canvas').on('webglcontextlost',{
      preventDefault() {flags.restores++;},
      stopImmediatePropagation() {}
    });
  }
  function advance(ms) {
    flags.clock+=ms;
    for(const callback of tickers) callback();
  }
  return {w,ui:w.KadavuLoading,g,el,flags,memory,advance,tickers,lose};
}
async function test() {
  const {w,ui,g,el,flags,memory,advance,tickers,lose}=harness();
  await g.prepare();
  assert.equal(ui.directPlay(),false);
  el('play-now').onclick();
  el('play-now').onclick();
  assert.equal(ui.directPlay(),true);
  assert.equal(flags.boots,1);
  advance(4200);
  ui.progress('Downloading game',.9,'1.8 / 2.0 MiB');
  assert.equal(el('elapsed').textContent,'0:04 elapsed');
  assert.equal(el('percent').textContent,'1 / 6');
  ui.finishBoot();
  ui.show(false);
  ui.progress('Preparing nearby terrain',.97);
  advance(60000);
  assert.equal(el('elapsed').textContent,'1:04 elapsed');
  assert.equal(el('percent').textContent,'4 / 6');
  ui.progress('Opening the tea shop view',.998);
  assert.equal(el('percent').textContent,'5 / 6');
  ui.progress('Welcome to Kadavu',1);
  ui.hide();
  assert.equal(tickers.size,0);
  assert.equal(flags.starts,1);
  assert.equal(w.KadavuVehicles.playable,true);
  const stamp=()=>w.on('keydown',{target:el('canvas'),code:'KeyE',key:'never record text'});
  w.on('keydown',{target:el('slate-line'),code:'KeyE'});
  w.on('keydown',{target:el('canvas'),code:'KeyE',repeat:true});
  w.on('keydown',{target:el('canvas'),code:'ShiftLeft'});
  w.on('pointermove',{target:el('canvas'),buttons:0});
  ui.actionDrawn(); // No accepted action yet.
  assert.doesNotMatch(ui.report(),/First canvas input|Post-draw/);
  advance(50); stamp(); stamp();
  advance(30); ui.firstAction(); ui.firstAction();
  advance(40); ui.actionDrawn(); ui.actionDrawn();
  const report=ui.report();
  assert.match(report,/64250 ms  First canvas input\n64280 ms  First Godot action\n64320 ms  Post-draw after action/);
  assert.equal(report.split('First Godot action').length,2);
  assert.doesNotMatch(report,/never record text/);
  w.KadavuMeter.paint('29 FPS');
  lose(); lose();
  assert.equal(g.signal.aborted,true);
  assert.equal(flags.restores,0);
  assert.equal(flags.reloads,0);
  assert.equal(w.KadavuVehicles.playable,false);
  assert.equal(memory.get('kadavu.pendingStart'),'First gameplay frames');
  await el('graphics-copy').onclick();
  assert.match(flags.clipboard,/WebGL context lost/);
  assert.match(flags.clipboard,/Post-draw after action/);
  assert.match(flags.clipboard,/29 FPS/);
  assert.equal(flags.quits,1);
  el('graphics-retry').onclick();
  el('graphics-retry').onclick();
  assert.equal(flags.reloads,1);
  const retry=harness({memory,offline:true});
  await retry.g.prepare();
  assert.equal(retry.flags.boots,0);
  assert.equal(retry.g.recovering,true);
  retry.el('play-now').onclick();
  retry.ui.finishBoot();
  retry.ui.show(false);
  retry.ui.progress('Preparing the sky and rain',.981);
  retry.lose();
  const finalReport=retry.ui.report();
  retry.ui.progress('Welcome to Kadavu',1);
  retry.ui.hide();
  retry.ui.finishBoot();
  retry.ui.record('Starting the engine');
  retry.ui.show(true);
  retry.ui.error('late fetch rejection');
  retry.w.KadavuMeter.paint('30 FPS');
  assert.equal(retry.flags.starts,0);
  assert.equal(retry.tickers.size,0);
  assert.equal(retry.ui.quickPlay(),false);
  assert.equal(retry.w.KadavuVehicles.playable,false);
  assert.equal(retry.ui.report(),finalReport);
  assert.equal(memory.get('kadavu.pendingStart'),'Preparing the sky and rain');
  assert.equal(retry.flags.reloads,0);
  await retry.el('graphics-copy').onclick();
  assert.match(retry.el('graphics-details').value,/Preparing the sky and rain/);
  assert.equal(retry.el('graphics-details').hidden,false);
  const lobby=harness();
  lobby.el('open-lobby').onclick();
  assert.equal(lobby.ui.directPlay(),false);
  lobby.ui.finishBoot();
  assert.equal(lobby.tickers.size,0);
  assert.equal(lobby.flags.starts,0);
  lobby.advance(9000);
  lobby.ui.show(false);
  lobby.ui.progress('Opening the map',0);
  lobby.ui.progress('Welcome to Kadavu',1);
  lobby.ui.hide();
  assert.equal(lobby.flags.starts,1);
  assert.match(lobby.ui.report(),/^0 ms  Play from lobby/);
  for (const direct of [true,false]) {
    const desk=harness({desktop:true});
    // Desktop can finish preloading before a player selects either button.
    desk.ui.finishBoot();
    assert.equal(desk.ui.waiting(),true);
    desk.el(direct ? 'play-now' : 'open-lobby').onclick();
    assert.equal(desk.ui.quickPlay(),direct);
    assert.equal(desk.ui.waiting(),direct);
    assert.equal(desk.flags.boots,0);
    desk.ui.show(true);
    desk.ui.progress('Drawing nearby buildings',.982);
    assert.equal(desk.el('percent').textContent,'4 / 6');
    desk.ui.progress('Welcome to Kadavu',1);
    desk.ui.hide();
    assert.equal(desk.flags.starts,1);
    assert.equal(desk.memory.size,0);
  }
  const abort=harness();
  abort.el('play-now').onclick();
  abort.g.onPrintError('WARNING: Aborted(temporary)');
  assert.equal(abort.g.lost,false);
  abort.g.onPrintError('Aborted(OOM)');
  assert.equal(abort.el('graphics-title').textContent,'Game engine stopped');
  assert.match(abort.ui.report(),/WebAssembly aborted/);
  assert.equal(abort.g.signal.aborted,true);
  const trap=harness();
  trap.el('play-now').onclick();
  const url='https://local.invalid/index.js?v=123';
  const error=new WebAssembly.RuntimeError('out of bounds');
  trap.w.on('error',{error,filename:'https://example.com/index.js'});
  trap.w.on('error',{error:new TypeError(),filename:url});
  assert.equal(trap.g.lost,false);
  trap.w.on('error',{error,filename:url});
  assert.match(trap.ui.report(),/WebAssembly runtime error/);
  const http=harness();
  http.el('play-now').onclick();
  http.ui.error('Download failed (503)');
  assert.equal(http.memory.has('kadavu.pendingStart'),false);
  assert.equal(http.tickers.size,0);
  assert.equal(http.el('retry').hidden,false);
  assert.equal(http.g.lost,false);
  console.log('PASS engine abort, uncaught game runtime trap and network error separation');
  console.log('PASS launch steps, first-action timings, loss cancellation, stale events, local diagnostics, retry and lobby');
}
test().catch(error=>{console.error(error);process.exitCode=1;});
