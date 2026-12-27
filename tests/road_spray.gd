# godot --headless --script tests/road_spray.gd
extends SceneTree

const Spray=preload("res://road_spray.gd")
var failures=0

class Road extends Node3D:
 var water_mat=ShaderMaterial.new()
 var cam=Camera3D.new()
 var atmosphere={"sun_axis":Vector3.UP}
 var weather_amount=.9
 func _init():
  var shader=Shader.new()
  shader.code="shader_type spatial; uniform int water_detail=0; uniform sampler2D currents;"
  water_mat.shader=shader
  add_child(cam)
  cam.position=Vector3(0.,1.,4.)

func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func _initialize():run.call_deferred()

func run():
 var g=Road.new()
 root.add_child(g)
 var s=Spray.new()
 s.prime(g)
 s.tick(g,1./30.)
 check(s.batch.visible_instance_count==0 and s.count==0,"Warm-up sample clears without rainfall")
 s.burst(g,Vector3.ZERO,Vector3.RIGHT,Vector3.FORWARD,7.,0.,false)
 s.burst(g,Vector3.ZERO,Vector3.RIGHT,Vector3.FORWARD,0.,.9,false)
 s.burst(g,Vector3.LEFT*90.,Vector3.RIGHT,Vector3.FORWARD,7.,.9,false)
 check(s.count==0,"Dry, parked and distant contacts stay quiet")
 s.burst(g,Vector3.RIGHT,Vector3.RIGHT,Vector3.FORWARD,7.,.8,false)
 s.burst(g,Vector3.LEFT,Vector3.LEFT,Vector3.FORWARD,7.,.8,false)
 s.burst(g,Vector3.ZERO,Vector3.RIGHT,Vector3.FORWARD,2.,.8,true)
 s.burst(g,Vector3.RIGHT,Vector3.RIGHT,Vector3.FORWARD,7.,.2,false)
 var a=s.anchors[0]
 s.tick(g,.12)
 check(s.count==4 and s.anchors[0]==a and s.anchors[1].basis.x==-a.basis.x,"The fans remain at their contact points on the correct side")
 check(s.events[0].y>s.events[2].y and s.events[0].y>s.events[3].y,"Fast tyres displace more than steps and shallow contacts")
 for tier in [2,1,0]:
  g.water_mat.set_shader_parameter("water_detail",tier)
  s.tick(g,.01)
  check(s.count<=s.LIMITS[tier],"Live quality change enforces tier "+str(tier))
  for i in 100:
   s.burst(g,Vector3.LEFT,Vector3.LEFT,Vector3.BACK,8.,.9,false)
  check(s.count==s.LIMITS[tier] and s.batch.visible_instance_count==s.count,"Bounded burst capacity at tier "+str(tier))
  s.burst(g,Vector3.ZERO,Vector3.RIGHT,Vector3.FORWARD,1.,.2,true)
  check(s.events[0].y>3.,"A weak step does not evict a large splash")
 for i in 90:s.tick(g,1./60.)
 check(not s.count and not s.batch.visible_instance_count,"All parcels land and leave the draw list")
 s.burst(g,Vector3.RIGHT,Vector3.RIGHT,Vector3.FORWARD,9.,.82,false)
 g.cam.position.z=65.
 s.tick(g,.03)
 check(not s.count and not s.batch.visible_instance_count,"Moving the observer far away clears old spray")
 g.free()
 quit(failures)
