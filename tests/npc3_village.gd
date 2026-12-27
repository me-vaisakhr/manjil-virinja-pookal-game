extends SceneTree
# Recreate the tea-stall view with the same walker and a familiar greeting.
const Identity=preload("res://identity.gd")
const Social=preload("res://greetings.gd")
const DT=1./48.
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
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
 for person in g.cast:person.root.hide()
 g.bicycle.hide()
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.far=35.
 var at=Vector3(-4.1,0.,8.75)
 at.y=g.surface_height(at.x,at.z)+.01
 var p=Identity.preset(11)
 var m=g.person(at,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.pedestrian=true
 m.phase=.31
 var h=m.root.scale.x
 var target=Vector3(.192,1.462,-.102)
 var eye=Vector3(.52,1.545,-1.76)
 g.cam.fov=rad_to_deg(2.*atan(.5*.77/(eye-target).length()))
 g.cam.position=at+eye*h
 g.cam.look_at(at+target*h)
 for i in range(-24,144):
  g.pose(m,DT,0.)
  Social.hand_wave(m,clampf(i/141.,0.,1.),1)
  g.finish_clothes(m)
  if i<0 or i%3:continue
  if "--preview" in args and i not in [0,36,69,102]:continue
  await process_frame
  await RenderingServer.frame_post_draw
  var file=out.path_join("village-%03d.png"%(i/3))
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE village")
 quit()
