extends RefCounted
# Keep social history independent of pooled bodies, display names and active
# rooms. The same pupil can be unloaded at the school and reappear at home.
const TRAITS=["friendly","reserved","lively","practical"]
const WEIGHT={"met":0,"helped":2,"tutored":2,"heard":1,"respect":1,"disrupted":-2,"tried":0}
var records={}
# A small circle per resident. Store each edge at both ends for local lookups
# and only once on disk. x = affinity, y = last exchange, z = today's events.
const CIRCLE=8
const MAX_PEOPLE=1024
const GREETED=1
const ARGUED=2
const MADE_UP=4
const NEWS_DAYS=2
const RELAY_DELAY=20
var bonds={}
var reports={}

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

func affinity(a:String,b:String)->int:
 return bonds[a][b].x if bonds.has(a) and bonds[a].has(b) else 0

func news(id:String,day:int)->Dictionary:
 var item=reports.get(id)
 if not item or item.received/1440>day or day-item.stamp/1440>NEWS_DAYS:return {}
 return {"source":item.source,"via":item.via,"event":item.event,"stamp":item.stamp}

# Prefer the newest incident. Only a witness can start a story. A close
# friend or relative may pass it on once, after time to meet separately.
func _tell(sender,listener,now,relay):
 var source=sender
 var event="tutored"
 var stamp=when(sender,event)
 if when(sender,"disrupted")>stamp:
  event="disrupted"
  stamp=when(sender,event)
 var heard=reports.get(sender)
 if relay and heard and heard.source==heard.via and heard.source!=listener and heard.stamp>stamp and now-heard.received>=RELAY_DELAY:
  source=heard.source
  event=heard.event
  stamp=heard.stamp
 if stamp<0 or stamp>now or now/1440-stamp/1440>NEWS_DAYS:return false
 if when(listener,event)>=stamp or (reports.has(listener) and reports[listener].stamp>=stamp):return false
 reports[listener]={"source":source,"via":sender,"event":event,"stamp":stamp,"received":now}
 return true

# Make room for new acquaintances without forgetting a pair's daily limit
# or replacing a close friend when the school yard gets busy.
func _replaceable(id,day):
 if not bonds.has(id) or bonds[id].size()<CIRCLE:return ""
 var victim=null
 var oldest=day*1440
 for other in bonds[id]:
  var edge=bonds[id][other]
  if absi(edge.x)<=1 and edge.y<oldest:
   oldest=edge.y
   victim=other
 return victim

func _link(a,b,edge):
 if not bonds.has(a):bonds[a]={}
 if not bonds.has(b):bonds[b]={}
 bonds[a][b]=edge
 bonds[b][a]=edge

func contact(a:String,b:String,day:int,minute:float,kind:String)->bool:
 if a==b or a.is_empty() or b.is_empty() or day<0 or not is_finite(minute):return false
 var now=day*1440+clampi(floori(minute),0,1439)
 var edge=Vector3i(0,-1,0)
 if bonds.has(a) and bonds[a].has(b):
  edge=bonds[a][b]
  if now<edge.y:return false
  if edge.y/1440<day:edge.z=0
 else:
  if kind=="apology" or bonds.size()+int(not bonds.has(a))+int(not bonds.has(b))>MAX_PEOPLE:return false
  var left=_replaceable(a,day)
  var right=_replaceable(b,day)
  if left==null or right==null:return false
  if left!="":
   bonds[left].erase(a)
   bonds[a].erase(left)
  if right!="":
   bonds[right].erase(b)
   bonds[b].erase(right)
 match kind:
  "disagreement":
   if edge.z&ARGUED:return false
   edge.z|=ARGUED
   edge.x=maxi(-3,edge.x-2)
  "apology":
   if edge.z&MADE_UP or (edge.x>=0 and not edge.z&ARGUED):return false
   edge.z|=MADE_UP|GREETED
   edge.x=mini(5,edge.x+1)
  _:
   if edge.z&ARGUED or edge.y==now:return false
   var fresh=not edge.z&GREETED
   if fresh:
    edge.x=mini(5,edge.x+1)
    edge.z|=GREETED
   if edge.x>0:
    var relay=edge.x>=2 or kind=="meal"
    var sent=_tell(a,b,now,relay)
    var received=_tell(b,a,now,relay)
    if not fresh and not sent and not received:return false
   elif not fresh:return false
 edge.y=now
 _link(a,b,edge)
 return true

func snapshot():
 var out=records.duplicate(true)
 var pairs=[]
 for a in bonds:
  for b in bonds[a]:
   if a<b:
    var edge=bonds[a][b]
    pairs.append([a,b,edge.x,edge.y,edge.z])
 if not pairs.is_empty():out["@pairs"]=pairs
 var stories=[]
 for listener in reports:
  var r=reports[listener]
  stories.append([listener,r.source,r.via,r.event,r.stamp,r.received])
 if not stories.is_empty():out["@stories"]=stories
 return out

static func _valid_id(id):
 return id is String and not id.is_empty() and id.length()<=100

static func _integer(v,low,high):
 return (v is int or v is float) and is_finite(v) and v>=low and v<=high and v==int(v)

func restore(data):
 records.clear()
 bonds.clear()
 reports.clear()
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
 # Old saves contain just the player history. Invalid rows can't create
 # extra acquaintances or invent a report without a matching source.
 var pairs=data.get("@pairs",[])
 if pairs is Array:
  for p in pairs:
   if not p is Array or p.size()!=5 or not _valid_id(p[0]) or not _valid_id(p[1]) or p[0]==p[1]:continue
   if not _integer(p[2],-3,5) or not _integer(p[3],0,2147483647) or not _integer(p[4],1,7):continue
   if bonds.size()+int(not bonds.has(p[0]))+int(not bonds.has(p[1]))>MAX_PEOPLE:continue
   if bonds.get(p[0],{}).size()>=CIRCLE or bonds.get(p[1],{}).size()>=CIRCLE:continue
   _link(p[0],p[1],Vector3i(int(p[2]),int(p[3]),int(p[4])))
 var stories=data.get("@stories",[])
 if not stories is Array:return
 for s in stories:
  if not s is Array or s.size()!=6 or not _valid_id(s[0]) or not _valid_id(s[1]) or not _valid_id(s[2]):continue
  if s[0]==s[1] or s[0]==s[2] or s[3] not in ["tutored","disrupted"]:continue
  if not _integer(s[4],0,2147483647) or not _integer(s[5],s[4],2147483647) or when(s[1],s[3])<s[4]:continue
  if reports.size()>=MAX_PEOPLE:break
  reports[s[0]]={"source":s[1],"via":s[2],"event":s[3],"stamp":int(s[4]),"received":int(s[5])}
