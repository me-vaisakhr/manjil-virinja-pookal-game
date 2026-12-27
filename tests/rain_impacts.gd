extends SceneTree
# godot --headless --script tests/rain_impacts.gd
const Rain=preload("res://rain_cover.gd")
class Plot extends Node3D:
 var cam=Camera3D.new()
 var water_mat=ShaderMaterial.new()
 var atmosphere={"daylight":1.,"flash":0.}
 var weather_amount=0.
 var monsoon
 var farm_level=0.
 func paddy(_g,_p):return false
 func surface_height(_x,z):return .015*z

var errors=0
func check(ok,description):
 if ok:print("PASS ",description)
 else:
  push_error(description)
  errors+=1

func _initialize():call_deferred("run")

func run():
 var g=Plot.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.monsoon=g
 g.cam.position=Vector3(0,1.75,0)
 g.cam.rotation.x=-.2
 g.water_mat.shader=Shader.new()
 g.water_mat.shader.code="shader_type spatial; uniform int water_detail=2;"
 g.water_mat.set_shader_parameter("water_detail",2)
 var mask=Rain.new()
 var box=Transform3D(Basis.from_euler(Vector3(.12,.92,-.08)),Vector3(3,.8,-2))
 mask.add_box(box,Vector3.UP*.3,Vector3(.92,.58,1.8))
 check(mask.covered_below(Vector3(3,0,-2)),"Ground under a tilted cabin stays dry")
 check(not mask.covered_below(Vector3(3,3,-2)),"Surface above a cabin remains exposed")
 check(not mask.covered_below(Vector3(-2,0,-1)),"Uncovered road accepts impacts")
 mask.prime(g)
 mask.tick(g,1./30.)
 check(mask.impacts.batch.visible_instance_count==0,"Warmup never leaves a visible droplet")
 var plane=MeshInstance3D.new()
 plane.mesh=QuadMesh.new()
 plane.material_override=mask.material
 plane.position=Vector3(0,1.,-3.)
 g.add_child(plane)
 mask.add_box(Transform3D.IDENTITY,Vector3(0,2.,-5.),Vector3(16.,.5,15.))
 g.weather_amount=1.
 for i in 60:mask.tick(g,1./30.)
 check(mask.impacts.count==0,"Covered yard receives no impacts")
 mask.count=0
 for detail in [2,1,0]:
  g.water_mat.set_shader_parameter("water_detail",detail)
  g.weather_amount=1.
  for i in 60:mask.tick(g,1./30.)
  await process_frame
  var hit=mask.impacts
  var valid=hit.count>0 and hit.count<=hit.LIMIT and hit.count==hit.batch.visible_instance_count
  for i in hit.count:
   var p=hit.positions[i]
   valid=valid and absf(p.y-g.surface_height(p.x,p.z)-.005)<.001
  check(valid,"Bounded surface contacts at quality "+str(detail))
  g.weather_amount=0.
  for i in 20:mask.tick(g,1./30.)
  check(hit.count==0 and hit.batch.visible_instance_count==0,"No stale impacts in fair weather")
 g.free()
 quit(errors)
