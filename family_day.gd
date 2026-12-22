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

# Pupil numbers follow the children to class and key their saved memories.
# These are the 13 village homes followed by the 14 nearest regional homes.
# Leave the two bus riders (4 and 15) in the first child slot of their homes.
const PRIMARY_BY_HOME=[
 [0,27],[],[2],[3],[4,31],[5,32],[6],[7,34],[],[9],[10],[11,38],[12],
 [13,1],[14,28],[15],[16,8],[17,35],[18],[19,30],[20,33],[21],[22,36],[23,39],[24],[25,29],[26,37]]

static func _children(serial):
 if serial<PRIMARY_BY_HOME.size():return PRIMARY_BY_HOME[serial]
 # Outer hamlets send older children to secondary school by bus. Keep
 # existing sibling and elder slots intact so save IDs never change hands.
 if serial%5==2:return [-1,-1]
 if serial%3!=0 and serial%7 in [1,5]:return []
 return [-1]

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
 var mate=(MEN if female else WOMEN)[(serial*7+1)%16]
 var outfit=([0,1,3,15,19] if female else [2,5,6,12,17])[serial%5]
 var pupils=_children(serial)
 var with_elder=pupils.size()==1 and serial%3==0
 var senior=not with_elder and Identity.CAST[h.preset][0]-Identity.CAST[outfit][0]>=22
 var first="Amma" if female else "Achan"
 var second="Achan" if female else "Amma"
 # A working parent may share a home with a grown son or daughter.
 # Kinship is separate from the two working adults' scheduled tasks.
 if senior:
  if pupils.is_empty():second="Adult son" if female else "Adult daughter"
  else:first="Grandmother" if female else "Grandfather"
 elif pupils.is_empty():
  first="Wife" if female else "Husband"
  second="Husband" if female else "Wife"
 _member(h,h.who,first,h.preset).senior=senior
 _member(h,mate,second,outfit)
 for i in pupils.size():
  var id=pupils[i]
  var k=posmod(serial*11+i*9,CHILDREN.size())
  var who=School.NAMES[id] if id>=0 else CHILDREN[k]
  if id<0 and who==mate:who=CHILDREN[(k+2)%CHILDREN.size()]
  var child=_member(h,who,"Child",13+posmod(id if id>=0 else k,2),id)
  child.variant=id%12 if id>=0 else k%12
  child.role="Daughter" if child.preset==14 else "Son"
 if with_elder:
  var j=(serial/3)%OLDER.size()
  _member(h,OLDER[j],"Grandfather" if j%2 else "Grandmother",4 if j%2 else 8)
 for a in h.family:
  a.child=a.preset in [13,14]
  a.elder=a.slot==3 and not a.child

static func _add(a,time,task):
 if not a.times.is_empty() and time<=a.times.back():return
 a.times.append(time)
 a.tasks.append(task)

# Both adults are home at dawn and in the evening. Only the short-shift
# worker is back for the midday fire, except on their shared day off.
static func cook_slot(h,day:int,minutes:float)->int:
 if minutes<600.:return posmod(h.serial+day+day/3+1,2)
 if minutes<1000.:return posmod(h.serial+day,2) if day%7==0 else 0
 return posmod(h.serial+day,2)

# Different houses keep different rhythms. Include the weekday and the
# resident's own place in the family, without consuming the world's RNG.
static func _rhythm(a,day):
 return posmod(a.seed*37+day*19+(day+a.seed%11)*day*7,997)

static func _chore(a,key):
 var pref=a.get("trait","practical")
 if key%5==0:
  if a.elder:return "Resting"
  return "Sweeping" if pref in ["friendly","lively"] else "Sorting vegetables"
 return CHORES[key%3]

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
 while a.times.back()>=a.depart-1.56 and (a.tasks.back() in ["Resting","Studying","Playing"] or a.tasks.back() in CHORES):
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
 var rhythm=_rhythm(a,day)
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
  var first=["Playing","Resting","Studying"][rhythm%3]
  if a.get("trait","")=="lively" and not Hours.plays(day,a.pupil):first="Playing"
  _add(a,a.return_at,first)
  if a.return_at<1010.:_add(a,a.return_at+21.+rhythm%18,"Resting" if first=="Playing" else "Playing")
 else:
  # Mix quiet reading into days off, between lessons and ball games.
  _add(a,468.+rhythm%34,"Resting")
  _add(a,541.+rhythm%41,"Playing")
  _add(a,653.+rhythm%45,"Studying")
  _add(a,748.+seed%19,"Eating")
  _add(a,790.+rhythm%13,"Resting")
  _add(a,845.+rhythm%37,"Playing" if rhythm%2 else "Studying")
  _add(a,917.+rhythm%35,"Studying" if rhythm%2 else "Playing")
  _add(a,982.+rhythm%34,"Playing" if rhythm%3==0 else "Resting")
 _add(a,1050.+rhythm%27,"Studying")

static func _adult(h,a,day,seed):
 var local=seed+a.slot*13
 var morning=a.slot==0
 var rhythm=_rhythm(a,day)
 var evening=1095.+seed%35
 if posmod(day-1,7)!=6 and not a.elder:
  # One short shift leaves a parent home in time to prepare the midday meal.
  if a.has("sand_role"):_trip(a,480.,1050.)
  elif a.has("post_station"):
   # Allow time to get from the door to each desk after opening, and
   # back out before the shutters close. Vimala returns to cook at noon.
   _trip(a,544.+a.post_station*4.,625. if morning else 984.+a.post_station*10.)
  elif a.has("work_site"):_trip(a,570.,951.+local%78)
  else:_trip(a,504.+local%57,610.+local%32 if morning else 951.+local%78)
  # Some people settle in with tea first. Others finish a chore and
  # only then sit down. Leave enough time before the next kitchen shift.
  var pause_first=morning or a.has("sand_role") or rhythm%3!=0
  _add(a,a.return_at,"Resting" if pause_first else _chore(a,rhythm))
  var change=a.return_at+25.+rhythm%19
  if change+20.<(675.+seed%33 if morning else evening):
   _add(a,change,_chore(a,rhythm+2) if pause_first else "Resting")
 else:
  _add(a,496.+rhythm%46,_chore(a,rhythm+7))
  _add(a,556.+rhythm%32,"Resting")
  _add(a,610.+rhythm%36,_chore(a,rhythm+2))
 if morning or a.elder or posmod(day-1,7)==6:
  if a.slot==cook_slot(h,day,710.):_add(a,675.+seed%33,COOK)
  else:_add(a,682.+rhythm%24,"Resting" if rhythm%3==1 else "Sorting vegetables")
  _add(a,748.+seed%19,"Eating")
  _add(a,780.+seed%19+rhythm%14,"Resting")
  var start=881.+local%31+rhythm%9
  for j in 4:
   var idx=posmod(local+j+day,4)
   var pause=idx==3 or (a.elder and idx==0)
   _add(a,start+j*(39.+rhythm%8),"Resting" if pause else CHORES[idx])
 _add(a,evening,COOK if a.slot==cook_slot(h,day,1100.) else ("Sorting vegetables" if rhythm%3==0 else "Resting"))

static func plan(h,a,day):
 a.plan_day=day
 a.times.clear()
 a.tasks.clear()
 var seed=posmod(17*h.serial+day*7,113)
 var rhythm=_rhythm(a,day)
 var breakfast=387.+seed%25
 var dinner=1167.+seed%41
 var cook=a.slot==cook_slot(h,day,360.)
 var fire=326.+(h.family[0].seed+day)%23
 var wake=fire if cook else fire+6.+a.slot*5+rhythm%9
 _add(a,0.,"Sleeping")
 var morning="Resting" if rhythm%3==0 else ("Studying" if a.child else _chore(a,rhythm+4))
 _add(a,wake,COOK if cook else morning)
 _add(a,breakfast,"Eating")
 var after="Studying" if a.child else _chore(a,rhythm+1)
 _add(a,breakfast+22.+rhythm%12,"Resting" if a.elder or rhythm%4==1 else after)
 if a.child:_child(a,day,seed)
 else:_adult(h,a,day,seed)
 _add(a,dinner,"Eating")
 _add(a,dinner+29.+rhythm%9,"Studying" if a.child else "Resting")
 var bed=1279.+seed%17+a.slot*6+rhythm%5
 if a.child:bed=1256.+seed%16+(a.slot-2)*8+rhythm%6
 elif a.elder:bed=1264.+seed%15+(a.slot-2)*7+rhythm%6
 _add(a,bed,"Sleeping")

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
