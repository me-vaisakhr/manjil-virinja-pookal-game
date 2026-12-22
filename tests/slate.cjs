// Exercise the browser side independently of the WebGL game tab.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const vm = require('node:vm')
const read = name => fs.readFileSync(__dirname + '/../docs/' + name,'utf8')
const html = read('index.html'), css = read('slate.css')
assert.match(html, /href="slate\.css\?v=/)
assert.match(html, /id="slate-line" type="text"[^>]+maxlength="80"/)
assert.match(html, /src="slate\.js\?v=[\s\S]+src="settings\.js\?v=/)
assert.match(css, /body\.slate-open :is\(#pad,#expand,#graphics-open,#graphics-fps,#graphics-feedback,#canvas~svg\) \{display:none/)
assert.match(read('graphics.js'), /state\.lost = true;\s+window\.KadavuSlate\?\.close\(\)/)
const nodes = {}, classes = new Set(), replies = [], released = [], tasks = []
let focus, resets = 0
const el = id => nodes[id] ??= {
  id, style:{setProperty(k,v){this[k]=v}},
  addEventListener(k,f){this[k]=f}, querySelector:el,
  focus(){focus=this}, showModal(){this.open=true}, close(){this.open=false},
  setSelectionRange(a,b){this.selection=[a,b]},
  dispatchEvent(e){released.push([this.id,e.code]); window[e.type]({...e,target:this,stopImmediatePropagation(){},preventDefault(){}})}
}
const document = {getElementById:el, body:{classList:{add:s=>classes.add(s),remove:s=>classes.delete(s)}}}
const window = {
  addEventListener(k,f,capture){assert(capture);this[k]=f},
  dispatchEvent(e){assert.equal(e.type,'kadavu-reset');resets++},
  KadavuGraphics:{lost:false}, visualViewport:el('viewport')
}
const line = el('slate-line'), editor = el('slate-editor')
line.maxLength = 80
const KeyboardEvent = class {constructor(type,data){this.type=type;Object.assign(this,data)}}
vm.runInNewContext(read('slate.js'),{window,document,Event,KeyboardEvent,queueMicrotask:f=>tasks.push(f)})
const board = window.KadavuSlate
delete window.visualViewport
const flush = () => {while(tasks.length)tasks.shift()()}
const write = (...args) => replies.push(args)
function key(value,target,props={}) {
  const e = {target,key:value,code:value,preventDefault(){this.canceled=true},stopImmediatePropagation(){this.stopped=true},...props}
  window[props.type || 'keydown'](e)
  return e
}
const cancel = {preventDefault(){}}
assert(!key('F2',el('canvas')).stopped)
key('F2',el('canvas'),{type:'keyup'})
// GPU retries can replace the canvas before the village loads.
delete nodes.canvas
const canvas = el('canvas')
key('w',canvas,{code:'KeyW'})
board.open()
board.open()
flush()
assert.equal(resets,1)
assert.deepEqual(released,[['canvas','KeyW']])
assert(classes.has('slate-open'))
assert.equal(focus,canvas)
assert(key('F2',canvas).canceled)
assert(!key('d',canvas,{code:'KeyD'}).stopped)
board.type(write,'ക്ലാസ്')
assert.deepEqual(released.at(-1),['canvas','KeyD'])
assert(editor.open)
assert.equal(focus,line)
assert.equal(line.value,'ക്ലാസ്')
assert.deepEqual(line.selection,[line.value.length,line.value.length])
assert(key('w',line).stopped)
assert(!key('Enter',line,{isComposing:true}).canceled)
assert(!key('Escape',line,{isComposing:true}).canceled)
assert(editor.open)
line.value='കേരളം'
line.oninput()
assert.equal(el('slate-counter').textContent,line.value.length+' / 80')
el('form').onsubmit(cancel)
assert.deepEqual(replies,[[true,'കേരളം']])
assert(!editor.open)
assert.equal(focus,canvas)
assert(key('Enter',canvas,{type:'keyup'}).stopped)
assert(classes.has('slate-open'))
board.type(write,'x'.repeat(88))
assert.equal(line.value.length,80)
assert(key('Escape',line).canceled)
assert(key('Escape',canvas,{repeat:true}).stopped)
assert(key('Escape',canvas,{type:'keyup'}).stopped)
assert.deepEqual(replies.at(-1),[false,''])
assert(!key('Escape',canvas).stopped)
board.close()
flush()
assert(!classes.has('slate-open'))
assert(!key('F2',canvas).stopped)
assert.equal(focus,canvas)

// Keep a touch user's input visible as the landscape keyboard rises.
const viewport=window.visualViewport=el('viewport')
viewport.height=131
viewport.offsetTop=24
board.open()
flush()
board.type(write)
assert.equal(editor.style['--editor-y'],'89.5px')
assert.equal(editor.style['--editor-height'],'131px')
viewport.height=120
viewport.resize()
assert.equal(editor.style['--editor-height'],'120px')
viewport.offsetTop=40
viewport.scroll()
assert.equal(editor.style['--editor-y'],'100px')
el('button[type=button]').onclick()
assert.deepEqual(replies.at(-1),[false,''])
board.type(write)
editor.oncancel(cancel)
assert.equal(replies.length,4)
board.type(write)
window.KadavuGraphics.lost=true
board.close()
flush()
assert(!classes.has('slate-open'))
assert(!editor.open)
assert.notEqual(focus,canvas)
el('form').onsubmit(cancel)
assert.equal(replies.length,4)
window.KadavuGraphics.lost=false
board.open()
board.type(write,'എന്തുണ്ട് വിശേഷം?', 'Mustafa',160)
assert.equal(el('slate-title').textContent,'Kadavu P.O.  ·  To Mustafa')
assert.equal(editor.className,'inland')
assert.equal(line.maxLength,160)
assert.equal(el('button[type=submit]').textContent,'Review letter')
el('form').onsubmit(cancel)
assert.deepEqual(replies.at(-1),[true,'എന്തുണ്ട് വിശേഷം?'])
board.close()
flush()
board.open()
board.type(write,'x'.repeat(105))
assert.equal(line.value.length,80)
assert.equal(editor.className,'')
assert.equal(el('slate-title').textContent,'Write on the blackboard')
assert.equal(el('button[type=submit]').textContent,'Write')
board.close()
flush()
console.log('PASS inland letter review and return to chalk')
console.log('PASS slate canvas handoff, keyboard release, native input, IME, cancel and graphics interruption')
