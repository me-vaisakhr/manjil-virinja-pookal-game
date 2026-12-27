extends RefCounted

# All the poses below use seat tops in the local frame of the moving vehicle.
# Transitions go via the curb, sill and aisle, never directly between seats.
var g
var riders=[]
var selected=-1
var bell=false
var chosen=null
# A second bench is available for market trips. Both seats and the player
# share one stairway, including while the private coach is in service.
var regular=null
var porter:
 get:
  if g.households.commutes.crossing:return g.households.commutes.crossing
  var crossing=g.households.travel.crossing
  return crossing if crossing else regular
var last_stop=-1
var calls=[]
const UP=Vector3.UP
const Greetings=preload("res://greetings.gd")

func _init(village):
 g=village
 riders=[
  new_rider("Balan","jeep",Vector3(11.55,0,-5.81),Color("b26a42"),g.ivory,false,Vector3(.331,.282,.052),.836),
  new_rider("Devaki","boat",Vector3(21.08,.125,12.79),Color("653444"),Color("edb753"),true,Vector3(0,.33,1.122),.955)]
 for r in riders:
  # The banyan verge climbs toward the bridge. The landing has
  # its own deck height, while the jeep queue follows the terrain.
  if r.kind=="jeep":r.home.y=g.surface_height(r.home.x,r.home.z)+.018
  r.fare=3 if r.kind=="jeep" else 2
  r.done="school_lift" if r.kind=="jeep" else "river_lift"
  r.dest=Vector3(g.road(-33.)-3.35,0,-33.) if r.kind=="jeep" else g.dock_point(2,true)
  r.dest.y=g.height_at(r.dest.x,r.dest.z) if r.kind=="jeep" else -.08
  r.art=g.jeep_art if r.kind=="jeep" else g.canoe
  r.start=g.truck_start if r.kind=="jeep" else g.dock_point(0,true)
 for start in [6,0]:
  var side=1. if start==6 else -1.
  var home=_local_queue(start,g.bus_art)
  var r=new_rider("Janaki" if start==6 else "Ramesh","bus",home,Color("963c38") if start==6 else Color("507388"),Color("ece1c1") if start==6 else g.ivory,start==6,Vector3(-.761,1.324,-1.939),.889)
  r.start=start
  r.side=side
  r.art=g.bus_art
  calls.append(r)
 var line=g.traffic_brain.service12
 var old_seed=g.rng.state
 # Two through tickets. The workers stay aboard at intervening calls,
 # then leave the road to check consignments at the destination.
 for run in [[3,12,"Kesavan","Check the produce tally",7],[8,17,"Sheela","Sort the estate slips",6]]:
  var home=line.kerb(g,run[0],.815+g.bus_entry(g.bus_art),2.66)
  var model=preload("res://identity.gd").preset(run[4])
  model.shirt=Color("8f7147") if run[0]==3 else Color("386266")
  model.hair=2 if run[0]==3 else 6
  var r=new_rider(run[2],"bus",home,g.ivory,g.teal,run[0]==8,Vector3(-.761,1.324,-1.939),.889,model)
  r.start=run[0]
  r.alight=run[1]
  r.regional=true
  r.errand=run[3]
  r.work=line.kerb(g,r.alight,-7.6,2.97)
  r.art=g.bus_art
  calls.append(r)
 g.rng.state=old_seed
 reset()

func _local_queue(start,art):
 # Follow the actual tangent of the new stop at the bend. The private
 # coach has its gate at the other end of the vehicle.
 var door=.815+g.bus_entry(art)
 if start==0:return g.traffic_brain.service12.kerb(g,start,door,2.32)
 # Stand one pace forward of the doorway. The other queue is aft.
 return g.traffic_brain.service12.kerb(g,start,door+1.,2.54)

func change_coach(art):
 g.households.travel.change_coach(g,art)
 g.households.commutes.change_coach(g,art)
 for r in calls:
  r.art=art
  if r.get("regional",false):
   r.home=g.traffic_brain.service12.kerb(g,r.start,.815+g.bus_entry(art),2.66)
   if r.state=="wait":r.m.root.position=r.home
   continue
  r.home=_local_queue(r.start,art)
  if r.state=="wait":r.state="walk"

func new_rider(who,kind,home,shirt,cloth,female,seat,size0,profile=null):
 var m=g.person(home,shirt,cloth,2 if kind=="jeep" else 0,female,0.,profile)
 m.passenger=true
 return {"who":who,"kind":kind,"m":m,"home":home,"seat":seat,"size":size0,"state":"wait","time":0.,"speech":0.,"phase":0.,"greet":0.,"called":false}

func reset_one(r):
 r.erase("walk_to_school")
 r.erase("idle_clock")
 r.wait_ease=0.
 r.m.pedestrian=r.kind=="jeep"
 r.m.grounded=[null,null]
 r.state="wait"
 r.speech=0.
 r.greet=0.
 r.called=false
 r.m.attention=0.
 if r.m.has("errand_prop"):r.m.errand_prop.hide()
 var home=r.home
 if r.kind!="bus" and g.flags.has(r.done):
  r.state="done"
  home=SCHOOL_PAVEMENT if r.kind=="jeep" else g.dock_point(2,false)+Vector3(1.7,0,.45)
  home.y=g.surface_height(home.x,home.z)
 r.m.root.global_transform=Transform3D(Basis(UP,-.9 if r.kind=="boat" else PI),home)
 g.pose(r.m,.01,0.)

func reset():
 for r in riders+calls:reset_one(r)
 chosen=null
 regular=null
 selected=-1
 last_stop=-1
 bell=false

func reset_vehicle(kind):
 if chosen and chosen.kind==kind and chosen.state!="done":
  reset_one(chosen)
  chosen=null
  selected=-1

func boarding(r):
 return r!=null and r.state in ["enter","exit"]

func locked(kind):
 return boarding(chosen) and chosen.kind==kind

func school_active():
 return chosen!=null and chosen.kind=="jeep"

# Door poses are transient. An unfinished boarding or drop-off resumes
# seated in the restored jeep. The fare is still due only after alighting.
func snapshot_school():
 return {"active":true} if school_active() and not g.flags.has(chosen.done) else {}

func restore_school(data):
 var r=riders[0]
 if chosen and not school_active():return false
 if school_active():reset_vehicle("jeep")
 if typeof(data)!=TYPE_DICTIONARY or data.get("active")!=true or g.flags.has(r.done):return false
 chosen=r
 selected=-1
 r.state="ride"
 r.speech=0.
 r.greet=0.
 r.called=false
 r.m.root.visible=true
 r.m.attention=0.
 g.open_side=0
 r.art.get_node("FrontL").rotation.y=0.
 seat_pose(r,.01)
 return true

func _return_to_banyan():
 var on_foot=g.mode=="foot"
 g.reset_car()
 if on_foot:g.leave_vehicle(g.truck_start+Vector3(0,-.73,1.72))

func _restart_school(retry):
 if not school_active() or boarding(chosen):return
 _return_to_banyan()
 if retry and restore_school({"active":true}):
  g.message("Balan is back aboard. Drive to the school gate and stop for Q.",5.)
 else:
  g.message("Lift cancelled. The jeep is back at the banyan. No fare paid.",5.)

func _recall_jeep(r):
 if chosen or g.flags.has(r.done) or r.state!="wait":return
 _return_to_banyan()
 g.message("Jeep returned. Press Q to offer Balan a lift.",4.)

func _resume_school():
 g.message("Stop beside the school gate and press Q to let Balan out.")

func route_key():
 if school_active():
  if boarding(chosen) or not g.board.is_empty():
   g.message("Wait until the doors are clear.")
   return
  if g.mode=="jeep" and g.jeep.linear_velocity.length()>.72:
   g.message("Stop the jeep before changing the trip.")
   return
  if g.mode not in ["foot","jeep"] or g.in_house or g.hailed:
   g.message("Return to the road before changing the trip.")
   return
  g.menu("Balan   ·   School lift   ·   ₹3\nRestart or cancel returns you and the jeep to the banyan.",
   [["Continue trip",_resume_school],["Restart with Balan",_restart_school.bind(true)],["Cancel lift",_restart_school.bind(false)]])
  return
 if chosen:
  g.message("Finish "+chosen.who+"’s trip first, or press R to reset.")
  return
 selected=(selected+2)%4-1
 g.update_goal()
 g.message(["G    Next marker     ·     Q    Offer a lift at the jeep","G    Next marker     ·     Q    Offer a crossing at Kadavu","G    Next marker     ·     Follow the bus to its left door","Back to village errands."][selected if selected>=0 else 3])

func _school_objective(r):
 var walking=g.mode=="foot"
 if walking and g.pos.distance_to(g.jeep.position)>=3.03:return "Return to the jeep   ·   G   Trip"
 var moving=g.jeep.linear_velocity.length()>.17
 if at_school(r):return "Space   Stop at the gate" if moving else "Q   Drop off Balan"
 if g.damage.loss("jeep")>=1.:
  return "Stop to repair the jeep" if moving else "U   Repair jeep   ·   G   Trip"
 if walking:
  if g.bonnet:return "E   Close bonnet"
  if absf(r.art.get_node("FrontL").rotation.y)>.05:return "X   Close passenger door"
  return "E   Drive to school   ·   G   Trip"
 return "Drive to the school gate"

func guide():
 if chosen and g.mode in ["foot",chosen.kind] and not g.in_house and not g.hailed:
  var r=chosen
  g.task=r.who.to_upper()+"   /   ₹"+str(r.fare)+"   /   "+("SCHOOL" if r.kind=="jeep" else "POST ROAD")
  g.goal_pos=r.dest if g.mode==r.kind else (g.markers.Canoe if r.kind=="boat" else r.art.global_position)
  if boarding(r):g.objective="Let "+r.who+(" get in" if r.state=="enter" else " step out")
  elif r.kind=="jeep":g.objective=_school_objective(r)
  elif g.mode=="foot":g.objective="Return to the canoe"
  else:g.objective="Moor at Post road"
  return true
 if g.mode!="foot" or selected<0 or g.in_house or g.hailed:return false
 if selected<2 and not riders[selected].m.root.visible:
  g.goal_pos=g.markers.Home
  g.task="TRIPS    /    G   NEXT"
  g.objective="Balan arrives at 6:30 AM" if selected==0 else "Devaki arrives at 6:50 AM"
  return true
 if selected==2:
  g.task=preload("res://places.gd").BUS_LINE.to_upper()+"   /   G   NEXT"
  g.goal_pos=g.bus_art.to_global(Vector3(1.95,.55,g.bus_entry(g.bus_art)))
  g.objective="Find the bus steps"
  if g.bus.position.distance_to(g.pos)>45.:
   var line=g.traffic_brain.service12
   var id=line.nearest(g,g.pos)[0]
   g.goal_pos=line.posts[id]
   g.objective="Wait at "+line.name_of(id)
 elif selected<2:
  var r=riders[selected]
  g.task=("SCHOOL LIFT" if selected==0 else "RIVER CROSSING")+"   /   G   NEXT"
  g.goal_pos=g.markers.Canoe if r.kind=="boat" else r.home
  g.objective="Meet Balan at the banyan" if selected==0 else "Find the vallam"
  if available(r):g.objective="Meet "+r.who+"   ·   Q   Offer ride"
  elif r.state=="done":g.objective="Fare paid today   ·   G   Next"
  elif selected==0 and g.pos.distance_to(r.home)<2.25:g.objective="Q   Return jeep to Balan"
 return true

func at_school(r):
 # A stretch of the school verge works in either direction. Do not
 # accept the far carriageway, a neighbouring compound or a flyover.
 var d=g.jeep.position-r.dest
 return absf(d.x)<=3.65 and absf(d.z)<=6.5 and absf(d.y)<=1.85

func available(r):
 if not r.m.root.visible or r.m.root.has_meta(&"road_injury") or chosen or r.state!="wait" or g.flags.has(r.done):return false
 if r.kind=="boat":
  return g.moored==0 and g.canoe.position.distance_to(r.start)<.49 and absf(g.speed if g.mode=="boat" else 0.)<.12 and absf(g.canoe.rotation.y)<.22
 return g.jeep.position.distance_to(g.truck_start)<1.27 and absf(wrapf(g.jeep.rotation.y-PI*.5,-PI,PI))<.33 and g.jeep.linear_velocity.length()<.13 and not g.bonnet

func candidate():
 if g.mode not in ["foot","jeep","boat"] or g.in_house or not g.board.is_empty():return null
 for r in riders:
  if g.mode!=r.kind and g.mode!="foot":continue
  if available(r) and (g.pos.distance_to(r.art.global_position)<3.24 or g.pos.distance_to(r.m.root.position)<1.79):return r
 return null

func offer(r):
 if not available(r):return
 r.speech=2.3
 var line="I’m taking the school register to the headmaster. Could you drop me at the gate?" if r.kind=="jeep" else "I need to collect a letter. Can you take me under the bridge to Post road?"
 g.menu(r.who+"   ·   "+("By the banyan" if r.kind=="jeep" else "Kadavu jetty")+"\n“"+line+"”",[["Give a lift   ·   Earn ₹"+str(r.fare),accept.bind(r)],["Maybe later",decline.bind(r)]])

func decline(r):
 r.greet=0.
 g.message(r.who+"   ·   That’s all right. I’ll wait here.")

func accept(r):
 if not available(r):
  g.message("Come to a full stop beside "+r.who+" first.")
  return
 if g.hailed:
  g.hailed.hold=0.
  g.hailed=null
 chosen=r
 selected=-1
 if r.kind=="jeep":
  g.jeep.brake=48.
  g.jeep.engine_force=0.
 else:
  g.speed=0.
  g.destination_port=2
  g.boat_yaw=0.
 begin(r,false,r.m.root.global_position)
 g.message(r.who+"   ·   Just a moment. Let me get in.")

func speak():
 if chosen and g.mode in ["foot",chosen.kind] and (g.mode!="foot" or g.pos.distance_to(chosen.art.global_position)<3.1):
  var r=chosen
  if boarding(r):return true
  r.speech=2.6
  if r.kind=="jeep" and at_school(r):
   if g.jeep.linear_velocity.length()>.17:g.message("Brake completely so Balan can step down.")
   else:drop_jeep(r)
  elif r.kind=="jeep":
   if g.damage.loss("jeep")>=1.:g.message("Stop and press U to repair. G opens the trip options.",5.)
   else:g.message("Balan   ·   Follow the road markers to the school gate. Stop there and press Q.",5.)
  else:g.message("Devaki   ·   Go under the bridge, then keep right for Post road.",5.)
  return true
 var r=candidate()
 if r:
  offer(r)
  return true
 # The jeep may have been left anywhere in the district before the job
 # began. Do not require the player to match the original parking angle.
 var b=riders[0]
 if selected==0 and not chosen and g.mode=="foot" and not g.in_house and not g.hailed and g.board.is_empty() and b.state=="wait" and b.m.root.visible and g.pos.distance_to(b.home)<2.25:
  if available(b):offer(b)
  else:g.menu("Balan   ·   The jeep needs to be parked here.\nBring it back to the banyan?",[["Return jeep",_recall_jeep.bind(b)],["Leave it there",decline.bind(b)]])
  return true
 return false

func drop_jeep(r):
 # Keep the rider aboard if the passenger side is obstructed. Test a
 # short fan of landings, including the corridor from the door.
 var world=g.get_world_3d().direct_space_state
 var shape=PhysicsShapeQueryParameters3D.new()
 shape.shape=g.actor.get_child(0).shape
 shape.collision_mask=1|2|4|8|16
 for point in [Vector2(1.89,-.194),Vector2(1.72,-.86),Vector2(1.87,.31),Vector2(2.21,-.53),Vector2(2.17,.24)]:
  var v=r.art.to_global(Vector3(point.x,0,point.y))
  var hit=world.intersect_ray(PhysicsRayQueryParameters3D.create(v+UP*.7,v-UP*1.6,1))
  if not hit or hit.normal.y<=.8 or absf(hit.position.y-v.y)>=1.:continue
  var sill=r.art.to_global(Vector3(.97,0,-.28))
  sill.y=hit.position.y
  var clear=PhysicsRayQueryParameters3D.create(sill+UP*.81,hit.position+UP*.81,shape.collision_mask,[g.jeep.get_rid()])
  if world.intersect_ray(clear):continue
  shape.transform=Transform3D(Basis.IDENTITY,hit.position+UP*.93)
  if not world.intersect_shape(shape,1).is_empty():continue
  var safe=true
  for w in g.walker:
   if not w.m.root.visible:continue
   var nearest=Geometry3D.get_closest_point_to_segment(w.m.root.position,sill,hit.position)
   if w.m.root.position.distance_to(nearest)<.69:safe=false;break
  if not safe:continue
  for pet in g.fauna.herd:
   if g.fauna.nearest(pet,hit.position).distance_to(hit.position)<.65:safe=false;break
  if not safe:continue
  g.jeep.engine_force=0.
  g.jeep.brake=48.
  begin(r,true,hit.position+UP*.028)
  return
 g.message("Balan   ·   My side is blocked. Pull forward a metre and try Q again.",5.)

func dock(port):
 if not chosen or chosen.kind!="boat" or chosen.state!="ride":return
 if port==2:
  begin(chosen,true,g.dock_point(2,false)+Vector3(.95,0,.76))
  g.message("Devaki   ·   This is my stop. Let me step ashore.")
 else:g.message("Devaki   ·   I’ll stay aboard. We’re going to Post road.",4.)

func begin(r,out,foot):
 if not out and r.get("regional",false):r.trip_day=g.day
 r.state="exit" if out else "enter"
 r.time=0.
 r.prev_t=1. if out else 0.
 r.entry=r.art.to_local(foot)
 r.duration={"bus":6.85,"boat":4.30,"jeep":2.79}[r.kind]
 r.stop=foot
 r.initial=r.m.root.rotation.y
 r.m.gaze=0.
 if r.kind=="jeep":
  var h=g.Hinge.plan(r.art,"jeep",1.,r.entry.y,r.seat,r.size,r.duration)
  # Measure the curb at the door, independently of where he waited.
  var p=r.art.to_global(h.start)
  p.y=g.surface_height(p.x,p.z)+.018
  h.start.y=r.art.to_local(p).y
  h.curb.y=h.start.y
  h.progress=1. if out else 0.
  r.h=h
  r.walk=r.entry.distance_to(h.start)/1.46
  r.duration=h.duration+r.walk

func seat_pose(r,dt):
 var m=r.m
 if r.kind=="bus":
  g.Stairs.place(g,m,r.art,r.entry,r.seat,r.size,1.,false,dt)
  return
 g.pose(m,dt,0.,2)
 var facing=0. if r.kind=="boat" else PI
 m.root.global_transform=r.art.global_transform*Transform3D(Basis(UP,facing).scaled(Vector3.ONE*r.size),r.seat)
 var speaking=smoothstep(0.,.55,r.speech)
 m.body.rotation.y+=(-.244 if r.kind=="jeep" else .173)*speaking
 if r.kind=="boat":
  m.body.rotation.z=-r.art.rotation.z*.64
  m.body.rotation.x-=.038+.012*sin(g.stroke_phase)
 m.body.position=UP*.101-m.body.basis*(UP*.79)
 if r.kind=="jeep":g.StepIn.seated(g,m,r.art,r.seat,r.size,"jeep",1.)
 if r.kind=="boat":
  for i in 2:g.plant(m,i,r.art.to_global(Vector3((2*i-1)*.11,-.043+.061*r.size,r.seat.z-.405)),-r.art.global_basis.z)
  g.inertia.apply_live(r.art,m,.56)
  g.rest_lap(m,1.,smoothstep(.032,.101,absf(r.art.rotation.z)),r.art.to_global(Vector3(.46,.358,r.seat.z-.09)))
 else:
  g.inertia.apply_live(r.art,m,.89)
  g.rest_lap(m)
 if m.has("head"):
  var look=r.art.to_global(Vector3(0,1.2,-4. if r.kind=="boat" else 4.))
  var hero_here=g.mode==r.kind
  if hero_here and (speaking>0. or r.kind=="boat"):look=g.hero.head.global_position
  g.attend(m,look,dt,.64+.3*speaking)

func move_rider(r,dt):
 var m=r.m
 if r.state=="ride":seat_pose(r,dt);return
 var out=r.state=="exit"
 r.time+=dt
 var delay=0.
 var t=clampf((r.time-delay)/r.duration,0.,1.)
 var done=t>=1.
 if out:t=1.-t
 if r.kind=="bus":t=g.Stairs.progress(r.art,r.seat,t)
 if r.kind!="jeep":g.contacts.contacts(g,r.kind,r.get("prev_t",t),t,m)
 r.prev_t=t
 if r.kind=="bus":
  g.Stairs.place(g,m,r.art,r.entry,r.seat,r.size,t,out,dt)
 elif r.kind=="jeep":
  var time=minf(r.time,r.duration)
  var approach=r.duration-time if out else time
  if approach<r.walk:
   var rel=clampf(approach/maxf(.001,r.walk),0.,1.)
   var at=r.entry.lerp(r.h.start,rel)
   var direction=(r.h.start-r.entry)*(-1. if out else 1.)
   var angle=lerp_angle(atan2(-direction.x,-direction.z),PI*.5,smoothstep(.54,1.,rel))
   var point=r.art.to_global(at)
   point.y=g.surface_height(point.x,point.z)+.018
   m.pedestrian=true
   m.root.global_transform=Transform3D(Basis(UP,r.art.global_rotation.y+angle),point)
   g.pose(m,dt,1.48)
  else:
   m.pedestrian=false
   g.Hinge.play(g,m,r.h,time if out else time-r.walk,out,dt)
 else:
  g.boat_balance(t,signf(r.entry.x),true,dt)
  g.Crossing.placed(g,m,r.art,r.entry,r.seat,r.size,t,out,dt)
 var face=m.root.global_rotation.y
 if not out and t<.106:
  var hold=m.hips.global_position
  m.root.rotation.y=lerp_angle(r.initial,face,smoothstep(0.,.106,t))
  m.root.global_position+=hold-m.hips.global_position
 if not done:return
 if r.kind=="jeep":g.open_side=0
 if out:
  m.pedestrian=r.kind=="jeep"
  m.root.global_transform=Transform3D(Basis(UP,face),r.stop)
  g.pose(m,dt,0.)
  r.greet=0. if r.kind=="bus" else 1.02
  if r.kind=="bus":
   r.state="errand" if r.get("regional",false) else "walk"
   r.time=0.
   if r==regular:regular=null
   g.bus_wait=maxf(g.bus_wait,3.35)
   return
  r.state="done"
  if r.kind=="jeep":r.walk_to_school={"path":[],"retry":0.}
  chosen=null
  if not g.flags.has(r.done):
   g.cash+=r.fare
   g.flags[r.done]=true
   g.finished(r.who+"   ·   Nanni!   +₹"+str(r.fare))
 else:
  r.state="ride"
  seat_pose(r,dt)
  if r.kind!="bus":
   g.message(("Balan   ·   School gate, please." if r.kind=="jeep" else "Devaki   ·   To Post road, past the bridge.")+("    E   Take the controls" if g.mode=="foot" else "    Q   Talk"),4.)

const Wait=preload("res://social_pose.gd")

# A watch is fixed to the forearm, with the dial normal along local +X.
# Turn it towards the wearer's eyes without disturbing the wrist target.
func _time_check(m,s,w):
 Wait._lean(m,s,Vector3(-.108,-.12,.044)*w)
 Wait._hand(g,m,s,1,Vector3(-.022,1.228,-.352),Vector3(-1.,-.064,-.48),Vector3(0.,1.,.47),w,.13)
 var fore=m.fore[1]
 var to_eyes=fore.to_local(m.head.to_global(Vector3(0.,.152,-.117)))
 var turn=atan2(-to_eyes.z,to_eyes.x)*w
 fore.rotate_object_local(UP,turn)
 m.hands[1].basis=Basis(UP,-turn)*m.hands[1].basis
 m.head.rotation=Vector3(-.63,-.141,-.07)*w

# Use each passenger's personal clock. The work is purely visual. The
# driving time, walking path and boarding decisions belong to the trip.
func _waiting(r,dt,distance,d2):
 var m=r.m
 if g.raining or r.get("bought",false) or not Wait.available(m) or m.has("chat_point") or m.has("street_exchange"):
  r.wait_ease=0.
  return
 var seed0=m.profile.seed
 var period=13.+posmod(seed0,7)
 var t=fposmod(g.game_time+.19*posmod(seed0,59),period)
 var fade=smoothstep(8.,11.,distance)*(1.-smoothstep(17.*17.,22.*22.,d2))
 r.wait_ease=minf(1.,r.get("wait_ease",0.)+dt*2.6)
 var hold=2.52 if m.has("watch_hour") else 4.56
 var w=Wait._beat(t,.1,.88,hold,hold+.78)*fade*smoothstep(0.,1.,r.wait_ease)
 if w<.0001:return
 # wait_pose has just sampled the base pose. All changed joints are
 # rebuilt by pose() on the next tick. Keep the idle layer independent.
 var s={"rest":[]}
 if m.has("watch_hour"):
  _time_check(m,s,w)
 elif m.profile.manner in [1,4]:
  # One arm rests across the stomach while the other hand rises to
  # the chin. Offset the wrists to keep the forearms apart.
  Wait._lean(m,s,Vector3(-.071,.128,.043)*w)
  Wait._hand(g,m,s,0,Vector3(.058,1.059,-.206),Vector3(1.,.07,.09),Vector3(.1,0.,-1.),w,.12)
  Wait._hand(g,m,s,1,Vector3(.105,1.337,-.202),Vector3(-.48,.92,.13),Vector3(.27,-.01,-1.),w,.14)
  m.head.rotation=Vector3(-.14,-.28+.12*sin(1.5*t),-.058)*w
 else:
  # Search down the lane with the weight resting on one hip.
  Wait._lean(m,s,Vector3(-.071,-.215,-.086)*w)
  Wait._hand(g,m,s,0,Vector3(-.207,.922,-.092),Vector3(.29,-1.,-.38),Vector3(-.88,-.35,-.14),w,.34)
  m.head.rotation=Vector3(.09,-.55+.157*sin(t*1.82),-.047)*w

func wait_pose(r,dt):
 var p=r.m.root
 if p.has_meta(&"road_injury"):return
 var bus_stop=r.kind=="bus"
 var chatting=r.speech>0. and g.mode=="foot"
 var delta=(g.bus.position if bus_stop and not chatting else g.pos)-p.position
 var distance=delta.length()
 var can_ask=not bus_stop and r.state=="wait" and available(r) and (g.mode=="foot" or g.mode==r.kind) and not g.in_house
 # A bus passenger hails the approaching bus, never the pedestrian.
 var interested=(bus_stop and not chatting and r.state=="wait" and g.bus_speed>.6) or can_ask
 if distance>(13. if bus_stop else 8.):r.called=false
 if interested and not r.called and distance<(8. if bus_stop else 4.8):
  r.called=true
  if g.game_time>=r.get("call_again",0.) and (bus_stop or Greetings.visible(g,r.m,g.hero.head.global_position)):
   r.call_again=g.game_time+40.
   r.greet=1.02
   if can_ask and g.left<.3 and g.mode=="foot" and g.board.is_empty() and not g.hailed:
    g.message(("Balan   ·   Heading to the school?" if r.kind=="jeep" else "Devaki   ·   Going up the river?")+"    Q   Offer a lift",3.6)
 var responding=r.speech>0. or r.greet>0.
 r.m.attention=float(responding and (not bus_stop or chatting))
 if distance>.1 and (responding or (bus_stop and distance<7.)):
  p.rotation.y=rotate_toward(p.rotation.y,atan2(-delta.x,-delta.z),dt*4.)
 # Keep the proximity, call and boarding logic live at every tick.
 # A quiet passenger far from the camera can resample the idle pose
 # less often. The first visible frame and every response are immediate.
 var waiting=bus_stop and not responding and r.state=="wait" and distance>8.
 var d2=p.global_position.distance_squared_to(g.cam.global_position) if waiting and g.cam else 0.
 if bus_stop:
  dt+=r.get("idle_clock",0.)
  if d2>18.*18. and r.has("idle_clock") and dt<(.25 if d2>38.*38. else .10):
   r.idle_clock=dt
   return
  r.idle_clock=0.
 g.pose(r.m,dt,0.)
 if waiting and d2<22.*22.:
  _waiting(r,dt,distance,d2)
 elif bus_stop:r.wait_ease=0.
 if r.greet>0.:Greetings.hand_wave(r.m,1.-r.greet/1.02)

func can_transfer():
 return g.bus_wait>.8 and g.bus_door>.95 and g.bus_speed<.05 and g.board.is_empty() and not boarding(porter)

func try_exit(r):
 if not can_transfer():return false
 var point=g.safe_landing(g.bus_art,g.bus_entry(g.bus_art),2.414,true)
 if point==null:return false
 g.bus_wait=maxf(g.bus_wait,10.2)
 begin(r,true,point)
 return true

func can_enter(r):
 if not can_transfer() or g.bus_wait<1.85 or g.stop_idx!=r.start:return false
 if r.m.root.has_meta(&"road_injury"):return false
 if g.pos.distance_to(g.bus_art.to_global(Vector3(1.85,.12,g.bus_entry(g.bus_art))))<.81 and g.mode=="foot":return false
 return absf(g.bus_art.to_local(r.m.root.position).z-g.bus_entry(g.bus_art))<=1.65

func transport_bus(dt):
 # Departing riders get the steps first. Leave a fresh boarding window
 # once their feet reach the pavement, even at short local stops.
 if regular:
  if boarding(regular):
   g.bus_wait=maxf(g.bus_wait,1.4)
   move_rider(regular,dt)
  elif regular.state=="ride":
   seat_pose(regular,dt)
   if g.stop_idx!=regular.start and g.stop_idx==regular.get("alight",g.stop_idx):
    try_exit(regular)
 g.households.travel.tick(g,dt)
 g.households.commutes.tick(g,dt)
 if g.bus_wait<=0.:last_stop=-1
 for r in calls:
  if r==regular:continue
  # Let the incident own the rig until it is safe to attempt a new
  # boarding. A moving coach must never pick up a fallen passenger.
  if r.m.root.has_meta(&"road_injury"):
   r.greet=0.
   r.m.attention=0.
   continue
  # The through riders work one shift per day. Restore the next commute
  # overnight while schedules keep them off the street.
  if not r.m.root.visible:
   if r.get("regional",false) and r.state in ["errand","done"] and r.get("trip_day",g.day)!=g.day:reset_one(r)
   continue
  if r.get("regional",false) and r.state in ["errand","done"]:
   var p=r.m.root
   r.time+=dt
   if r.state=="errand":
    var gap=r.work-p.position
    gap.y=0.
    if gap.length()<.1:
     r.time=0.
     r.state="done"
    else:
     p.rotation.y=rotate_toward(p.rotation.y,atan2(-gap.x,-gap.z),dt*4.)
     var step=gap.limit_length(dt*1.21)
     var clear=g.traffic_brain.cross_safe(p.position,p.position+step) and p.position.distance_to(g.actor.position)>.61
     if clear:
      p.position+=step
      p.position.y=g.surface_height(p.position.x,p.position.z)+.018
     g.pose(r.m,dt,1.21 if clear else 0.)
   else:
    g.pose(r.m,dt,0.)
    # Work in batches with time to observe the road between deliveries.
    var phase=fposmod(r.time,49. if r.start==3 else 57.)
    var action="sort" if phase<16. else ("inspect" if phase<19. else "look")
    var elapsed=phase if phase<16. else (phase-16. if phase<19. else phase-19.)
    var span=16. if phase<16. else (3. if phase<19. else 4.)
    preload("res://pedestrian_jobs.gd").gesture(r,action,elapsed,maxf(.0,span-elapsed))
   continue
  if r.state=="walk":
   var p=r.m.root
   var z=move_toward(p.position.z,r.home.z,.78)
   var target=r.home if absf(z-r.home.z)<.01 else Vector3(g.road(z)+r.side*3.94,0,z)
   var diff=target-p.position
   diff.y=0.
   if diff.length()<.1:reset_one(r);continue
   p.rotation.y=lerp_angle(p.rotation.y,atan2(-diff.x,-diff.z),dt*6.)
   var step=diff.limit_length(1.16*dt)
   if not g.traffic_brain.cross_safe(p.position,p.position+step):
    g.pose(r.m,dt,0.)
    continue
   p.position+=step
   p.position.y=g.surface_height(p.position.x,p.position.z)+.017
   g.pose(r.m,dt,1.16)
   continue
  wait_pose(r,dt)
  if regular or last_stop==g.stop_idx or not can_enter(r):continue
  last_stop=g.stop_idx
  regular=r
  g.bus_wait=maxf(g.bus_wait,9.68)
  begin(r,false,r.m.root.position)

# Plan only the last few metres from the open door to the pavement.
# Block stationary vehicles at their actual angle, including the jeep.
# A moving vehicle takes priority on each step, even after planning.
const SCHOOL_PAVEMENT=Vector3(-6.14,0.,-34.5)
const SCHOOL_CELL=.4

func _school_path(from:Vector3):
 var origin=Vector2(from.x,from.z)
 var goal=Vector2(SCHOOL_PAVEMENT.x,SCHOOL_PAVEMENT.z)
 var end=Vector2i(((goal-origin)/SCHOOL_CELL).round())
 var nav=AStarGrid2D.new()
 nav.region=Rect2i(Vector2i(mini(0,end.x)-8,mini(0,end.y)-8),end.abs()+Vector2i(17,17))
 nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 nav.update()
 var grid=g.walls.get_meta("district_grid",{})
 for x in range(nav.region.position.x,nav.region.end.x):
  for z in range(nav.region.position.y,nav.region.end.y):
   var id=Vector2i(x,z)
   if id==Vector2i.ZERO:continue
   var p=origin+Vector2(id)*SCHOOL_CELL
   for box in grid.get(Vector2i((p/8.).floor()),[]):
    if box[3] and box[3].disabled:continue
    var margin=(p-box[0]).abs()-box[1]
    if maxf(margin.x,margin.y)<.36:nav.set_point_solid(id);break
 # Restrict each moving obstacle scan to its local bounds.
 for car in g.traffic_brain.neighbours_point(origin,22.):
  if car.body==riders[0].m.root or absf(car.speed)>=.18:continue
  var pad=.49 if car.person else .42
  var centre=Vector2i(((car.p-origin)/SCHOOL_CELL).round())
  var radius=ceili((car.r+pad*1.5)/SCHOOL_CELL)
  var bounds=nav.region.intersection(Rect2i(centre-Vector2i.ONE*radius,Vector2i.ONE*(2*radius+1)))
  for x in range(bounds.position.x,bounds.end.x):
   for z in range(bounds.position.y,bounds.end.y):
    var id=Vector2i(x,z)
    if id==Vector2i.ZERO:continue
    var d=origin+Vector2(id)*SCHOOL_CELL-car.p
    if absf(d.dot(car.x))<car.h.x+pad and absf(d.cross(car.x))<car.h.y+pad:nav.set_point_solid(id)
 var path=[]
 for id in nav.get_id_path(Vector2i.ZERO,end,true):
  if id==Vector2i.ZERO:continue
  var p=origin+Vector2(id)*SCHOOL_CELL
  path.append(Vector3(p.x,0.,p.y))
 return path

func _walk_to_school(r,dt):
 var walk=r.walk_to_school
 var root=r.m.root
 var at=root.position
 var here=Vector3(at.x,0.,at.z)
 if here.distance_to(SCHOOL_PAVEMENT)<.42 or (walk.path.is_empty() and here.x< -5.35 and here.distance_to(SCHOOL_PAVEMENT)<1.05):
  r.erase("walk_to_school")
  g.pose(r.m,dt,0.)
  return
 walk.retry=maxf(0.,walk.retry-dt)
 if walk.path.is_empty() and walk.retry<=0.:
  walk.path=_school_path(here)
  walk.retry=1.25
 if walk.path.is_empty():g.pose(r.m,dt,0.);return
 var next=here.move_toward(walk.path[0],dt*1.18)
 var clear=g.traffic_brain.cross_safe(at,next)
 next.y=g.surface_height(next.x,next.z)+.018
 if g.mode=="foot" and next.distance_to(g.actor.position)<.67 and next.distance_to(g.actor.position)<at.distance_to(g.actor.position):clear=false
 for w in g.walker:
  if w.m.root.visible and next.distance_to(w.m.root.position)<.63 and next.distance_to(w.m.root.position)<at.distance_to(w.m.root.position):clear=false;break
 if not clear:
  if walk.retry<=0.:walk.path.clear()
  g.pose(r.m,dt,0.)
  return
 root.rotation.y=rotate_toward(root.rotation.y,atan2(at.x-next.x,at.z-next.z),dt*5.)
 root.position=next
 if Vector3(next.x,0.,next.z).distance_to(walk.path[0])<.003:walk.path.pop_front()
 g.pose(r.m,dt,1.18)

func tick(dt):
 for r in riders+calls:
  r.greet=maxf(0.,r.greet-dt)
  r.speech=maxf(0.,r.speech-dt)
 for r in riders:
  if r==chosen:move_rider(r,dt)
  elif r.m.root.visible and r.has("walk_to_school") and r.greet<=0.:_walk_to_school(r,dt)
  elif r.m.root.visible:wait_pose(r,dt)
 transport_bus(dt)
 if bell and g.mode=="bus" and g.bus_wait>0.:
  bell=false
  g.bus_wait=maxf(9.,g.bus_wait)
  g.sound(836,.24,.94,.13)
  g.message("Jose   ·   Your stop. Take your time on the steps.",4.2)
 elif g.mode!="bus":bell=false

func ring():
 if g.mode!="bus":return
 if g.bus_wait>.67:
  g.bus_wait=maxf(g.bus_wait,5.5)
  g.message("Jose   ·   I’ll hold the bus. Press E by the open door.")
 elif not bell:
  bell=true
  g.sound(1080,.32,.94,.14)
  g.message("Jose   ·   I’ll call out at the next stop.")
 else:g.message("The bell has already rung for the next stop.")


func tap(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g._unhandled_input(e)

func verify_seat(r):
 var hip=r.art.to_local(r.m.hips.global_position)
 return hip.distance_to(r.seat+UP*.101*r.size)<.002

func tests():
 var dt=1./60.
 g.dialogue=""
 g.board={}
 g.flags={}
 g.hailed=null
 g.bonnet=false
 g.open_side=0
 g.in_house=false
 g.leave_vehicle(g.truck_start+Vector3(0,-.73,1.72))
 reset()
 g.jeep.global_transform=Transform3D(Basis(UP,PI*.5),Vector3(12,.48,-3.54))
 g.jeep.linear_velocity=Vector3.ZERO
 var start=g.cash
 var b=riders[0]
 var d=riders[1]
 var p=b.m.root.position
 g.check(absf(p.y-g.surface_height(p.x,p.z))<.025 and b.m.feet.all(func(f):return f.global_position.y>g.surface_height(f.global_position.x,f.global_position.z)),"Balan stands with both sandals above the sloping verge")
 tap(KEY_G)
 g.check(selected==0 and g.objective.contains("Balan"),"trip guide locates waiting jeep passenger")
 tap(KEY_Q)
 g.check(g.dialogue.contains("Balan"),"Q offers the school journey")
 g.choose(1)
 g.check(not chosen and b.state=="wait" and start==g.cash,"declining a lift leaves the passenger waiting")
 tap(KEY_Q)
 g.choose(0)
 var ground_error=0.
 for i in 149:
  g.engine_visuals(dt)
  tick(dt)
  if b.time<b.walk:
   p=b.m.root.position
   ground_error=maxf(ground_error,absf(p.y-g.surface_height(p.x,p.z)))
 g.check(ground_error<.025,"Balan follows the ground on his way to the jeep")
 g.check(locked("jeep") and g.jeep_art.get_node("FrontL").rotation.y< -1. and g.jeep_art.get_node("FrontR").rotation.y==0.,"Balan approaches the open passenger door")
 g.interact()
 g.check(g.mode=="foot","driver cannot cross an active boarding path")
 for i in 275:
  g.engine_visuals(dt)
  tick(dt)
 g.check(b.state=="ride" and verify_seat(b) and g.open_side==0,"Balan sits on the left front cushion and closes his door")
 g.interact()
 g.check(g.mode=="jeep","player can drive with a passenger")
 for i in 740:
  g.engine_visuals(dt)
  if not g.board.is_empty():g.boarding_pose(dt)
 g.check(g.seat_frame().origin.distance_to(b.m.root.position)>.63,"separate driver and passenger seats")
 g.jeep.global_transform=Transform3D(Basis(UP,PI),b.dest+Vector3(-.5,.5,.06))
 g.jeep.linear_velocity=Vector3(1.,0,0)
 g.pos=g.jeep.position
 tap(KEY_Q)
 g.check(b.state=="ride" and g.cash==start,"no drop-off while jeep is moving")
 g.jeep.linear_velocity=Vector3.ZERO
 tap(KEY_Q)
 for i in 440:
  g.engine_visuals(dt)
  tick(dt)
 g.check(b.state=="done" and g.cash==start+3 and g.flags.has("school_lift"),"safe school drop-off pays after both feet are clear")
 g.reset_car()
 g.tie_to(0)
 g.try_here(g.markers.Canoe)
 g.settle_boarding()
 tap(KEY_Q)
 g.choose(0)
 g.check(d.state=="enter" and g.destination_port==2,"boat passenger selects Post road")
 g.interact()
 g.check(g.mode=="boat","no mooring during transfer")
 for i in 268:tick(dt)
 g.check(d.state=="ride" and verify_seat(d),"second canoe bench occupied")
 var max_error=0.
 for i in 75:
  g.canoe.rotation=Vector3(.05*sin(i),.08*i,.14*cos(i*.215))
  tick(dt)
  max_error=maxf(max_error,d.art.to_local(d.m.hips.global_position).distance_to(d.seat+UP*.101*d.size))
 g.check(max_error<.002,"guest stays seated during pitch, yaw and roll")
 g.tie_to(1)
 g.interact()
 g.settle_boarding()
 g.check(d.state=="ride" and not g.flags.has(d.done),"intermediate landing keeps passenger aboard without payment")
 g.try_here(g.markers.Canoe)
 g.settle_boarding()
 g.tie_to(2)
 g.interact()
 g.settle_boarding()
 for i in 276:tick(dt)
 g.check(d.state=="done" and g.flags.has(d.done) and g.cash==start+5,"Devaki disembarks and pays at Post road")
 var path="user://kadavu-trip-test.json"
 g.save_game(path)
 g.load_game(path)
 reset()
 g.check(g.cash==start+5 and d.state=="done" and b.state=="done","completed passenger trips survive reload")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 g.next_day()
 g.check(not chosen and d.state=="wait" and b.state=="wait","a new day restores the two trips")
 g.leave_vehicle(Vector3(-15.,0,10))
 g.bus.position=g.route[6]
 g.stop_idx=6
 g.bus.rotation=Vector3(0,PI,0)
 g.bus_wait=6.
 g.bus_door=0.
 g.bus_speed=0.
 var stopped=true
 for i in 453:
  g.move_bus(dt)
  tick(dt)
  if boarding(porter) and (g.bus_speed>.01 or g.bus_door<.92):stopped=false
 g.check(stopped and porter==calls[0] and porter.state=="ride" and verify_seat(porter),"villager boards autonomously while bus waits")
 g.check(porter!=null and porter.seat.distance_to(g.BUS_SEAT)>.82,"reserved seat stays clear of the player")
 g.mode="bus"
 g.bus_wait=0.
 tap(KEY_B)
 g.check(bell,"player can request next bus stop")
 for i in 1240:
  g.move_bus(dt)
  tick(dt)
  if boarding(porter) and g.bus_speed>.01:stopped=false
 g.check(stopped and calls[0].state=="walk" and not bell,"villager exits while the bus holds at the next stop")
 g.leave_vehicle(g.START)

