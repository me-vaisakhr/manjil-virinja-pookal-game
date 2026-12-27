# Run with the village or web pack. No renderer timing assertions on a dummy GPU.
extends SceneTree
var failures=0
func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 var light=g.contact_light
 var mm=light.marks
 var art
 for car in g.traffic:
  if car.model=="auto" and car.art.global_position.length()<24.:
   art=car.art
   break
 g.cam.position=Vector3(-.5,1.3,9.76)
 g.cam.look_at(Vector3(-2.4,.84,6.32))
 g.hero.root.position=Vector3(-3.44,.008,6.97)
 g.hero.root.rotation.y=-1.79
 g.pose(g.hero,.016,0.,0)
 g.atmosphere.set_compact(true)
 light.update(g)
 check(light.used>0 and light.used<=64 and light.budget==64,"Smooth keeps a bounded contact batch")
 check(light.batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Contact geometry never casts more shadows")
 check(g.sun.directional_shadow_blend_splits and g.sun.directional_shadow_fade_start<.9,"Soft transition between directional shadow ranges")
 var baseline=light.used
 g.swimming.air=.2
 light.update(g)
 check(light.used==baseline-3,"Jump removes two sole contacts and body shade")
 g.swimming.air=0.
 g.swimming.wet=true
 light.update(g)
 check(light.used==baseline-3,"No player shadow on river water")
 g.swimming.wet=false
 var f=g.hero.feet[0]
 var home=f.position
 f.global_position.y+=.37
 light.update(g)
 check(light.used==baseline-1,"A raised foot loses just its own contact")
 f.position=home
 g.hero.root.hide()
 light.update(g)
 check(light.used==baseline-3,"Hidden hero has no lingering shadow")
 g.hero.root.show()
 var neighbour=g.cast[1]
 var prev=neighbour.root.transform
 var sitting=neighbour.get("lap_mix",0.)
 neighbour.root.global_position=Vector3(-3.2,.008,6.38)
 neighbour.lap_mix=0.
 light.clear()
 light.person(g,neighbour)
 check(light.used>=1,"A nearby standing villager shades the ground")
 neighbour.lap_mix=1.
 light.clear()
 light.person(g,neighbour)
 check(light.used==0,"A seated villager casts no standing footprint")
 neighbour.root.transform=prev
 neighbour.lap_mix=sitting
 check(art!=null and art.get_meta("contact_hubs").size()==3,"Autorickshaw uses all three live wheel pivots")
 light.clear()
 light.vehicle(g,art)
 check(light.used==4,"Three tyres and one underbody on flat ground")
 var t=art.transform
 art.position.y+=.91
 light.clear()
 light.vehicle(g,art)
 check(light.used==0,"No floating mark under an airborne vehicle")
 art.transform=t
 var owned=Node3D.new()
 owned.name="UnderbodyShade"
 art.add_child(owned)
 light.vehicle(g,art)
 check(light.used==3,"Existing underbody shade suppresses double darkening")
 owned.free()
 light.clear()
 light.vehicle(g,g.bus_art)
 check(light.used<=1 and not g.loan.coach,"Service bus keeps its existing tyre shading")
 g.atmosphere.set_compact(false)
 light.update(g)
 check(light.marks==mm and light.budget==128 and light.used>0,"Quality changes reuse the same batch")
 g.bedtime.active=true
 light.update(g)
 check(light.used==0 and mm.visible_instance_count==0,"Sleep cutaway clears contacts")
 g.bedtime.active=false
 var start=Time.get_ticks_usec()
 for i in 90:light.update(g)
 print("Street, contact count ",light.used,", average update us ",(Time.get_ticks_usec()-start)/90.)
 quit(1 if failures else 0)
