extends SceneTree
# Two neighbours walking on reciprocal routes. Their scheduled marks stay
# identical between versions. Only the game's spacing pass may move them.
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
 var centre=Vector3(-2.21,0.,10.13)
 centre.y=g.surface_height(centre.x,centre.z)+.003
 g.leave_vehicle(centre+Vector3(7.,0.,-5.))
 g.hero.root.hide()
 var people=[]
 var rows=[]
 for j in 2:
  var p=Identity.preset([0,5][j])
  var m=g.person(centre,p.shirt,p.cloth,p.hair,p.female,PI*j,p)
  m.pedestrian=true
  m.phase=.24+.5*j
  people.append(m)
  g.cast.erase(m)
  rows.append({"root":m.root,"model":m,"mobile":true,"child":false})
 g.cam.keep_aspect=Camera3D.KEEP_HEIGHT
 g.cam.far=31.
 g.cam.near=.05
 g.cam.fov=33.
 for i in range(-12,192):
  var s=DT*i-2.
  for j in 2:
   var m=people[j]
   m.root.position=centre+Vector3(0.,0.,(2*j-1)*s*1.18)
   m.root.rotation=Vector3(0.,PI*j,0.)
   m.head.rotation=Vector3.ZERO
   g.pose(m,DT,1.18)
   g.small_motion(m,DT)
   g.finish_clothes(m)
  g.presence.space.resolve(g,rows,DT)
  if i<0 or i%2:continue
  var n=i/2
  if "--preview" in args and n not in [0,22,34,41,48,56,67,95]:continue
  var aim=centre+Vector3.UP*.80
  var distance=4.13+1.36*absf(s)
  var view=Vector3(.52,.55,1.).normalized()*distance
  g.cam.position=aim+view
  g.cam.look_at(aim)
  await process_frame
  await RenderingServer.frame_post_draw
  var file=args[0].path_join("pass-%03d.png"%n)
  if root.get_texture().get_image().save_png(file)!=OK:quit(1);return
 print("CAPTURE pass")
 quit()
