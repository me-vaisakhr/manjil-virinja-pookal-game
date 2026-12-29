// This script is embedded on the test URL only. One test per fresh document.
window.KadavuLab=(()=>{
  'use strict';
  const id=k=>document.getElementById(k), spec=JSON.parse(id('lab-build').textContent);
  const opts=new URL(location.href).searchParams, phone=window.KadavuGraphics.iphone;
  const previousKey='kadavu.npc.last.'+spec.revision;
  const base=['--lab-paint','--lab-bikes','--lab-animation','--lab-world',
    '--lab-close','--lab-roster','--lab-slate','--lab-buffers'];
  const flags={BASE:[],NPC:['--lab-district'],SCHOOL:['--lab-district','--lab-school'],
    WARM:['--lab-district','--lab-school','--lab-field-sun'],
    NEAR:['--lab-district','--lab-school','--lab-field-sun','--lab-near'],
    CUT:['--lab-district','--lab-school','--lab-field-sun','--lab-near','--lab-cut']};
  flags.LANE=[...flags.CUT,'--lab-lane'];
  flags.HOME=[...flags.LANE,'--lab-home'];
  flags.SHADER=[...flags.HOME,'--lab-shader'];
  flags.GUARD=[...flags.SHADER,'--lab-guard'];
  flags.RADAR=[...flags.SHADER,'--lab-radar'];
  const labels={BASE:'Phase 3 All',NPC:'NPC test',SCHOOL:'school test',WARM:'field test',NEAR:'district test',CUT:'clothing test',LANE:'school walkers test',HOME:'household steps test',SHADER:'shader test',GUARD:'guard test',RADAR:'radar test'};
  const descriptions={
    BASE:'Use the original Phase 3 All settings on the same route.',
    NPC:'Load district villagers closer to you. Keep the original school models.',
    SCHOOL:'Walk past the school with lighter models for distant pupils and staff.',
    WARM:'Load field shaders before the walk. Keep the lighter school models and nearby villagers.',
    NEAR:'Build each nearby villager in eight steps. After the walk, wait at the fields for the first villager.',
    CUT:'Build clothing in smaller steps. After the walk, wait at the fields for the first villager.',
    LANE:id('lab-description').textContent,
    HOME:'Build adult household clothing across draws. Walk the same route, then explore the western homes.',
    SHADER:'Prepare vehicle and cycling shaders during loading. Compare the same route with Homes.',
    GUARD:'Use the shader warm-up but hide dents and scuffs. Collisions still affect the vehicle.',
    RADAR:'Use the shader warm-up and reuse the minimap while riding a bike.'
  };
  const initial=(opts.get('variant')||'').toUpperCase();
  let arm=Object.hasOwn(flags,initial)?initial:'SHADER';
  const staged=()=>flags[arm].includes('--lab-near');
  const transfers=window.KadavuTransfers;
  const auto=id('lab-auto');
  auto.checked=opts.get('walk')!=='0';
  const live=document.createElement('button');
  live.id='lab-live';
  live.type='button';
  live.hidden=true;
  live.setAttribute('aria-label','View performance report and copy results');
  document.body.appendChild(live);
  let started=false, halted=false, playable=false, origin=0, readyAt, stoppedAt, visibleAt, visibleMs=0, atStage='', last, frame, sampled=0;
  let lastStore=-Infinity, lastUI=-Infinity, elapsedDraws=0, numFrames=0, highGap=0;
  let seenTime=-Infinity, runningRoute=false, count=0;
  const excludedWindows={hidden:0,resume:0,startup:0,maxPeakMs:0};
  const log=[], events=[], peak={}, observed=[], checkpoints=[];
  const milestones=[3.5,8,15,19,27.9,29.1,35,37,38.5,39,44,46,60,65.4,69.3,71,74,77.8,80,90];
  let loaded=null, lastPaint=0, lastBody=0;
  const now=(at=stoppedAt??performance.now())=>Math.round(at-origin);
  const shaders=shaderMeter(now,()=>playable), stalls=[];
  const foreground=(t=now())=>visibleMs+(visibleAt==null?0:t-now(visibleAt));
  const number=(v,suffix='')=>Number.isFinite(v)?v+suffix:'—';
  function getLast(){try{return sessionStorage.getItem(previousKey);}catch{return null;}}
  function persist(value){try{sessionStorage.setItem(previousKey,value);}catch{}}
  async function copy(button,field,text){
    try{await navigator.clipboard.writeText(text);button.textContent='Copied ✓';}
    catch{field.hidden=false;field.value=text;field.focus();field.select();button.textContent='Select & copy';}
  }
  const select=()=>{
    for(const el of id('lab-options').querySelectorAll('button')){
      el.setAttribute('aria-pressed',String(el.dataset.arm===arm));
      el.onclick=()=>{arm=el.dataset.arm;select();};
    }
    id('play-now').textContent='Start '+labels[arm]+'  →';
    id('lab-description').textContent=descriptions[arm];
    id('entry-progress').textContent=auto.checked
      ?(staged()?'Wait at the fields until Done ✓, then tap Results.':'Wait through each stop. Tap Results after Done ✓.')
      :'Explore freely for 90 seconds, then tap Results.';
  };
  auto.onchange=select;
  // The gallery initializes later in this document.
  queueMicrotask(()=>{
    if(!phone){
      id('lab-controls').hidden=true;
      id('lab-description').textContent='Open this field test in Chrome or Safari on your iPhone, then turn it sideways.';
      id('lab-return').hidden=false;
      return;
    }
    select();
    id('play-now').disabled=false;
    const previous=getLast();
    if(previous){
      const button=id('lab-previous');
      button.hidden=false;
      button.onclick=()=>copy(button,id('lab-old'),previous);
    }
  });
  // The existing canvas handler stops propagation. Capture the message
  // first, including after a retry replaces the initial canvas.
  let statusMessage;
  document.addEventListener('webglcontextlost',event=>{
    if(event.target===id('canvas')&&typeof event.statusMessage==='string'){
      statusMessage=event.statusMessage.slice(0,160).trim()||undefined;
    }
  },true);
  const seconds=()=>Math.floor(foreground()/1000);
  // Preserve the startup trace independently of the rolling gameplay log.
  // Mark the first paused draw separately from waiting for the next frame.
  const boot=[], segments={}, districtEvents=[];
  let lastDistrict=0,lastDeferred=0,lastParts=0,lastCancels=0;
  let bucket, previousTick, slowFrames=0;
  const heapMiB=()=>Math.round((KadavuGraphics.engine?.rtenv?.HEAPU8?.byteLength||0)/1048576);
  function accountShaders(row){
    if(!bucket||row.shaderMs==null)return;
    bucket.shaderMs+=row.shaderMs;
    if(row.maxShaderMs>(bucket.maxShaderMs||0)){
      bucket.maxShaderMs=row.maxShaderMs;
      bucket.slowestGL=row.slowestGL;
      bucket.shaderKey=row.shaderKey;
      bucket.shaderDefines=row.shaderDefines;
    }
    for(const [family,n] of Object.entries(row.links||{})){
      bucket.links??={};
      bucket.links[family]=(bucket.links[family]||0)+n;
    }
  }
  function bootTick(){
    if(playable||halted)return;
    const t=now();
    if(bucket&&!document.hidden){
      bucket.frames++;
      bucket.rafGap=Math.max(bucket.rafGap,t-previousTick);
    }
    previousTick=t;
    requestAnimationFrame(bootTick);
  }
  function splitBoot(label){
    const t=now(), calls=transfers.total().calls;
    if(bucket){
      accountShaders(shaders.flush());
      bucket.ms=t-bucket.start;
      bucket.rafGap=Math.max(bucket.rafGap,t-previousTick);
      bucket.createBuffers=(calls.createBuffer||0)-bucket.createBuffers;
      bucket.deleteBuffers=(calls.deleteBuffer||0)-bucket.deleteBuffers;
      bucket.heapEnd=heapMiB();
      bucket.shaderMs=Math.round(bucket.shaderMs*10)/10;
      boot.push(bucket);
    }
    previousTick=t;
    bucket={label,start:t,frames:0,rafGap:0,shaderMs:0,heapStart:heapMiB(),
            createBuffers:calls.createBuffer||0,deleteBuffers:calls.deleteBuffer||0};
  }
  function startup(full){
    if(full)return boot;
    return boot.filter(b=>b.label==='Starting village life'||b.label==='First paused draw'||
      b.label==='Opening the tea shop view'||b.ms>3000||b.maxShaderMs>150);
  }
  function stage(label){
    if(!started||halted||!label||label===atStage)return;
    atStage=label;
    if(!playable)splitBoot(label);
    events.push([now(),label]);
    if(events.length>96)events.splice(1,1);
    if(!playable)persist('Kadavu '+spec.revision+' · '+arm+' · last startup stage\n'+JSON.stringify(events));
  }
  function start(){
    if(!phone||started||halted||!KadavuGraphics.args.includes('--iphone-start'))return false;
    started=true;
    origin=performance.now();
    requestAnimationFrame(bootTick);
    runningRoute=auto.checked;
    KadavuGraphics.args.push('--lab-trace','--lab-campus','--lab-pupils',...base,...flags[arm]);
    if(runningRoute)KadavuGraphics.args.push('--lab-walk');
    return true;
  }
  async function append(pack){
    // No second full game buffer. Append the changed scripts and the new
    // directory in place, then point the Godot header at the new directory.
    const bytes=Uint8Array.from(atob(spec.tail),ch=>ch.charCodeAt(0));
    const reader=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip')).getReader();
    let cursor=spec.oldSize;
    const view=new DataView(pack.buffer);
    if(pack.length!==spec.size||view.getUint32(0)!==0x47445043||view.getUint32(4,true)!==4)throw Error('Unexpected base pack');
    while(true){
      const {done,value}=await reader.read();
      if(done)break;
      pack.set(value,cursor);
      cursor+=value.length;
    }
    if(cursor!==spec.size||view.getUint32(36,true)!==0)throw Error('Incomplete test pack');
    view.setUint32(32,spec.directory,true);
    stage('Test pack ready');
  }
  function observe(canvas){
    // Count uploads on the existing context only. Never call getError,
    // finish, readPixels or request any additional GL state.
    const gl=canvas.getContext('webgl2');
    if(!gl)return;
    observed.push(...transfers.observe(gl));
    shaders.observe(gl);
  }
  function resetInterval(at){
    visibleMs=foreground(now(at));
    visibleAt=document.hidden?null:at;
    // Keep lifetime GL totals, but never charge pending work to a later draw.
    transfers.flush();
    shaders.flush();
    seenTime=lastUI=lastStore=-Infinity;
    frame=undefined;
    sampled=0;
    display();
  }
  function ready(){
    if(halted||playable)return;
    if(atStage!=='Controls enabled')splitBoot('Controls enabled');
    playable=true;
    const at=performance.now();
    readyAt=now(at);
    loaded=transfers.total();
    live.hidden=false;
    resetInterval(at);
  }
  document.addEventListener('visibilitychange',()=>{
    if(!started||halted)return;
    const at=performance.now();
    if(playable)resetInterval(at);
    events.push([now(at),document.hidden?'Hidden':'Foreground']);
    if(events.length>96)events.splice(1,1);
  });
  function display(){
    // The walk stops at the same place in every variant. The staged test also
    // observes the first scheduled arrival while the player stands still.
    const waiting=staged()&&runningRoute&&frame?.walk==='done'&&!frame.districtBuilds;
    const s=seconds(), complete=s>=90&&(!runningRoute||frame?.walk==='done')&&!waiting;
    const encounter=waiting?(frame.sim>=170?'No NPC':'Waiting for NPC'):(complete?'Done ✓':'Finishing');
    const status=s+'s'+(complete&&!runningRoute?' ✓':'');
    live.dataset.finish=String(complete);
    const waitUntil={waiting:8,traffic:36.58,office:58,bend:73,fields:77}[frame?.walk];
    const remaining=waitUntil?Math.ceil(waitUntil-frame.sim):0;
    const phase=remaining>0?'Resumes in '+remaining+'s':({traffic:'Waiting',school:'School',office:'Office',north:'North',bend:'Bend',
      west:'West',fields:'Fields',turn:'Turn',done:encounter,cancelled:'Stopped'})[frame?.walk]||'';
    live.textContent=(phase||arm)+' · '+status+' · '+number(frame?.fps,' FPS')+' · Results';
  }
  function walkers({laneBuilt,laneActive,laneFull,laneTemplates,laneMs}){
    return flags[arm].includes('--lab-lane')?{laneBuilt,laneActive,laneFull,laneTemplates,laneMs}:{};
  }
  function home({homeParts,homeBuilt,homeSync,homePending,homePartMs,homePart}){
    return flags[arm].includes('--lab-home')?{homeParts,homeBuilt,homeSync,homePending,homePartMs,homePart}:{};
  }
  function checkpoint(row){
    const {districtBuilds,districtDeferred,districtId,districtRange,districtMs}=row;
    const {districtParts=0,districtCancels=0,districtPartMs,districtPart}=row;
    const work=staged()?{districtParts,districtCancels,districtPartMs,districtPart,
      districtTorsoMs:row.districtTorsoMs,districtCameraRange:row.districtCameraRange,
      districtRadius:row.districtRadius,far:row.far}:{};
    const {campusLight,campusFull,campusUpgrades,campusParts,campusPartMs}=row;
    if(districtBuilds!==lastDistrict||districtDeferred!==lastDeferred||districtParts!==lastParts||districtCancels!==lastCancels){
      // The first encounter is the important one. Keep it even on long runs.
      if(districtEvents.length===12)districtEvents.splice(1,1);
      const {sim,x,z,walk,peak:gap}=row;
      districtEvents.push({sim,x,z,walk,gap,districtBuilds,districtDeferred,districtId,districtRange,districtMs,...work});
      lastDistrict=districtBuilds;
      lastDeferred=districtDeferred;
      lastParts=districtParts;
      lastCancels=districtCancels;
    }
    elapsedDraws+=row.dt;
    numFrames+=row.frames;
    slowFrames+=row.over150||0;
    const section=segments[row.walk]??={frames:0,ms:0,peak:0,over150:0};
    section.frames+=row.frames;
    section.ms+=row.dt;
    section.peak=Math.max(section.peak,row.peak);
    section.over150+=row.over150||0;
    section.fps=Math.round(10000*section.frames/section.ms)/10;
    if(row.peak>=100){
      const {ms,sim,peak:gap,x,z,walk,campus,rigBuilds,schoolMs,householdsMs,boards,boardCreates,
             shaderMs,slowestGL,maxShaderMs,shaderKey,shaderDefines,links,vehicle,buffers,wasmCapacityMiB}=row;
      stalls.push({ms,sim,gap,x,z,walk,districtBuilds,districtDeferred,districtId,districtRange,districtMs,...work,
                   campusLight,campusFull,campusUpgrades,campusParts,campusPartMs,
                   campus,rigBuilds,schoolMs,householdsMs,...walkers(row),...home(row),boards,boardCreates,
                   shaderMs,slowestGL,maxShaderMs,shaderKey,shaderDefines,links,vehicle,buffers,wasmCapacityMiB});
      stalls.sort((a,b)=>b.gap-a.gap);
      stalls.length=Math.min(stalls.length,9);
    }
    if(row.sim>=milestones[checkpoints.length]){
      const {sim,ms,frames,fps,peak:gap,draws,prims,buffers,rigBuilds,pupils,campus,boardCreates,radarReuse,x,z}=row;
      checkpoints.push({sim,ms,frames,fps,gap,draws,prims,buffers,rigBuilds,pupils,campus,boardCreates,radarReuse,x,z,districtBuilds,districtDeferred,
                        ...walkers(row),...(campus?{campusFull,campusUpgrades}:{})});
    }
    if(row.paintChanges!==lastPaint||row.rigBuilds!==lastBody){
      if(events.length>=96)events.splice(1,1);
      events.push([row.ms,'scene',row.sim,row.vehicle,row.repaints,row.rigBuilds,row.panels]);
      lastPaint=row.paintChanges;
      lastBody=row.rigBuilds;
    }
  }
  function includeSample(row,at){
    // On iOS a draw can arrive before the foreground notification, or
    // after it with a Godot window that started before the app returned.
    const hidden=document.hidden||visibleAt==null;
    if(row.event!=='window')return !hidden;
    if(!hidden&&row.ready&&row.dt<=at-visibleAt)return true;
    const reason=hidden?'hidden':now(visibleAt)===readyAt?'startup':'resume';
    excludedWindows[reason]++;
    excludedWindows.maxPeakMs=Math.max(excludedWindows.maxPeakMs,row.peak);
    seenTime=-Infinity;
    return false;
  }
  function sample(json){
    if(halted||(!playable&&document.hidden))return;
    try{
      const row=JSON.parse(json);
      const at=performance.now(), t=now(at);
      row.ms=t;
      const {calls,...sizes}=transfers.flush();
      row.gl=calls;
      Object.assign(row,sizes,shaders.flush());
      if(playable&&!includeSample(row,at))return;
      if(!playable){
        accountShaders(row);
        if(row.event==='paused-draw')splitBoot('First paused draw');
      }
      const heap=KadavuGraphics.engine?.rtenv?.HEAPU8?.byteLength;
      if(heap)row.wasmCapacityMiB=Math.round(heap/1048576);
      if(playable&&Number.isFinite(seenTime))highGap=Math.max(highGap,t-seenTime);
      seenTime=t;
      last=row;
      log.push(row);
      while(log.length>160 || log[0].ms<t-30000)log.shift();
      if(row.event!=='window')events.push([t,row.event,row.sim]);
      if(events.length>96)events.splice(1,1);
      if(!playable)return;
      if(row.event==='window'){
        if(row.walk!==frame?.walk)events.push([t,'route '+row.walk,row.sim]);
        frame=row;sampled=t;count++;
        checkpoint(row);
        if(row.districtPartMs>(peak.districtPartMs||0))peak.districtPart=row.districtPart;
        if(row.homePartMs>(peak.homePartMs||0))peak.homePart=row.homePart;
        for(const k of ['physics','process','schoolMs','householdsMs','peak','buffers','textures','vram','nodes','draws','prims','campus','pupils','wasmCapacityMiB','bufferBytes','textureBytes','reservedBytes','panels','staged','bikes','swaps','culled','deferred','stock','rigBuilds','boards','boardCreates','boardViews','radarDraws','radarReuse','maxShaderMs','districtBuilds','districtDeferred','districtMs','districtRange','districtActive','districtParts','districtCancels','districtPartMs','districtTorsoMs',
                        'campusLight','campusFull','campusUpgrades','campusParts','campusPartMs',
                        'laneBuilt','laneActive','laneFull','laneTemplates','laneMs','homeParts','homeBuilt','homeSync','homePending','homePartMs']){
          if(Number.isFinite(row[k]))peak[k]=Math.max(peak[k]||0,row[k]);
        }
      }
      if(t-lastUI>=480){lastUI=t;display();}
      if(t-lastStore>=2000){
        lastStore=t;
        // Keep only a compact checkpoint for hard tab exits.
        persist(summary('Last checkpoint')+'\n'+JSON.stringify({...timing(),peak,last,slowFrames,segments,districtEvents,startup:startup(false),stalls,checkpoints,shaderLinks:shaders.shaderLinks,transfers:transfers.total()}));
      }
    }catch{ /* A diagnostic must never interrupt play. */ }
  }
  // Keep the action buttons within the short landscape viewport. Both
  // clipboard options still include the complete text summary.
  function summary(reason,screen=false){
    const links=key=>shaders.shaderLinks.startup[key]+'/'+shaders.shaderLinks.play[key];
    const handover=boot.filter(b=>['Starting village life','First paused draw'].includes(b.label)).reduce((n,b)=>n+b.ms,0);
    return ['Kadavu NPC test · '+arm+' · '+(runningRoute?'auto walk':'manual')+' · '+spec.revision,
      reason+' · '+seconds()+'s foreground · controls '+number(readyAt,' ms'),
      'FPS '+number(frame?.fps)+' · run avg '+number(elapsedDraws?Math.round(numFrames*10000/elapsedDraws)/10:null)+' · slowest '+number(peak.peak,' ms'),
      'Peak MiB · graphics '+number(peak.vram)+' · buffers '+number(peak.buffers)+' · textures '+number(peak.textures),
      'School · '+number(frame?.campusLight)+' light · '+number(frame?.campusFull)+' full · '+number(frame?.campusUpgrades)+' upgraded · route '+(last?.walk||'—'),
      !screen&&'School steps '+number(peak.campusParts)+' · longest '+number(peak.campusPartMs,' ms')+' · light walkers '+number(last?.pupils),
      !screen&&'Household builds '+number(peak.rigBuilds)+' · boards created '+number(peak.boardCreates)+' · map reuses '+number(peak.radarReuse),
      !screen&&frame&&(frame.bikeMapDraws||frame.bikeMapDirect||frame.bikeMapReuse)
        ?'Bicycle map · '+frame.bikeMapDirect+' direct draws · '+frame.bikeMapDraws+' cached draws · '+frame.bikeMapReuse+' reuses':'',
      !screen&&flags[arm].includes('--lab-lane')&&'School walkers · '+number(peak.laneBuilt)+' built · peak '+number(peak.laneActive)+' articulated · '+number(peak.laneFull)+' full · '+number(peak.laneTemplates)+' templates · longest '+number(peak.laneMs,' ms'),
      !screen&&flags[arm].includes('--lab-home')&&'Household steps · '+number(peak.homeBuilt)+' staged templates · '+number(peak.homeSync)+' synchronous misses · '+number(peak.homeParts)+' steps · longest '+number(peak.homePartMs,' ms')+(peak.homePart?' ('+peak.homePart+')':''),
      'District NPCs · '+number(peak.districtBuilds)+' built · '+number(peak.districtDeferred)+' deferred · radius '+number(frame?.districtRadius,' m'),
      ...(staged()?['NPC steps '+number(peak.districtParts)+' · longest '+number(peak.districtPartMs,' ms')+
        (peak.districtPart?' ('+peak.districtPart+')':'')+' · cancelled '+number(peak.districtCancels)]:[]),
      !screen&&staged()&&'Longest NPC torso step '+number(peak.districtTorsoMs,' ms'),
      'Longest NPC build '+number(peak.districtMs,' ms')+(staged()?' total':'')+' · frames over 150 ms '+slowFrames,
      'Paused handover '+number(handover,' ms')+' · longest shader call in play '+number(peak.maxShaderMs||0,' ms'),
      'Links (load/play) · vehicle '+links('vehicle')+' · cycling '+links('cycling')+' · damage '+links('damageMarks'),
      'Sunlit rice links · '+shaders.fieldLinks.startup.riceSun+' load · '+shaders.fieldLinks.play.riceSun+' play',
      !screen&&'Game '+number(last?.sim,'s')+' · last draw sample '+number(sampled?now()-sampled:null,' ms ago')].filter(Boolean).join('\n');
  }
  function timing(){
    const ms=now(),foregroundMs=foreground(ms);
    return {ms,foregroundMs,controlsMs:readyAt,hiddenMs:playable?Math.max(0,ms-readyAt-foregroundMs):0,excludedWindows};
  }
  // Reuse the existing log. Only compress a short history when the game
  // stops. A slow final frame can delay the loss notification by seconds.
  function crashWindows(){
    const windows=log.filter(row=>row.event==='window'&&row.ms>=readyAt&&row.ms>sampled-5000&&row.ms<=sampled).slice(-20);
    // Skip unavailable counters instead of repeating nulls for every sample.
    // Preserve measured zeros, including the absence of damage or reuse.
    const fields=['ms','sim','x','z','peak','mode','speed','viewDistance','draws','prims','travelView','mirrors','lastHit','damagePanels','dentGrids','bikeDamage','incident',
      'bikeMapDraws','bikeMapDirect','bikeMapReuse',
      'radarDraws','radarReuse','buffers','vram','wasmCapacityMiB','bufferBytes','textureBytes','reservedBytes','latticeUploads','shaderMs']
      .filter(key=>windows.some(row=>row[key]!=null));
    const calls=['createBuffer','deleteBuffer','createVertexArray','deleteVertexArray','createTexture','deleteTexture',
      'bufferData','texImage2D','linkProgram','deleteFramebuffer'].filter(key=>observed.includes(key));
    return {columns:[...fields,...calls],rows:windows.map(row=>[
      ...fields.map(key=>row[key]),...calls.map(key=>row.gl[key]||0)
    ])};
  }
  function compactCheckpoints(){
    // Keep constant board and district counts in the first checkpoint.
    // The complete report still has every field at every stop.
    const repeated=['boardCreates','districtBuilds','districtDeferred']
      .filter(key=>checkpoints.every(row=>row[key]===checkpoints[0][key]));
    return checkpoints.map((row,i)=>{
      if(!i||!repeated.length)return row;
      const copy={...row};
      for(const key of repeated)delete copy[key];
      return copy;
    });
  }
  function report(reason,full=false){
    const c=id('canvas');
    const total=transfers.total();
    const play={};
    if(loaded)for(const k of ['bufferBytes','textureBytes','reservedBytes','latticeUploads','unknown'])play[k]=total[k]-loaded[k];
    return summary(reason)+'\n'+(window.KadavuLoading?.report?.()||'')+'\n'+
      JSON.stringify({base:spec.base,baseline:spec.baseline,lab:spec.revision,variant:arm,autoWalk:runningRoute,reason,statusMessage,
        ...timing(),canvas:[c.width,c.height],sampleWindows:count,
        peak,slowFrames,segments,districtEvents,startup:startup(full),stalls,events:full?events:events.filter(e=>e.length>2).slice(-8),
        checkpoints:full?checkpoints:compactCheckpoints(),
        ...(full?{observed,loaded}:{}),glTotals:total.calls,transfers:{...total,calls:undefined},
        play,fieldLinks:shaders.fieldLinks,shaderLinks:shaders.shaderLinks,recentShaders:shaders.recent,sinceLastSample:transfers.pending(),maxSampleGapMs:highGap,
        ...(!full&&halted&&frame?{crashWindows:crashWindows()}:{}),
        ...(full?{last30s:log}:{lastSamples:log.slice(-3)})});
  }
  function fullLog(reason){
    const btn=id('lab-raw'), data=report(reason,true);
    btn.hidden=false;
    btn.textContent='Full log';
    btn.onclick=()=>copy(btn,id('graphics-details'),data);
  }
  live.onclick=()=>{
    if(!playable||halted)return;
    const panel=id('graphics-lost');
    const msg=report('Live results');
    fullLog('Live results');
    const awaiting=staged()&&runningRoute&&frame?.walk==='done'&&!frame.districtBuilds;
    panel.querySelector('small').textContent=awaiting
      ?(frame.sim<170?'Waiting at the fields for a district NPC.':'No district NPC arrived. Copy details for this run.')
      :'Test '+arm+' · '+(runningRoute?'Walk · '+(last?.walk||'waiting'):'Manual play');
    id('graphics-title').textContent='Test results';
    panel.querySelector('p').textContent='Snapshot taken. The game continues behind this report.';
    id('graphics-sample').textContent=summary('Running',true);
    id('graphics-details').hidden=true;
    panel.hidden=false;
    id('graphics-copy').hidden=false;
    id('graphics-copy').textContent='Copy details';
    id('graphics-copy').onclick=()=>copy(id('graphics-copy'),id('graphics-details'),msg);
    id('graphics-retry').textContent='New test';
    id('graphics-retry').onclick=()=>{persist(msg);location.reload();};
    const close=id('lab-close');
    close.hidden=false;
    close.onclick=()=>{panel.hidden=true;id('canvas').focus();};
    window.dispatchEvent(new Event('kadavu-reset'));
    persist(msg);
  };
  function interrupt(reason){
    halted=true;
    stoppedAt=performance.now();
    live.hidden=true;
    const panel=id('graphics-lost');
    const msg=report(reason);
    fullLog(reason);
    persist(msg);
    id('lab-close').hidden=true;
    id('graphics-title').textContent='Test '+arm+' interrupted';
    panel.querySelector('p').textContent='Copy the details before starting a new test.';
    id('graphics-sample').textContent=summary(reason,true);
    id('graphics-retry').textContent='New test';
    id('graphics-retry').onclick=()=>location.reload();
    id('graphics-copy').textContent='Copy details';
    id('graphics-copy').hidden=false;
    id('graphics-copy').onclick=()=>copy(id('graphics-copy'),id('graphics-details'),msg);
    id('graphics-details').hidden=true;
  }
  function failed(){if(!halted)persist(report('Startup error'));halted=true;}
  return {start,stage,sample,ready,observe,interrupt,failed,append,size:spec.size};
})();
