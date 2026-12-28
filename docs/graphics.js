// Apply the budget before Godot allocates the first drawing buffer.
(() => {
  const iphone = /iPhone|iPod/.test(navigator.userAgent || '');
  const phone = iphone || (navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches);
  const requested = new URL(location.href).searchParams.get('graphics');
  let safe = requested === 'safe' || (iphone && requested !== 'standard');
  let canvas = document.getElementById('canvas');
  const panel = document.getElementById('graphics-lost');
  const retry = document.getElementById('graphics-retry');
  const copy = document.getElementById('graphics-copy');
  const downloads = typeof AbortController === 'function' ? new AbortController() : null;
  // Measure only time spent waiting for network data. An intentionally
  // slow consumer (Wasm compiler, gzip or a hidden tab) isn't a stall.
  async function receive(operation) {
    let timer, failure;
    const arm = () => {
      clearTimeout(timer);
      if (!document.hidden) timer = setTimeout(() => {
        if (document.hidden) return;
        failure = new Error('Download stalled for 60 seconds. Check your connection and try again.');
        failure.name = 'TimeoutError';
        downloads.abort(failure);
      }, 60000);
    };
    arm();
    document.addEventListener?.('visibilitychange', arm);
    try {return await operation;}
    catch (err) {throw failure || downloads.signal.reason || err;}
    finally {
      clearTimeout(timer);
      document.removeEventListener?.('visibilitychange', arm);
    }
  }
  async function fetchAsset(url, options) {
    if (!downloads || typeof ReadableStream !== 'function') return fetch(url,options);
    const response = await receive(fetch(url,{...options,signal:downloads.signal}));
    if (!response.ok || !response.body) return response;
    const reader = response.body.getReader();
    const body = new ReadableStream({
      async pull(controller) {
        const chunk = await receive(reader.read());
        if (chunk.done) controller.close();
        else controller.enqueue(chunk.value);
      },
      cancel(reason) {return reader.cancel(reason);}
    },{highWaterMark:0});
    return new Response(body,{headers:response.headers,status:response.status});
  }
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
  if (iphone && safe) args.push('--iphone-start');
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
    iphone,
    recovering: args.includes('--restore-table'),
    lost: false,
    signal: downloads?.signal,
    fetchAsset,
    stopDownloads() {downloads?.abort();},
    needsBrowser: false,
    args,
    useCompatibility() {
      state.recovering = true;
      if (safe) return;
      safe = true;
      desktopSafe = !phone;
      args.splice(0, args.length, '--', '--safe-gpu');
      if (desktopSafe) args.push('--desktop-safe');
      if (iphone) args.push('--iphone-start');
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
        // The exported Emscripten runtime prints this exact prefix before
        // aborting. Keep it distinct from a driver or WebGL failure.
        if (/^Aborted\(/.test(line)) {
          interrupt('WebAssembly aborted', true);
          return;
        }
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
  window.addEventListener?.('error', event => {
    // A fatal Wasm trap in the animation loop can occur after start()
    // already resolved. Ignore errors outside the running game script.
    if (state.lost || !state.engine || !window.WebAssembly?.RuntimeError ||
        !(event.error instanceof window.WebAssembly.RuntimeError)) return;
    if (event.filename?.split('?')[0] === new URL('index.js',location.href).href)
      interrupt('WebAssembly runtime error', true);
  });
  function onLoss(event) {
    // preventDefault opts into reallocating a drawing buffer. This export
    // cannot rebuild Godot's invalid GL objects, so retire the context.
    event.stopImmediatePropagation();
    interrupt();
  }
  function interrupt(reason = 'WebGL context lost', aborted = false) {
    if (state.lost) return;
    state.lost = true;
    window.KadavuSlate?.close();
    downloads?.abort();
    const boot = window.KadavuLoading;
    const last = boot?.lastStage?.();
    boot?.interrupt?.(reason);
    if (window.KadavuVehicles) window.KadavuVehicles.playable = false;
    window.KadavuSettings?.stop();
    window.KadavuTouch?.stop();
    window.KadavuType?.clear();
    panel.hidden = false;
    // Keep the failure distinguishable in a phone screenshot. Nothing is
    // sent to a server or stored with the player's save.
    const elapsed = playableAt === null ? 'Loading' : Math.round((Date.now() - playableAt) / 1000) + 's in game';
    panel.querySelector('small').textContent = [reason, safe ? 'Compatibility' : 'Standard', preset,
      canvas.width + '×' + canvas.height, elapsed].join(' · ');
    if (last) panel.querySelector('small').textContent += ' · ' + last;
    if (aborted) {
      document.getElementById('graphics-title').textContent = 'Game engine stopped';
      panel.querySelector('p').textContent = 'The engine could not continue. Copy the details before leaving. You can restart from your last save.';
      retry.textContent = iphone ? 'Return to start' : 'Restart in compatibility mode';
    } else if (iphone && safe) {
      panel.querySelector('p').textContent = state.recovering
        ? 'Graphics stopped again on the lighter settings. Copy the details before leaving. Returning to the start screen keeps your last save.'
        : 'The game stopped drawing. Try a shorter view distance and lower 3D resolution from your last save.';
      retry.textContent = state.recovering ? 'Return to start' : 'Choose lighter settings';
    } else if (safe) {
      panel.querySelector('p').textContent = 'The browser stopped rendering the game. Reload to try again from your last save.';
      retry.textContent = 'Reload game';
    }
    if (copy && boot?.report) {
      copy.hidden = false;
      copy.onclick = async () => {
        const report = panel.querySelector('small').textContent + '\n' + boot.report();
        try {
          await navigator.clipboard.writeText(report);
          copy.textContent = 'Details copied';
        } catch {
          // Local phone tests often use an HTTP origin without clipboard access.
          const field = document.getElementById('graphics-details');
          field.value = report;
          field.hidden = false;
          field.focus();
          field.select();
          copy.textContent = 'Select details';
        }
      };
    }
    retry.focus();
    queueMicrotask(() => {
      // A loss can arrive before callMain installs Godot's quit callback.
      const engine = state.engine;
      state.engine = null;
      if (aborted) return;
      try { engine?.requestQuit(); } catch (error) { console.warn('Renderer stopped', error); }
    });
  }
  retry.onclick = () => {
    if (!state.lost || retry.disabled) return;
    retry.disabled = true;
    try { sessionStorage.setItem(restoreKey, '1'); } catch {}
    const next = new URL(location.href);
    next.searchParams.set('graphics','safe');
    if (next.href === location.href) location.reload();
    else location.replace(next.href);
  };
})();
