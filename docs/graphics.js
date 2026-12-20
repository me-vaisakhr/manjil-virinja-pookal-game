// Apply the budget before Godot allocates the first drawing buffer.
(() => {
  const phone = navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches;
  const safe = new URL(location.href).searchParams.get('graphics') === 'safe';
  const canvas = document.getElementById('canvas');
  const panel = document.getElementById('graphics-lost');
  const retry = document.getElementById('graphics-retry');
  const state = window.KadavuGraphics = {
    lost: false,
    args: safe ? ['--','--safe-gpu'] : phone ? ['--','--phone'] : [],
    pixelRatio() {
      const ratio = window.devicePixelRatio || 1;
      if (!phone && !safe) return ratio;
      const pixels = Math.max(1, innerWidth * innerHeight);
      return Math.min(ratio, safe ? 1 : 1.5, Math.sqrt((safe ? 500000 : 900000) / pixels));
    }
  };
  canvas.addEventListener('webglcontextlost', event => {
    event.preventDefault();
    event.stopImmediatePropagation();
    if (state.lost) return;
    state.lost = true;
    panel.hidden = false;
    if (safe) {
      panel.querySelector('p').textContent = 'Graphics stopped even in compatibility mode. Close other tabs before retrying.';
      retry.textContent = 'Reload game';
    }
    retry.focus();
    state.engine?.requestQuit();
  }, {capture:true});
  retry.onclick = () => {
    const next = new URL(location.href);
    next.searchParams.set('graphics','safe');
    if (next.href === location.href) location.reload();
    else location.replace(next.href);
  };
})();
