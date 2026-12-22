extends RefCounted
# Keep social history independent of pooled bodies, display names and active
# rooms. The same pupil can be unloaded at the school and reappear at home.
const TRAITS=["friendly","reserved","lively","practical"]
const WEIGHT={"met":0,"helped":2,"tutored":2,"heard":1,"respect":1,"disrupted":-2,"tried":0}
var records={}

static func id_for_school(index:int)->String:
 return "school/%d"%index

static func id_for_member(h,a)->String:
 if a.pupil>=0:return id_for_school(a.pupil)
 return "home/%s/%d"%[str(h.key) if h.has("key") else str(h.index),a.slot]

static func personality(id:String)->String:
 return TRAITS[id.hash()%TRAITS.size()]

func trust(id:String)->int:
 return records[id].trust if records.has(id) else 0

func when(id:String,event:String)->int:
 if not records.has(id):return -1
 return records[id].get(event,-1)

func recalled(id:String,event:String,day:int,days:int=3)->bool:
 var stamp=when(id,event)
 if stamp<0:return false
 var age=day-stamp/1440
 return age>=0 and age<=days

func remember(id:String,event:String,day:int,minute:float)->bool:
 if not WEIGHT.has(event) or id.is_empty():return false
 var stamp=day*1440+clampi(floori(minute),0,1439)
 var prev=when(id,event)
 if prev>=0 and (stamp<prev or (stamp-prev<10 if event=="disrupted" else stamp/1440==prev/1440)):return false
 if not records.has(id):records[id]={"trust":0}
 records[id][event]=stamp
 records[id].trust=clampi(trust(id)+WEIGHT[event],-5,5)
 return true

func snapshot():
 return records.duplicate(true)

func restore(data):
 records.clear()
 if not data is Dictionary:return
 for id in data:
  if not id is String or id.is_empty() or not data[id] is Dictionary:continue
  var r={"trust":0}
  for key in data[id]:
   var v=data[id][key]
   if not (v is int or v is float) or not is_finite(v):continue
   if key=="trust":r.trust=clampi(int(v),-5,5)
   elif WEIGHT.has(key) and v>=0:r[key]=int(v)
  if r.size()>1:records[id]=r
