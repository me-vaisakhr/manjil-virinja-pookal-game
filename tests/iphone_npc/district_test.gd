# Replay the two measured iPhone approaches on Phase 3 All. This checks
# when a rig is built, not how long a frame takes on a device.
extends SceneTree

# [simulation second, x, z]. Samples between waypoints are interpolated.
const PATH_03=[
 [0.,-3.9,6.4],[8.,-3.9,6.4],[10.98,-1.5,-3.5],[36.6,-1.5,-3.5],
 [37.1,-1.2,-5.5],[39.058,.6,-12.3],[44.1,-1.4,-34.5],[44.35,-1.8,-35.1],
 [58.5,-1.8,-35.1],[60.208,-2.8,-40.6],[65.442,-9.5,-62.3],[66.208,-11.5,-65.3],
 [67.808,-10.3,-72.7],[69.142,-13.5,-77.9],[69.342,-14.1,-78.7],[70.533,-17.1,-82.2],
 [74.158,-17.1,-82.3],[76.05,-24.1,-79.9],[79.1,-24.1,-79.9],[81.1,-30.8,-79.9],
 [84.15,-30.8,-79.9],[90.183,-15.6,-75.5],[93.,-15.6,-75.5]]
const PATH_04=[
 [0.,-3.9,6.4],[8.,-3.9,6.4],[8.525,-2.4,5.3],[10.98,-3.4,-2.],
 [36.6,-3.4,-2.],[37.608,-3.5,-6.],[38.525,-2.8,-10.2],[39.,-2.4,-12.8],
 [40.108,-3.3,-17.2],[43.,-1.2,-30.7],[44.3,-3.8,-35.],[53.65,-3.8,-35.],
 [54.36,-3.4,-37.6],[54.94,-4.4,-40.],[56.608,-3.1,-47.7],[57.4,-4.9,-50.8],
 [58.442,-4.4,-55.6],[58.858,-5.5,-57.2],[59.025,-6.,-57.8],[59.44,-7.1,-59.4],
 [60.,-9.5,-60.7],[62.1,-16.6,-65.7],[64.,-17.1,-74.3],[65.,-17.1,-74.3]]

var g
var fixed=false
var ok=true

func _initialize():run.call_deferred()

func check(condition,message):
 if not condition:
  ok=false
  push_error(message)

func step_at(x,z,t,dt):
 g.pos=Vector3(x,g.surface_height(x,z),z)
 g.actor.position=g.pos
 g.game_time=t
 g.mins=940.+t*.24
 # These synthetic ticks each represent one draw, without rendering.
 g.district_life.body_frame=-1
 g.district_life.tick(g,dt)

func replay(path,hz,stall):
 var d=g.district_life
 check(d.deferred_bodies and d.present.is_empty() and d.pool.is_empty(),"Expected a cold district pool")
 var ix=0
 var dt=1./hz
 for step in range(1,roundi(path.back()[0]*hz)+1):
  var t=step/float(hz)
  while t>path[ix+1][0]:ix+=1
  var a=path[ix]
  var b=path[ix+1]
  var r=inverse_lerp(a[0],b[0],t)
  var count=d.present.size()+d.pool.size()
  step_at(lerpf(a[1],b[1],r),lerpf(a[2],b[2],r),t,dt)
  if d.present.size()+d.pool.size()>count:
   var w=d.present.back()
   var distance=g.pos.distance_to(w.m.root.position)
   print("New body ",w.social_id," style ",w.slot," at ",t," s, ",distance," m")
   check(absf(t-stall)<.3 and distance>113. and distance<117. and w.slot==10,"Unexpected cold build")
 var total=d.present.size()+d.pool.size()
 print("Recorded path at ",hz," Hz, distant builds ",total)
 check(total==(0 if fixed else 1),"Wrong number of distant bodies")

func near_and_back():
 var d=g.district_life
 # Find the style 10 resident at the Phase 4 crossing, using the actual
 # timetable. The same resident should have progressed while out of range.
 var resident
 for w in d.records:
  if w.style!=10:continue
  var p=w.path.sample_baked(d.progress(w,w.phase+59.025-w.stamp))
  if p.distance_to(Vector3(-32.57,1.97,-169.71))<1.:resident=w
 check(resident!=null,"Missing resident at crossing")
 if resident==null:return
 var dt=1./24.
 var point=resident.path.sample_baked(d.progress(resident,resident.phase+d.now-resident.stamp))
 var home=Vector3(-3.9,0.,6.4)
 check(d.lab_deferred.has(resident.social_id) and d.lab_builds==0,"No deferred resident at the old cutoff")
 check(d.arrival_radius==64. and d.retirement_radius==80.,"Unexpected default radii")
 # A stale queue entry must not build when the player has moved away.
 d.todo.append(resident)
 d.timer=.24
 d.last=g.actor.position
 step_at(g.pos.x,g.pos.z,d.now+dt,dt)
 check(not resident.active and d.lab_builds==0,"A stale arrival built beyond the new cutoff")
 # Test both edges of the buffer with the same walking resident.
 step_at(point.x,point.z+70.,d.now+dt,dt)
 check(not resident.active and d.lab_builds==0,"New actor created beyond 64 m")
 var actor_count=g.cast.size()
 var walker_count=g.walker.size()
 var state=g.rng.state
 step_at(point.x,point.z+30.,d.now+dt,dt)
 check(resident.active,"A resident inside the view distance must have a body")
 if not resident.active:return
 var body=resident.m.root
 check(body.visible and body.position.distance_to(point)<.5,"Resident failed to resume the timetable")
 check(g.cast.has(resident.m) and g.walker.has(resident),"Resident missing from the active scene")
 check(resident.slot==10 and g.rng.state==state,"Unexpected style or RNG change")
 check(d.lab_builds==1 and d.lab_last_distance<31.,"Expected one nearby build")
 step_at(point.x,point.z+70.,d.now+dt,dt)
 check(resident.active and resident.m.root==body,"Lost an active resident inside the buffer")
 body.set_meta(&"road_injury",true)
 step_at(home.x,home.z,d.now+dt,dt)
 check(resident.active and body.visible,"Recycled a road incident participant")
 body.remove_meta(&"road_injury")
 # A journal target must survive a jump beyond the normal retirement radius.
 g.journal.target.node=body
 for i in 8:step_at(home.x,home.z,d.now+dt,dt)
 check(resident.active and body.visible,"Lost the tracked resident")
 g.journal.target.erase("node")
 for i in 8:step_at(home.x,home.z,d.now+dt,dt)
 check(not resident.active and not body.visible and d.pool.has(10),"Failed to retire the distant body")
 check(g.cast.size()==actor_count and g.walker.size()==walker_count,"Retired body still registered")
 var pool_size=d.pool.size()
 step_at(point.x,point.z+30.,d.now+dt,dt)
 check(resident.active and resident.m.root==body and body.visible,"Failed to reuse the resident body")
 check(d.present.size()+d.pool.size()==pool_size,"Unnecessary second build on re-entry")
 check(d.lab_builds==1,"Duplicate model on re-entry")
 g.distance_lod.outdoor_far=42.
 d._scan(g,g.pos)
 check(d.arrival_radius>=80. and d.retirement_radius>d.arrival_radius,"High draw distance needs a wider margin")
 print("Near approach, pinning, retirement and reuse on ",resident.social_id," passed=",ok)

func run():
 root.size=Vector2i(725,331)
 var args=OS.get_cmdline_user_args()
 fixed=args.has("--lab-district") and args.has("--iphone-start")
 g=load("res://village.tscn").instantiate()
 var l=g.distance_lod
 l.web=true
 l.phone=false
 l.safe=true
 l.preferences={"mode":"smooth","scale":60,"distance":32,"shadows":false,"adaptive":true,"fps":false}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.lab_trace.set_physics_process(false)
 var d=g.district_life
 check(d.records.size()==176,"The district timetable changed")
 replay(PATH_03,30,65.442)
 # Use a fresh regional timetable so the second replay is also cold.
 for w in d.present.duplicate():d._retire(g,w)
 g.district_life=d.get_script().new()
 await g.district_life.build(g)
 replay(PATH_04,24,59.025)
 if fixed:near_and_back()
 print("District replay fixed=",fixed," passed=",ok)
 g.free()
 quit(0 if ok else 1)
