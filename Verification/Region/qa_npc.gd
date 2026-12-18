extends SceneTree
# Independent smoke test using the real scene without reading or writing saved games.
class Trial extends "res://game.gd":
 func load_game(_path=SAVE):pass
 func save_game(_path=SAVE):pass
const Envelope=preload("res://wheel_contact.gd").ENVELOPE
var g
var failures=0
var dt=1./20.
var clock=0.
var ids=[]
var collision_log={}
var jumps=0
var static_ids=[]
var old_pos={}
var wait_time={}
var phase_wait={}
var phase_distance={}
var phase_reverse={}
var closest=INF
var moving_queue_events=0
var queued={}
var leader={}
var occluded={}
var blocked_distance={}
var dead_movement={}
var quiescent={}
var goal_time=180.
var stops={}
var player_start
var trial_clock=0
var pair_checks=0
var phase="startup"
var checkpoint=60.
var detailed=false
func _init():
 call_deferred("go")
func check(ok,text):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",text)
func _point(v):
 return Vector2(v.x,v.z)
func setup():
 g=Trial.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.jeep.freeze=true
 g.muted=true
 player_start=g.jeep.transform
 var args=OS.get_cmdline_user_args()
 if not args.has("spawn"):g.actor.position=Vector3(-15,.01,10)
 for a in args:
  if a.begins_with("player="):
   var v=a.substr(7).split(",")
   g.actor.position=Vector3(float(v[0]),.01,float(v[1]))
 g.pos=g.actor.position
 g.hero.root.position=g.actor.position
 ids.append(["bus",g.bus,Envelope["bus"],-1.])
 for i in g.traffic.size():
  var c=g.traffic[i]
  ids.append(["%02d-%s"%[i,c.model],c.body,Envelope[c.model],1.])
 static_ids.append(["jeep",g.jeep,Vector3(.91,1.83,1.83),1.])
 static_ids.append(["bicycle",g.bicycle,Vector3(.37,.99,.99),1.])
 for m in g.riding.machines:static_ids.append([m.kind,m.art,Vector3(.40,1.08,1.08) if m.kind=="bullet" else Vector3(.38,.95,.95),1.])
 static_ids.append(["player",g.actor,Vector3(.32,.32,.32),1.])
 for e in ids:old_pos[e[0]]=e[1].position
 print("QA fleet size ",ids.size()," service stop ",g.stop_idx," player ",g.actor.position," rate ",roundi(1./dt))
func footprint(e):
 var obj=e[1]
 var t=e[2]
 var dir=_point(obj.basis.z).normalized()*e[3]
 var w=t.x
 var l=(t.z+t.y)*.5
 var center=_point(obj.position)+dir*((t.z-t.y)*.5)
 return [e[0],center,dir,w,l]
func depth(a,b):
 var d=b[1]-a[1]
 var r=a[2]
 var s=b[2]
 var u=absf(s.dot(r))
 var v=absf(s.cross(r))
 return minf(minf(a[4]+b[4]*u+b[3]*v-absf(d.dot(r)),a[3]+b[4]*v+b[3]*u-absf(d.cross(r))),
   minf(b[4]+a[4]*u+a[3]*v-absf(d.dot(s)),b[3]+a[4]*v+a[3]*u-absf(d.cross(s))))
func blockers():
 var frames=[]
 for e in ids+static_ids:
  if not e[1].visible:continue
  frames.append(footprint(e))
 return frames
func observe():
 var visible=blockers()
 for i in ids.size():
  if i>=visible.size():break
  var a=visible[i]
  var p:Vector2=a[1]
  for j in range(i+1,visible.size()):
   var b=visible[j]
   if p.distance_squared_to(b[1])>100.:continue
   pair_checks+=1
   var penetration=depth(a,b)
   closest=minf(closest,-penetration)
   # Observe actual lane following behind the long bus at its stops.
   if a[0]=="bus" and g.bus_wait>0. and j<ids.size():
    var rel=b[1]-a[1]
    if a[2].dot(b[2])>.93 and absf(rel.cross(a[2]))<1.68 and rel.dot(a[2])<0. and -penetration<3.:
     queued[b[0]]=queued.get(b[0],0.)+dt
   if penetration<.0001:continue
   var pair="%s/%s"%[a[0],b[0]]
   if not collision_log.has(pair):
    collision_log[pair]={"first":clock,"events":0,"max":0.}
    print("OVERLAP at %.3fs "%clock,pair," ",a[1]," ",b[1]," depth %.3fm"%penetration)
   var m=collision_log[pair]
   m.max=maxf(m.max,penetration)
   m.events+=1
 for e in ids:
  var n=e[0]
  var at=e[1].position
  var last=old_pos[n]
  var shift=at.distance_to(last)
  if shift>dt*22.+.34:
   jumps+=1
   if jumps<5:print("JUMP at ",clock," ",n," ",last," -> ",at)
  else:
   var advance=(at-last).dot(e[1].basis.z)*e[3]
   phase_distance[n]=phase_distance.get(n,0.)+advance
   if advance<0.:phase_reverse[n]=phase_reverse.get(n,0.)-advance
  if not leader.has(n):leader[n]=at
  if at.distance_squared_to(leader[n])>36.:
   leader[n]=at
   quiescent[n]=0.
  else:
   quiescent[n]=quiescent.get(n,0.)+dt
   dead_movement[n]=maxf(dead_movement.get(n,0.),quiescent[n])
  old_pos[n]=at
  if shift<.1*dt:
   wait_time[n]=wait_time.get(n,0.)+dt
   phase_wait[n]=maxf(phase_wait.get(n,0.),wait_time[n])
  else:wait_time[n]=0.
 if g.bus_wait>0.:stops[g.stop_idx]=true
func can_park():
 var proposed=footprint(static_ids[0])
 for e in ids:
  var ob=footprint(e)
  if depth(proposed,ob)>-.9:return false
 return true
func dumper(c):
 return "%s / %s room %.2f pause %.2f rollback %.2f plan "%[c.get("readout",""),c.get("reason",""),c.get("headway",0.),c.get("pause",0.),c.get("rollback",0.)]+str(c.get("plan",{}))
func show_state():
 if "traffic_brain" in g:
  print(" Decisions ",g.traffic_brain.decisions," bus ",dumper(g.traffic_brain.coach))

 print("STATE ",clock," crossings ",g.passed," bus ",g.bus.position," ",g.bus_speed," idx ",g.stop_idx," wait ",g.bus_wait)
 for w in g.walker:print(" walker ",w.who," ",w.m.root.position, " bus dist ",g.bus.to_local(w.m.root.position))
 for j in g.traffic.size():
  var c=g.traffic[j]
  if j>=9 and quiescent.get(ids[j+1][0],0.)<5.:continue
  if "traffic_brain" in g: print(" ",dumper(c))
  print(" #",j," ",c.body.position," v%.2f d%.3f "%[c.vel,c.d]," lane ",c.lane," open ",c.open," hold ",c.hold)
func simulate(span,title):
 phase=title
 var began=Time.get_ticks_msec()
 var was=g.passed.duplicate()
 stops={}
 phase_wait={}
 phase_distance={}
 phase_reverse={}
 leader={}
 quiescent={}
 dead_movement={}
 wait_time={}
 for i in roundi(span/dt):
  clock+=dt
  g.game_time=clock
  var wet=fmod(clock,123.)>70.
  g.raining=wet
  g.weather_amount=1. if wet else 0.
  g.move_bus(dt,true)
  g.traffic_tick(dt,g.actor.position,false,wet)
  g.walk_people(dt)
  observe()
  if clock>=checkpoint:
   checkpoint+=60.
   if detailed:show_state()
   else:print("PROGRESS %.1f s"%clock," ",g.passed," max wait ",phase_wait.values().max(),"s"," elapsed ",Time.get_ticks_msec()-trial_clock)
 var current=[]
 for i in 4:current.append(g.passed[i]-was[i])
 if "traffic_brain" in g:print("Decisions ",g.traffic_brain.decisions)
 print("PHASE ",title," simulated ",span,"s in ",(Time.get_ticks_msec()-began)*.001,"s of wall time. Crossings ",current," stops ",stops.keys())
 for e in ids:print(" ",e[0]," %.1fm net, %.1fm reverse, longest stop %.2fs, within 6m for %.2fs"%[phase_distance.get(e[0],0.),phase_reverse.get(e[0],0.),phase_wait.get(e[0],0.),dead_movement.get(e[0],0.)])
 if not title.begins_with("blocked") and span>=145.:
  check(stops.size()==6,title+" all route 12 stops")
  check(current.min()>=1,title+" all four crossing approaches process traffic")
  check(phase_distance.size()==ids.size() and phase_distance.values().min()>span*.55,title+" all drivers maintain forward progress")
  check(phase_wait.values().max()<80.,title+" no vehicle immobilised for 80s")
  check(dead_movement.values().max()<90.,title+" no driver cycles in place for 90s")
  if failures:show_state()
func go():
 var args=OS.get_cmdline_user_args()
 for a in args:
  if a.begins_with("fps="):dt=1./float(a.substr(4))
  if a=="detail":detailed=true
  if a.begins_with("span="):goal_time=float(a.substr(5))
 trial_clock=Time.get_ticks_msec()
 setup()
 observe()
 if not args.has("first-block"):simulate(goal_time,"normal")
 if not args.has("flow-only"):
  var target=Vector3(g.road(-11.),0.,-11.)
  if args.has("straight"):target=Vector3(-26.,0.,g.path_z(-26.)-1.55)
  if args.has("shoulder"):target=Vector3(29.,0.,-12.51)
  if args.has("narrow"):target=Vector3(g.road(7.)-1.45,0.,7.)
  var turn=0. if args.has("narrow") else PI*.5
  if args.has("country"):
   var c=g.traffic[10]
   var p=c.path.sample_baked(c.d+45.)
   var dir=c.path.sample_baked(c.d+46.)-c.path.sample_baked(c.d+44.)
   turn=atan2(dir.x,dir.z)
   target=p
   print("COUNTRY parked ahead of car ",c.body.position," at ",p," heading ",turn)
  target.y=g.surface_height(target.x,target.z)+.59
  var clear=false
  for attempt in int(40./dt):
   g.jeep.transform=Transform3D(Basis(Vector3.UP,turn),target)
   if can_park():
    clear=true
    break
   g.jeep.transform=player_start
   clock+=dt
   g.game_time=clock
   g.move_bus(dt,true)
   g.traffic_tick(dt,g.actor.position,false,false)
   g.walk_people(dt)
   observe()
  check(clear,"placed real stationary jeep in a clear gap")
  if clear:
   print("OBSTRUCTION ",g.jeep.transform)
   simulate(64.,"blocked")
   if args.has("country"):check(phase_distance[ids[11][0]]>65.,"driver safely overtakes stopped jeep")
   show_state()
   g.jeep.transform=player_start
   simulate(210.,"recovered")
 check(collision_log.is_empty(),"no SAT overlap of vehicle bodies")
 print("Queued time (stopped bus) ",queued," min separation ",closest)
 check(jumps==0,"no teleports")
 print("QA", " tested ",pair_checks," pairs within 10m, overlaps ",collision_log," jumps ",jumps," time ",clock," failures ",failures)
 g.free()
 quit(1 if failures else 0)
