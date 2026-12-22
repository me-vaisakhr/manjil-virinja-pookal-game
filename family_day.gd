extends RefCounted

# The date and household identity determine the schedule, even after a reload.
const Hours=preload("res://school_hours.gd")
const School=preload("res://school_cast.gd")
const Identity=preload("res://identity.gd")
const WOMEN=["Radha","Suhara","Rosamma","Bhavani","Devaki","Alice","Fathima","Rema","Suma","Annamma","Geetha","Jameela","Shantha","Molly","Indira","Saraswathi"]
const MEN=["Venu","Jose","Soman","Basheer","Balan","Kuriachan","Chandran","Unni","Azeez","Mathew","Sasi","Vijayan","Suresh","Sankaran","Moideen","Paul"]
const OLDER=["Parvathy","Krishnan","Mariam","Aboobacker","Kalyani","Ouseph"]
const CHILDREN=["Sajith","Sajitha","Roy","Hema","Rafi","Sheeba","Sunil","Latha","Aneesh","Nisha","Saji","Suja","Reji","Shobha","Shaji","Jessy","Sathish","Sonia","Girish","Molly","Sam","Seema","Rasheed","Rukku","Arun","Ammu","Deepu","Chitra","Raju","Divya","Saju","Jisha"]
const COOK="Cooking"
const OUT=["Walking to school","Walking to work","Walking to the bus","Walking home"]
const AWAY=["At school","Working","Lunch break","Waiting for the bus","Back from school"]
const HOME_POSES=["Sleeping","Eating","Resting","Studying"]
const CHORES=["Sweeping","Winnowing","Sorting vegetables"]
const STEP=.24

static func _member(h,who,role,preset,pupil=-1):
 var slot=h.family.size()
 var a={"slot":slot,"who":who,"role":role,"preset":preset,"pupil":pupil,
  "frame":h.frame,"home":h.who+"’s home","seed":h.serial*97+slot*31,
  "m":null,"p":Vector3.ZERO,"queue":[],"last":-1.,"greet":0.,"task":"","next":"",
  "trip":{},"outdoors":false,"plan_day":-1,"times":[],"tasks":[],"family":h.serial,
  "period":0,"needs":{},
  "world":Vector3.ZERO,"yaw":0.,"pace":0.,"walking":false,"tool":null,"tool_kind":""}
 h.family.append(a)
 return a

static func assign(h,serial):
 h.serial=serial
 h.family=[]
 var female=Identity.CAST[h.preset][2]==1
 _member(h,h.who,"Amma" if female else "Achan",h.preset)
 var mate=(MEN if female else WOMEN)[(serial*7+1)%16]
 var outfit=([0,1,3,15,19] if female else [2,5,6,12,17])[serial%5]
 _member(h,mate,"Achan" if female else "Amma",outfit)
 # Keep all forty seats at Kadavu Primary tied to actual neighbouring homes.
 # Older children from outer hamlets take a bus to secondary school.
 var pupils=[serial] if serial<27 else [-1]
 if serial<13:pupils.append(27+serial)
 elif serial>=27 and serial%5==2:pupils.append(-1)
 for i in pupils.size():
  var id=pupils[i]
  var k=posmod(serial*11+i*9,CHILDREN.size())
  var who=School.NAMES[id] if id>=0 else CHILDREN[k]
  if who==mate:who=CHILDREN[(k+2)%CHILDREN.size()]
  var child=_member(h,who,"Child",13+posmod(id if id>=0 else k,2),id)
  child.variant=id%12 if id>=0 else k%12
  child.role="Daughter" if child.preset==14 else "Son"
 if h.family.size()==3 and serial%3==0:
  var j=(serial/3)%OLDER.size()
  _member(h,OLDER[j],"Grandfather" if j%2 else "Grandmother",4 if j%2 else 8)
 for a in h.family:
  a.child=a.preset in [13,14]
  a.elder=a.slot==3 and not a.child

static func _add(a,time,task):
 if not a.times.is_empty() and time<=a.times.back():return
 a.times.append(time)
 a.tasks.append(task)

static func _trip(a,start,end):
 # Walk at a natural pace in ordinary game time. In accelerated time
 # the same clock drives both the path and attendance at the far end.
 var bus=a.child and a.pupil<0
 var speed=(1.38+.055*(a.seed%6)) if a.child else (1.16+.062*(a.seed%5))
 var duration=maxf(.8,a.trip.length*STEP/speed)
 a.duration=duration
 a.pace=speed
 a.depart=start-duration
 # A longer trip may begin before the usual post-breakfast rest.
 if a.times.back()>=a.depart-1.56 and (a.tasks.back()=="Resting" or a.tasks.back() in CHORES):
  a.times.pop_back()
  a.tasks.pop_back()
 a.return_at=end+duration
 _add(a,a.depart-1.56,"Getting ready")
 _add(a,a.depart,OUT[2] if bus else (OUT[0] if a.child else OUT[1]))
 if bus:_add(a,start,"Waiting for the bus")
 _add(a,start+(3. if bus else 0.),"At school" if a.child else "Working")
 if bus:_add(a,end-1.5,"Back from school")
 elif not a.child and end>830.:
  _add(a,750. if a.has("sand_role") else 740.+a.seed%30,"Lunch break")
  _add(a,790. if a.has("sand_role") else 797.+a.seed%18,"Working")
 _add(a,end,"Walking home")

static func _child(a,day,seed):
 var local=a.pupil>=0
 var attends=Hours.attends(day,a.pupil) if local else Hours.weekday(day)
 var arrival=Hours.arrival(day,a.pupil) if local else 492.+a.seed%35
 var dismiss=Hours.dismissal(day,a.pupil) if local else 970.+a.seed%46
 if attends:
  if arrival>800.:
   _add(a,572.+a.seed%65,"Playing")
   _add(a,748.+seed%19,"Eating")
   _add(a,796.,"Resting")
  _trip(a,arrival,dismiss)
  _add(a,a.return_at,["Playing","Resting","Studying"][posmod(day+a.seed,3)])
  if a.return_at<1020.:_add(a,a.return_at+29.,"Resting" if a.tasks.back()=="Playing" else "Playing")
 else:
  _add(a,541.+a.seed%41,"Playing")
  _add(a,677.+a.seed%21,"Studying")
  _add(a,748.+seed%19,"Eating")
  _add(a,788.,"Resting")
  _add(a,865.+a.seed%31,"Playing")
  _add(a,922.+a.seed%41,"Studying")
  _add(a,982.+a.seed%34,"Playing" if a.slot==2 else "Resting")
 _add(a,1050.+a.seed%27,"Studying")

static func _adult(h,a,day,seed):
 var local=seed+a.slot*13
 var morning=a.slot==0
 if posmod(day-1,7)!=6 and not a.elder:
  # One short shift leaves a parent home in time to prepare the midday meal.
  if a.has("sand_role"):_trip(a,480.,1050.)
  elif a.has("post_station"):
   # Allow time to get from the door to each desk after opening, and
   # back out before the shutters close. Vimala returns to cook at noon.
   _trip(a,544.+a.post_station*4.,625. if morning else 984.+a.post_station*10.)
  elif a.has("work_site"):_trip(a,570.,951.+local%78)
  else:_trip(a,504.+local%57,610.+local%32 if morning else 951.+local%78)
  _add(a,a.return_at,"Resting" if morning else CHORES[local%3])
 else:
  _add(a,528.+local%30,CHORES[local%3])
  _add(a,617.+local%37,"Resting")
 if morning or a.elder or posmod(day-1,7)==6:
  if morning:_add(a,675.+seed%33,COOK)
  _add(a,748.+seed%19,"Eating")
  _add(a,793.+seed%19,"Resting")
  for j in 4:
   var idx=posmod(local+j+day,4)
   _add(a,889.+j*43+local%31,"Resting" if idx==3 else CHORES[idx])
 # Both parents take turns at the hearth on successive evenings.
 _add(a,1095.+seed%35,COOK if a.slot==posmod(h.serial+day,2) else "Resting")

static func plan(h,a,day):
 a.plan_day=day
 a.times.clear()
 a.tasks.clear()
 var seed=posmod(17*h.serial+day*7,113)
 var breakfast=387.+seed%25
 var dinner=1167.+seed%41
 _add(a,0.,"Sleeping")
 _add(a,326.+(a.seed+day)%23,COOK if a.slot==0 else ("Studying" if a.child else CHORES[(a.slot+seed)%3]))
 _add(a,breakfast,"Eating")
 _add(a,breakfast+26.,"Studying" if a.child else ("Resting" if a.elder else CHORES[(seed+a.slot+1)%3]))
 if a.child:_child(a,day,seed)
 else:_adult(h,a,day,seed)
 _add(a,dinner,"Eating")
 _add(a,dinner+35.,"Studying" if a.child else "Resting")
 _add(a,1260.+seed%23 if a.child else 1281.+(seed+a.slot*7)%22,"Sleeping")

static func update(h,a,day,minute):
 if a.plan_day!=day:plan(h,a,day)
 var i=maxi(0,a.times.bsearch(minute,false)-1)
 a.period=i
 a.next=a.tasks[i+1] if i+1<a.tasks.size() else a.tasks[1]
 var task=a.tasks[i]
 if task in OUT:
  var fraction=clampf((minute-a.times[i])/a.duration,0.,1.)
  sample(a,fraction,task=="Walking home")
 elif task in AWAY and task!="At school":
  a.world=a.trip.points.back()
  a.yaw=a.trip.facing
 return task

static func sample(a,t,back):
 var trip=a.trip
 var s=(1.-t if back else t)*trip.length
 var i=clampi(trip.distances.bsearch(s,false),1,trip.points.size()-1)
 var start=trip.points[i-1]
 var dir=trip.points[i]-start
 var mix=clampf((s-trip.distances[i-1])/maxf(.00001,trip.distances[i]-trip.distances[i-1]),0.,1.)
 a.world=start+dir*mix
 a.yaw=atan2(-dir.x,-dir.z)+(PI if back else 0.)
