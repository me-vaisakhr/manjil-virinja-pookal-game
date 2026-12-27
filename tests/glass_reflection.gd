# Render the actual pane and an opaque object on the reflected ray.
# godot --resolution 256x144 --script tests/glass_reflection.gd
extends SceneTree

const Surface=preload("res://vehicle_glass.gdshader")
var failures=0
var port=SubViewport.new()
var target=MeshInstance3D.new()
var panel=MeshInstance3D.new()
var finish=ShaderMaterial.new()

func _initialize():run.call_deferred()

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  push_error(label)
  failures+=1

func read_pixel(colour):
 target.material_override.albedo_color=colour
 await RenderingServer.frame_post_draw
 return port.get_texture().get_image().get_pixel(64,64)

func changes_without_leaking():
 var red=await read_pixel(Color.RED)
 var green=await read_pixel(Color.GREEN)
 check(absf(red.a-green.a)<.005,"Reflection colour leaves transmission unchanged")
 return Vector2(red.r-green.r,green.g-red.g)

func run():
 if DisplayServer.get_name()=="headless":
  push_error("A graphics device is required to check glass reflections")
  quit(1)
  return
 port.size=Vector2i(129,129)
 port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 port.transparent_bg=true
 root.add_child(port)
 port.add_child(Camera3D.new())
 for obj in [target,panel]:
  obj.mesh=QuadMesh.new()
  obj.mesh.size=Vector2(1.35,1.)
  port.add_child(obj)
 panel.position=Vector3(0,0,-2.)
 panel.rotation_degrees.y=71.
 finish.shader=Surface
 panel.material_override=finish
 var marker=StandardMaterial3D.new()
 marker.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 target.material_override=marker
 # Camera at origin. Reflected centre ray points right and further away.
 var ray=Vector3.FORWARD.bounce(panel.basis.z)
 target.position=panel.position+ray*2.5
 await RenderingServer.frame_post_draw
 var change=await changes_without_leaking()
 check(minf(change.x,change.y)>.12,"The exterior pane reflects changing opaque geometry beyond it")
 for detail in [0,1]:
  finish.set_shader_parameter("finish_detail",detail)
  check((await changes_without_leaking()).length()<.005,"No live ray search at tier "+str(detail))
 finish.set_shader_parameter("finish_detail",2)
 finish.set_shader_parameter("showroom",true)
 check((await changes_without_leaking()).length()<.005,"Garage reflections stay independent of the screen")
 finish.set_shader_parameter("showroom",false)
 panel.rotation_degrees.y+=180.
 check((await changes_without_leaking()).length()<.005,"Cabin side does not reflect the exterior screen")
 panel.rotation_degrees.y-=180.
 target.position=Vector3(.5,0.,-1.4)
 target.mesh.size=Vector2(.86,1.)
 check((await changes_without_leaking()).length()<.005,"Foreground geometry cannot reflect behind the glass")
 target.position=panel.position+ray*.32
 target.mesh.size=Vector2(.27,1.)
 check((await changes_without_leaking()).length()<.005,"Nearby window trim does not reflect on itself")
 panel.position.z=-17.
 target.position=panel.position+ray*2.5
 target.mesh.size=Vector2(1.35,1.)
 check((await changes_without_leaking()).length()<.005,"Distant vehicles skip the live trace")
 port.free()
 quit(int(failures>0))
