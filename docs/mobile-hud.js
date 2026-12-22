(() => {
  if (!window.KadavuTouch) return;
  const pad = document.getElementById('pad');
  function add(parent, tag, id) {
    const el = document.createElement(tag);
    if (id) el.id = id;
    parent.append(el);
    return el;
  }
  const type = add(pad,'div','phone-type');
  const tray = add(pad,'div','context-actions');
  const info = add(tray,'div','phone-notice');
  const actions = add(tray,'div','phone-options');
  const follow = add(pad,'button','phone-follow');
  follow.dataset.key='5';
  follow.hidden=true;
  const slate=add(pad,'section','tea-slate');
  slate.hidden=true;
  const heading=add(slate,'div','tea-heading');
  const title=add(heading,'strong');
  const purse=add(heading,'span');
  const back=add(heading,'button');
  back.dataset.key='Escape';
  back.textContent='Back';
  const subtitle=add(slate,'div','tea-subtitle');
  const menuGrid=add(slate,'div','tea-options');
  const dishes=[];
  function renderMenu(data) {
    slate.hidden=!data;
    if(!data) return;
    const [name,note,cash,items]=data;
    title.textContent=name;
    subtitle.textContent=note;
    purse.textContent='₹'+cash;
    menuGrid.dataset.short=String(items.length<=3);
    items.forEach((item,i)=>{
      if(!dishes[i]){
        const button=add(menuGrid,'button');
        dishes.push({button,name:add(button,'span'),cost:add(button,'b')});
      }
      const row=dishes[i];
      row.name.textContent=item.label;
      row.button.disabled=!item.enabled;
      row.button.dataset.key=item.enabled?'1234567890AB'[i]:'';
      row.cost.textContent=item.price==null?'›':item.stock===0?'Sold out':
        item.price?'₹'+item.price:item.free_label||'Free';
    });
    while(dishes.length>items.length) dishes.pop().button.remove();
  }
  const prefix = /^(SPACE|Space|Enter|Esc|[A-Z0-9])\s+(?=\D)/;
  const names = {E:'Use',Space:'Jump',SPACE:'Jump',Esc:'Back',Enter:'OK',Q:'Hail',V:'View',N:'Sound',M:'Map',H:'Help',I:'Bag',Y:'Garage',U:'Repair',X:'Door',R:'Rescue',B:'Horn',T:'Gear',G:'Route',L:'Lights'};
  function clean(s) {
    if (s.includes("Rajan needs a tiffin runner")) return "More · Trails · Run tiffins for up to ₹18";
    if (/^F6 +/.test(s)) return 'More · Christmas & village visits';
    s=s.trim();
    if (/^I +Bag.*Garage/.test(s)) return 'More · Bag, map & garage';
    // The welcome hint already covers these actions. Keep the centre clear.
    if (/^I +Bag.*Interact/.test(s)) return '';
    if (/^V +Cabin.*Map/.test(s)) return 'More · View, map & help';
    if (/^(?:V +Cabin.*Drive|W +(?:A +)?S +(?:D +)?Drive.*(?:Brake|Steer)|W +Throttle.*Steer)/.test(s))
      return 'Use the stick to drive · More for ignition & gears';
    if (/^W +Pedal/.test(s)) return 'Push up to pedal · Hold Brake to stop';
    if (/^Automatic +W/.test(s)) return 'Automatic · Push up to drive, down to reverse';
    if (/^Manual +J/.test(s)) return 'Manual · Shift with Down and Up in More';
    if (/^W +S +Paddle|^G +Choose a landing/.test(s)) return 'Paddle with the stick · More for routes';
    if (/^Space +Brake.*Cab/.test(s)) return 'Hold Brake to stop · More for cabin view';
    if (/^J +Down.*Throttle/.test(s)) return 'Push up to accelerate, down to brake';
    if (/^W ?A ?S ?D/.test(s)) return 'Move to walk · Push farther to run';
    if (/^Shift +N/.test(s)) return 'Sound';
    if (/^I +Ignition/.test(s)) return 'More · Ignition & gears';
    if (/^N +/.test(s)) return s.slice(1).trim();
    if (s==='E') return 'Use';
    return s.replace(/Brake with Space|Hold Space to slow down/g,'Hold Brake')
      .replace(/with X on that side/,'using Door on that side')
      .replace(/G selects a destination/,'Select your destination in More')
      .replace(/with the mouse or arrow keys/,'by swiping')
      .replace(/\bA +D +Steer/g,'Steer with the stick')
      .replace(/\b(?:Press|Hit|Hold|Tap) +(Space|SPACE|Enter|Esc|[A-Z])\b/gi,
        (_,k)=>'Tap '+(names[k]||'More'))
      .replace(/\bShift +N\b/g,'Sound').replace(/\bW +S\b/g,'Move')
      .replace(/\bJ *\/ *K\b/g,'Gears').replace(/\bSPACE\b/g,'Jump')
      .replace(/(^|[·•/]\s*|\s{2,})(?:[A-Z]|Enter|ESC|Esc|Shift|Tab)\s+(?=[A-Za-z])/g,'$1')
      .replace(/^5\s+Follow /,'Follow ').replace(/\s+/g,' ').trim();
  }
  let lastAction, lastNotice;
  const controls=[];
  function prompts(action,notice) {
    if (action!==lastAction) {
      lastAction=action;
      // Keep the same button while a percentage or timer changes. Only the
      // detail text changes, so a held action stays visually pressed.
      let count=0,detail='';
      for (const part of action.trim().split(/\s*[·•]\s*|\s{2,}(?=[A-Z] +[A-Za-z])/)) {
        if (!part) continue;
        const match=part.match(prefix);
        if (!match && count) {
          detail+=(detail?' · ':'')+clean(part);
          continue;
        }
        if (count) updateDetail(controls[count-1],detail);
        detail='';
        const key=match?.[1]||'E';
        if (!controls[count]) {
          const button=add(actions,'button');
          controls.push({button,label:add(button,'span'),status:add(button,'small')});
        }
        const {button,label}=controls[count++];
        const code=key==='SPACE'?'Space':key==='Esc'?'Escape':key;
        if (button.dataset.key!==code) button.dataset.key=code;
        const verb=clean(part.slice(match?.[0].length||0));
        if (label.textContent!==verb) label.textContent=verb;
      }
      if (count) updateDetail(controls[count-1],detail);
      while(controls.length>count) controls.pop().button.remove();
    }
    if (notice!==lastNotice) {
      lastNotice=notice;
      info.textContent=clean(notice);
    }
  }
  function updateDetail({status},text) {
    if (status.textContent!==text) status.textContent=text;
  }
  // These bounds share the game's logical coordinates (including its
  // compass and energy meter). Keep text out of the neighbouring graphics.
  function availableWidth(x,y,w,h,center) {
    if (center) return Math.min(.96*w,2*Math.min(x,w-x));
    if (x===50 && y<=119) return 392;
    if (x===w-294 && y<=121) return 167;
    if (x===50 && y===h-47) return 68;
    if (Math.abs(x-w/2+80)<1 && (y===54 || y===77)) return 213;
    return w-x;
  }
  function labelText(x,y,text,w) {
    if (x===w-294 && y===59)
      return clean(text).replace(/\s*\/\s*DAY\s*/,' · ');
    if (x===w-294 && y===121) return clean(text).replace(/ · (Day|Night)$/,'');
    return clean(text);
  }
  // Reuse native text nodes. A moving marker only changes its own position.
  const rows=[];
  let lastWidth,lastHeight,lastInset;
  // Godot draws the card backgrounds, so measure the cutout once per
  // viewport change and use the same logical offset for the DOM labels.
  function leftInset() {
    return (parseFloat(getComputedStyle(pad).paddingLeft)||0)/Math.max(1,innerWidth);
  }
  window.KadavuHUD={leftInset,paint(raw) {
    const [w,h,labels,action,notice,mode='foot',menu,inset=0]=JSON.parse(raw);
    if (menu || !slate.hidden) renderMenu(menu);
    window.KadavuTouch.mode?.(mode);
    const resized=w!==lastWidth || h!==lastHeight || inset!==lastInset;
    lastWidth=w;lastHeight=h;lastInset=inset;
    prompts(action,notice);
    let followLabel='';
    while(rows.length>labels.length) rows.pop().node.remove();
    labels.forEach(([x,y,text,size,color,center],i)=>{
      // Workday draws a shortcut and a label in separate calls. Make the
      // whole strip a single target and leave ordinary numeric labels alone.
      if (x===46 && y===173 && text==='5') text='';
      if (x===71 && y===173 && text.startsWith('Follow ')) {
        // Vehicle details belong to the expanded tracking card. Keep
        // the narrow tap target legible when a driver is in reach.
        followLabel=text.split(' · ')[0];
        text='';
      } else if (x===316 && y===174 && text.includes('Stop')) {
        followLabel='Stop';
        text='';
      }
      const row=rows[i] ||= {node:add(type,'span')};
      const style=row.node.style;
      const changed=resized || row.x!==x || row.y!==y || row.center!==center || row.size!==size;
      if(row.text!==text || resized) {
        row.text=text;
        row.node.textContent=labelText(x,y,text,w);
      }
      if(changed) {
        Object.assign(row,{x,y,center,size});
        const task=x===50 && (y===57 || y===93 || y===119);
        const tracking=x===49 && (y===174 || y===204 || y===261) || y===232 && x>=49 && x<420;
        style.left=(x+(!center && (task || tracking)?inset:0))*100/w+'%';
        style.top=y*100/h+'%';
        const meter=x===50 && y===h-47;
        const scale=(meter?17:size*1.06)*100/h;
        style.fontSize=meter?'calc(var(--unit)*'+scale+')':'max(9px,calc(var(--unit)*'+scale+'))';
        style.transform=center?'translate(-50%,-85%)':'translateY(-85%)';
        style.maxWidth=availableWidth(x,y,w,h,center)*100/w+'%';
      }
      if(row.color!==color) {style.color='#'+color; row.color=color;}
    });
    if (followLabel!==follow.textContent || resized) {
      follow.hidden=!followLabel;
      follow.textContent=followLabel;
      const stop=followLabel==='Stop';
      follow.style.top=(stop?167:166)*100/h+'%';
      follow.style.left=(inset+(stop?310:29))*100/w+'%';
      follow.style.width=(stop?130:308)*100/w+'%';
    }
  }};
})();

// Optional on-device frame pacing readout. No network or storage.
(() => {
  if (!window.KadavuTouch || new URL(location.href).searchParams.get('stats')!=='1') return;
  const pad=document.getElementById('pad');
  const meter=document.createElement('output');
  meter.id='frame-meter';
  pad.append(meter);
  let last=0, start=0, peak=0, count=0;
  function sample(t) {
    if (pad.hidden || document.hidden || !last) {
      start=last=t;
      peak=count=0;
    } else {
      peak=Math.max(peak,t-last);
      count++;
      last=t;
      if(t-start>=2000) {
        meter.textContent=Math.round(1000*count/(t-start))+' FPS · Longest frame '+Math.round(peak)+' ms';
        peak=count=0;
        start=t;
      }
    }
    requestAnimationFrame(sample);
  }
  document.addEventListener('visibilitychange',()=>{last=0});
  requestAnimationFrame(sample);
})();
