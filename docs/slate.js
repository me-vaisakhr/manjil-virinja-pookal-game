// The board and its tools live on the game canvas. Use a real input only
// when writing a line, so the browser can handle Malayalam IME and paste.
(() => {
  const byId = id => document.getElementById(id);
  const editor = byId('slate-editor'), line = byId('slate-line');
  const counter = byId('slate-counter');
  const keys = new Map();
  const editingKeys = new Set();
  let active = false, pending = null;

  function focusGame() {
    if (!window.KadavuGraphics?.lost) byId('canvas').focus({preventScroll:true});
  }
  function reset() {
    if (window.KadavuGraphics?.lost) return;
    window.dispatchEvent(new Event('kadavu-reset'));
    // A player can hold a movement key while interacting. Its physical
    // keyup may go to the editor instead of the canvas.
    for (const [code,key] of keys) {
      byId('canvas').dispatchEvent(new KeyboardEvent('keyup',{code,key,bubbles:true,cancelable:true}));
    }
    keys.clear();
  }
  for (const type of ['keydown','keyup']) window.addEventListener(type, e => {
    // Submitting, tabbing or cancelling can move focus before keyup.
    if (type === 'keydown' && !e.repeat) editingKeys.delete(e.code);
    if (!pending && editingKeys.has(e.code)) {
      if (type === 'keyup') editingKeys.delete(e.code);
      e.stopImmediatePropagation();
      return;
    }
    if (pending || (active && e.key === 'F2')) {
      // Installed before the settings shortcut. Allow native editing,
      // including Enter to commit an IME candidate, without game hotkeys.
      e.stopImmediatePropagation();
      if (type === 'keydown') editingKeys.add(e.code);
      else editingKeys.delete(e.code);
      if (e.key === 'F2') e.preventDefault();
      if (type === 'keydown' && e.key === 'Escape' && !e.isComposing && e.keyCode !== 229) {
        e.preventDefault();
        finish(false);
      }
      return;
    }
    if (type === 'keyup') keys.delete(e.code);
    else if (e.target.id === 'canvas' && e.key !== 'F2') keys.set(e.code,e.key);
  }, true);
  // Godot also listens on window for these, regardless of keyboard focus.
  for (const type of ['paste','pointermove','mouseup']) {
    editor.addEventListener(type, event => event.stopPropagation());
  }

  function position() {
    const view = window.visualViewport;
    if (!pending || !view) return;
    editor.style.setProperty('--editor-y', view.offsetTop + view.height/2 + 'px');
    editor.style.setProperty('--editor-height', view.height + 'px');
  }
  window.visualViewport?.addEventListener('resize',position);
  window.visualViewport?.addEventListener('scroll',position);
  function count() {
    counter.textContent = line.value.length + ' / ' + line.maxLength;
  }
  function finish(submit) {
    if (!pending) return;
    const done = pending, value = line.value;
    pending = null;
    editor.close();
    focusGame();
    done(submit,submit ? value : '');
  }
  line.oninput = count;
  editor.querySelector('form').onsubmit = e => {e.preventDefault(); finish(true);};
  editor.querySelector('button[type=button]').onclick = () => finish(false);
  editor.oncancel = e => {e.preventDefault(); finish(false);};

  window.KadavuSlate = {
    open() {
      if (active || window.KadavuGraphics?.lost) return;
      active = true;
      document.body.classList.add('slate-open');
      focusGame();
      // Touch presses register their pointer after dispatching the Use key.
      queueMicrotask(reset);
    },
    type(callback,initial = '',recipient = '',limit = 80) {
      if (!active || pending) return;
      reset();
      pending = callback;
      byId('slate-title').textContent = recipient ? 'Kadavu P.O.  ·  To ' + recipient : 'Write on the blackboard';
      line.placeholder = recipient ? 'Your message…' : 'Tap to type…';
      editor.querySelector('button[type=submit]').textContent = recipient ? 'Review letter' : 'Write';
      editor.className = recipient ? 'inland' : '';
      line.maxLength = recipient ? limit : 80;
      line.value = initial.slice(0,line.maxLength);
      count();
      position();
      editor.showModal();
      // iOS can defer the keyboard outside a trusted tap. Leave the
      // labeled input visible and directly tappable in either case.
      line.focus({preventScroll:true});
      line.setSelectionRange(line.value.length,line.value.length);
    },
    close() {
      if (!active) return;
      active = false;
      pending = null;
      if (editor.open) editor.close();
      document.body.classList.remove('slate-open');
      focusGame();
      queueMicrotask(reset);
    }
  };
})();
