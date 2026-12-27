extends SceneTree
const Jobs=preload("res://pedestrian_jobs.gd")
const ID=preload("res://identity.gd")
const DT=1./60.
class Trial extends "res://cast.gd":
 var actor=Node3D.new()
 var raining=false
 func surface_height(_x,_z):return 0.
var g
var failures={}
func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok:failures[reason]=true
func stop(m,reason):
 var w={"m":m}
 var high=false
 var peaks=0
 var step=0.
 var prev
 for i in 265:
  var t=i*DT
  g.pose(m,DT,0.)
  m.head.rotation=Vector3.ZERO
  var feet=[m.feet[0].global_position,m.feet[1].global_position]
  Jobs.gesture(w,"look",t,8.-t,g)
  var active=m.has("sun_watch")
  g.small_motion(m,DT,reason=="talk",false,true)
  check(not m.has("sun_watch"),"stale request")
  for k in 2:
   check(m.feet[k].global_position.distance_to(feet[k])<.0001,"foot moved")
  var wrist=m.body.to_local(m.hands[0].global_position)
  if prev!=null:step=maxf(step,prev.distance_to(wrist))
  prev=wrist
  if wrist.y>1.47 and not high:peaks+=1
  high=wrist.y>1.47
  if reason=="" and i in [74,105,135]:
   var pos=m.head.to_local(m.hands[0].global_position)
   check(active and pos.y>.158 and pos.z<-.16,"hand missed brow")
  if t>3.7:check(not high,"stuck raised hand")
 check(peaks==(1 if reason=="" else 0),"wrong signal count "+reason)
 check(step<.093,"wrist pop "+reason)
 print("Sun watch ",reason," peaks ",peaks," max wrist step ",step)
func run():
 g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.actor.position=Vector3(0.,0.,-4.)
 g.sun=DirectionalLight3D.new()
 g.add_child(g.sun)
 g.sun.position=Vector3(-1.5,2.28,-2.7)
 g.sun.look_at(Vector3.ZERO)
 g.sun.light_energy=1.24
 await physics_frame
 for id in [0,2,7,13,16]:
  var p=ID.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  stop(m,"")
  if id!=0:continue
  g.raining=true
  stop(m,"rain")
  g.raining=false
  m.holding_cup=true
  stop(m,"cup")
  m.holding_cup=false
  m.root.rotation.y=PI
  stop(m,"turned away")
  m.root.rotation.y=0.
  g.sun.light_energy=.58
  stop(m,"cloud")
  g.sun.light_energy=1.24
  stop(m,"talk")
  g.walls=StaticBody3D.new()
  g.add_child(g.walls)
  g.solid(0.,0.,6.,6.,.2,2.3)
  await physics_frame
  await physics_frame
  stop(m,"roof")
  g.walls.free()
  await physics_frame
 print("Sky checks ",failures.size()," failures ",failures)
 quit(int(not failures.is_empty()))
