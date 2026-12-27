extends RefCounted
const Bells=preload("res://school_hours.gd")

# Stagger local rounds, as well as the off-screen journeys in district_life.
# The shared cast keeps its identity while asleep, with no physical footprint.
const FootJobs=preload("res://pedestrian_jobs.gd")
const LOCAL={
 "Sasi":[380,1178], "Mary":[395,1104], "Kannan":[452,1075],
 "Radha":[341,1130],"Babu":[320,1187],"Suma":[317,1143],
 "Unni":[427,1040],"Latha":[424,1057],"Jose":[475,1175]}
const COUNTERS={"Rajan":"CHAYA","Market":"STORES","School":"SCHOOL","Post office":"POST OFFICE"}
const NAMES={"CHAYA":"Tea shop","STORES":"Meena’s store","SCHOOL":"School","POST OFFICE":"Post office"}
const WAITING={"jeep":[390,1020],"boat":[410,1080],"bus":[303,1260]}
var regulars=[]
var minute=-1

func setup(g):
 for w in g.walker:
  if not w.get("regional",false):regulars.append(w)

static func awake(t,span):
 return t>=span[0] and t<span[1]

static func at_work(w,t,day=1):
 if w.m.profile.child and Bells.weekday(day) and t>=Bells.ASSEMBLY and t<Bells.DISMISSAL:return false
 return awake(t,LOCAL[w.who])

static func in_view(g,node):
 if not node.visible:return false
 if g.journal.target.get("node")==node or node.has_meta(&"road_injury"):return true
 var p=node.global_position+Vector3.UP
 var distance=g.cam.global_position.distance_squared_to(p)
 return distance<6.*6. or (distance<38.*38. and g.cam.is_position_in_frustum(p))

static func visitors(g,t,skip=false):
 for r in g.passengers.riders+g.passengers.calls:
  # No passenger may disappear while climbing, seated or alighting.
  var present=r==g.passengers.chosen or r==g.passengers.porter or r.state in ["enter","ride","exit"] or awake(t,WAITING[r.kind])
  if not present and not skip and in_view(g,r.m.root):continue
  if r.m.root.visible!=present:
   r.m.root.visible=present
   r.called=false
   r.greet=0.
   r.speech=0.
   r.m.attention=0.
   if present and r.state=="walk":g.passengers.reset_one(r)

func tick(g):
 var time_jump=minute<0 or g.mins<minute or g.mins>minute+10.
 visitors(g,g.mins,time_jump)
 if minute==int(g.mins):return
 minute=int(g.mins)
 var t=g.mins
 for i in [1,2,3,4,5,6]:
  var on_duty=false
  match i:
   1:on_duty=g.shops.is_open("CHAYA",t)
   2:on_duty=awake(t,[317,1110])
   3:on_duty=awake(t,[290,1145])
   4:on_duty=awake(t,[323,1140])
   5:on_duty=g.shops.is_open("STORES",t)
   6:on_duty=g.shops.is_open("POST OFFICE",t)
  var m=g.cast[i]
  if not on_duty and not time_jump and in_view(g,m.root):continue
  m.root.visible=on_duty
  if not on_duty and i in [2,3,4]:g.tea_cups[i-2].hide()
 var changed=false
 for w in regulars:
  var duty=at_work(w,t,g.day)
  var reset=time_jump or not w.has("plan") or w.slot_day!=g.day or (w.m.profile.child and w.after_school!=(t>=Bells.DISMISSAL))
  # A customer already on a bench finishes, gets up and walks through
  # the door before going off duty. A clock jump still resets the visit.
  if not reset and w.get("meal_stage","")!="" and g.shops.is_open("CHAYA",t):duty=true
  if duty and not reset and w.abode:
   duty=not w.m.profile.child and t>=w.resume_at
   reset=duty
  if duty and reset:FootJobs.setup(g,w,t)
  if not duty and not reset and in_view(g,w.m.root):continue
  if duty==w.m.root.visible:continue
  if duty and g.actor.position.distance_to(w.m.root.position)<1.2:continue
  w.m.root.visible=duty
  w.m.attention=0.
  w.close_by=false
  w.shade.hide()
  changed=true
 if changed:
  # Keep stable route order and unrelated regional residents when a shift ends.
  var near=g.walker.filter(func(w):return w.get("regional",false))
  g.walker.clear()
  for w in regulars:
   if w.m.root.visible:g.walker.append(w)
  g.walker.append_array(near)

func block(g):
 if g.mode!="foot" or not g.board.is_empty():return false
 var kind=COUNTERS.get(g.active,"")
 if kind=="":kind=g.room_for(g.pos)
 if kind=="" and g.active=="":kind=g.shops.nearby(g.pos)
 if kind!="" and not g.shops.is_open(kind,g.mins):
  g.prompt=NAMES[kind]+" opens at "+g.shops.opens(kind)
  g.active="Closed"
  return true
 if g.active in g.jobs_done and not g.cast[2+g.jobs_done.find(g.active)].root.visible:
  g.active=""
  g.prompt=""
  return true
 return false

func night_goal(g):
 if g.mode!="foot" or g.in_house or g.hailed or g.passengers.chosen or g.passengers.selected>=0:return false
 if g.mins>=1200. or g.mins<300.:
  g.task="KADAVU    /    NIGHT"
  g.goal_pos=g.markers.Home
  g.objective="Rest at home or explore"
  return true
 return false
