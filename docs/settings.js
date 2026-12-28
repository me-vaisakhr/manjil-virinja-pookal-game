// Preferences belong to the browser, independently of the village save.
(() => {
  const byId = id => document.getElementById(id);
  const control = name => byId('settings-' + name);
  const open = byId('graphics-open'), dialog = byId('graphics-settings');
  const fps = byId('graphics-fps'), feedback = byId('graphics-feedback');
  const presets = [...control('presets').querySelectorAll('[data-preset]')];
  const preview = control('preview');
  const ranges = ['scale', 'distance'], switches = ['shadows', 'adaptive', 'fps'];
  let safe, phone, desktopSafe, iphoneStart, key, saved, draft, send, changeTimer, messageTimer;
  let scene = 'loading', paused = false, editing = false;
  const descriptions = {
    auto: 'Adjusts to your screen and frame rate.',
    smooth: 'Favors smoother driving and camera movement.',
    balanced: 'Keeps nearby detail and a longer view.',
    high: 'Prioritizes sharpness and distant scenery.',
    custom: 'Your settings. Text stays at screen resolution.'
  };
  function profile(mode, counter = false) {
    // Auto must use its own canvas even when returning from High.
    const [width,height] = window.KadavuGraphics.canvasSize({mode:'auto'});
    const pixels = width * height;
    const budget = desktopSafe ? 1160000 : safe ? 340000 : phone ? 700000 : 1640000;
    const max = Number(control('scale').max);
    const auto = Math.min(max, Math.max(50, Math.round(100 * Math.sqrt(budget / Math.max(pixels,1)))));
    if (iphoneStart) {
      const retry = window.KadavuGraphics.recovering;
      const [scale, distance] = {
        auto:[60,32], smooth:retry ? [52,22] : [60,32], balanced:[65,36], high:[72,42]
      }[mode];
      return {mode,scale,distance,shadows:false,adaptive:true,fps:counter};
    }
    const [scale,distance,shadows,adaptive] = {
      auto: [auto, safe ? 72 : phone ? 118 : 178, !safe && !phone, true],
      smooth: [safe && !phone ? 55 : 65, safe ? 50 : 80, false, true],
      balanced: [safe ? 72 : 85, safe ? 64 : phone ? 105 : 130, false, true],
      high: [max, safe ? 72 : phone ? 140 : 200, !safe && !phone, safe]
    }[mode];
    return {mode,scale,distance,shadows,adaptive,fps:counter};
  }
  function defaults() {
    return profile(phone ? 'smooth' : 'auto');
  }
  function load() {
    // The WebGL startup retry can switch to safe mode. Read its final
    // arguments only after initialization, before the village is built.
    const args = window.KadavuGraphics.args;
    safe = args.includes('--safe-gpu');
    phone = window.KadavuGraphics.phone || args.includes('--phone');
    desktopSafe = args.includes('--desktop-safe');
    iphoneStart = args.includes('--iphone-start');
    if (iphoneStart) control('distance').min = 22;
    control('scale').max = iphoneStart ? 72 : safe ? (desktopSafe ? 85 : 82) : 100;
    control('distance').max = iphoneStart ? 42 : safe ? 72 : phone ? 140 : 200;
    control('shadows').disabled = control('adaptive').disabled = safe;
    key = 'kadavu.graphics.v1.' + (iphoneStart ? 'iphone' : desktopSafe ? 'desktop-safe' : safe ? 'safe' : phone ? 'phone' : 'desktop');
    saved = defaults();
    // Honor a lighter retry for this launch even if High was previously
    // saved in compatibility mode. Leave the player's preference intact.
    if (phone && safe && window.KadavuGraphics.recovering) return;
    try {
      const data = JSON.parse(localStorage.getItem(key));
      if (!data || !switches.every(k => typeof data[k] === 'boolean')) return;
      if (presets.some(btn => btn.dataset.preset === data.mode)) saved = profile(data.mode, data.fps);
      else if (data.mode === 'custom' && ranges.every(k => Number.isInteger(data[k])
        && data[k] >= Number(control(k).min) && data[k] <= Number(control(k).max))) {
        saved = {mode:'custom', scale:data.scale, distance:data.distance, highDensity:data.highDensity === true,
          shadows:!safe && data.shadows, adaptive:safe || data.adaptive, fps:data.fps};
      }
    } catch {} // Keep the device default if storage is unavailable.
  }
  function prepare() {
    if (key) return;
    load();
    window.KadavuGraphics.setQuality(saved);
  }
  function resolution() {
    const [w,h] = window.KadavuGraphics.canvasSize(draft);
    const scale = draft.scale / 100;
    const target = Math.round(w * scale) + ' × ' + Math.round(h * scale);
    control('percent').textContent = target + ' · ' + draft.scale + '%';
  }
  window.addEventListener('resize', () => {
    if (!dialog.open) return;
    if (draft.mode === 'auto') {draft = profile('auto', draft.fps); render();}
    else resolution();
  });
  function render() {
    for (const btn of presets) btn.setAttribute('aria-pressed', String(btn.dataset.preset === draft.mode));
    control('custom').hidden = draft.mode !== 'custom';
    control('description').textContent = descriptions[draft.mode];
    for (const name of ranges) {
      const el = control(name);
      el.value = draft[name];
      el.style.setProperty('--fill', 100 * (el.value - el.min) / (el.max - el.min) + '%');
      const text = el.value + (name === 'scale' ? '%' : ' m');
      el.setAttribute('aria-valuetext', text);
      if (name === 'scale') resolution();
      else control('metres').textContent = text;
    }
    for (const name of switches) control(name).checked = draft[name];
    preview.hidden = !send;
    control('hint').textContent = safe ? 'Compatibility mode limits resolution and effects.'
      : scene === 'error' ? 'Playing requires WebGL 2.'
      : send ? 'Game paused' : 'Applies when you enter the village.';
  }
  function previewDraft() {
    if (!send) return;
    window.KadavuGraphics.setQuality(draft);
    send('preview', JSON.stringify(draft));
  }
  function update() {
    render();
    // A scale change reallocates the 3D target. Wait for the slider to settle.
    clearTimeout(changeTimer);
    if (send) changeTimer = setTimeout(previewDraft, 150);
  }
  function show() {
    if (open.hidden || dialog.open || byId('install').open) return;
    window.dispatchEvent(new Event('kadavu-reset'));
    feedback.hidden = true;
    draft = saved.mode === 'auto' ? profile('auto', saved.fps) : {...saved};
    send?.('open', JSON.stringify(saved));
    render();
    document.body.classList.add('settings-open');
    dialog.showModal();
    (presets.find(b => b.dataset.preset === draft.mode) || control('scale')).focus({preventScroll:true});
    dialog.querySelector('.settings-body').scrollTop = 0;
  }
  function close(apply = false) {
    if (!dialog.open) return;
    clearTimeout(changeTimer);
    dialog.classList.remove('preview');
    if (apply) {
      saved = draft;
      let message = 'Graphics saved';
      try { localStorage.setItem(key, JSON.stringify(saved)); }
      catch { message = 'Applied for this session only'; }
      feedback.textContent = message;
      feedback.hidden = false;
      clearTimeout(messageTimer);
      messageTimer = setTimeout(() => feedback.hidden = true, 2000);
    }
    if (!saved.fps) fps.hidden = true;
    window.KadavuGraphics.setQuality(saved);
    send?.('close', JSON.stringify(saved));
    dialog.close();
    document.body.classList.remove('settings-open');
    if (!window.KadavuGraphics.lost) byId('canvas').focus({preventScroll:true});
  }
  for (const btn of presets) btn.onclick = () => {
    draft = profile(btn.dataset.preset, draft.fps);
    update();
  };
  for (const name of [...ranges,...switches]) {
    const el = control(name);
    el.oninput = () => {
      draft[name] = ranges.includes(name) ? Number(el.value) : el.checked;
      if (name !== 'fps') {
        // Moving a slider down from High must not shrink its canvas too.
        draft.highDensity = draft.mode === 'high' || draft.highDensity === true || draft.scale === 100;
        draft.mode = 'custom';
      }
      update();
    };
  }
  open.onclick = show;
  control('apply').onclick = () => close(true);
  control('cancel').onclick = control('close').onclick = () => close();
  control('defaults').onclick = () => {draft = defaults(); update();};
  dialog.oncancel = e => {e.preventDefault(); close();};
  function peek() {
    clearTimeout(changeTimer);
    previewDraft();
    dialog.classList.add('preview');
  }
  preview.onpointerdown = e => {
    preview.setPointerCapture(e.pointerId);
    peek();
  };
  preview.oncontextmenu = e => e.preventDefault();
  const endPeek = () => dialog.classList.remove('preview');
  preview.onpointerup = preview.onlostpointercapture = preview.onpointercancel = preview.onblur = endPeek;
  window.addEventListener('blur', endPeek);
  // Capture before Godot consumes the same keys for jumping or pausing.
  for (const type of ['keydown','keyup']) window.addEventListener(type, e => {
    if (!dialog.open && (e.key !== 'F2' || open.hidden)) return;
    e.stopImmediatePropagation();
    if (e.key === 'Escape' || e.key === 'F2') {
      e.preventDefault();
      if (type === 'keydown' && !e.repeat) dialog.open ? close() : show();
    } else if (e.target === preview && (e.key === ' ' || e.key === 'Enter')) {
      e.preventDefault();
      if (!e.repeat) type === 'keydown' ? peek() : endPeek();
    }
  }, true);

  function layout() {
    document.body.dataset.scene = scene === 'playing' && paused ? 'paused' : scene;
    document.body.dataset.studio = editing ? 'open' : 'closed';
    open.hidden = editing || scene === 'loading' || window.KadavuGraphics.lost;
    if (editing || scene !== 'playing' || paused) fps.hidden = true;
  }
  window.KadavuSettings = {
    prepare,
    scene(name) {
      if (name !== 'loading') prepare();
      scene = name;
      layout();
    },
    studio(value) {
      editing = value;
      if (editing) window.dispatchEvent(new Event('kadavu-reset'));
      layout();
    },
    pause(value) {paused = value; layout();},
    connectEngine(callback) {
      prepare();
      send = callback;
      return JSON.stringify(saved);
    },
    disconnectEngine() {
      send = null;
      paused = editing = false;
      layout();
      close();
      fps.hidden = true;
    },
    frameRate(value) {
      if (editing || !saved.fps || scene !== 'playing' || paused) return;
      fps.textContent = value + ' FPS';
      fps.hidden = false;
    },
    stop() {
      this.disconnectEngine();
      open.hidden = feedback.hidden = true;
    }
  };
})();
