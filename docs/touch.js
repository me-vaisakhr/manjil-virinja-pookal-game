(() => {
  // Godot subscribes to keyup on the canvas. Focus can move to a button
  // before release, and macOS can swallow keyup during a Command shortcut.
  // Install this on desktop as well as on touch-enabled laptops.
  const movingKeys = new Map();
  function releaseKeys() {
    for (const [code, press] of movingKeys) {
      movingKeys.delete(code);
      press.target.dispatchEvent(new KeyboardEvent('keyup', {
        code, key:press.key, bubbles:true, cancelable:true
      }));
    }
  }
  window.addEventListener('keydown', event => {
    if (event.key==='Meta' || event.metaKey) {releaseKeys();return;}
    if (event.target.id!=='canvas' || !/^(Key[WASD]|ShiftLeft|ShiftRight)$/.test(event.code)) return;
    // A held key may start repeating again when focus returns. Wait for
    // a fresh press after a reset instead of reviving cancelled movement.
    if (event.repeat && !movingKeys.has(event.code)) {
      event.stopImmediatePropagation();
      return;
    }
    movingKeys.set(event.code, {key:event.key,target:event.target});
  },true);
  window.addEventListener('keyup', event => {
    const press=movingKeys.get(event.code);
    if (!press) return;
    movingKeys.delete(event.code);
    if (press.target!==event.target) press.target.dispatchEvent(new KeyboardEvent('keyup',{
      code:event.code,key:press.key,bubbles:true,cancelable:true
    }));
  },true);
  window.addEventListener('blur',event=>{
    if (event.target===window || event.target.id==='canvas') releaseKeys();
  },true);
  for (const type of ['pagehide','kadavu-reset']) window.addEventListener(type,releaseKeys,true);
  document.addEventListener('visibilitychange',releaseKeys);

  let canvas;
  const option = new URL(location.href).searchParams.get('touch');
  if (option === '0' || (!navigator.maxTouchPoints && option !== '1')) return;
  const pad = document.createElement('div');
  pad.id = 'pad';
  pad.hidden = true;
  const icon = paths => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'+paths+'</svg>';
  pad.innerHTML = `
    <div class="hint">Swipe to look <span>•</span> Push to run <span>•</span> Tap Use to interact</div>
    <div id="stick" aria-label="Move or steer">
      ${icon('<path d="M10 4l2-2 2 2M10 20l2 2 2-2M4 10l-2 2 2 2M20 10l2 2-2 2"/>')}
      <b>Move</b>
    </div>
    <div class="actions">
      <button class="back" data-key="Escape" aria-label="Back">${icon('<path d="M9 5l-6 6 6 6M4 11h10q7 0 7 8"/>')}Back</button>
      <button aria-expanded="false" id="more">${icon('<rect x="4" y="4" width="6" height="6" rx="1"/><rect x="14" y="4" width="6" height="6" rx="1"/><rect x="4" y="14" width="6" height="6" rx="1"/><rect x="14" y="14" width="6" height="6" rx="1"/>')}More</button>
      <button class="jump" data-key="Space">${icon('<path d="M12 16V3M5 10l7-7 7 7M4 20h16"/>')}<span>Jump</span></button>
      <button class="use" data-key="E">${icon('<path d="M7 13V6a1.5 1.5 0 013 0v5-7a1.5 1.5 0 013 0v7-6a1.5 1.5 0 013 0v7-4a1.5 1.5 0 013 0v7a7 7 0 01-12 5l-4-5a1.7 1.7 0 012-2.6L7 14z"/>')}Use</button>
    </div>
    <aside hidden aria-label="Extra actions"></aside>`;
  document.body.append(pad);
  const stick = pad.querySelector('#stick'), knob = stick.querySelector('b');
  const more = pad.querySelector('#more'), panel = pad.querySelector('aside');
  const keys = [
    ['1'],['2'],['3','3 · Trails'],['4'],['5'],
    ['Q','Hail'],['I','Bag'],['M','Map'],['V','View'],['P','Pause'],
    ['X','Door'],['T','Gear'],['L','Lights'],['U','Repair'],['B','Horn'],
    ['8','Mirrors'],['C','Zoom'],['J','Down'],['K','Up'],['Y','Garage'],
    ['H','Help'],['N','Sound'],['G','Route'],['R','Rescue'],['Enter','OK'],
    ['F4','HUD detail'],['F6','New Year & village visits'],['F7','School & games'],['F8','Village calendar'],['F10','Director camera']
  ];
  panel.innerHTML = keys.map(([code,label]) =>
    '<button data-key="'+code+'">'+(label||code)+'</button>').join('');
  const active = new Map(), held = new Set();
  const jumpLabel=pad.querySelector('.jump span');
  const ignition=panel.querySelector('[data-key="I"]');
  let moving, looking, bounds, movement='Move';
  function mode(value) {
    if (pad.dataset.mode===value) return;
    pad.dataset.mode=value;
    const overlay=value==='inspection' || value==='map' || value==='dialogue';
    // Menus handle their own taps and drags. Keep the pad
    // forwarding pointer gestures but clear the play controls above it.
    for (const child of [stick, pad.querySelector('.actions'), pad.querySelector('.hint')])
      child.style.display=overlay?'none':'';
    if (overlay) reset();
    const motor=value==='drive' || value==='jeep' || value==='moto';
    movement=value==='cinema'?'Orbit':motor?'Drive':value==='boat'?'Paddle':value==='bike'?'Pedal':'Move';
    pad.classList.toggle('driving', movement!=='Move');
    knob.textContent=movement;
    const football=value==='football', cricket=value==='cricket';
    pad.querySelector('.use').lastChild.textContent=value==='cinema'?'Grade':value==='spectator'?'Join':football?'Kick':cricket?'Swing':'Use';
    knob.textContent=cricket?'Aim':movement;
    jumpLabel.textContent=value==='cinema'?'Pan':football?'Pass':cricket?'Run':value==='swim'?'Look':movement==='Move'?'Jump':'Brake';
    ignition.textContent=motor?'Ignition':'Bag';
    panel.querySelector('[data-key="C"]').textContent=value==='cinema'?'Lens':'Zoom';
    panel.querySelector('[data-key="B"]').textContent=value==='cinema'?'Frame':'Horn';
    panel.querySelector('[data-key="H"]').textContent=value==='cinema'?'Guide':'Help';
    panel.querySelector('[data-key="F10"]').textContent=value==='cinema'?'Exit director':'Director camera';
  }
  function key(k, down) {
    if (held.has(k) === down) return;
    if (down) held.add(k); else held.delete(k);
    const code = k==='Control'?'ControlLeft':k==='Shift'?'ShiftLeft':/^[A-Z]$/.test(k)?'Key'+k:/^\d$/.test(k)?'Digit'+k:k;
    const value = k==='Space'?' ':k.length===1?k.toLowerCase():k;
    canvas.dispatchEvent(new KeyboardEvent(down?'keydown':'keyup',
      {code,key:value,bubbles:true,cancelable:true,shiftKey:held.has('Shift'),ctrlKey:held.has('Control')}));
  }
  function steer(x,y) {
    const r = bounds ||= stick.getBoundingClientRect(), radius = r.width/2;
    x -= r.left+radius; y -= r.top+radius;
    const len = Math.hypot(x,y), scale = Math.min(1,radius*.65/Math.max(1,len));
    knob.style.transform = 'translate('+x*scale+'px,'+y*scale+'px)';
    const limit = Math.max(radius*.18,len*.38);
    key('W',y < -limit); key('S',y > limit); key('A',x < -limit); key('D',x > limit);
    const fast = len >= radius*.84;
    key('Shift',fast);
    const label=fast && movement==='Move'?'Run':movement;
    if (knob.textContent !== label) knob.textContent=label;
    stick.classList.toggle('fast',fast);
  }
  function mouse(type,p,dx=0,dy=0) {
    const move = type==='pointermove';
    const event = new (move?PointerEvent:MouseEvent)(type,{
      bubbles:true,cancelable:true,clientX:p.x,clientY:p.y,button:0,
      buttons:type==='mouseup'?0:1,pointerType:'mouse',movementX:dx,movementY:dy
    });
    // WebKit may ignore movement values supplied to the constructor.
    if (move) for(const [name,value] of [['movementX',dx],['movementY',dy]])
      if(event[name]!==value) Object.defineProperty(event,name,{value});
    canvas.dispatchEvent(event);
  }
  function menu(open) {
    panel.hidden = !open;
    more.setAttribute('aria-expanded',String(open));
  }
  // WebKit can still interpret rapid taps as page zoom after pointerdown
  // was cancelled. The pad uses pointer events for every action, so cancel
  // only the browser's native touch defaults here. Leave the two presses
  // intact and keep native clicks, scrolling and text editing outside it.
  function gameTouch(event) {
    if (event.cancelable) event.preventDefault();
  }
  for (const type of ['touchstart','touchend'])
    pad.addEventListener(type,gameTouch,{capture:true,passive:false});
  pad.addEventListener('pointerdown', e => {
    e.preventDefault();
    if (!pad.dataset.playing) pad.dataset.playing="true";
    const id = e.pointerId, el = e.target.closest('button') || e.target;
    const p = {x:e.clientX,y:e.clientY,el};
    if (el===more) { menu(panel.hidden);return; }
    if (el.dataset.key) {
      // Store the key at press time so leaving the water never sticks Ctrl.
      p.key = el.dataset.key==='Space' && pad.dataset.mode==='swim'?'Control':el.dataset.key;
      if (held.has(p.key)) return;
      el.classList.add('held');
      key(p.key,true);
    } else if (el===stick && moving==null) {
      moving=id; bounds=null;
      steer(p.x,p.y);
    } else if (el===pad && looking==null) {
      if (!panel.hidden) {menu(false);return;}
      looking=id;
    } else return;
    active.set(id,p);
    try {pad.setPointerCapture(id);}
    catch {release(id);}
  });
  pad.addEventListener('pointermove', e => {
    e.stopPropagation();
    const id=e.pointerId,p=active.get(id);
    if(!p) return;
    if(id===moving) steer(e.clientX,e.clientY);
    if(id!==looking) return;
    const dx=e.clientX-p.x, dy=e.clientY-p.y;
    if (!p.drag) {
      if (Math.hypot(dx,dy)<5) return;
      p.drag=true; mouse('mousedown',p);
    }
    p.x=e.clientX;p.y=e.clientY;
    mouse('pointermove',p,dx,dy);
  });
  function release(id,tap=false) {
    const p=active.get(id);
    if (!p) return;
    active.delete(id);
    if (id===moving) {
      moving=null;
      for(const k of ['W','A','S','D','Shift']) key(k,false);
      knob.style.transform='';knob.textContent=movement;stick.classList.remove('fast');
    } else if (id===looking) {
      looking=null;
      if (!p.drag && tap) mouse('mousedown',p);
      if (p.drag || tap) mouse('mouseup',p);
    } else {
      key(p.key,false);
      p.el.classList.remove('held');
      if (panel.contains(p.el) || p.key==='Escape') menu(false);
    }
  }
  function reset() {for(const id of active.keys()) release(id);menu(false);}
  for (const type of ['pointerup','pointercancel','lostpointercapture'])
    pad.addEventListener(type,e=>release(e.pointerId,type==='pointerup'));
  // A cancelled capture can redirect the end of a gesture outside the pad.
  for (const type of ['pointerup','pointercancel'])
    window.addEventListener(type,e=>release(e.pointerId,type==='pointerup'),true);
  pad.addEventListener('contextmenu',e=>e.preventDefault());
  for (const event of ['blur','pagehide','orientationchange','kadavu-reset']) window.addEventListener(event,reset);
  document.addEventListener('visibilitychange',reset);
  window.KadavuTouch={
    mode,
    start(){
      // WebGL startup may have replaced a lost canvas before the lobby.
      canvas=document.getElementById('canvas');
      if (!window.KadavuGraphics.lost) pad.hidden=false;
    },
    stop(){reset();pad.hidden=true;}
  };
})();
