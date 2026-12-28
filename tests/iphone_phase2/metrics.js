// Opt-in iPhone test. Count the requests sent through the game's existing
// context. No GL queries, readbacks, extra contexts or resource references.
window.KadavuTransfers=(()=>{
  'use strict';
  const fields=['bufferBytes','textureBytes','reservedBytes','nullTexels','pboBytes','unknown'];
  const counters={calls:{}}, base={calls:{}}, objects={}, observed=[];
  for(const key of fields)counters[key]=base[key]=0;
  let installed=false;
  // Source offset and length in bufferData/SubData are elements. The game
  // commonly passes the entire WASM heap with a tiny range within it.
  function range(view,offset=0,length=0){
    if(!view || !Number.isSafeInteger(offset)||offset<0||!Number.isSafeInteger(length)||length<0)return -1;
    const width=view.BYTES_PER_ELEMENT||1;
    const remaining=view.byteLength-offset*width;
    const bytes=length===0?remaining:length*width;
    return Number.isSafeInteger(bytes)&&bytes>=0&&bytes<=remaining?bytes:-1;
  }
  function buffer(args,sub){
    const src=args[sub?2:1];
    if(!sub&&Number.isSafeInteger(src)&&src>=0){
      counters.reservedBytes+=src;
      return;
    }
    const size=range(src,args[3],args[4]);
    if(size<0)counters.unknown++;
    else counters.bufferBytes+=size;
  }
  // WebGL source pixel sizes. Packed types describe one whole pixel.
  // Report meaningful pixels only, excluding unpack strides and padding.
  function pixelBytes(format,type){
    let channels;
    switch(format){
      case 0x1902: case 0x1903: case 0x1906: case 0x1909: case 0x8d94: channels=1;break;
      case 0x190a: case 0x8227: case 0x8228: channels=2;break;
      case 0x1907: case 0x8d98: channels=3;break;
      case 0x1908: case 0x8d99: channels=4;break;
      case 0x84f9: return type===0x84fa?4:type===0x8dad?8:0;
      default:return 0;
    }
    switch(type){
      case 0x1400: case 0x1401:return channels;
      case 0x1402: case 0x1403: case 0x140b: case 0x8d61:return 2*channels;
      case 0x1404: case 0x1405: case 0x1406:return 4*channels;
      case 0x8033: case 0x8034: case 0x8363:return 2;
      case 0x8368: case 0x8c3b: case 0x8c3e:return 4;
      default:return 0;
    }
  }
  // A bounded set of observed shapes. Replace a least frequent entry when
  // full. Retained counts are lower bounds in the event of any eviction.
  const shapes=[];
  let last=null,evictions=0;
  function textureShape(w,h,d,format,type,source,bytes){
    let item=last;
    if(!item||item.w!==w||item.h!==h||item.d!==d||item.format!==format||item.type!==type||item.source!==source){
      let slot=0;
      item=null;
      for(let i=0;i<shapes.length;i++){
        const s=shapes[i];
        if(s.w===w&&s.h===h&&s.d===d&&s.format===format&&s.type===type&&s.source===source){item=s;break;}
        if(s.count<shapes[slot].count)slot=i;
      }
      if(!item){
        if(shapes.length<64){item={};shapes.push(item);}
        else{item=shapes[slot];evictions++;}
        item.w=w;item.h=h;item.d=d;item.format=format;item.type=type;item.source=source;item.count=0;item.bytes=0;
      }
      last=item;
    }
    item.count++;
    item.bytes+=bytes;
  }
  function texture(args,sub,volume,compressed){
    const wi=sub?(volume?5:4):3;
    const w=args[wi],h=args[wi+1],d=volume?args[wi+2]:1;
    const fi=wi+(volume?3:2)+(sub?0:1);
    const format=compressed&&!sub?args[2]:args[fi];
    const type=compressed?0:args[fi+1];
    const si=fi+(compressed?(sub?1:0):2);
    const pixels=args[si];
    if(args.length<=si||!Number.isInteger(w)||!Number.isInteger(h)||!Number.isInteger(d)||w<0||h<0||d<0){
      counters.unknown++;return;
    }
    const texels=w*h*d;
    if(!compressed&&pixels===null&&!sub){
      counters.nullTexels+=texels;
      textureShape(w,h,d,format,type,'null',0);
      return;
    }
    const pbo=typeof pixels==='number';
    if(!pbo&&!ArrayBuffer.isView(pixels)){counters.unknown++;return;}
    let size;
    if(compressed){
      // The runtime supplies HEAPU8 with srcOffset and imageSize, or a
      // numeric imageSize followed by an offset into a pixel unpack buffer.
      if(pbo)size=pixels;
      else if(pixels.BYTES_PER_ELEMENT>1&&args.length>si+1)size=-1;
      else size=range(pixels,args[si+1],args[si+2]);
    }else{
      const bpp=pixelBytes(format,type);
      if(!bpp){counters.unknown++;return;}
      size=texels*bpp;
      if(!pbo&&range(pixels,args[si+1])<size)size=-1;
    }
    if(!Number.isSafeInteger(size)||size<0){counters.unknown++;return;}
    // PBO data was already transferred by bufferData or bufferSubData.
    if(pbo)counters.pboBytes+=size;
    else counters.textureBytes+=size;
    textureShape(w,h,d,format,type,pbo?'pbo':'client',size);
  }
  function observe(gl){
    if(!gl||installed)return observed.slice();
    installed=true;
    function hook(key,measure){
      try{
        const fn=gl[key];
        if(typeof fn!=='function')return;
        const wrap=function(){
          const result=fn.apply(this,arguments);
          counters.calls[key]++;
          if(measure){
            try{measure(arguments,result);}catch{counters.unknown++;}
          }
          return result;
        };
        gl[key]=wrap;
        if(gl[key]===wrap){
          counters.calls[key]=base.calls[key]=0;
          observed.push(key);
        }
      }catch{} // A browser may expose non-writable methods.
    }
    for(const key of ['compileShader','linkProgram','texStorage2D','texStorage3D','copyBufferSubData'])hook(key);
    hook('bufferData',a=>buffer(a,false));
    hook('bufferSubData',a=>buffer(a,true));
    for(const volume of [false,true])for(const sub of [false,true])for(const compressed of [false,true]){
      const key=(compressed?'compressedTex':'tex')+(sub?'SubImage':'Image')+(volume?'3D':'2D');
      hook(key,a=>texture(a,sub,volume,compressed));
    }
    for(const kind of ['Buffer','Texture','Framebuffer','Renderbuffer','VertexArray','Shader','Program']){
      const obj=objects[kind]={created:0,deleted:0};
      hook('create'+kind,(_,result)=>{if(result!=null)obj.created++;});
      hook('delete'+kind,args=>{if(args[0]!=null)obj.deleted++;});
    }
    return observed.slice();
  }
  function snapshot(start){
    const row={calls:{}};
    for(const key of observed){
      const n=counters.calls[key]-(start?start.calls[key]:0);
      if(n)row.calls[key]=n;
    }
    for(const key of fields)row[key]=counters[key]-(start?start[key]:0);
    return row;
  }
  function pending(){return snapshot(base);}
  function flush(){
    const row=pending();
    for(const key of fields)base[key]=counters[key];
    for(const key of observed)base.calls[key]=counters.calls[key];
    return row;
  }
  function total(){
    const row=snapshot();
    row.objects={};
    for(const key in objects){
      const obj=objects[key];
      if(obj.created||obj.deleted)row.objects[key]={...obj};
    }
    row.textures=shapes.slice().sort((a,b)=>b.count-a.count).slice(0,6).map(s=>({...s}));
    row.shapeEvictions=evictions;
    return row;
  }
  return {observe,flush,pending,total};
})();
