const assert=require('node:assert/strict');
const fs=require('node:fs'),vm=require('node:vm');
let t=0;
const gl={VERTEX_SHADER:1,FRAGMENT_SHADER:2,COMPILE_STATUS:3,LINK_STATUS:4,
  createShader:()=>({}),shaderSource(){},attachShader(){},compileShader(){},linkProgram(){},
  getProgramParameter(){t+=602;return true}};
const meter=vm.runInNewContext(fs.readFileSync(__dirname+'/shaders.js','utf8')+'\nshaderMeter', {performance:{now:()=>t}})(()=>t,()=>true);
meter.observe(gl);
function program(fragment){
 const vert=gl.createShader(1),frag=gl.createShader(2),p={};
 gl.shaderSource(vert,'#define USE_INSTANCING\nvoid main(){}');
 gl.shaderSource(frag,fragment);
 gl.compileShader(vert);gl.compileShader(frag);
 gl.attachShader(p,vert);gl.attachShader(p,frag);gl.linkProgram(p);
 gl.getProgramParameter(p,4);
 return meter.flush();
}
const a=program('#define USE_NORMAL_MAP\nvoid main(){}'),b=program('#define USE_NORMAL_MAP\nvoid main(){}'),c=program('#define USE_LIGHTMAP\nvoid main(){}');
assert.equal(a.slowestGL,'getProgramParameter/other');
assert.equal(a.maxShaderMs,602);
assert.match(a.shaderKey,/^[a-f0-9]{8}\/[a-f0-9]{8}$/);
assert.equal(a.shaderKey,b.shaderKey);
assert.notEqual(a.shaderKey,c.shaderKey);
assert.ok(a.shaderDefines.includes('USE_NORMAL_MAP'));
assert.equal(meter.recent.at(-1).key,c.shaderKey);
assert.equal(meter.flush().shaderKey,undefined);
console.log('PASS stable shader fingerprints, variant differentiation, stall association and no extra GL calls');
