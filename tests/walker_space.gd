extends SceneTree
const Traffic=preload("res://traffic_brain.gd")
class Village extends Node3D:
 var presence=preload("res://presence.gd").new()
 var traffic_brain=Traffic.new()
 var actor=Node3D.new()
 var hero={"profile":{"child":false}}
 var households={"visible":[]}
 var board={}
 var bicycle=Node3D.new()
 var mode="foot"
 var cast=[]
var failures=0
func _initialize():run.call_deferred()
func check(ok,why):
 if ok:return
 if failures<10:printerr("FAIL ",why)
 failures+=1

func rig(g,child=false):
 var body=Node3D.new()
 g.add_child(body)
 var a={"walking":true,"m":{"root":body},"child":child}
 g.households.visible.append(a)
 return body

func run():
 var g=Village.new()
 root.add_child(g)
 g.add_child(g.actor)
 g.add_child(g.bicycle)
 g.bicycle.position=Vector3(0,0,-15)
 var a=rig(g)
 var b=rig(g,true)
 var p=g.presence
 for rate in [20,60]:
  var dt=1./rate
  for i in rate*6:
   var d=-3.+dt*i*1.2
   a.position=Vector3(d,0,0)
   b.position=Vector3(-d,0,0)
   p.resolve(g,dt)
   check(a.position.length()>=.639,"walking through player")
   check(b.position.length()>=.574,"child through player")
   check(a.position.distance_to(b.position)>=.554,"through one another")
  check(a.position.x>3.8 and b.position.x< -3.8,"return to routes")
  b.hide()
  a.position=Vector3(.67,0.,0.)
  p.resolve(g,dt)
  var v=p.walk(g,Vector3(4.,-.6,.35),.04)
  check(absf(v.x-1.575)<.001 and is_equal_approx(v.y,-.6) and is_equal_approx(v.z,.35),"player stopped but can slide")
  check(p.walk(g,Vector3.LEFT,.04).x== -1.,"player may retreat")
  b.show()
 g.actor.position=Vector3(0.,0.,10.)
 b.hide()
 var car=Node3D.new()
 g.add_child(car)
 for yaw in [0.,.78,1.57]:
  car.rotation.y=yaw
  var brain=g.traffic_brain
  brain.space.clear()
  var h=brain.add(car,Vector2(.99,2.2))
  var prev=Vector3.INF
  for i in 395:
   a.position=car.basis*Vector3(0.,0.,i*.04-6.)
   p.resolve(g,1./30.)
   var q=car.to_local(a.position)
   check(absf(q.x)>1.297 or absf(q.z)>2.50,"walked through parked vehicle")
   if prev.is_finite():check(a.position.distance_to(prev)<.114,"jump across vehicle "+str(i))
   prev=a.position
  check(car.to_local(a.position).z>9.,"rejoin after vehicle")
 g.traffic_brain.space.clear()
 g.households.visible[0].on_bus=true
 p.resolve(g,.016)
 check(p.people.is_empty() and p.space.tracks.is_empty(),"retired seated passenger")
 print("Crossing, player contact, parked vehicles and retirement failures ",failures)
 quit(1 if failures else 0)
