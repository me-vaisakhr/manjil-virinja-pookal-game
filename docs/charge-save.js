// The game uses Godot's IDBFS mount. Work with its file records before the
// engine starts so an in-memory copy cannot undo a repair in this tab.
const STORE = 'FILE_DATA';
const SAVE = '/userfs/monsoon223.json';
const BACKUP = '/userfs/monsoon223.charge-backup.json';
const decoder = new TextDecoder('utf-8', {fatal:true, ignoreBOM:true});
const encoder = new TextEncoder();
const types = ['Pedestrian','Vehicle damage','Cart damage','Property damage'];

function requireValid(ok) {
  if (!ok) throw new Error('This save has an unexpected format. It was left untouched.');
}

function source(record) {
  requireValid(record && record.timestamp instanceof Date && Number.isFinite(+record.timestamp)
    && (record.mode & 0xf000) === 0x8000 && record.contents instanceof Uint8Array);
  return decoder.decode(record.contents);
}

// Index the case objects in the original text. Re-encoding the whole save
// through JS would round some 64-bit game values, even outside the ledger.
function bounds(raw) {
  let depth=0, field='', inLedger=false, first=-1, start=-1;
  const rows=[];
  for (const token of raw.matchAll(/"(?:[^"\\]|\\.)*"|[{}\[\]:,]/g)) {
    const s=token[0], i=token.index;
    if (s[0]==='"') {
      if (depth<=2 && token.input.slice(i+s.length).trimStart().startsWith(':')) field=JSON.parse(s);
    } else if (s==='{' || s==='[') {
      if (depth===1 && field==='incidents' && s==='{') inLedger=true;
      if (inLedger && depth===2 && field==='cases' && s==='[') first=i+1;
      if (first>=0 && depth===3 && s==='{') start=i;
      depth++;
      field='';
    } else if (s==='}' || s===']') {
      depth--;
      if (first>=0 && depth===3 && start>=0) { rows.push(raw.slice(start,i+1)); start=-1; }
      if (first>=0 && depth===2) return {first,end:i,rows};
      if (depth===1) inLedger=false;
    } else if (s===',') field='';
  }
  requireValid(false);
}

export function inspect(raw) {
  const save=JSON.parse(raw);
  requireValid(save && Number.isFinite(save.cash) && Number.isFinite(save.day)
    && ['x','z','bike_x','bike_z','jobs','flags','mins'].every(k=>Object.hasOwn(save,k)));
  const ledger=save.incidents;
  if (ledger==null) return {day:save.day,cash:save.cash,paid:0,cases:[]};
  requireValid(Array.isArray(ledger.cases) && ledger.cases.length<=16
    && Number.isSafeInteger(ledger.paid) && ledger.paid>=0);
  const ids=new Set();
  for (const c of ledger.cases) {
    requireValid(c && types.includes(c.kind) && Number.isSafeInteger(c.id) && c.id>0 && !ids.has(c.id)
      && Number.isSafeInteger(c.fee) && c.fee>0 && Number.isFinite(c.day)
      && Number.isFinite(c.x) && Number.isFinite(c.z));
    ids.add(c.id);
  }
  return {day:save.day,cash:save.cash,paid:ledger.paid,cases:ledger.cases,receipt:ledger.last_payment};
}

export function removeReports(raw, ids) {
  const {cases}=inspect(raw);
  const remove=new Set(ids);
  requireValid(remove.size>0 && remove.size===ids.length && ids.every(id=>cases.some(c=>c.id===id)));
  const {first,end,rows}=bounds(raw);
  requireValid(rows.length===cases.length && rows.every((r,i)=>JSON.stringify(JSON.parse(r))===JSON.stringify(cases[i])));
  const updated=raw.slice(0,first)+rows.filter((_,i)=>!remove.has(cases[i].id)).join(',')+raw.slice(end);
  const expected=JSON.parse(raw);
  expected.incidents.cases=cases.filter(c=>!remove.has(c.id));
  requireValid(JSON.stringify(expected)===JSON.stringify(JSON.parse(updated)));
  return updated;
}

function openFiles() {
  return new Promise((resolve,reject)=>{
    const req=indexedDB.open('/userfs');
    // Never initialize an empty database or try to upgrade an engine.
    req.onupgradeneeded=()=>{ req.transaction.abort(); resolve(null); };
    req.onerror=()=>reject(req.error);
    req.onsuccess=()=>{
      const db=req.result;
      if (!db.objectStoreNames.contains(STORE)) { db.close(); resolve(null); return; }
      resolve(db);
    };
  });
}

function undoSource(record,backup,raw) {
  if (!backup || +record.timestamp!==backup.repairedAt || !Array.isArray(backup.removed)) return null;
  try {
    const before=source(backup);
    if (removeReports(before,backup.removed)===raw) return before;
  } catch {} // An older or unrelated backup must never replace the current game.
  return null;
}

async function files(write,work) {
  const db=await openFiles();
  if (!db) {
    if (write) throw new Error('Save unavailable. Reopen this page in the original browser.');
    return null;
  }
  try {
    return await new Promise((resolve,reject)=>{
      const tx=db.transaction(STORE,write?'readwrite':'readonly');
      const store=tx.objectStore(STORE);
      const current=store.get(SAVE), backup=store.get(BACKUP);
      let result,failure;
      // IDB requests run in order. Both reads, the stale check, backup
      // and replacement share the same transaction with no async gaps.
      backup.onsuccess=()=>{
        try { result=work(store,current.result,backup.result); }
        catch (e) { failure=e; tx.abort(); }
      };
      tx.oncomplete=()=>resolve(result);
      tx.onabort=()=>reject(failure || tx.error || new Error('Save storage is unavailable.'));
    });
  } finally { db.close(); }
}

export function readSave() {
  return files(false,(_,record,backup)=>{
    if (!record) return null;
    const raw=source(record);
    return {...inspect(raw),raw,time:+record.timestamp,canUndo:undoSource(record,backup,raw)!==null};
  });
}

export async function changeSave(snapshot,ids,{undo=false}={}) {
  const intended=await files(true,(store,record,backup)=>{
    if (!record || +record.timestamp!==snapshot.time || source(record)!==snapshot.raw)
      throw new Error('Your save changed. Close the game and check the reports again.');
    const stamp=new Date(Math.max(Date.now(),snapshot.time+1));
    let updated;
    if (undo) {
      updated=undoSource(record,backup,snapshot.raw);
      if (!snapshot.canUndo || updated===null) throw new Error('A newer save prevents undo.');
      store.delete(BACKUP);
    } else {
      updated=removeReports(snapshot.raw,ids);
      store.put({...record,removed:ids,repairedAt:+stamp,timestamp:stamp},BACKUP);
    }
    store.put({...record,contents:encoder.encode(updated),timestamp:stamp},SAVE);
    return updated;
  });
  const checked=await readSave();
  if (checked?.raw!==intended) throw new Error('Could not verify the new balance. Close other game tabs and check again.');
  return checked;
}
