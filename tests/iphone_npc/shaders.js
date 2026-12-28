// Time calls made by the engine. Never poll for completion, retain source
// strings, or keep a WebGL object alive just to label a later stall.
function shaderMeter(now,inPlay){
  const shaders=new WeakMap(), programs=new WeakMap();
  // Keep the last few attempts even when the browser interrupts a draw
  // before Godot sends its next sample. Read only the engine's own checks.
  const attempts=new WeakMap(), recent=[], stages=new WeakMap();
  function record(obj,step,family){
    const item={ms:now(),step,family};
    attempts.set(obj,item);
    recent.push(item);
    if(recent.length>9)recent.shift();
  }
  const fieldLinks={startup:{riceSun:0,bund:0},play:{riceSun:0,bund:0}};
  let elapsed=0, longest=0, slowest='', links={};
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
            if(/\b(?:m_)?gust_tile\b/.test(source)&&/\b(?:m_)?(?:lever|base_n)\b/.test(source)){
              // The lit tea shop and the distant field use different programs.
              family=/#define USE_INSTANCING\b/.test(source)?'rice':'grass';
              if(family==='rice' && /#define BASE_PASS\b/.test(source) &&
                 /#define DISABLE_LIGHT_OMNI\b/.test(source) && /#define USE_SUN_SCATTER\b/.test(source))family='riceSun';
            }
            shaders.set(obj,family);
          }else if(name==='attachShader'){
            const family=shaders.get(args[1]);
            if(family && family!=='other')programs.set(obj,family);
          }
          const label=programs.get(obj)||shaders.get(obj)||'other';
          if(name==='compileShader')record(obj,stages.get(obj)||'compile',label);
          if(name==='linkProgram'){
            record(obj,'link',label);
            if(label==='riceSun'||label==='bund')fieldLinks[inPlay()?'play':'startup'][label]++;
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
          if(dt>longest){longest=dt;slowest=name+'/'+label;}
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
    }
    elapsed=longest=0;slowest='';links={};
    return row;
  }
  return {observe,flush,recent,fieldLinks};
}
