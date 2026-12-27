extends SceneTree
# Identical workload, assets, clock and camera on Phase 17 and 18.
# CPU microbenchmarks are deliberately isolated from startup and browser FPS.
const DT=1./24.
const Fx=preload("res://road_effects.gd")
const Rain=preload("res://monsoon.gd")
const SHOTS={
 "dawn":[410.,Vector3(-9.,2.,29.),Vector3(20.,2.9,25.),Vector3(2.,.20,-1.)],
 "rain":[959.,Vector3(17.,4.,-4.),Vector3(34.,2.5,-47.),Vector3(1.7,.45,-2.5)],
 "scooter":[1045.,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
}
var g
var out
func _initialize():run.call_deferred()
func report(label,times,extra={}):
 times.sort()
 var stats={"name":label,"n":times.size(),"median_ms":times[times.size()/2],"p95_ms":times[ceili(times.size()*.95)-1]}
 stats.merge(extra)
 print("PROFILE "+JSON.stringify(stats))
func run():
 var args=OS.get_cmdline_user_args()
 out=args[0]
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
 g.cam.position=Vector3(-9.,2.,29.)
 g.mins=410.
 lod.web_budget(g,false)
 g.update_sky()
 var air=g.atmosphere.air
 var hash=HashingContext.new()
 hash.start(HashingContext.HASH_SHA256)
 var times=[]
 var axis=Vector3(.91,.24,-.34).normalized()
 for i in 12:
  var at=Vector2(-12.+float(i)*8.4,23.-float(i)*4.4)
  var start=Time.get_ticks_usec()
  air.rebuild(at,axis)
  times.append((Time.get_ticks_usec()-start)*.001)
  hash.update(air.image.get_data())
 report("canopy rebuild",times,{"crowns":air.crowns.size(),"field_sha256":hash.finish().hex_encode()})
 var rain=Rain.new()
 rain.hollows_image()
 rain.fill=.83
 var results=PackedFloat32Array()
 times=[]
 for repeat in 7:
  var start=Time.get_ticks_usec()
  for i in 12000:
   var p=Vector2(sin(i*.103)*72.+8.,cos(i*.017)*120.-14.)
   var v=rain.pool(p.x,p.y)
   if repeat==0:results.append(v)
  times.append((Time.get_ticks_usec()-start)*.001)
 report("12000 puddle queries",times,{"sum":Array(results).reduce(func(a,b):return a+b,0.)})
 var fx=g.damage.effects
 var batched=fx.has_method("present")
 var samples=[]
 var api_writes=0
 var last_sum=Vector3.ZERO
 g.weather_amount=.17
 g.cam.look_at(Vector3(-2.,1.,3.))
 for repeat in 7:
  fx.clear()
  fx.phase=0.
  fx.rng.seed=18084
  for i in 120:
   var kind=[Fx.DUST,Fx.EXHAUST,Fx.SMOKE,Fx.FIRE][i%4]
   fx.spawn(kind,Vector3(-2.+i%12*.08,.3+i/120.,3.1),Vector3(.1,.25,.14),5.,.35)
  var start=Time.get_ticks_usec()
  for frame in 60:
   if batched:
    fx.call("tick",g,1./120.,false)
    fx.call("tick",g,1./120.,false)
    fx.call("present",g)
   else:
    fx.tick(g,1./120.)
    fx.tick(g,1./120.)
   if repeat==0:api_writes+=fx.live.size()*3*(1 if batched else 2)
  samples.append((Time.get_ticks_usec()-start)*.001)
  last_sum=Vector3.ZERO
  for p in fx.live:last_sum+=p.p
 report("120 particles, 120 physics steps, 60 frames",samples,{"instance_property_writes":api_writes,"particle_count":fx.live.size(),"position_sum":str(last_sum)})
 fx.clear()
 if args.has("--bench-only"):quit();return
 g.hero.root.hide()
 for v in g.traffic:v.body.hide()
 g.bus_art.hide()
 g.jeep_art.hide()
 var scooter
 for m in g.riding.machines:
  m.art.hide()
  m.running=false
  if m.kind=="scooter":scooter=m
 g.rain.use_fixed_seed=true
 g.rain.seed=1809
 g.rain.preprocess=.9
 for name in SHOTS:
  if name not in args:continue
  var shot=SHOTS[name]
  g.mins=shot[0]
  g.game_time=12.
  g.water_clock=12.
  g.monsoon.reset_surface()
  if name=="rain":g.monsoon.collect(1.,14.)
  g.update_sky()
  g.rain.emitting=name=="rain"
  g.rain.restart()
  g.rain.amount_ratio=g.weather_amount
  fx.clear()
  fx.rng.seed=18084
  g.combustion.timer=0.
  g.combustion.carry.clear()
  if name=="scooter":
   scooter.art.show()
   scooter.art.position=Vector3(-1.8,g.surface_height(-1.8,3.3),3.3)
   scooter.art.rotation=Vector3.ZERO
   scooter.running=true
   scooter.throttle=.64
   scooter.speed=0.
   g.actor.position=Vector3(-3.,.05,6.)
   g.pos=g.actor.position
  for i in range(-24,48):
   var t=clampf(float(i)/47.,0.,1.)
   if name=="scooter":
    var p=scooter.art.to_global(Vector3(.089,.134,-.755))
    g.cam.position=p+Vector3(1.45-.54*t,.47,-1.07)
    g.cam.look_at(p+Vector3(0.,.17,-.34))
    g.cam.fov=51.
    g.combustion.tick(g,DT)
    fx.tick(g,DT)
   else:
    g.cam.position=shot[1]+shot[3]*t
    g.cam.look_at(shot[2]+shot[3]*t*.32)
    g.cam.fov=60.
    g.actor.position=g.cam.position
    g.pos=g.actor.position
    g.rain.position=g.cam.position+Vector3.UP*10.
   g.game_time+=DT
   if i<0 or (i%4!=0 and i!=47):continue
   g.update_life(4.*DT)
   lod.select_meshes(g)
   g.contact_light.update(g)
   air.present(g)
   g.combustion.present(g)
   if i==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[name,i]))==OK)
  print("CAPTURE ",name)
 quit()
