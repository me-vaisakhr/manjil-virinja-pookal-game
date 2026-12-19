extends SceneTree

# A stopped jeep, a pedestrian beyond it and a close queue on the Kadavu road.
const Map=preload("res://driver_jobs_checks.gd").Map
const Geo=preload("res://separation.gd")
var failed=0
func check(ok,what):
 if not ok:failed+=1
 print("PASS " if ok else "FAIL ",what)

func _initialize():call_deferred("run")
func run():
 var g=Map.new()
 root.add_child(g)
 g.grade()
 g.walls=StaticBody3D.new()
 g.jeep=VehicleBody3D.new()
 g.jeep.freeze=true
 g.bicycle=Node3D.new()
 g.yard_dog=Node3D.new()
 g.bus=Node3D.new()
 for n in [g.jeep,g.bicycle,g.yard_dog,g.bus,g.walls,g.actor,g.cam]:g.add_child(n)
 for n in [g.bus,g.bicycle,g.yard_dog]:n.hide()
 g.bus_art=Node3D.new()
 g.bus.add_child(g.bus_art)
 g.jeep_art=g.Fleet.mount(g.jeep,"jeep")
 g.bus_body=g.make_barrier(g.bus,2.48,2.87,8.84)
 var brain=g.traffic_brain
 brain.jobs.initialized=true
 brain.junctions.append(g.junction(2,2))
 var path=Curve3D.new()
 for x in range(-126,-5):
  path.add_point(Vector3(x,.49,g.path_z(x)-1.58))
 for model in [4,6,0,5,8]:
  var c=g.spawn_traffic(model,0,path,5.)
  c.loop=false
  c.target=7.
 g.jeep.transform=Transform3D(Basis(Vector3.UP,PI*.5),path.sample_baked(68.))
 g.actor.position=g.jeep.position+Vector3(4.,0.,.21)
 for moving in [false,true]:
  var gap=INF
  var speed=5. if moving else 0.
  var d=68.-1.83-(14. if moving else 3.13)
  for c in g.traffic:
   brain.reset(c)
   c.d=d-Geo.ENVELOPE[c.model].z
   c.body.transform=brain.pose(c,c.d)
   c.vel=speed
   d=c.d-Geo.ENVELOPE[c.model].y-(6. if moving else 1.26)
  if not moving:
   var lead=g.traffic[0]
   brain.observe(g,g.actor.position,false)
   var me=brain.by_body[lead.body]
   var opposing=Node3D.new()
   g.add_child(opposing)
   opposing.transform=Transform3D(Basis(Vector3.UP,-PI*.5),path.sample_baked(86.)+Vector3(0,0,3.16))
   brain.add(opposing,Vector2(.94,2.15),8.,0.,false,false,"taxi")
   lead.headway=3.13
   check(not brain.try_pass(g,lead,me),"wait for approaching taxi before pulling out")
   opposing.free()
  for i in 900:
   g.traffic_tick(1./30.,g.actor.position,false,false)
   for c in g.traffic:
    var h=brain.by_body[c.body]
    for other in brain.neighbours(h,10.):
     gap=minf(gap,-Geo.depth(h.p,h.x,h.h,other.p,other.x,other.h))
  for c in g.traffic:
   if c.d<78.:print("held ",c.model," d ",c.d," headway ",c.headway," sees ",c.reason," bay ",c.has("bay")," plan ",c.plan," backed ",c.backed)
  check(gap>.001,"swept clearance throughout queue, minimum gap "+str(gap))
  check(g.traffic.all(func(c):return c.d>78.),"entire queue gets past parked jeep, moving start "+str(moving))
 g.free()
 quit(failed)
