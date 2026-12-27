extends SceneTree
# A deliberately long lens makes gaps at the face switch easy to detect.
# Call with a graphical display at 768x640 and a temporary output folder.
const ID=preload("res://identity.gd")
class Stage extends "res://cast.gd":
 var distance_lod={"safe":false,"phone":true,"tier":0}
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func run():
 if DisplayServer.get_name()=="headless":
  printerr("A graphical display is required.")
  quit(1)
  return
 var g=Stage.new()
 root.add_child(g)
 var cam=Camera3D.new()
 g.add_child(cam)
 cam.current=true
 cam.fov=6.7
 cam.keep_aspect=Camera3D.KEEP_HEIGHT
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("274444")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color.WHITE
 env.ambient_light_energy=.62
 cam.environment=env
 var light=DirectionalLight3D.new()
 g.add_child(light)
 light.position=Vector3(1.7,2.,-3.)
 light.look_at(Vector3.ZERO)
 light.light_energy=1.
 var failures=0
 for id in [0,2,4,11,14]:
  var p=ID.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  g.pose(m,.02,0.)
  var face=m.head.get_node("Portrait")
  var centre=face.to_global(face.custom_aabb.get_center())
  var near_count=0
  for d in [8.3,8.49,8.5,8.51,8.7]:
   cam.position=centre+Vector3.FORWARD*d
   cam.look_at(centre)
   await process_frame
   await RenderingServer.frame_post_draw
   var img=root.get_texture().get_image()
   var n=0
   var bg=img.get_pixel(0,0)
   var size=img.get_size()
   var rect=Rect2i(size/2-Vector2i(50,60),Vector2i(100,120))
   for x in range(rect.position.x,rect.end.x):
    for y in range(rect.position.y,rect.end.y):
     if img.get_pixel(x,y)!=bg:n+=1
   if d==8.3:near_count=n
   if n<near_count*.80 or n<4000:failures+=1
   if d==8.3 or d==8.7:
    print("Face ",id," at ",d," m. Coverage ",n," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    if args.size() and args[0].begins_with("/"):
     img.save_png(args[0].path_join("portrait-%02d-%d.png"%[id,roundi(d*10)]))
  m.root.hide()
 print("Portrait boundary, 25 frames, missing faces ",failures)
 quit(int(failures!=0))
