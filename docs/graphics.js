// Apply the budget before Godot allocates the first drawing buffer.
(() => {
  const phone = navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches;
  let safe = new URL(location.href).searchParams.get('graphics') === 'safe';
  let canvas = document.getElementById('canvas');
  const panel = document.getElementById('graphics-lost');
  const retry = document.getElementById('graphics-retry');
  // Only the interrupted tab's explicit retry may restore an unpaid order.
  const restoreKey = 'kadavu.graphicsRetry';
  // Two broken core pipelines in one burst indicate a failed renderer.
  // A recovered shader error must not count against the rest of the drive.
  let lastShader = null;
  let playableAt = null, preset = 'auto';
  const args = safe ? ['--','--safe-gpu'] : phone ? ['--','--phone'] : [];
  try {
    if (safe && sessionStorage.getItem(restoreKey) === '1') args.push('--restore-table');
    if (!safe) sessionStorage.removeItem(restoreKey);
  } catch {} // Ordinary save loading still works without session storage.
  // Explicit desktop compatibility mode can still render a detailed picture.
  // A retry after an actual graphics failure keeps the emergency buffer.
  let desktopSafe = safe && !phone && !args.includes('--restore-table');
  if (desktopSafe) args.push('--desktop-safe');
  let desktopRetry = false, highDensity = false;
  const wantsDetail = options => !safe && (options.mode === 'high' ||
    (options.mode === 'custom' && (options.highDensity || options.scale === 100)));
  // Both Godot and the menu use the same backing size. Keep enough room
  // for the depth, screen copy and post-processing buffers on large displays.
  function ratioFor(detail) {
    const dpr = window.devicePixelRatio || 1;
    const pixels = Math.max(1, innerWidth * innerHeight);
    if (safe) return Math.min(dpr, desktopSafe ? dpr : 1, Math.sqrt((desktopSafe ? 1600000 : 500000) / pixels));
    if (detail) {
      const ratio = phone ? dpr : Math.max(1.25, dpr);
      return Math.min(2, ratio, Math.sqrt((phone ? 1350000 : 5500000) / pixels));
    }
    const budget = phone ? 900000 : desktopRetry ? 1600000 : 1920 * 1080;
    return Math.min(dpr, phone ? 1.5 : dpr, Math.sqrt(budget / pixels));
  }
  const state = window.KadavuGraphics = {
    // A compatibility retry replaces --phone. Keep device identity separate
    // so settings can still choose the mobile preset before the first draw.
    phone,
    recovering: args.includes('--restore-table'),
    lost: false,
    needsBrowser: false,
    args,
    useCompatibility() {
      state.recovering = true;
      if (safe) return;
      safe = true;
      desktopSafe = !phone;
      args.splice(0, args.length, '--', '--safe-gpu');
      if (desktopSafe) args.push('--desktop-safe');
    },
    // Keep the first usable WebGL 2 context for Godot. A throwaway probe
    // can fail with different attributes or consume the last free context.
    async prepare() {
      let disabled = false, dropped = false;
      const creationError = event => {
        disabled = /GL_(?:RENDERER|VENDOR)\s*=\s*Disabled\b|WebGL (?:is )?disabled/i.test(event.statusMessage || '');
      };
      for (const delay of [0, 180, 550]) {
        if (delay) {
          await new Promise(resolve => setTimeout(resolve, delay));
          // A lost canvas can keep returning its dead context indefinitely.
          const fresh = canvas.cloneNode(false);
          canvas.replaceWith(fresh);
          canvas = fresh;
        }
        canvas.width = canvas.height = 16;
        canvas.addEventListener('webglcontextcreationerror', creationError);
        let gl;
        try {
          gl = canvas.getContext('webgl2', {
            powerPreference: safe || phone || delay ? 'low-power' : 'default',
            // Match the Godot export's offscreen back buffer.
            antialias: false, alpha: false, depth: true, stencil: false, preserveDrawingBuffer: true,
            failIfMajorPerformanceCaveat: false
          });
          if (gl && !gl.isContextLost() && gl.getContextAttributes()) {
            if (delay && desktopSafe) {
              desktopSafe = false;
              args.pop();
            }
            // A fresh desktop canvas can succeed before the first frame.
            // Start Auto conservatively, but keep manual High available.
            // Phones and recovery after a real interruption stay protected.
            if (delay && !safe && !phone) desktopRetry = true;
            if (delay && !safe && phone) {
              state.useCompatibility();
            }
            canvas.addEventListener('webglcontextlost', onLoss, true);
            return canvas;
          }
        } catch (error) {
          console.warn('WebGL 2 startup failed', error);
        } finally {
          canvas.removeEventListener('webglcontextcreationerror', creationError);
        }
        dropped ||= !!gl;
        if (disabled) break;
      }
      state.needsBrowser = disabled || !dropped;
      if (disabled) throw Error('WebGL 2 is disabled here. Check graphics acceleration and restart your browser, or copy the link into another browser with WebGL 2 enabled.');
      throw Error(dropped
        ? 'The graphics connection dropped during startup. Quit and reopen the browser, then try again.'
        : 'This browser couldn’t start WebGL 2. Open the game link in a browser with hardware acceleration enabled.');
    },
    ready() {
      if (state.lost) return;
      playableAt = Date.now();
      lastShader = null;
      try { sessionStorage.removeItem(restoreKey); } catch {}
    },
    onPrintError(...messages) {
      console.error(...messages);
      // Some drivers fail to create a framebuffer before the canvas gets
      // a loss event. Let the current WASM call unwind before quitting.
      if (state.lost) return;
      for (const line of messages) {
        // A single material failure is recoverable. On some drivers both
        // core vertex pipelines fail while isContextLost() still says false.
        const stage = /\b(Scene|Skeleton)ShaderGLES3: Vertex shader compilation failed/.exec(line);
        if (stage) {
          const now = performance.now();
          if (lastShader && lastShader.name !== stage[1] && now - lastShader.at <= 1000) {
            interrupt('Shader compilation failed');
            return;
          }
          lastShader = {name: stage[1], at: now};
        }
        if (/Could not create 3D internal buffers, status: 0\b/.test(line)) {
          interrupt('3D buffer creation failed');
          return;
        }
      }
    },
    setQuality(options) {
      preset = options.mode;
      highDensity = wantsDetail(options);
    },
    canvasSize(options) {
      const ratio = ratioFor(wantsDetail(options));
      return [Math.floor(innerWidth * ratio), Math.floor(innerHeight * ratio)];
    },
    pixelRatio() {return ratioFor(highDensity)}
  };
  function onLoss(event) {
    event.preventDefault();
    event.stopImmediatePropagation();
    interrupt();
  }
  function interrupt(reason = 'WebGL context lost') {
    if (state.lost) return;
    state.lost = true;
    window.KadavuSlate?.close();
    window.KadavuSettings?.stop();
    window.KadavuTouch?.stop();
    window.KadavuType?.clear();
    panel.hidden = false;
    // Keep the failure distinguishable in a phone screenshot. Nothing is
    // sent to a server or stored with the player's save.
    const elapsed = playableAt === null ? 'Loading' : Math.round((Date.now() - playableAt) / 1000) + 's in game';
    panel.querySelector('small').textContent = [reason, safe ? 'Compatibility' : 'Standard', preset,
      canvas.width + '×' + canvas.height, elapsed].join(' · ');
    if (safe) {
      panel.querySelector('p').textContent = 'The browser stopped rendering the game. Reload to try again from your last save.';
      retry.textContent = 'Reload game';
    }
    retry.focus();
    queueMicrotask(() => state.engine?.requestQuit());
  }
  retry.onclick = () => {
    try { sessionStorage.setItem(restoreKey, '1'); } catch {}
    const next = new URL(location.href);
    next.searchParams.set('graphics','safe');
    if (next.href === location.href) location.reload();
    else location.replace(next.href);
  };
})();
