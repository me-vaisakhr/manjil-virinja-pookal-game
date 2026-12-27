# Run with a graphics device to measure the actual alpha on both faces.
extends SceneTree
const Surface=preload("res://vehicle_glass.gdshader")
var failures=0

func check(condition,caption):
 if condition:print("PASS ",caption)
 else:
  push_error(caption)
  failures+=1

func _initialize():run.call_deferred()

func opacity(port,quad,angle):
 quad.rotation_degrees.y=angle
 await RenderingServer.frame_post_draw
 var img=port.get_texture().get_image()
 return img.get_pixel(32,32).a

func run():
 var material=ShaderMaterial.new()
 material.shader=Surface
 var keys=[]
 for entry in Surface.get_shader_uniform_list():keys.append(entry.name)
 check("finish_wet" in keys and "finish_day" in keys,"The glass shader uses the fleet weather parameters")
 if DisplayServer.get_name()=="headless":
  print("Use the compatibility renderer to check transmission")
  quit(int(failures>0))
  return
 var port=SubViewport.new()
 port.size=Vector2i(65,65)
 port.transparent_bg=true
 port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(port)
 port.add_child(Camera3D.new())
 var quad=MeshInstance3D.new()
 quad.mesh=QuadMesh.new()
 quad.mesh.size=Vector2(3.,2.)
 quad.material_override=material
 quad.position.z=-2.
 port.add_child(quad)
 for detail in [0,2]:
  material.set_shader_parameter("finish_detail",detail)
  material.set_shader_parameter("finish_day",1. if detail else .15)
  material.set_shader_parameter("finish_wet",0. if detail else 1.)
  var face=await opacity(port,quad,0.)
  var edge=await opacity(port,quad,72.)
  var driver=await opacity(port,quad,180.)
  var side=await opacity(port,quad,108.)
  check(face>.10 and face<.3,"Driver visible from outside at tier "+str(detail))
  check(edge>face+.12 and edge<.85,"Grazing reflections strengthen at tier "+str(detail))
  check(driver>.01 and driver<.1 and side<face,"Cabin view stays clear at tier "+str(detail))
 # Rear windows on the taxi are baked with the front-facing orientation.
 quad.mesh.center_offset=Vector3.FORWARD
 var rear=await opacity(port,quad,0.)
 check(rear>.01 and rear<.1,"Rear glass viewed from the cabin remains clear")
 port.free()
 quit(int(failures>0))
