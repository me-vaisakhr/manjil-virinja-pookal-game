extends SceneTree
# A repeatable run-in and stop with the normal follow camera. Feed the
# same distance, fatigue, sun and time samples to both release packs.
const DT=1./48.
var args=OS.get_cmdline_user_args()
func _initialize():run.call_deferred()
func run():
 seed(4866)
 Engine.physics_ticks_per_second=30
 Engine.max_physics_steps_per_frame=1
 root.msaa_3d=Viewport.MSAA_DISABLED
 var g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=true
 lod.preferences={"mode":"quality","scale":100,"distance":80,"shadows":true,"adaptive":false,"fps":false}
 root.disable_3d=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 print("VILLAGE LOADED")
 g.set_physics_process(false)
 g.set_process(false)
 Engine.max_fps=0
 root.disable_3d=false
 root.scaling_3d_scale=1.
 g.hud.hide()
 g.muted=true
 g.day=1
 g.game_time=12.
 g.water_clock=12.
 g.raining=false
 g.mins=568.
 g.update_sky()
 var origin=Vector3(.3,0.,8.34)
 origin.y=g.surface_height(origin.x,origin.z)
 g.leave_vehicle(origin)
 g.cast=[g.hero]
 g.yaw=1.19
 g.pitch=.085
 g.dist=3.2
 g.view_dist=g.dist
 g.cam.far=34.
 var heading=PI+.56
 var forward=Vector3(-sin(heading),0.,-cos(heading))
 var scale0=g.hero.profile.height/178.
 g.hero.root.scale=Vector3.ONE*scale0
 var updated="winded" in g
 for n in range(-168,168):
  g.speed=4.7*scale0*clampf(-n/9.,0.,1.)
  var metres=maxf(0.,-n-4.5) if n< -9 else pow(minf(n,0.),2.)/18.
  g.pos=origin-forward*metres*DT*4.7*scale0
  g.actor.position=g.pos
  g.hero.root.position=g.pos
  g.hero.root.rotation.y=heading
  g.stamina=clampf(82.+(-n if n<0 else n*.39)*DT*5.,0.,100.)
  if updated:g.winded.travel(DT,n< -9,g.speed/scale0,g.stamina)
  g.pose(g.hero,DT,g.speed)
  g.finish_people(DT)
  if n< -24 or n%2 or ("--check" in args and n not in [-22,44,84,158]):continue
  g.update_camera(2.*DT)
  lod.select_meshes(g)
  await RenderingServer.frame_post_draw
  if n in [-22,44,84,158]:print("RUN ",n," ",g.view_dist," ",g.hero.body.rotation," ",g.hero.profile.bottom," ",g.hero.root.visible)
  root.get_texture().get_image().save_png(args[0].path_join("sprint-%03d.png"%((n+24)/2)))
 quit()
