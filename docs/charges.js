import {readSave, changeSave} from './charge-save.js';

const $=id=>document.getElementById(id);
const money=value=>'₹'+value.toLocaleString('en-IN');
const total=rows=>rows.reduce((sum,row)=>sum+row.fee,0);
const reported=c=>c.reported!==false || c.surrendered===true;
const amounts=rows=>total(rows.filter(reported));
const landmarks=[
  [-86,0,'the police station'],[-74,-17.2,'the hospital'],[-5.18,5,'the chayakada'],
  [8,-17.59,'the grocery shop'],[46,-22.64,'the post office'],[-7.1,23,'home'],[-7.1,-36,'the school']
];
function locationOf(c) {
  let distance=Infinity,place;
  for (const [x,z,name] of landmarks) {
    const len=Math.hypot(c.x-x,c.z-z);
    if (len<distance) {
      distance=len;
      const direction=['E','SE','S','SW','W','NW','N','NE'][(Math.round(4*Math.atan2(c.z-z,c.x-x)/Math.PI)+8)%8];
      place=len<3?'Near '+name:Math.round(len)+' m '+direction+' of '+name;
    }
  }
  return place;
}
let snapshot, busy=false;
function selected() {
  const ids=new Set([...$('list').querySelectorAll('input:checked')].map(el=>Number(el.value)));
  return snapshot.cases.filter(c=>ids.has(c.id));
}
function selection() {
  const rows=selected();
  $('clear').disabled=busy || !rows.length;
  $('clear').textContent=rows.length?'Clear '+rows.length+(rows.length===1?' duplicate':' duplicates')+' · '+money(total(rows)):'Clear selected charges';
  $('impact').textContent=rows.length?
    'Remaining due '+money(amounts(snapshot.cases)-amounts(rows))+' · Wallet stays at '+money(snapshot.cash)+'. A backup will be saved first.':
    'Your wallet stays the same. You can undo the last change before playing again.';
}
function row(c) {
  const label=document.createElement('label');
  label.className='row';
  label.innerHTML='<input type="checkbox"><span><b></b><span class="detail"></span><span class="detail"></span></span><strong></strong>';
  label.querySelector('input').value=c.id;
  const kind=c.kind==='Pedestrian'?'Pedestrian injury':c.kind;
  label.querySelector('b').textContent='#'+c.id+' · '+kind;
  const details=label.querySelectorAll('.detail');
  details[0].textContent='Day '+c.day+' · '+locationOf(c);
  const flags=[];
  if (!reported(c)) flags.push('Pending report');
  if (c.surrendered) flags.push('Released');
  if (c.left) flags.push('Includes '+money(Math.min(6,c.fee))+' for leaving the scene');
  if (c.helped) flags.push('Help given');
  if (c.exchanged) flags.push('Details exchanged');
  details[1].textContent=flags.join(' · ');
  label.querySelector('strong').textContent=money(c.fee);
  return label;
}
function notice(title,text,retry=true) {
  $('status').textContent=title;
  $('reason').textContent=text;
  $('retry').hidden=!retry;
  $('notice').hidden=false;
  $('form').hidden=$('result').hidden=$('amounts').hidden=true;
  $('back').hidden=false;
}
function render(data,outcome) {
  snapshot=data;
  if (!data) return notice('No Kadavu save here','Open this link in the same browser and profile where you played. Private browsing, the local server and the online game have separate saves.');
  $('wallet').textContent=money(data.cash);
  $('paid').textContent=money(data.paid);
  $('due').textContent=money(amounts(data.cases));
  $('amounts').hidden=false;
  $('notice').hidden=true;
  $('form').hidden=!data.cases.length;
  const receipt=data.receipt;
  $('last').hidden=!receipt?.amount;
  if (receipt?.amount) $('last').textContent='Last payment '+money(receipt.amount)+' · '+
    (receipt.count>1?receipt.count+' reports closed':'#'+receipt.id+(receipt.closed?' closed':' part paid'));
  $('list').replaceChildren(...data.cases.map(row));
  selection();
  $('result').hidden=!data.canUndo && !outcome && !!data.cases.length;
  $('back').hidden=!$('result').hidden;
  $('undo').hidden=!data.canUndo;
  if (!$('result').hidden) {
    $('outcome').textContent=outcome || (data.canUndo?'Last change saved':'No outstanding reports');
    $('message').textContent=(data.cases.length?money(amounts(data.cases))+' still due. ':'No charges remain. ')+
      (data.canUndo?'Your wallet is unchanged. Undo is available until the next game save.':'');
    if (outcome) $('result').focus();
  }
}
async function run(action) {
  if (busy) return;
  busy=true;
  for (const el of document.querySelectorAll('button,input')) el.disabled=true;
  try { await action(); }
  catch (e) {
    const message=e instanceof Error && e.constructor===Error?e.message:'Open the link in your usual browser, allow site storage, then check again.';
    notice('Couldn’t verify the save',message);
  } finally {
    busy=false;
    for (const el of document.querySelectorAll('button,input')) el.disabled=false;
    if (!$('form').hidden) selection();
  }
}
function load() { return run(async()=>render(await readSave())); }
$('form').onchange=selection;
$('form').onsubmit=event=>{
  event.preventDefault();
  const rows=selected();
  if (rows.length) run(async()=>render(await changeSave(snapshot,rows.map(c=>c.id)),
    'Cleared '+money(total(rows))+' · '+rows.map(c=>'#'+c.id).join(', ')));
};
$('undo').onclick=()=>run(async()=>render(await changeSave(snapshot,[],{undo:true}),'Previous reports restored'));
$('retry').onclick=load;
window.addEventListener('pageshow',e=>{ if(e.persisted) load(); });
load();
