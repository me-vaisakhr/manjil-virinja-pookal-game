extends SceneTree

const U=Vector3.UP
const X=Vector3.RIGHT
var checks=0
var errors=0

func _initialize():run.call_deferred()

func check(ok,reason):
 checks+=1
 if not ok:
  if errors<8:printerr("FAIL ",reason)
  errors+=1

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var f=g.shuttle
 check(f.berths[1].z-f.berths[0].z>=100.,"downriver service")
 for i in 2:
  _leg(g,f,i)
  _approach(g,f,i)
 print("Ferry channel ",checks," checks, ",errors," failures")
 quit(int(errors>0))

func _leg(g,f,i):
 var channel=f.channel
 var from=channel.sample(i,0.)
 var to=channel.sample(i,1.)
 check(from.origin.distance_to(f.berths[i])<.001 and from.basis.is_equal_approx(Basis.IDENTITY),"level departure")
 check(to.origin.distance_to(f.berths[1-i])<.001 and to.basis.is_equal_approx(Basis.IDENTITY),"level arrival")
 var minimum=INF
 var nearby=INF
 var speed=0.
 var yaw_rate=0.
 var travelled=0.
 var prev=from
 var count=ceili(channel.duration*30.)
 var dt=channel.duration/count
 for j in range(1,count+1):
  var pose=channel.sample(i,float(j)/count)
  var delta=pose.origin-prev.origin
  var course=pose.basis.get_euler().y
  speed=maxf(speed,delta.length()/dt)
  travelled+=delta.length()
  yaw_rate=maxf(yaw_rate,pose.basis.z.angle_to(prev.basis.z)/dt)
  check(channel.clear_of_jetties(pose.origin,course),"jetty collision "+str(pose.origin))
  if delta.length()>.067:
   check(-pose.basis.z.dot(delta.normalized())>.99,"bow first "+str(pose.origin))
  for k in range(-5,6):
   var a=pose.origin+pose.basis.z*.6*k
   minimum=minf(minimum,g.river_depth(a.x,a.z))
   for port in [3,5]:
    var p=g.dock_point(port,true)
    nearby=minf(nearby,a.distance_to(Vector3(p.x,p.y,clampf(a.z,p.z-3.,p.z+3.))))
  prev=pose
 print("Leg ",i," (metres, seconds, peak m/s, rad/s, depth, mooring clearance) ",[travelled,channel.duration,speed,yaw_rate,minimum,nearby])
 check(speed<2.8 and speed>2.3 and travelled>100.,"paddling pace")
 check(yaw_rate<1.45,"gradual turn")
 check(minimum>.15,"grounding")
 check(nearby>2.2,"clear of moored personal canoes")

func _approach(g,f,i):
 var pier=f.entries[i]
 var side=1. if i==0 else -1.
 var state=g.get_world_3d().direct_space_state
 check(not f.channel.clear_of_jetties(pier,0.),"jetty blocks personal canoe")
 for j in g.PORTS.size():check(f.channel.clear_of_jetties(g.dock_point(j,true),0.),"public jetty clear of port "+str(j))
 for z in [-1.5,0.,1.5]:
  var p=Vector3(pier.x,0.,f.berths[i].z+z)
  var ray=PhysicsRayQueryParameters3D.create(p+U,p-U,1)
  var hit=state.intersect_ray(ray)
  check(hit and absf(hit.position.y-.12)<.004,"supporting deck at "+str(p))
 var query=PhysicsShapeQueryParameters3D.new()
 query.collision_mask=5
 query.shape=CapsuleShape3D.new()
 query.shape.radius=.32
 query.shape.height=1.63
 query.exclude=[g.floor_forms.get_rid(),g.actor.get_rid()]
 for point in f.waits[i]:
  check(g.river_depth(point.x,point.z)==0.,"dry waiting area")
  for j in range(25):
   var p=point.lerp(pier,j/24.)
   query.transform.origin=p+U*1.02
   check(state.intersect_shape(query,1).is_empty(),"obstacle on approach "+str(p))
 g.mode="foot"
 var entrance=pier-X*side*4.25
 g.actor.position=Vector3(entrance.x,g.surface_height(entrance.x,entrance.z)+.025,entrance.z)
 g.actor.velocity=Vector3.ZERO
 g.yaw=-side*PI*.5
 for j in 12:g.on_foot(1./60.,Vector2.ZERO,false)
 for j in 200:
  g.on_foot(1./60.,Vector2(0,1),false)
  if (g.actor.position.x-pier.x)*side>-.12:break
 print("Landing ",i," target ",pier," reached ",g.actor.position)
 check(g.actor.position.distance_to(pier)<.19 and absf(g.actor.position.y-.12)<.015,"walk up ramp")
 g.yaw=side*PI*.5
 for j in 200:
  g.on_foot(1./60.,Vector2(0,1),false)
  if (g.actor.position.x-entrance.x)*side<.1:break
 check(absf(g.actor.position.x-entrance.x)<.17 and not g.swimming.wet,"walk ashore")
