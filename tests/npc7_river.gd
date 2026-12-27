extends SceneTree
# Follow a bite and a successful catch with a borrowed rod. Only the
# recording camera and the time to first bite are set by the replay.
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
 g.mins=946.
 g.game_time=12.
 g.water_clock=12.
 g.update_sky()
 for actor in g.cast:actor.root.hide()
 var p=Identity.preset(7)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 g.hero.root.hide()
 g.hero=m
 m.avatar=true
 m.phase=.31
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.far=26.
 g.cam.near=.015
 g.cam.fov=29.
 g.leave_vehicle(Vector3(g.bank_at(92.,false)+.65,.04,92.))
 g.stock={}
 g.catches.cast(g)
 if not g.catches.busy():quit(2);return
 g.cast_time=1.55
 for i in range(-48,192):
  if i==72:
   if g.catches.stage!="bite":quit(3);return
   g.catches.press(g,KEY_E)
  g.water_clock+=DT
  g.catches.tick(g,DT)
  g.pose(m,DT,0.)
  g.catches.pose(g)
  g.small_motion(m,DT)
  g.finish_clothes(m)
  if i<0 or i%2:continue
  var n=i/2
  if "--preview" in args and n not in [0,20,36,49,63,79,95]:continue
  var focal=m.head.get_node("Portrait").to_global(Vector3(0.,.132,-.115))
  var lift=smoothstep(.13,.75,g.catches.landing)
  var view=m.root.global_basis*Vector3(-.27+.045*lift,-.089+.077*lift,-.81-.205*lift)
  var aim=focal+m.root.global_basis*Vector3(-.112*lift,-.021-.14*lift,0.)
  g.cam.position=aim+view
  g.cam.fov=29.+10.*lift
  g.cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("river-%03d.png"%n)
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE river ",g.catches.stage)
 quit()
