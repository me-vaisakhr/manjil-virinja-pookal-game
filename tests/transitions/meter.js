const p = parent.document.getElementById('results');
const times={};
let prev,dirty=false,compile=0,uploads=0,peak=0,targets=0;
const api=WebGL2RenderingContext.prototype;
for(const name of ['compileShader','bufferData','linkProgram','texImage2D','texSubImage2D','getProgramParameter','createFramebuffer']) {
 const fn=api[name];
 api[name]=function(...args) {
  const t=performance.now(),ret=fn.apply(this,args);
  const ms=performance.now()-t;
  peak=Math.max(peak,ms);
  if(name==='compileShader') compile++;
  if(name==='createFramebuffer') targets++;
  if(name==='bufferData'||name==='texImage2D')uploads++;
  return ret
 }
}
window.Meter={mark(label,cpu,draws,tris,tier){
 if(label==="Done")return;
 const t=performance.now();
 const m=times[label]??={dt:[],cpu:0,draws:0,tris:0,peak:0,shaders:0,uploads:0,tier:0,targets:0}
 if(prev){
  m.dt.push(t-prev);
  m.cpu=Math.max(m.cpu,cpu);m.draws=Math.max(m.draws,draws);m.tris=Math.max(m.tris,tris)
  m.shaders+=compile;m.uploads=Math.max(m.uploads,uploads);m.peak=Math.max(peak,m.peak);m.tier=Math.max(tier,m.tier)
  m.targets+=targets;
 }
 prev=t;compile=uploads=peak=targets=0;
 dirty=true
}};
setInterval(()=>{
 if(!dirty)return
 dirty=false
 p.textContent='Scene          n   p95   max   CPU draws    kTris  shaders maxUploads GLmax tier  FBO\n'+Object.entries(times).map(([name,m])=>{
 const dt=m.dt.slice().sort((a,b)=>a-b)
 return name.padEnd(13)+' '+[dt.length,dt[Math.floor(dt.length*.95)],dt.at(-1),m.cpu,m.draws,m.tris,m.shaders,m.uploads,m.peak,m.tier,m.targets].map((n,i)=>String(Math.round(n)).padStart([3,5,5,5,5,7,8,10,5,4,4][i])).join(' ')
}).join('\n')
},450)
