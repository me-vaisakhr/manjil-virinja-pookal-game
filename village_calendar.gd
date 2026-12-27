extends RefCounted
# A village day is the unit of the calendar. The same time selects the same
# hosts and programme on a new visit, after sleeping or after a clock jump.
const Date=preload("res://home_time.gd")
# Flat ground behind the clinic. Keep both guest lanes west of the dispensary.
const FIELD=Vector3(-80.5,0.,-37.)
const ENTRY=FIELD+Vector3(0.,.01,5.2)
const SIGN=Vector3(-3.35,0.,5.8)
const WATER=Vector3(3.2,0.,5.75)
const NAME="Kadavu maidan"
const BRIDES=["Latha","Sreedevi","Mini","Usha","Sheela","Bindu","Nirmala","Vijaya"]
const GROOMS=["Pradeep","Anil","Girish","Ravi","Manoj","Prakash","Venu","Rajeev","Kumar"]
const PHASES=["prepare","gather","main","meal","leave"]
const TIMES=[-60,0,30,100,170,210]
const LIMIT=12
var visits=[]
var contributions=0
var invited=-1

static func date(day):
 var d=Date.calendar(day)
 return "%s %d %s"%[Date.WEEK[d.weekday].left(3),d.day,Date.MONTHS[d.month-1].left(3)]

static func stamp(minute):
 var hour=floori(minute/60.)
 return "%d:%02d %s"%[posmod(hour-1,12)+1,int(minute)%60,"am" if hour<12 else "pm"]

static func programme(day:int):
 if day<1:return {}
 var fair=day%7==1
 if not fair and day%14!=3:return {}
 var index=day/14
 var start=900 if fair else 660
 var title="Kadavu harvest fair" if fair else BRIDES[index%BRIDES.size()]+" & "+GROOMS[index%GROOMS.size()]
 var kind="fair" if fair else "wedding"
 return {"id":kind+"/"+str(day),"title":title,"kind":kind,"day":day,"start":start,"end":start+TIMES[-1]}

static func at(day:int,minute:float):
 var info=programme(day)
 if not info or minute<info.start+TIMES[0] or minute>=info.end:return {}
 for i in PHASES.size():
  var until=info.start+TIMES[i+1]
  if minute<until:
   info.stage=PHASES[i]
   info.progress=inverse_lerp(info.start+TIMES[i],until,minute)
   info.until=until
   break
 return info

static func next(day,minute,kind=""):
 for offset in 15:
  var info=programme(day+offset)
  if info and (kind=="" or kind==info.kind) and (offset>0 or minute<info.end):return info
 return {}

static func label(info):
 match info.get("stage",""):
  "prepare":return "Flower arranging"
  "gather":return "Guests arriving"
  "main":return "Chenda melam" if info.kind=="fair" else "Wedding reception"
  "meal":return "Sadya"
  "leave":return "Farewells"
 return "Harvest fair" if info.kind=="fair" else "Wedding reception"

func record(info):
 if visits and visits[-1].day==info.day:return visits[-1]
 for row in visits:
  if row.day==info.day:return row
 var row={"day":info.day,"petals":0,"score":0,"gift":0,"blessed":false,"served":[],"talked":[],"helped":false}
 visits.append(row)
 if visits.size()>LIMIT:visits.pop_front()
 return row

func contribute(row):
 if row.helped:return false
 row.helped=true
 contributions+=1
 return true

func level():
 return 2 if contributions>=3 else int(contributions>0)

func snapshot():
 return {"visits":visits.duplicate(true),"contributions":contributions,"invited":invited}

func restore(data,day):
 visits.clear()
 contributions=0
 invited=-1
 if not data is Dictionary:return
 contributions=clampi(int(data.get("contributions",0)),0,day)
 invited=int(data.get("invited",-1))
 var history=data.get("visits",[])
 if not history is Array:return
 for entry in history.slice(-LIMIT):
  if not entry is Dictionary:continue
  var d=int(entry.get("day",0))
  if d<1 or d>day:continue
  var info=programme(d)
  if not info:continue
  var r=record(info)
  r.petals=clampi(int(entry.get("petals",0)),0,3)
  r.score=clampi(int(entry.get("score",0)),0,8)
  r.gift=clampi(int(entry.get("gift",0)),0,5)
  r.helped=bool(entry.get("helped",false))
  r.blessed=bool(entry.get("blessed",false))
  for field in ["served","talked"]:
   var ids=entry.get(field,[])
   if ids is Array:
    for id in ids.slice(0,12):
     if id is String and id.length()<100 and not r[field].has(id):r[field].append(id)

func memory(id,day):
 for i in range(visits.size()-1,-1,-1):
  var row=visits[i]
  if day-row.day>7 or day<row.day:continue
  var info=programme(row.day)
  var where="at the fair" if info.kind=="fair" else "at "+info.title+"’s reception"
  if id in row.served:return "That was a lovely sadya "+where+". Thank you for serving my leaf."
  if id in row.talked:
   if row.score>=6:return "You kept up with the chenda! Are you coming to the next fair?"
   if row.petals==3:return "I remember the flowers you laid "+where+"."
   return "We met "+where+". Good to see you again!"
 return ""
