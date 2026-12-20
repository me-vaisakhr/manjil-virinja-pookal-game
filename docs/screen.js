(() => {
  const root=document.documentElement, btn=document.querySelector('#expand');
  const dialog=document.querySelector('#install');
  const handheld = navigator.maxTouchPoints>0 || new URL(location.href).searchParams.get('touch')==='1';
  root.classList.toggle('handheld',handheld);
  const full=()=>document.fullscreenElement || document.webkitFullscreenElement;
  const standalone=matchMedia('(display-mode: standalone)').matches || navigator.standalone;
  const lock=async()=>{try {if(handheld) await screen.orientation?.lock?.('landscape');}catch{}};
  function update(){
    const active=!!full();
    btn.hidden=!!standalone;
    btn.title=active?'Exit fullscreen':'Enter fullscreen';
    btn.setAttribute('aria-label',btn.title);
    btn.querySelector('path').setAttribute('d',active?
      'M4 9h5V4m11 5h-5V4M9 20v-5H4m11 5v-5h5':
      'M9 4H4v5m11-5h5v5M4 15v5h5m11-5v5h-5');
    if(active)lock();
    else try{screen.orientation?.unlock?.();}catch{}
  }
  btn.onclick=async()=>{
    window.dispatchEvent(new Event('kadavu-reset'));
    if(full()){
      await (document.exitFullscreen || document.webkitExitFullscreen).call(document);
      return;
    }
    try{
      await (root.requestFullscreen || root.webkitRequestFullscreen).call(root);
    }catch{
      dialog.querySelector('p').textContent=/iPhone|iPad|iPod/.test(navigator.userAgent)||navigator.platform==='MacIntel'&&handheld?
        'In Safari, tap Share, then Add to Home Screen. Choose Open as Web App if shown. Launch Kadavu from your Home Screen and turn your phone sideways.':
        'This browser cannot enter fullscreen here. Open the game in your browser and choose Install or Add to Home Screen.';
      dialog.showModal();
    }
  };
  dialog.addEventListener('close',()=>document.getElementById('canvas').focus());
  for(const type of ['fullscreenchange','webkitfullscreenchange'])document.addEventListener(type,update);
  const portrait=matchMedia('(orientation: portrait)');
  portrait.addEventListener('change',()=>window.dispatchEvent(new Event('kadavu-reset')));
  update();
  if(standalone)lock();
})();
