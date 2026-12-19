extends RefCounted

static func run(g):
 var save=[g.actor.position,g.yaw,g.pitch,g.stamina,g.mins,g.weather_amount,g.muted,g.monsoon.fill,g.river_speed]
 var m=g.monsoon
 var fruit=g.plantains
 fruit.tick(g,1.)
 var bunch=fruit.active.values().front()
 fruit.grow(bunch,.1)
 var bud=bunch.flower.visible
 fruit.grow(bunch,.42)
 var green=bunch.hands[0].mesh==fruit.meshes[1]
 g.check(bunch.flower.position.distance_to(bunch.stem.position-Vector3.UP*bunch.stem.scale.y)<.01,"flower stays attached as the fruit stalk grows")
 fruit.grow(bunch,.71)
 var ripe=bunch.hands[0].mesh==fruit.meshes[3] and not bunch.flower.visible
 fruit.grow(bunch,.86)
 var dropped=bunch.hands[0].position.distance_to(bunch.ground[0])<.001
 fruit.grow(bunch,.997)
 g.check(bud and green and ripe and dropped and not bunch.root.visible,"plantain flowers, sets green hands, ripens, drops and rests")
 m.fill=0.
 m.collect(1.,12.)
 m.collect(0.,30.)
 var max_pool=0.
 var min_pool=1.
 for i in 150:
  var depth=m.pool(1.94,i*.2)
  max_pool=maxf(max_pool,depth)
  min_pool=minf(min_pool,depth)
 g.check(max_pool>.5 and min_pool==0.,"wet road holds local pools for 30 seconds after the rain")
 m.collect(0.,150.)
 g.check(m.fill==0. and m.pool(0.,0.)==0.,"standing water evaporates in dry weather")
 g.muted=true
 var sky=g.atmosphere
 g.weather_amount=1.
 sky.until_strike=0.
 sky.until_thunder=-1.
 sky.storm_tick(g,.033)
 g.check(sky.flash>.5 and sky.until_thunder>1. and g.env.ambient_light_energy>sky.ambient,"lightning illuminates the village before thunder")
 sky.storm_tick(g,.65)
 g.check(sky.flash==0. and sky.until_thunder>0.,"a brief flash fades before the sound arrives")
 sky.storm_tick(g,6.)
 g.check(sky.until_thunder<0. and sky.flash==0.,"muted lightning consumes its thunder without delayed playback")
 g.weather_amount=0.
 g.river_speed=.43
 var flow=g.current_at(Vector3(28.75,0,12))
 g.check(flow.z>.4 and flow.z>g.current_at(Vector3(23.,0,12)).z and g.current_at(Vector3(1,0,12)).is_zero_approx(),"faster midstream and dry land has no current")
 var clearance=true
 for span in g.SPANS:
  var width=g.bank_at(span,false)-g.bank_at(span,true)
  clearance=clearance and absf(width-22.5)<.01 and g.crossing_at(g.CHANNEL_X+10.,span)
 g.check(clearance,"all five bridges span a 22.5 metre channel")
 for span in g.SPANS:
  for side in [-1.,1.]:
   var dt=g.get_physics_process_delta_time()
   g.leave_vehicle(Vector3(g.CHANNEL_X,g.DECK+.02,span+side*3.27))
   g.update_prompt()
   var jump_ok=g.prompt.begins_with("SPACE") and g.swimming.jump(g)
   var vault_height=0.
   for i in roundi(1.6/dt):
    g.on_foot(dt,Vector2.ZERO,false)
    g.damage.effects.tick(g,dt)
    if absf(absf(g.actor.position.z-span)-3.73)<.13:vault_height=g.actor.position.y-g.DECK
   g.check(jump_ok and vault_height>1.05 and g.swimming.wet and g.swimming.blend>.9 and (g.actor.position.z-span)*side>8.,"jump over intact bridge railing into swimming depth at %s side %s"%[span,side])
 g.leave_vehicle(Vector3(21.,.02,6.))
 g.update_prompt()
 var start=g.swimming.jump(g)
 var peak=0.
 var wet=false
 for i in 78:
  g.on_foot(1./60.,Vector2.ZERO,false)
  peak=maxf(g.actor.position.y,peak)
  wet=wet or g.swimming.entered
 g.check(start and peak>.62 and wet and g.swimming.blend>.9 and g.swimming.air==0.,"Space launches from a clear bank and lands swimming")
 var old=g.actor.position
 for i in 61:g.on_foot(1./60.,Vector2.ZERO,false)
 g.check(g.actor.position.z>old.z+.21 and g.swimming.through_water<.02,"a resting swimmer drifts with the current without paddling")
 g.leave_vehicle(Vector3(20.9,.12,12.))
 g.check(g.swimming.jump_target(g)==null,"a moored canoe blocks a jump through the hull")
 g.leave_vehicle(Vector3(8.8,.01,6.45))
 g.speed=1.42
 g.hero.root.position=g.pos
 var count=m.steps
 m.foot_wait=0.
 m.tick(g,.033)
 g.check(m.steps==count+1,"a paddy step emits droplets and leaves a ring at the foot")
 var n=g.damage.effects.live.size()
 m.spray(g,g.pos-Vector3.RIGHT*1.39,Vector3.RIGHT,Vector3.BACK,8.,.92)
 g.check(m.reactions.has(g.hero.root.get_instance_id()) and g.damage.effects.live.size()>n,"tyre spray hits a pedestrian inside the fan")
 m.react(g,1.8)
 g.check(m.reactions.is_empty(),"splash flinch releases the walking rig")
 # Use the actual taxi wheel nodes, with a controlled sweep through a
 # depression. A parked car must not generate a second spray.
 var taxi=g.traffic[0]
 var old_car=taxi.art.global_transform
 var visible=taxi.body.visible
 taxi.body.show()
 m.fill=1.
 var wet_at=Vector3.ZERO
 for i in 90:
  var z=4.+.1*i
  var x=g.road(z)+2.22
  if m.pool(x,z)>.69:
   wet_at=Vector3(x,.31,z)
   break
 taxi.art.global_transform=Transform3D(Basis.IDENTITY,wet_at-taxi.roll[0].position-Vector3.BACK*.27)
 m.frame+=1
 m.wheels(g,taxi.art,taxi.roll,.033)
 var before=m.rings
 m.frame+=1
 taxi.art.global_position+=Vector3.BACK*.27
 m.wheels(g,taxi.art,taxi.roll,.033)
 var rolling=m.rings
 m.frame+=1
 m.wheels(g,taxi.art,taxi.roll,.033)
 g.check(wet_at!=Vector3.ZERO and rolling>before and m.rings==rolling,"a moving taxi splashes in a visible puddle and stops when parked")
 taxi.art.global_transform=old_car
 taxi.body.visible=visible
 m.previous.clear()
 m.reactions.clear()
 var regular=g.river_visits.visitors[0]
 g.mins=656.
 regular.slot=-1
 regular.phase="home"
 var states={}
 for i in 520:
  g.river_visits.tick(g,.1)
  states[regular.phase]=1
 g.check(states.has_all(["wash","swim","return","home"]) and not regular.m.root.visible,"a visitor wades in, washes, swims and leaves the river")
 g.leave_vehicle(save[0])
 g.yaw=save[1]
 g.pitch=save[2]
 g.stamina=save[3]
 g.mins=save[4]
 g.weather_amount=save[5]
 g.muted=save[6]
 m.fill=save[7]
 g.river_speed=save[8]
 g.update_sky()
