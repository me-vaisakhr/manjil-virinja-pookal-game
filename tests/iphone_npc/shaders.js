// Time calls made by the engine. Never poll for completion, retain source
// strings, or keep a WebGL object alive just to label a later stall.
function shaderMeter(now,inPlay){
  const shaders=new WeakMap(), programs=new WeakMap();
  // Keep the last few attempts even when the browser interrupts a draw
  // before Godot sends its next sample. Read only the engine's own checks.
  const attempts=new WeakMap(), recent=[], stages=new WeakMap();
  const fingerprints=new WeakMap(), attachments=new WeakMap();
  // Store compact fingerprints even for known shader families. No
  // extra GL queries, shader retention or source strings in reports.
  function fingerprint(source){
    let hash=2166136261;
    for(let i=0;i<source.length;i++)hash=Math.imul(hash^source.charCodeAt(i),16777619);
    const defines=(source.match(/^#define (?:USE_|MODE_|ENABLE_|DISABLE_)[A-Z0-9_]+/gm)||[])
      .map(s=>s.slice(8)).filter(s=>/INSTANC|SKIN|SHADOW|LIGHT|FOG|ALPHA|NORMAL|TANGENT|SKELET|BLEND|PARTICLE/.test(s)).slice(0,10);
    return {key:(hash>>>0).toString(16).padStart(8,'0'),defines};
  }
  function signature(obj){
    const attached=attachments.get(obj);
    if(!attached)return fingerprints.get(obj);
    return {key:[attached.vertex?.key||'-',attached.fragment?.key||'-'].join('/'),
      defines:[...new Set([...(attached.vertex?.defines||[]),...(attached.fragment?.defines||[])])].slice(0,12)};
  }
  function record(obj,step,family){
    const item={ms:now(),step,family};
    const fp=signature(obj);
    if(fp){
      item.key=fp.key;
      if(fp.defines.length)item.defines=fp.defines;
    }
    attempts.set(obj,item);
    recent.push(item);
    if(recent.length>9)recent.shift();
  }
  const fieldLinks={startup:{riceSun:0,bund:0},play:{riceSun:0,bund:0}};
  const counters=()=>({vehicle:0,cycling:0,damageMarks:0,reeds:0,lilies:0});
  const shaderLinks={startup:counters(),play:counters()};
  let elapsed=0, longest=0, slowest='', links={}, slowFingerprint;
  const families=[
    [/finish_wet|rubber_wear/,'vehicle'],[/river_run/,'water'],[/swell_a/,'lilies'],
    [/roof_flow/,'roof'],[/road_film/,'road'],[/knee_l/,'cycling'],
    [/phase_fade/,'navigation'],[/thatch/,'bund'],[/day_light/,'puddle'],[/gravel|quartz/,'riverbed'],[/silt/,'reeds']
  ];
  function observe(gl){
    for(const name of ['createShader','shaderSource','attachShader','compileShader','linkProgram',
                       'getProgramParameter','getShaderParameter','getUniformLocation','getAttribLocation']){
      const call=gl[name];
      if(typeof call!=='function')continue;
      try{
        gl[name]=function(...args){
          const obj=args[0], start=performance.now();
          const result=Reflect.apply(call,this,args);
          const dt=performance.now()-start;
          if(name==='createShader'){
            if(result)stages.set(result,obj===gl.VERTEX_SHADER?'vertex':'fragment');
            return result;
          }
          if(!obj)return result;
          elapsed+=dt;
          if(name==='shaderSource'){
            const source=args[1];
            let family=families.find(([re])=>re.test(source))?.[1]||'other';
            // Body paint also uses pushes, and cloth animation uses transfer.
            if((source.includes('pushes')&&source.includes('transfer'))||
               (source.includes('random_cell')&&source.includes('scrape')))family='damageMarks';
            else if(/\b(?:m_)?gust_tile\b/.test(source)&&/\b(?:m_)?(?:lever|base_n)\b/.test(source)){
              // The lit tea shop and the distant field use different programs.
              family=/#define USE_INSTANCING\b/.test(source)?'rice':'grass';
              if(family==='rice' && /#define BASE_PASS\b/.test(source) &&
                 /#define DISABLE_LIGHT_OMNI\b/.test(source) && /#define USE_SUN_SCATTER\b/.test(source))family='riceSun';
            }
            shaders.set(obj,family);
            fingerprints.set(obj,fingerprint(source));
          }else if(name==='attachShader'){
            const family=shaders.get(args[1]);
            if(family && family!=='other')programs.set(obj,family);
            const fp=fingerprints.get(args[1]), stage=stages.get(args[1]);
            if(fp&&stage){
              const pair=attachments.get(obj)||{};
              pair[stage]=fp;attachments.set(obj,pair);
            }
          }
          const label=programs.get(obj)||shaders.get(obj)||'other';
          if(name==='compileShader')record(obj,stages.get(obj)||'compile',label);
          if(name==='linkProgram'){
            record(obj,'link',label);
            const phase=inPlay()?'play':'startup';
            if(label==='riceSun'||label==='bund')fieldLinks[phase][label]++;
            else if(Object.hasOwn(shaderLinks[phase],label))shaderLinks[phase][label]++;
            links[label]=(links[label]||0)+1;
          }
          if((name==='getShaderParameter' && args[1]===gl.COMPILE_STATUS)||
             (name==='getProgramParameter' && args[1]===gl.LINK_STATUS)){
            const item=attempts.get(obj);
            if(item){
              item.ok=result;
              item.checkMs=Math.round(dt*10)/10;
            }
          }
          if(dt>longest){longest=dt;slowest=name+'/'+label;slowFingerprint=attempts.get(obj)||signature(obj);}
          return result;
        };
      }catch{ /* Some browsers expose read-only methods. */ }
    }
  }
  function flush(){
    const row={};
    if(elapsed||Object.keys(links).length){
      row.shaderMs=Math.round(elapsed*10)/10;
      row.slowestGL=slowest;
      row.maxShaderMs=Math.round(longest*10)/10;
      row.links=links;
      if(slowFingerprint){row.shaderKey=slowFingerprint.key;row.shaderDefines=slowFingerprint.defines;}
    }
    elapsed=longest=0;slowest='';links={};slowFingerprint=undefined;
    return row;
  }
  return {observe,flush,recent,fieldLinks,shaderLinks};
}
