// Animate on the compositor so the pictures can change even during synchronous WASM work.
window.KadavuLoading = (() => {
  const byId = id => document.getElementById(id);
  const overlay = byId('loading'), gallery = byId('gallery');
  const track = overlay.querySelector('.track');
  const cards = JSON.parse(byId('features').textContent);
  const interval = 5800, duration = interval * cards.length;
  const reduce = matchMedia('(prefers-reduced-motion: reduce)');
  const animations = [];
  let paused = reduce.matches, current = -1, timer;
  const pages = cards.map((card, i) => {
    const page = document.createElement('article');
    page.innerHTML = '<img alt=""><div class="caption"><div class="tag"></div><h1></h1><p></p><div class="tip"><kbd></kbd><span></span></div></div>';
    const image = page.querySelector('img');
    image.fetchPriority = i ? 'low' : 'high';
    image.src = card.image+'.webp';
    for (const [selector, key] of Object.entries({'.tag':'tag', h1:'title', p:'detail', kbd:'key', span:'action'})) {
      page.querySelector(selector).textContent = card[key];
    }
    gallery.appendChild(page);
    const fraction = 1/cards.length, fade = 750/duration;
    // All slides share one timeline. The incoming picture fades up before the old one disappears.
    const timing = {duration, iterations:Infinity, delay:(i-cards.length)*interval};
    animations.push(page.animate([
      {opacity:1,offset:0},{opacity:1,offset:fraction-fade},
      {opacity:0,offset:fraction},{opacity:0,offset:1-fade},{opacity:1,offset:1}
    ],timing));
    animations.push(image.animate([
      {transform:'scale(1.015)',offset:0},{transform:'scale(1.065)',offset:fraction},
      {transform:'scale(1)',offset:1-fade},{transform:'scale(1.015)',offset:1}
    ],timing));
    return page;
  });
  const index = () => Math.floor((animations[0].currentTime || 0)/interval)%cards.length;
  function count() {
    const slide = index();
    if (current === slide) return;
    current = slide;
    const number = n => String(n).padStart(2,'0');
    byId('counter').innerHTML = '<span>'+number(slide+1)+'</span> / '+number(cards.length);
    pages.forEach((page,i) => page.setAttribute('aria-hidden',String(i!==slide)));
  }
  function seek(i) {
    for (const a of animations) a.currentTime = ((i + cards.length)%cards.length)*interval;
    count();
  }
  function sync() {
    clearInterval(timer);
    for (const a of animations) paused || overlay.hidden ? a.pause() : a.play();
    if (!paused && !overlay.hidden) timer = setInterval(count,150);
    byId('toggle').setAttribute('aria-label',paused?'Play slideshow':'Pause slideshow');
    byId('symbol').setAttribute('d',paused?'M7 5l11 7-11 7Z':'M8 5v14M16 5v14');
    count();
  }
  byId('prev').onclick = () => seek(index()-1);
  byId('next').onclick = () => seek(index()+1);
  byId('toggle').onclick = () => {
    paused = !paused;
    if (paused) seek(index());
    sync();
  };
  window.addEventListener('keydown', event => {
    if (overlay.hidden || !['ArrowRight','ArrowLeft'].includes(event.key)) return;
    event.preventDefault();
    seek(index()+(event.key==='ArrowRight'?1:-1));
  });
  function progress(label, value, bytes='') {
    const percent = Math.min(100, Math.max(0,value*100));
    if (byId('status').textContent !== label) byId('status').textContent = label;
    byId('percent').textContent = Math.floor(percent)+'%';
    byId('bytes').textContent = bytes;
    track.style.setProperty('--loaded',percent+'%');
    track.setAttribute('aria-valuenow',String(Math.floor(percent)));
  }
  sync();
  return {
    progress,
    show(motion) {
      paused = paused || !motion || reduce.matches;
      progress('Opening the map',0);
      overlay.hidden = false;
      seek(index()+1);
      sync();
    },
    hide() {
      overlay.hidden = true;
      sync();
      byId('canvas').focus();
    },
    error(message) {
      byId('status').textContent = message;
      byId('bytes').hidden = byId('percent').hidden = track.hidden = true;
      byId('retry').hidden = false;
    }
  };
})();
