// Time calls made by the engine. Never poll for completion, retain source
// strings, or keep a WebGL object alive just to label a later stall.
function shaderMeter(){
  const shaders=new WeakMap(), programs=new WeakMap();
  let elapsed=0, longest=0, slowest='', links={};
  const families=[
    [/finish_wet|rubber_wear/,'vehicle'],[/river_run/,'water'],[/swell_a/,'lilies'],
    [/roof_flow/,'roof'],[/road_film/,'road'],[/knee_l/,'cycling'],
    [/thatch/,'bund'],[/day_light/,'puddle'],[/gravel|quartz/,'riverbed'],[/silt/,'reeds']
  ];
  function observe(gl){
    for(const name of ['shaderSource','attachShader','compileShader','linkProgram',
                       'getProgramParameter','getShaderParameter','getUniformLocation','getAttribLocation']){
      const call=gl[name];
      if(typeof call!=='function')continue;
      try{
        gl[name]=function(...args){
          const obj=args[0], start=performance.now();
          const result=Reflect.apply(call,this,args);
          const dt=performance.now()-start;
          elapsed+=dt;
          if(name==='shaderSource'){
            const nameHint=/gust_tile/.test(args[1])&&/lever/.test(args[1])?'crops':null;
            shaders.set(obj,nameHint||families.find(([re])=>re.test(args[1]))?.[1]||'other');
          }else if(name==='attachShader'){
            const family=shaders.get(args[1]);
            if(family && family!=='other')programs.set(obj,family);
          }
          const label=programs.get(obj)||shaders.get(obj)||'other';
          if(name==='linkProgram')links[label]=(links[label]||0)+1;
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
  return {observe,flush};
}
