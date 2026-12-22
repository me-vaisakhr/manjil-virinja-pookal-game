extends RefCounted

# These households are within walking distance along Kadavu's west bank.
# A parent who works the morning shift can visit without missing work or
# pulling children out of class. Never replace a resident's regular trip.
const NEIGHBOURS=[7,2,1,6,10,5,4]
const Day=preload("res://family_day.gd")
const Home=preload("res://family_home.gd")
const Nuance=preload("res://nuance.gd")
const Hosts=preload("res://celebrants.gd")
const PACE=1.34
var visits=[]
var present=[]
var occasion=""
var last_minute=-1.

static func _busy(a):
 return a.child or a.elder or a.has("sand_role") or a.has("work_site") or a.has("errand") or a.has("commuting") or a.get("leave_for_market",false) or a.get("leaving_bus",false)

func _invite(g,info,frame):
 var k=g.households
 var arrival=0.
 for serial in NEIGHBOURS:
  if serial>=k.families.size():continue
  var h=k.families[serial]
  var a=h.family[0]
  if _busy(a):continue
  k._prepare(g,h)
  if a.plan_day!=g.day:Day.plan(h,a,g.day)
  var available=maxf(0.,a.get("return_at",0.)-info.start)
  # Approach along the shoulder and fill the front seats first. The
  # inside aisle remains clear for serving. Leave in the reverse order.
  var i=visits.size()
  var side=1. if i%2==0 else -1.
  var seat=frame*Vector3(side*2.35,.026,-.10+1.34*(i/2))
  # Pass between the noticeboard and water stand before splitting out.
  var trip=k.paths.route(g,h,"event",a.slot,frame*Vector3(side*1.42,0.,7.8))
  for point in [frame*Vector3(side*1.42,0.,4.85),frame*Vector3(side*2.35,0.,3.63),seat]:
   trip.length+=trip.points.back().distance_to(point)
   trip.points.append(point)
   trip.distances.append(trip.length)
  var duration=trip.length*Day.STEP/PACE
  var at=maxf(arrival+2.,duration+maxf(available+1.56,1.7+i*.43))
  var leave=info.end-39.+(5-i)*2.2
  if at>30. or leave+duration>info.end:continue
  arrival=at
  visits.append({"a":a,"h":h,"trip":trip,"slot":i,"seat":seat,"duration":duration,
   "depart":info.start+at-duration,"arrive":info.start+at,"leave":leave,"home":leave+duration})
  if visits.size()==6:break

func _release(k,r,snap):
 var a=r.a
 a.erase("leaving_event")
 if a.get("event_guest","")!=occasion:return
 a.erase("event_guest")
 a.erase("has_meal")
 a.erase("served_on")
 a.mood="neutral"
 a.walking=false
 a.greet=0.
 # Normally hand the walker back at the porch for the household's
 # indoor route. A time skip can instead land at any point in the day.
 if snap or not r.h.active:k._release(a)
 elif a.m and a.m.has("event_leaf"):a.m.event_leaf.hide()

func tick(g,dt,info:Dictionary,frame:Transform3D):
 var k=g.households
 present.clear()
 k.visiting=present
 if occasion!=info.get("id",""):
  for r in visits:_release(k,r,true)
  visits.clear()
  occasion=info.get("id","")
  if occasion!="":_invite(g,info,frame)
 if visits.is_empty():return
 var now=g.mins
 # Calendar entries are refreshed once per game minute. Keep the
 # animation clock continuous through the first and last seconds.
 var meal_minute=70.-(info.until-now) if info.stage=="meal" else -1.
 var served=info.get("served",[])
 var jump=absf(now-last_minute)>5. or now<last_minute
 last_minute=now
 for r in visits:
  var a=r.a
  if now<r.depart or now>=r.home or _busy(a):
   _release(k,r,jump)
   if now>=r.depart-1.56 and now<r.depart and not _busy(a):a.leaving_event=true
   continue
  if not a.has("event_guest"):
   k.encounters.interrupt(a)
   a.erase("leaving_event")
   a.event_guest=occasion
   a.queue.clear()
   a.outdoors=true
   k.cast.show_tool(g,a,"")
   k.work.hide_tools(a)
  var back=now>=r.leave
  a.walking=now<r.arrive or back
  a.speed=PACE if a.walking else 0.
  if a.id in served:a.served_on=occasion
  a.has_meal=meal_minute>=0. and (a.get("served_on","")==occasion or meal_minute>=25.+r.slot*7.)
  if a.walking:
   Day.sample(r,(now-(r.leave if back else r.depart))/r.duration,back)
   a.world=r.world
   a.yaw=r.yaw
   a.task="Returning from the "+info.kind if back else "Walking to the "+info.kind
   a.next="Home" if back else "Join the "+info.kind
  else:
   a.world=r.seat
   a.task="Watching the drums" if info.kind=="fair" else "Greeting the couple"
   if info.stage=="gather":a.task="Greeting neighbours"
   if info.stage=="meal":a.task="Sharing sadya" if a.has_meal else "Waiting for sadya"
   if info.stage=="leave":a.task="Saying goodbye"
   a.next="Walk home" if info.stage in ["meal","leave"] else "Sadya"
  if a.world.distance_squared_to(g.actor.position)>24.*24.:
   k._release(a)
   continue
  if not a.m:
   if k.warmed==Engine.get_process_frames() and not g.test:continue
   k.warmed=Engine.get_process_frames()
   k.cast.build(g,a)
  _pose(g,r,dt,info,frame,meal_minute,jump or a.last<0.)
  present.append(a)

func _pose(g,r,dt,info,frame,meal_minute,snap):
 var k=g.households
 var a=r.a
 var m=a.m
 var clock=k.clock+dt
 var t=clock+r.slot*1.63
 var seated=info.stage=="meal" and not a.walking
 var greeting=a.greet>0.
 var speaking=false
 if not a.walking:
  var facing=frame.origin-frame.basis.z*1.55
  if seated:facing=a.world+frame.basis.x*(1. if r.slot%2 else -1.)
  elif greeting:facing=g.actor.position
  elif info.stage in ["gather","leave"]:facing=frame.origin+frame.basis.z*(.8+sin(t*.6))
  var delta=facing-a.world
  a.yaw=atan2(-delta.x,-delta.z)
 var yaw=a.yaw if snap else lerp_angle(m.root.rotation.y,a.yaw,1.-exp(-dt*10.))
 m.root.position=a.world
 m.root.rotation=Vector3(0.,yaw,0.)
 if snap:m.grounded=[null,null]
 m.head.rotation=Vector3.ZERO
 if not greeting:a.mood="neutral" if a.walking else "happy"
 # Stagger sitting and rising so the rows do not change pose at once.
 var settle=minf(meal_minute,70.-meal_minute)-.067*r.slot if seated else 0.
 var fold=smoothstep(.04,.39,settle)
 g.pose(m,dt,a.speed,2 if fold>0. else 0)
 if a.has_meal and not m.has("event_leaf"):m.event_leaf=k.home._piece(m.root,{},"Leaf",0)
 if m.has("event_leaf"):m.event_leaf.visible=a.has_meal
 if seated and fold<1.:_sit(g,m,fold)
 elif a.has_meal:Home._eat(g,m,t)
 elif seated:
  # Across the aisle, one neighbour speaks while the other listens.
  # Pause as soon as the player approaches or either leaf is served.
  var opposite=r.slot^1
  var paired=opposite<visits.size() and not greeting
  if paired:
   var other=visits[opposite].a
   paired=other.get("event_guest","")==occasion and not other.get("has_meal",false) and other.greet<=0.
  var turn=fposmod(clock+3.17*(r.slot/2)+7.*(r.slot%2),14.)
  var gesture=(smoothstep(.2,.65,turn)-smoothstep(3.25,3.74,turn)) if paired else 0.
  speaking=gesture>.3
  Home._fold(m,-.108-.073*gesture)
  var listen=paired and turn>7. and turn<11.
  m.head.rotation=Vector3(.095*sin(t*5.) if listen else -.08,.23*sin(t*.81),0.)
  var wave=Vector3(-.24,.45+.057*sin(t*5.),-.30)
  g.reach_hand(m,0,m.root.to_global(Vector3(-.287,.245,-.193).lerp(wave,gesture)))
  g.reach_hand(m,1,m.root.to_global(Vector3(.287,.245,-.193)))
 elif not a.walking and not greeting:
  var events=g.get("events")
  _watch(g,m,info,t,events.clock if events and events.get("clock")!=null else clock)
 speaking=speaking or (greeting and (not a.has_meal or m.get("food_lift",0.)<.65))
 Nuance.tick(g,m,dt,greeting or speaking,speaking,false)
 g.finish_clothes(m)
 k.cast.react(g,a,clock,dt)
 a.greet=maxf(0.,a.greet-dt)
 a.last=clock

static func _sit(g,m,fold):
 # Keep shoes planted through the squat. Tuck the ankles in once the
 # hips are low enough for the knees to turn out.
 var lean=-.108*fold-.41*sin(PI*fold)
 Home._fold(m,lean)
 m.body.position.y+=.628*(1.-fold)
 m.lap_mix=fold
 var tuck=smoothstep(.53,1.,fold)
 for i in 2:
  var s=2.*i-1.
  var thigh=m.legs[i].basis
  var calf=m.knees[i].basis
  var foot=m.feet[i].basis
  g.plant(m,i,m.root.to_global(Vector3(.124*s,.061,-.039*s)),m.root.global_basis*Vector3(.093*s,0.,-1.))
  m.legs[i].basis=m.legs[i].basis.slerp(thigh,tuck)
  m.knees[i].basis=m.knees[i].basis.slerp(calf,tuck)
  m.feet[i].basis=m.feet[i].basis.slerp(foot,tuck)
  g.reach_hand(m,i,m.root.to_global(Vector3(s*.287,.245+.455*(1.-fold),-.193)))

static func _watch(g,m,info,t,clock):
 # Clap on the drumbeat with individual pauses. At a wedding, bring
 # the hands together to greet the couple with a small bow.
 var music=info.kind=="fair" and info.stage=="main"
 var beat=.5+.5*cos(clock*TAU*2.)
 var phase=fposmod(t,10. if music else 15.)
 var lift=smoothstep(0.,.58,phase)-smoothstep(4.4 if music else 1.8,5. if music else 2.5,phase)
 var spread=.029+(.22*(1.-beat) if music else 0.)
 var bow=.08*beat if music else .22*lift
 Hosts._stand(g,m,Vector3(-bow,0.,.015*sin(t*1.5)),lift)
 m.head.rotation=Vector3(-bow*.59,.215*sin(t*.77),0.)
 for i in 2:
  var wrist=Vector3((2*i-1)*spread,1.19+bow*.15,-.36)
  Hosts._wrist(g,m,i,wrist,Basis(Vector3.RIGHT,PI-.19),lift)
