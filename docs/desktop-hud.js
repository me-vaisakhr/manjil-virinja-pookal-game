// Keep glyphs at the browser's display resolution even if Godot has to
// shrink its framebuffer. SVG uses the same baseline and units as draw_string.
(() => {
  if (window.KadavuTouch || !document.createElementNS) return;
  const svg = name => document.createElementNS('http://www.w3.org/2000/svg', name);
  const layer = svg('svg');
  layer.setAttribute('aria-hidden', 'true');
  layer.setAttribute('preserveAspectRatio', 'none');
  // The lobby icons use outlined strokes. Text must use only its own fill.
  layer.style.cssText = 'stroke:none;stroke-width:0;position:fixed;inset:0;width:100%;height:100%;pointer-events:none;overflow:hidden;white-space:pre;font:550 16px system-ui,sans-serif;text-shadow:0 1px 1px #09181180';
  document.getElementById('canvas').after(layer);
  let last = [];
  let view = '';
  window.KadavuType = {
    clear() {
      layer.replaceChildren();
      last = [];
    },
    paint(encoded) {
      if (window.KadavuGraphics?.lost) return;
      const [width, height, lines] = JSON.parse(encoded);
      const bounds = '0 0 ' + width + ' ' + height;
      if (bounds !== view) layer.setAttribute('viewBox', view = bounds);
      for (let i = 0; i < lines.length; i++) {
        const [x, y, text, size, color, anchor] = lines[i];
        const prev = last[i] || [];
        let node = layer.children[i];
        if (!node) layer.append(node = svg('text'));
        if (prev[0] !== x) node.setAttribute('x', x);
        if (prev[1] !== y) node.setAttribute('y', y);
        if (prev[2] !== text) node.textContent = text;
        if (prev[3] !== size) node.setAttribute('font-size', size);
        if (prev[4] !== color) node.setAttribute('fill', '#' + color);
        if (prev[5] !== anchor) node.setAttribute('text-anchor', anchor);
      }
      while (layer.children.length > lines.length) layer.lastChild.remove();
      last = lines;
    }
  };
})();
