extends SceneTree
# Identical game asset locations and scripted ignition states in both packs.
const DT=1./24.
const Art=preload("res://kitchen_art.gd")
const Home=preload("res://domestic_kitchen.gd")
const Fleet=preload("res://fleet.gd")
var g
var fx
var combust
var k
var home
var machine
var lorry
var car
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
 g.jeep_art.hide()
 for m in g.riding.machines:
  m.art.hide()
  if m.kind=="scooter":machine=m
 for c in g.traffic:
  if c.model=="lorry":lorry=c;break
 lod.web_budget(g,false)
 fx=g.damage.effects
 combust=g.get("combustion")
 k=g.waiter.kitchen
 home=g.households.houses[0]
 g.cast[1].root.hide()
 print("Combustion available ",combust!=null)
 for shot in ["kitchen","home","chimney","scooter","diesel","engine"]:
  if not shot in args:continue
  fx.clear()
  fx.rng.seed=16084
  if combust:
   combust.carry.clear()
   combust.timer=0.
  g.mins=510. if shot in ["home","kitchen","chimney"] else 1045.
  g.game_time=12.
  g.water_clock=12.
  g.update_sky()
  g.rain.emitting=false
  g.shops.tick(g)
  g.households.kitchen.records.clear()
  if shot in ["home","chimney"]:
   g.actor.position=g.new_markers.Kitchen
   g.households._scan(g.actor.position)
   g.households.kitchen._heat(g,home)
  else:g.actor.position=Vector3(-3.,.05,6.)
  if shot=="kitchen":g.actor.position=k.shell.to_global(Vector3(2.9,.02,-1.9))
  g.pos=g.actor.position
  g.in_house=shot in ["home","kitchen"]
  if shot=="scooter":
   machine.art.show()
   machine.art.position=Vector3(-1.8,g.surface_height(-1.8,3.3),3.3)
   machine.art.rotation=Vector3.ZERO
   machine.running=true
   machine.speed=0.
   machine.throttle=.64
  if shot=="diesel":
   lorry.body.show()
   lorry.body.rotation=Vector3.ZERO
   lorry.vel=6.
   lorry.body.position=Vector3(-1.65,g.surface_height(-1.65,-22.)+.44,-22.)
   lorry.resting=false
  if shot=="engine":
   car=Fleet.mount(g,"taxi")
   car.position=Vector3(-1.65,g.surface_height(-1.65,3.1)+.49,3.1)
  var frames=48
  for i in range(-36,frames):
   var t=clampf(float(i)/(frames-1.),0.,1.)
   if shot=="diesel":
    var z=-22.+maxf(0.,float(i))*.11
    lorry.body.position.z=z
   camera(shot,t)
   g.game_time+=DT
   if shot=="kitchen":
    k.ambient(g,DT)
    k._vapour(0,Art.PAN+Vector3.UP*.08,.91)
   if shot in ["home","chimney"]:g.households.kitchen.tick(g,DT,null)
   if shot=="engine":
    fx.engine(car.to_global(Vector3(.04,.57,1.72)),.91,true,DT)
   if combust:
    combust.tick(g,DT)
    combust.present(g)
   fx.tick(g,DT)
   if i<0 or (i%4!=0 and i!=frames-1):continue
   lod.select_meshes(g)
   g.contact_light.update(g)
   g.atmosphere.air.present(g)
   if i==0:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   assert(root.get_texture().get_image().save_png(out.path_join("%s-%03d.png"%[shot,i]))==OK)
  print("Recorded ",shot," particles ",fx.live.size())
  if shot=="scooter":
   machine.running=false
   machine.art.hide()
  if shot=="diesel":
   lorry.vel=0.
   lorry.body.hide()
  if shot=="engine":car.free()
 quit()
func camera(shot,t):
 var eye=Vector3.ZERO
 var focus=Vector3.ZERO
 g.cam.fov=47.
 match shot:
  "kitchen":
   var p=Art.PAN+Vector3(-.054,-.048,0.)
   focus=k.shell.to_global(p)
   eye=k.shell.to_global(p+Vector3(-.54,.18,.34-.16*t))
   g.cam.fov=53.
  "home":
   var p=g.stove_flame.global_position+Vector3.UP*.155
   focus=p
   eye=p+Vector3(.24-.49*t,.16,.76)
   g.cam.fov=48.
  "chimney":
   var p=home.frame*Vector3(Home.OUTLET.x*home.k,Home.OUTLET.y+.14,Home.OUTLET.z)
   focus=p+Vector3(0.,.48,0.)
   eye=p+home.frame.basis*Vector3(home.k*(3.0+t*.55),1.9,1.3)
   g.cam.fov=44.
  "scooter":
   var p=machine.art.to_global(Vector3(.089,.134,-.755))
   focus=p+Vector3(.0,.17,-.34)
   eye=p+Vector3(1.45-.54*t,.47,-1.07)
   g.cam.fov=51.
  "diesel":
   var p=lorry.art.to_global(Vector3(-.70,-.17,-2.68))
   focus=p+Vector3(.4,.38,-.40)
   eye=p+Vector3(-1.7,.48,-2.15+t*.35)
   g.cam.fov=58.
  "engine":
   var p=car.to_global(Vector3(.04,.57,1.72))
   focus=p+Vector3(.0,.36,.0)
   eye=p+Vector3(2.35-.55*t,1.16,2.65)
   g.cam.fov=55.
 g.cam.position=eye
 g.cam.look_at(focus)
