extends SceneTree
# Two continuous passes through the tea-stall scene with a tracking camera.
const Identity=preload("res://identity.gd")
const DT=1./48.
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 DirAccess.make_dir_recursive_absolute(args[0])
 root.msaa_3d=Viewport.MSAA_2X
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 seed(4866)
 var g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.hud.hide()
 g.muted=true
 g.day=1
 g.mins=565.
 g.game_time=12.
 g.water_clock=12.
 g.update_sky()
 for m in g.cast:m.root.hide()
 g.bicycle.hide()
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.far=35.
 for shot in [["dash",7,4.7],["stall",11,1.22]]:
  var id=shot[0]
  if "--only" in args and not id in args:continue
  var p=Identity.preset(shot[1])
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  m.phase=.31
  var h=m.root.scale.x
  var v=shot[2]
  for i in range(-24,96):
   var t=i*DT
   var at=Vector3(-3.26 if id=="dash" else -4.1,0.,(13.32 if id=="dash" else 8.1)+(1.-t)*v)
   at.y=g.surface_height(at.x,at.z)+.01
   m.root.position=at
   g.pose(m,DT,v)
   g.finish_clothes(m)
   if i<0 or i%2:continue
   var n=i/2
   if "--preview" in args and n not in [0,9,18,27,36,47]:continue
   var aim=at+Vector3(0.,.85,0.)*h
   var view=Vector3(2.33,.1,-.88) if id=="dash" else Vector3(1.38,.215,-2.38)
   g.cam.fov=rad_to_deg(2.*atan(1.005/view.length()))
   g.cam.position=aim+view*h
   g.cam.look_at(aim)
   await process_frame
   await RenderingServer.frame_post_draw
   var file=args[0].path_join("%s-%03d.png"%[id,n])
   if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
  m.root.hide()
  print("CAPTURE ",id)
 quit()
