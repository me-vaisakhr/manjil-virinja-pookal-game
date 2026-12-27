extends SceneTree
const C=preload("res://combustion.gd")
const Cloud=preload("res://combustion_cloud.gd")
var fails=0
func check(ok,label):
 if ok:print("PASS ",label)
 else:
  fails+=1
  push_error(label)
func _initialize():run.call_deferred()
func run():
 check(C.rate("scooter",.8,0.)>C.rate("taxi",.8,0.),"Two-stroke emits more visible vapour than petrol taxi")
 check(C.rate("lorry",1.,0.)>C.rate("lorry",0.,0.)*3.,"Diesel plume responds to load")
 check(C.rate("lorry",.9,1.)<C.rate("lorry",.9,0.),"Rain reduces visible exhaust")
 check(C.tint("scooter",.8).b>C.tint("scooter",.8).r and C.tint("lorry",1.).r<C.tint("taxi",1.).r,"Fuel types have distinct smoke colours")
 var tex=Cloud.texture()
 check(tex==Cloud.texture() and tex.get_width()==64 and tex.get_height()==96,"One shared procedural plume texture")
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.muted=true
 g.cam.position=Vector3(-2.,1.2,4.)
 g.atmosphere.set_compact(false)
 g.mins=725.
 g.update_sky()
 var c=g.combustion
 var fx=g.damage.effects
 fx.clear()
 g.jeep_art.hide()
 g.bus_art.hide()
 for v in g.traffic:v.body.hide()
 for m in g.riding.machines:
  m.art.hide()
  m.running=false
 var s=g.riding.machines[0]
 for m in g.riding.machines:
  if m.kind=="scooter":s=m
 s.art.show()
 s.art.position=Vector3(-1.8,0.,3.3)
 s.art.rotation=Vector3.ZERO
 s.throttle=.8
 for i in 24:c.tick(g,1./24.)
 check(fx.live.is_empty(),"Switched-off scooter emits no smoke")
 s.running=true
 for i in 48:
  c.tick(g,1./24.)
  fx.tick(g,1./24.)
 check(fx.live.size()>0 and fx.live.size()<=C.MAX_EXHAUST,"Running scooter emits within global budget")
 var p=s.art.to_global(C.OUTLET.scooter)
 check(fx.live[0].p.distance_to(p)<4.,"Particles originate at the real silencer")
 var start=fx.live.back().p
 fx.tick(g,.2)
 check(fx.live.back().p.distance_to(start)>.01,"Puffs move in world space after leaving nozzle")
 check(not s.art.has_node("ExhaustOutlet"),"Authored motorcycle tailpipe not duplicated")
 s.running=false
 var count=c.emitted
 for i in 60:
  c.tick(g,1./24.)
  fx.tick(g,1./24.)
 check(c.emitted==count and fx.live.is_empty() and not fx.cloud.visible,"Stopping engine ends emission and existing smoke fades")
 var truck=g.traffic[2]
 truck.body.show()
 truck.body.position=Vector3(-2.,0.,3.)
 truck.vel=7.
 truck.borrowed=false
 truck.resting=false
 for i in 24:
  c.tick(g,1./24.)
  fx.tick(g,1./24.)
 var pipe=truck.art.get_node_or_null("ExhaustOutlet")
 check(is_instance_valid(pipe) and pipe.position.is_equal_approx(C.OUTLET[truck.model]),"Diesel outlet has matching physical pipe geometry")
 truck.resting=true
 count=c.emitted
 for i in 24:c.tick(g,1./24.)
 check(c.emitted==count,"Resting traffic does not emit exhaust")
 truck.body.hide()
 fx.clear()
 fx.engine(Vector3(0,0,0),.85,true,.25)
 check(fx.live.any(func(a):return a.k==fx.FIRE) and fx.live.any(func(a):return a.k==fx.SMOKE),"Vehicle damage still emits fire and smoke")
 fx.clear()
 var k=g.waiter.kitchen
 g.mins=480.
 g.shops.tick(g)
 k.ambient(g,.1)
 check(k.parts.fire.visible and k.parts.fire.get_child_count()==3,"Three animated clay-stove flames are active during opening hours")
 g.cam.position=k.shell.to_global(preload("res://kitchen_art.gd").PAN+Vector3(-.60,.25,.15))
 c.present(g)
 check(c.heat.visible,"Nearby hot stove enables local heat refraction")
 g.atmosphere.set_compact(true)
 c.present(g)
 check(not c.heat.visible,"Compact graphics disable screen refraction")
 g.atmosphere.set_compact(false)
 g.mins=180.
 g.shops.tick(g)
 k.ambient(g,.1)
 c.present(g)
 check(not k.parts.fire.visible and not k.steam[1].visible and not c.heat.visible,"Closed tea shop has no flame, boiler steam or shimmer")
 quit(fails)
