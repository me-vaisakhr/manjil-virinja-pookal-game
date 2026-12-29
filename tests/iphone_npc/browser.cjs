// Node 22+ test of the assembled lab page, using its real compressed PCKs.
// Only the document, rendering context, clocks and engine boundary are fakes.
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const {createHash}=require('node:crypto');
const docs=path.join(__dirname,'../../docs');
const read=name=>fs.readFileSync(path.join(docs,name));
const html=read('iphone-npc/index.html').toString();
const code=id=>html.split('<script id="'+id+'">')[1].split('</script>')[0];
const tag=id=>html.split('<script id="'+id+'" type="application/json">')[1].split('</script>')[0];
const bootstrap=html.split('<script>').find(s=>s.includes('const packURL =')).split('</script>')[0];
const spec=JSON.parse(tag('lab-build'));
assert.ok(html.includes('<base href="../">'));
assert.ok(!read('index.html').includes('KadavuLab'));
const expected=process.argv[2]&&fs.readFileSync(process.argv[2]);
const base=['--lab-paint','--lab-bikes','--lab-animation','--lab-world',
    '--lab-close','--lab-roster','--lab-slate','--lab-buffers'];
const arms={BASE:[],NPC:['--lab-district'],SCHOOL:['--lab-district','--lab-school'],
    WARM:['--lab-district','--lab-school','--lab-field-sun'],
    NEAR:['--lab-district','--lab-school','--lab-field-sun','--lab-near'],
    CUT:['--lab-district','--lab-school','--lab-field-sun','--lab-near','--lab-cut'],
    LANE:['--lab-district','--lab-school','--lab-field-sun','--lab-near','--lab-cut','--lab-lane']};
arms.HOME=[...arms.LANE,'--lab-home'];
arms.SHADER=[...arms.HOME,'--lab-shader'];
arms.GUARD=[...arms.SHADER,'--lab-guard'];
arms.RADAR=[...arms.SHADER,'--lab-radar'];
assert.equal(spec.baseline,'e54666adab4ce222');
for(const id of Object.keys(arms))assert.ok(html.includes('data-arm="'+id+'"'));
async function run(arm,auto,denyStorage=false,failBoot=false,variant=arm,replay=false){
  const desktop=arm==='desktop', ctx={}, events={}, store=new Map(), requests=[], calls=[];
  const visibility=new Set();
  const query=new URLSearchParams({walk:auto?'1':'0'});
  if(variant)query.set('variant',variant);
  let copied='',elapsed=0,captureLoss,clickReload=0;
  function node(id=''){
    const children={};
    return {id,dataset:{},style:{setProperty(){}},classList:{add(){},toggle(){},remove(){}},
      addEventListener(type,fn){events[type]=fn},removeEventListener(){},appendChild(child){if(child.id)ctx[child.id]=child},
      querySelector(sel){return children[sel]??=node()},querySelectorAll(sel){return id==='lab-options'?opts:[]},
      setAttribute(k,v){this[k]=v},getContext(){return gl},focus(){},select(){},animate(){return {pause(){},play(){},cancel(){}}}};
  }
  const gl={COMPILE_STATUS:35713,LINK_STATUS:35714,VERTEX_SHADER:35633,FRAGMENT_SHADER:35632,
    createBuffer:()=>({}),deleteBuffer(){},deleteFramebuffer(){},texImage2D(){},createShader:()=>({}),getShaderParameter(){elapsed+=178;return false},
    getContextAttributes:()=>({}),isContextLost:()=>false,bufferData(){return 12},compileShader(){elapsed+=3;return 4},
    shaderSource(){},attachShader(){},linkProgram(){elapsed+=5},getProgramParameter(){elapsed+=110;return 12}};
  const byId=id=>ctx[id]??=node(id);
  const opts=Object.keys(arms).map(k=>({...node(),dataset:{arm:k}}));
  for(const id of ['features','lab-build'])byId(id).textContent=tag(id);
  const s={getItem(k){if(denyStorage)throw Error('denied');return store.get(k)},
    setItem(k,v){if(denyStorage)throw Error('denied');store.set(k,v)},removeItem(k){if(denyStorage)throw Error('denied'); store.delete(k)}};
  store.set('kadavu.pendingStart','previous normal play');
  store.set('kadavu.graphicsRetry','1');
  store.set('kadavu.graphics.v1.iphone','existing');
  const fakeWindow={URL,Blob,atob,ArrayBuffer,Uint8Array,DataView,Response,TransformStream,ReadableStream,DecompressionStream,
    setTimeout,clearTimeout,clearInterval,queueMicrotask,AbortController,console:{error(){},warn(){}},
    performance:{now:()=>elapsed},navigator:{userAgent:desktop?'Desktop':'iPhone CriOS',maxTouchPoints:desktop?0:5,
       clipboard:{async writeText(t){copied=t}}},
    sessionStorage:s,localStorage:s,location:{href:'https://example.org/game/iphone-npc/?'+query,reload(){clickReload++}},
    document:{body:node(),getElementById:byId,documentElement:{dataset:{}},createElement:()=>node(),
      hidden:false,addEventListener(type,fn,capture){
        if(type==='visibilitychange')visibility.add(fn);
        if(type==='webglcontextlost'&&capture===true)captureLoss=fn;
      },
      removeEventListener(type,fn){if(type==='visibilitychange')visibility.delete(fn)}},
    addEventListener(){}, removeEventListener(){},dispatchEvent(){},Event:class{},
    matchMedia(){return {matches:true}},requestAnimationFrame(){return 1},cancelAnimationFrame(){},
    innerWidth:725,innerHeight:331, KadavuTouch:{start(){},stop(){}},
    async fetch(url){requests.push(url);return failBoot?new Response(null,{status:503}):new Response(read(url))}};
  class Engine{
    static getMissingFeatures(){return []}
    static isWebGLAvailable(){return true}
    constructor(c){this.config=c;assert.deepEqual([...c.persistentPaths],[])}
    async init(){calls.push('init');this.config.onProgress(10114302)}
    async preloadFile(buf,key){
      calls.push(key);
      if(key==='index.pck'){
        assert.equal(buf.byteLength,this.config.fileSizes[key]);
        const actual=Buffer.from(buf);
        assert.equal(createHash('sha256').update(actual).digest('hex').slice(0,16),spec.revision);
        if(expected)assert.ok(expected.equals(actual));
      }
    }
    async start({args}){
      calls.push('start');
      assert.deepEqual([...args],['--main-pack','index.pck','--','--safe-gpu','--iphone-start','--lab-trace','--lab-campus','--lab-pupils',...base,...arms[arm],...(auto?['--lab-walk']:[])]);
    }
    requestQuit(){calls.push('quit')}
  }
  const w=fakeWindow;
  w.window=w;
  w.Engine=Engine;
  vm.createContext(w);
  for(const id of ['lab-graphics','lab-settings','lab-code','gallery-code']){
    vm.runInContext(code(id),w,{filename:id});
    await Promise.resolve();
  }
  vm.runInContext(bootstrap,w);
  assert.equal(requests.length,0);
  if(desktop){
    assert.ok(byId('lab-controls').hidden);
    byId('play-now').onclick();
    assert.equal(w.startEngine.task,undefined);
    console.log('PASS desktop cannot launch experiment');
    return;
  }
  assert.equal(byId('lab-auto').checked,auto);
  const names={GUARD:'Start guard test  →',RADAR:'Start radar test  →',SHADER:'Start shader test  →',HOME:'Start household steps test  →',LANE:'Start school walkers test  →',CUT:'Start clothing test  →',NEAR:'Start district test  →',WARM:'Start field test  →',SCHOOL:'Start school test  →',NPC:'Start NPC test  →',BASE:'Start Phase 3 All  →'};
  assert.equal(byId('play-now').textContent,names[arm]);
  assert.equal(opts.find(t=>t['aria-pressed']==='true').dataset.arm,arm);
  opts[0].onclick();
  opts.find(t=>t.dataset.arm===arm).onclick();
  byId('play-now').onclick();byId('play-now').onclick();
  await w.startEngine.task;
  if(failBoot){
    assert.match(byId('status').textContent,/503/);
    assert.deepEqual(calls,['init']);
    console.log('PASS bad download stops without repeated init');
    return;
  }
  assert.deepEqual(calls,['init','/userfs/.keep','index.pck','start']);
  assert.equal(requests.length,3);
  const loader=w.KadavuLoading,lab=w.KadavuLab;
  const push=(data)=>lab.sample(JSON.stringify(data));
  push({event:'boot',sim:0});
  loader.show(false);loader.progress('Starting village life',.99);
  const river={},water={};
  gl.shaderSource(river,'uniform float river_run;');
  gl.attachShader(water,river);gl.linkProgram(water);gl.getProgramParameter(water);
  const crop='#define USE_INSTANCING\n#define BASE_PASS\n#define USE_SUN_SCATTER\nuniform sampler2D m_gust_tile; float m_lever;';
  function drawField(nearLamp,source=crop){
    const vertex=gl.createShader(gl.VERTEX_SHADER), field={};
    gl.shaderSource(vertex,(nearLamp?'':'#define DISABLE_LIGHT_OMNI\n')+source);
    gl.attachShader(field,vertex);
    gl.linkProgram(field);
  }
  // Tree leaves share the gust tile and the renderer contains base_normal.
  drawField(false,crop.replace('m_lever','base_normal'));
  drawField(true);
  const home=arms[arm].includes('--lab-home'),shaderWarm=arms[arm].includes('--lab-shader');
  const guard=arms[arm].includes('--lab-guard');
  const bikeMap=arm==='RADAR'?{bikeMapDraws:5,bikeMapDirect:1,bikeMapReuse:27}:{bikeMapDraws:0,bikeMapDirect:33,bikeMapReuse:0};
  const lane=arm==='LANE'||home,cut=lane||arm==='CUT',parts=cut?19:8;
  const near=arm==='NEAR'||cut, warm=near||arm==='WARM';
  if(warm)drawField(false);
  if(shaderWarm){
    drawField(false,'uniform vec3 knee_l;');
    if(!guard){
      drawField(false,'uniform float finish_wet;');
      drawField(false,'uniform vec4 m_pushes[3]; uniform vec4 m_transfer[3];');
    }
  }
  elapsed=600;push({event:'paused-draw',sim:0});
  elapsed=1250;loader.progress('Opening the tea shop view',.998);
  elapsed=1550;loader.progress('Welcome to Kadavu',1);
  if(replay){
    function change(t,hidden){
      elapsed=t;
      w.document.hidden=hidden;
      for(const fn of visibility)fn();
    }
    function sample(t,dt,peak,frames,sim){
      elapsed=t;
      push({event:'window',ready:true,sim,walk:'done',dt,frames,peak,over150:Number(peak>150),
            fps:Math.round(frames*10000/dt)/10,districtBuilds:1,districtDeferred:1});
    }
    const live=byId('lab-live'), parse=s=>JSON.parse(s.split('\n').at(-1));
    elapsed=29125;
    w.document.hidden=replay==='hidden';
    loader.hide();
    if(w.document.hidden){
      sample(29500,250,220,2,1);
      change(30125,false);
      sample(30374,250,175,3,2); // Even a short window can span the boundary.
      sample(61963,31589,31589,1,3); // Same duration as below, entirely visible.
      live.onclick();
      await byId('graphics-copy').onclick();
      const r=parse(copied);
      assert.equal(r.hiddenMs,1000);
      assert.equal(r.sampleWindows,1);
      assert.deepEqual(r.excludedWindows,{hidden:1,resume:1,startup:0,maxPeakMs:220});
      assert.deepEqual(r.stalls.map(s=>s.gap),[31589]);
      console.log('PASS controls enabled while hidden and genuine long foreground stall');
      return;
    }
    sample(176470,250,42,7,139);
    change(177106,true);
    w.document.hidden=false; // The iPhone sent a draw before visibilitychange.
    sample(518590,342120,342120,1,139.117);
    change(518827,false);
    change(518929,true);
    change(550054,false);
    gl.compileShader({});
    gl.bufferData(34962,new Uint8Array(32),35044);
    sample(550181,31589,31589,1,139.15);
    assert.match(live.textContent,/— · Results/);
    sample(550458,280,227,2,139.2);
    assert.match(live.textContent,/Done ✓.*7\.1 FPS/);
    const saved=parse(store.get('kadavu.npc.last.'+spec.revision));
    assert.equal(saved.last.peak,227);
    assert.equal(saved.slowFrames,1);
    elapsed=554175;
    live.onclick();
    await byId('graphics-copy').onclick();
    const r=parse(copied);
    assert.match(copied,/FPS 7\.1 · run avg 17 · slowest 227 ms/);
    assert.equal(r.foregroundMs,152204);
    assert.equal(r.hiddenMs,372846);
    assert.deepEqual(r.excludedWindows,{hidden:1,resume:1,startup:0,maxPeakMs:342120});
    assert.equal(r.sampleWindows,2);
    assert.equal(r.slowFrames,1);
    assert.deepEqual(r.segments.done,{frames:9,ms:530,peak:227,over150:1,fps:17});
    assert.equal(r.maxSampleGapMs,0);
    assert.deepEqual(r.stalls.map(s=>s.gap),[227]);
    assert.deepEqual(r.lastSamples.map(s=>s.peak),[227]);
    assert.equal(r.peak.maxShaderMs,undefined);
    assert.equal(r.peak.bufferBytes,0);
    assert.equal(r.glTotals.compileShader,1);
    assert.equal(r.play.bufferBytes,32);
    await byId('lab-raw').onclick();
    assert.deepEqual(parse(copied).last30s.map(s=>s.peak),[227]);
    console.log('PASS NEAR iPhone visibility replay, counters, checkpoints and fresh FPS');
    return;
  }
  elapsed=2000;loader.hide();
  // A ready draw can include part of the paused handover.
  push({event:'window',ready:true,sim:0,dt:250,frames:1,fps:4,peak:250,over150:1});
  const shader=gl.createShader(gl.FRAGMENT_SHADER),program={};
  gl.shaderSource(shader,'uniform float finish_wet;');
  assert.equal(gl.compileShader(shader),4);
  gl.attachShader(program,shader);gl.linkProgram(program);
  assert.equal(gl.getProgramParameter(program),12);
  assert.equal(gl.bufferData(34962,new Uint8Array(65536),35044,12,32),12);
  const school=arm==='SCHOOL'||warm, nearby=arm!=='BASE';
  const firstWalkers={laneBuilt:1,laneActive:1,laneFull:0,laneTemplates:0,laneMs:11.7};
  const laterWalkers={laneBuilt:9,laneActive:4,laneFull:1,laneTemplates:2,laneMs:3.1};
  for(let t=0;t<=364;t++){
    if(auto&&t===362)assert.equal(byId('lab-live').dataset.finish,'false');
    if(auto&&near&&t===364){
      assert.match(byId('lab-live').textContent,/Waiting for NPC/);
      assert.equal(byId('lab-live').dataset.finish,'false');
    }
    elapsed+=250;
    if(t===350){
      gl.deleteBuffer(gl.createBuffer());
      gl.deleteFramebuffer({});
      if(!guard)gl.texImage2D(0x0de1,0,0x881a,7,60,0,0x1908,0x140b,new Uint16Array(1680));
    }
    const campusUpgrades=school&&t>=240?2:0;
    const campusLight=school?13-campusUpgrades:0;
    push({event:'window',sim:t/4,ready:true,dt:250,frames:7,fps:28,peak:t===0?165:42,over150:t===0?1:0,districtBuilds:nearby&&!(near&&t===364)?0:1,districtDeferred:nearby?1:0,
      ...(lane?(t===0?firstWalkers:laterWalkers):{}),
      ...(t===350?{mode:'bike',speed:29.1,travelView:true,mirrors:false,lastHit:'taxi',damagePanels:4,dentGrids:guard?0:1,bikeDamage:true,incident:'impact',radarDraws:46}:{}),
      viewDistance:t===350?7.45:5.05,prims:1161540,...(t>=350?bikeMap:{bikeMapDraws:0,bikeMapDirect:0,bikeMapReuse:0}),
      ...(home?{homeParts:15,homeBuilt:1,homeSync:2,homePending:0,homePartMs:28.5,homePart:'eyes'}:{}),
      districtMs:t===0&&arm==='BASE'?121:near&&t===364?220:0,districtRange:t===0&&arm==='BASE'?115:near&&t===364?49.5:undefined,
      ...(near&&t>=362?{districtParts:t===364?parts:4,districtCameraRange:t===364?47.1:undefined,far:24,districtTorsoMs:t===362?21:undefined,districtCancels:0,districtPartMs:t===362?68:20,districtPart:t===362?'eyes':'legs'}:{}),
      campus:13,campusFull:13-campusLight,campusLight,campusUpgrades,campusParts:school?13+campusUpgrades*5:0,campusPartMs:school&&t===0?12.5:0,
      districtRadius:near?50:nearby?64:116,rigBuilds:6,boardCreates:0,radarReuse:t,walk:auto?(t<362?'office':'done'):'off',pupils:16,vram:410,draws:492});
  }
  assert.ok(byId('lab-live').textContent.includes(auto?'Done ✓':'91s ✓'));
  byId('lab-live').onclick();
  assert.equal(byId('graphics-lost').hidden,false);
  await byId('graphics-copy').onclick();
  assert.ok(copied.includes('Live results'));
  assert.ok(!copied.includes('crashWindows'));
  assert.ok(copied.length<14000);
  assert.ok(copied.includes('Household builds'));
  assert.ok(copied.includes('Bicycle map · '+bikeMap.bikeMapDirect+' direct draws · '+bikeMap.bikeMapDraws+' cached draws · '+bikeMap.bikeMapReuse+' reuses'));
  assert.ok(!byId('graphics-sample').textContent.includes('Household builds'));
  assert.equal(copied.includes('School walkers ·'),lane);
  assert.equal(copied.includes('Household steps ·'),home);
  assert.ok(!byId('graphics-sample').textContent.includes('School walkers ·'));
  if(near)assert.ok(byId('graphics-sample').textContent.includes('NPC steps '+parts));
  byId('lab-close').onclick();
  assert.ok(byId('graphics-lost').hidden);
  if(!warm)drawField(false);
  // The browser can stop after a compile check and before the next Godot window.
  for(let i=0;i<10;i++){
    const last=gl.createShader(i===9?gl.FRAGMENT_SHADER:gl.VERTEX_SHADER);
    gl.shaderSource(last,'uniform float thatch;');
    gl.compileShader(last);
    assert.equal(gl.getShaderParameter(last,gl.COMPILE_STATUS),false);
  }
  const statusMessage=shaderWarm?'GPU reset '+'x'.repeat(200):undefined;
  const loss={target:byId('canvas'),statusMessage,stopImmediatePropagation(){}};
  captureLoss({target:node(),statusMessage:'unrelated canvas'});
  if(statusMessage)captureLoss(loss);
  events.webglcontextlost(loss);
  await byId('graphics-copy').onclick();
  assert.ok(copied.includes('WebGL context lost'));
  assert.ok(copied.includes('410'));
  const report=JSON.parse(copied.split('\n').at(-1));
  assert.equal(report.hiddenMs,0);
  assert.equal(report.sampleWindows,365);
  assert.deepEqual(report.excludedWindows,{hidden:0,resume:0,startup:1,maxPeakMs:250});
  assert.equal(report.peak.peak,165);
  assert.equal(report.variant,arm);
  assert.equal(report.glTotals.compileShader,11);
  assert.equal(report.sinceLastSample.calls.compileShader,10);
  assert.equal(report.recentShaders.length,9);
  assert.equal(report.recentShaders.at(-2).step,'vertex');
  const {key,...attempt}=report.recentShaders.at(-1);
  assert.match(key,/^[0-9a-f]{8}$/);
  assert.deepEqual(attempt,{ms:elapsed-178,step:'fragment',family:'bund',ok:false,checkMs:178});
  const warmLinks=shaderWarm?1:0,damageLinks=guard?0:warmLinks;
  assert.deepEqual(report.shaderLinks.startup,{vehicle:damageLinks,cycling:warmLinks,damageMarks:damageLinks,reeds:0,lilies:0});
  assert.deepEqual(report.shaderLinks.play,{vehicle:1,cycling:0,damageMarks:0,reeds:0,lilies:0});
  assert.ok(copied.includes('vehicle '+damageLinks+'/1 · cycling '+warmLinks+'/0'));
  assert.equal(report.fieldLinks.startup.riceSun,warm?1:0);
  assert.equal(report.fieldLinks.play.riceSun,warm?0:1);
  assert.ok(!copied.includes('uniform float'));
  assert.equal(report.stalls.length,1);
  for(const key of Object.keys(firstWalkers)){
    assert.equal(report.stalls[0][key],lane?firstWalkers[key]:undefined);
    assert.equal(report.checkpoints[0][key],lane?laterWalkers[key]:undefined);
    assert.equal(report.peak[key],lane?Math.max(firstWalkers[key],laterWalkers[key]):undefined);
  }
  if(lane)assert.ok(copied.includes('School walkers · 9 built · peak 4 articulated · 1 full · 2 templates · longest 11.7 ms'));
  assert.equal(report.slowFrames,1);
  assert.equal(report.segments[auto?'office':'off'].over150,1);
  const start=report.startup.find(b=>b.label==='Starting village life');
  assert.equal(start.ms,600);
  assert.equal(start.links.water,1);
  assert.equal(start.links.rice,1);
  assert.equal(start.links.riceSun,warm?1:undefined);
  assert.equal(start.maxShaderMs,110);
  assert.equal(report.startup.find(b=>b.label==='First paused draw').ms,650);
  assert.equal(report.districtEvents.length,near?3:1);
  if(near){
    assert.deepEqual(report.districtEvents.map(s=>s.districtParts),[0,4,parts]);
    assert.equal(report.districtEvents.at(-1).districtCameraRange,47.1);
    assert.equal(report.districtEvents.at(-1).districtRadius,50);
    assert.equal(report.districtEvents.at(-1).far,24);
    assert.equal(report.districtEvents[1].districtTorsoMs,21);
    assert.equal(report.peak.districtTorsoMs,21);
    assert.match(copied,/Longest NPC torso step 21 ms/);
    assert.equal(report.peak.districtPartMs,68);
    assert.equal(report.peak.districtPart,'eyes');
    assert.ok(copied.includes('NPC steps '+parts+' · longest 68 ms (eyes) · cancelled 0'));
    assert.equal(report.peak.districtMs,220);
  }
  assert.equal(report.districtEvents[0].districtDeferred,nearby?1:0);
  assert.equal(report.peak.districtBuilds,nearby&&!near?0:1);
  assert.equal(report.stalls[0].districtMs,nearby?0:121);
  assert.equal(report.peak.districtRange,near?49.5:nearby?undefined:115);
  assert.equal(report.peak.campusLight,school?13:0);
  assert.equal(report.peak.campusFull,school?2:13);
  assert.equal(report.peak.campusUpgrades,school?2:0);
  assert.equal(report.peak.campusParts,school?23:0);
  assert.equal(report.peak.campusPartMs,school?12.5:0);
  assert.equal(report.stalls[0].campusPartMs,report.peak.campusPartMs);
  assert.equal(report.checkpoints.at(-1).campusFull,report.peak.campusFull);
  if(school)assert.ok(copied.includes('11 light · 2 full · 2 upgraded'));
  assert.equal(report.stalls[0].links.vehicle,1);
  assert.equal(report.stalls[0].shaderMs,118);
  assert.equal(report.stalls[0].slowestGL,'getProgramParameter/vehicle');
  assert.equal(report.peak.maxShaderMs,110);
  assert.match(report.stalls[0].shaderKey,/^-\/[0-9a-f]{8}$/);
  if(home){
    assert.equal(report.peak.homePartMs,28.5);
    assert.equal(report.peak.homeSync,2);
    assert.equal(report.peak.homePart,'eyes');
    assert.equal(report.stalls[0].homePart,'eyes');
  }
  assert.equal(report.peak.radarReuse,364);
  assert.ok(report.lastSamples.every(sample=>sample.shaderMs===undefined));
  assert.equal(report.glTotals.bufferData,1);
  assert.equal(report.lastSamples.length,3);
  assert.equal(report.play.bufferBytes,32);
  assert.equal(report.play.latticeUploads,guard?0:1);
  assert.equal(report.play.textureBytes,guard?0:3360);
  assert.equal(report.sinceLastSample.latticeUploads,0);
  assert.equal(report.sinceLastSample.bufferBytes,0);
  assert.equal(report.checkpoints.length,20);
  assert.equal(report.checkpoints[0].boardCreates,0);
  assert.equal(report.checkpoints.at(-1).boardCreates,undefined);
  assert.equal(report.statusMessage,statusMessage?.slice(0,160));
  const {columns,rows}=report.crashWindows;
  assert.equal(rows.length,20);
  assert.equal(rows[0][columns.indexOf('sim')],345/4);
  assert.equal(rows.at(-1)[columns.indexOf('sim')],364/4);
  const snapshot=Object.fromEntries(columns.map((k,i)=>[k,rows[5][i]]));
  for(const [k,v] of Object.entries({mode:'bike',speed:29.1,viewDistance:7.45,draws:492,prims:1161540,...bikeMap,deleteFramebuffer:1,travelView:true,mirrors:false,lastHit:'taxi',damagePanels:4,
      dentGrids:guard?0:1,bikeDamage:true,incident:'impact',latticeUploads:guard?0:1,texImage2D:guard?0:1,radarDraws:46,radarReuse:350,createBuffer:1,deleteBuffer:1,linkProgram:0})){
    assert.equal(snapshot[k],v);
  }
  assert.ok(JSON.stringify(report.crashWindows).length<3000);
  assert.ok(copied.length<17300);
  await byId('lab-raw').onclick();
  assert.equal(JSON.parse(copied.split('\n').at(-1)).checkpoints.at(-1).boardCreates,0);
  assert.equal(JSON.parse(copied.split('\n').at(-1)).statusMessage,report.statusMessage);
  assert.equal(JSON.parse(copied.split('\n').at(-1)).last30s.length,121);
  assert.equal(report.controlsMs,2000);
  assert.ok(byId('lab-live').hidden);
  assert.equal(store.get('kadavu.pendingStart'),'previous normal play');
  assert.equal(store.get('kadavu.graphicsRetry'),'1');
  assert.equal(store.get('kadavu.graphics.v1.iphone'),'existing');
  byId('graphics-retry').onclick();assert.equal(clickReload,1);
  console.log('PASS',arm,auto?'auto':'manual','PCK, flags, isolated save, 90s report, interruption, storage',denyStorage?'blocked':'available');
}
(async()=>{
  await run('desktop',true);
  for(const test of ['switches','hidden'])await run('NEAR',true,false,false,'NEAR',test);
  for(const k of Object.keys(arms))await run(k,true,k==='NPC');
  await run('SHADER',false,false,false,null);
  await run('GUARD',false);
  await run('RADAR',false);
  await run('HOME',false);
  await run('LANE',false);
  await run('CUT',false);
  await run('NEAR',false);
  await run('WARM',false);
  await run('NPC',false);
  await run('BASE',false,false,true);
})().catch(e=>{console.error(e);process.exitCode=1});
