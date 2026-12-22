// Count creations minus deletions without holding references to GL objects.
const live = {}, totals = {};
const api = WebGL2RenderingContext.prototype;
for (const kind of ['Buffer','Texture','Framebuffer','VertexArray','Program','Shader','Renderbuffer']) {
  live[kind] = totals[kind] = 0;
  for (const action of ['create','delete']) {
    const key = action + kind, original = api[key];
    api[key] = function(...args) {
      const result = original.apply(this, args);
      if (action === 'create' && result) { live[kind]++; totals[kind]++ }
      if (action === 'delete' && args[0]) live[kind]--;
      return result;
    };
  }
}
const output = parent.document.getElementById('results');
const header = 's mode frames nodes chunks resources MiB GPU_MiB tier ' + Object.keys(live).join(' ') + ' buffersCreated';
const rows = [];
window.Meter = {sample(s,mode,frames,nodes,chunks,res,bytes,vram,tier) {
  const row = [s,mode,frames,nodes,chunks,res,Math.round(bytes/1048576),Math.round(vram/1048576),tier,...Object.values(live),totals.Buffer].join(' ');
  if (s % 60 < 5) rows.push(row);
  output.textContent = [header, ...rows, ...(rows.at(-1) === row ? [] : [row])].join('\n');
  console.info('SOAK',row);
}};
