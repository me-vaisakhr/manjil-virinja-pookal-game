extends SceneTree
# Same camera, clocks and scene for the neutral Phase 16 render and Phase 17 director optics.
const SHOTS={
 "grove":[438.,Vector3(-9.,2.0,29.),Vector3(20.,2.9,25.),Vector3(3.,.25,-1.)],
 "mist":[395.,Vector3(14.,2.0,3.),Vector3(31.,1.1,28.),Vector3(2.,.4,4.)],
 "rain":[959.,Vector3(17.,4.0,-4.),Vector3(34.,2.5,-47.),Vector3(2.,.8,-4.)],
 "sunset":[1090.,Vector3(43.,3.0,13.),Vector3(7.,2.2,8.),Vector3(-3.,.3,3.)],
 "night":[1175.,Vector3(-1.8,1.75,8.),Vector3(-10.,1.65,18.),Vector3(-.5,.22,2.5)],
 "day":[725.,Vector3(14.,3.2,2.),Vector3(31.,2.,28.),Vector3(2.,.4,4.)]
}
var g
func _initialize():
 Engine.physics_ticks_per_second=24
 run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]
 DirAccess.make_dir_recursive_absolute(out)
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 lod.phone=false
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.muted=true
 g.hud.hide()
 g.day=1
 g.hero.root.hide()
 for v in g.traffic:v.body.hide()
 g.bus_art.hide()
 lod.web_budget(g,false)
 var air=g.atmosphere.get("air")
 var cinema=g.get("cinema")
 print("Director present ",cinema!=null)
 g.cam.fov=60.
 g.rain.use_fixed_seed=true
 g.rain.seed=1519
 g.rain.preprocess=.9
 for k in SHOTS:
  if not k in args:continue
  var shot=SHOTS[k]
  g.mins=shot[0]
  g.game_time=12.
  g.water_clock=12.
  g.monsoon.reset_surface()
  if k=="rain":g.monsoon.collect(1.,14.)
  g.update_sky()
  if cinema:cinema.present(g,true,false,true)
  g.rain.emitting=k=="rain"
  g.rain.restart()
  g.rain.amount_ratio=g.weather_amount
  var frames=1 if args.has("--preview") else 48
  for i in frames:
   if i%4!=0 and i!=frames-1:continue
   var t=float(i)/maxf(1.,frames-1.)
   var pos=shot[1]+shot[3]*t
   g.cam.position=pos
   g.cam.look_at(shot[2]+shot[3]*t*.32)
   g.pos=pos
   g.actor.position=pos
   g.rain.position=pos+Vector3.UP*10.
   g.game_time=12.+i/24.
   g.update_life(4./24.)
   lod.select_meshes(g)
   g.contact_light.update(g)
   if air:air.present(g)
   if cinema:cinema.present(g,true,false,true)
   if i==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[k,i]))==OK)
  print("Recorded ",k," sun ",g.atmosphere.sun_axis," clouds ",g.atmosphere.cloud," compact ",g.atmosphere.compact)
 if "director" in args:await director_replay(g,cinema,lod,air,out)
 quit()

func director_replay(world,c,lod,air,out):
 # Compare the same stationary player and scene. Only Phase 17 has
 # the opt-in camera movement, lens switch, matte and colour grade.
 world.arrival.active=false
 world.mins=1020.
 world.monsoon.reset_surface()
 world.update_sky()
 world.rain.emitting=false
 world.mode="foot"
 world.actor.position=world.START
 world.pos=world.START
 world.hero.root.position=world.START
 world.hero.root.show()
 world.cam.fov=61.
 world.cam.global_position=world.START+Vector3(2.6,1.8,4.3)
 world.cam.look_at(world.START+Vector3.UP*1.13)
 if c:
  assert(c.begin(world))
  c.guide=false
  c.auto_pan=true
  c.matte=true
  c.graded=true
 for i in 96:
  if c:
   if i==48:c.change_lens()
   c.tick(world,1./24.)
  if i%4!=0 and i!=95:continue
  lod.select_meshes(world)
  world.contact_light.update(world)
  if air:air.present(world)
  if i==0:await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(out.path_join("director-%03d.png"%i))==OK)
 if c:c.finish(world)
 print("Recorded in-game director camera ",c!=null)
