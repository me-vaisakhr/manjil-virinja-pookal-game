extends RefCounted
const U=Vector3.UP
const RIDER=preload("res://rider.gd")
const DT=1./60.

static func step(g,n,axis=Vector2.ZERO,brake=false):
 for i in n:
  if not g.riding.active:return
  g.riding.tick(g,DT,axis,brake)
  if g.riding.active:
   g.riding.place(g,DT)
   g.riding.camera(g,DT)

static func run(g):
 var r=g.riding
 g.hailed=null
 g.board={}
 g.passengers.reset()
 g.bicycle.position=Vector3(-4.43,.04,8.6)
 # Movement tests run without AI ticks. Return animals to their
 # home spots so they cannot be frozen across the scooter's exit.
 for a in g.fauna.herd:a.root.position=a.home
 # Hens and the dog have separate physics bodies outside the herd. Move
 # those bodies for this synchronous test and leave their collision masks on.
 var positions={g.canine:g.canine.position}
 g.canine.position=g.dog_home
 for i in g.paws.size():
  positions[g.paws[i]]=g.paws[i].position
  g.paws[i].position=g.fowl[i].nest
 await g.get_tree().physics_frame
 r.reset(g)
 # Reset can relocate either bike from a fallback bay. Give the physics
 # server a frame to publish the new body positions before probing them.
 await g.get_tree().physics_frame
 var store=r.snapshot()
 for m in r.machines:
  var id=m.label+" "
  var start=m.art.to_global(RIDER.start(m.kind,1.))
  var head=m.art.position
  var fuel=m.fuel
  g.leave_vehicle(start+.025*U)
  var hit=KinematicCollision3D.new()
  var blocked=g.actor.test_move(g.actor.global_transform,m.art.position+U*.021-start,hit)
  if not blocked or hit.get_collider()!=m.blocker:
   print("Parking probe ",id,start," to ",m.art.position," blocker ",m.blocker.position," layer ",m.blocker.collision_layer," physics ",PhysicsServer3D.body_get_state(m.blocker.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM)," hit ",hit.get_collider() if blocked else null)
  g.check(blocked and hit.get_collider()==m.blocker,"parked "+id+"blocks walkers")
  g.update_prompt()
  g.check(g.active=="Motorcycle" and g.prompt.contains(m.label),id+"can be approached from beside the saddle")
  g.interact()
  g.check(g.mode=="moto" and r.active==m and m.state=="mount",id+"starts mounting")
  if r.active!=m:continue
  step(g,24,Vector2.UP)
  g.check(m.state=="mount" and m.art.position.distance_to(head)<.001 and not m.running,id+"immobile during boarding")
  step(g,84)
  g.check(m.running and m.state=="ride" and m.stand.rotation.x>1.2 and m.rpm>700.,id+"stand raised and engine idling")
  r.control(g,KEY_T)
  r.control(g,KEY_K)
  g.check(not m.automatic and m.gear==2 and m.shift>0.,id+"manual upshift disengages the clutch")
  step(g,15)
  r.control(g,KEY_J)
  r.control(g,KEY_T)
  g.check(m.automatic and m.gear==1,id+"manual downshift and automatic assistance")
  r.control(g,KEY_V)
  r.camera(g,DT)
  g.check(g.travel_view and g.cam.position.distance_to(m.art.position)<1.59,id+"view over the bars")
  g.check(not g.hero.head.visible and g.hero.gripping.all(func(hand):return hand.is_visible_in_tree() and g.cam.is_position_in_frustum(hand.global_position)),id+"retains hands on the bars in first person")
  r.control(g,KEY_V)
  r.camera(g,DT)
  g.check(g.hero.head.visible and g.hero.body.get_child(0).visible,id+"restores the head and collar for chase view")
  r.control(g,KEY_L)
  g.check(m.lamp.visible,id+"has a working headlamp")
  r.control(g,KEY_I)
  step(g,18,Vector2.DOWN)
  g.check(not m.running and absf(m.speed)<.01,id+"ignition off suppresses throttle")
  r.control(g,KEY_I)
  step(g,52,Vector2.DOWN)
  g.check(m.speed>1.25 and m.art.position.distance_to(head)>.48 and m.spin>.01 and m.fuel<fuel,id+"powers away, rolls and uses fuel")
  g.interact()
  g.check(m.state=="ride" and r.active==m,id+"cannot dismount in motion")
  step(g,11,Vector2(1.,1.))
  g.check(m.steer<-.01 and m.lean>.004 and m.fork.basis.z.x<-.01,id+"fork steers and chassis banks into the bend")
  var grip_error=0.
  for k in 2:
   var point=RIDER.GRIP[m.kind]*Vector3(1.-2.*k,1.,1.)
   var grip=m.fork.to_global(point-m.neck)
   grip_error=maxf(grip_error,grip.distance_to(g.hero.gripping[k].global_position))
  g.check(grip_error<.014,id+"both hands follow turned grips")
  step(g,70,Vector2.ZERO,true)
  g.check(m.speed==0. and m.plant>.98,id+"brakes to a stop and puts a foot down")
  step(g,37,Vector2.UP)
  g.check(m.speed<-.15 and m.speed>=-.79,id+"can be walked backwards at low speed")
  step(g,31,Vector2.ZERO,true)
  var other=r.machines[1] if m==r.machines[0] else r.machines[0]
  g.check(not r.passage(g,m,other.art.position,other.yaw),id+"cannot overlap the second parked two-wheeler")
  g.check(not r.dry(g,Vector3(26,0,0)) and r.dry(g,Vector3(26,2.55,-11)),id+"can cross by bridge only")
  g.check(r.in_lane(g,m,Vector3(g.road(1),0,1),0),id+"keeps parking off the travel lane")
  g.check(not r.passage(g,m,Vector3(g.road(11.)-3.95,0,11.),0.),id+"avoids roadside pole")
  r.control(g,KEY_I)
  r.control(g,KEY_U)
  g.check(m.fuel==m.spec.tank and not m.running,id+"refuels while stopped")
  m.art.position=m.spec.home
  m.yaw=m.spec.yaw
  r.align_chassis(g,m)
  var wet=g.weather_amount
  var speeds=[]
  for rain in [0.,1.]:
   g.weather_amount=rain
   m.art.position=m.spec.home
   m.speed=3.
   m.steer=0.
   for j in 12:r.integrate(g,m,1./120.,Vector2.ZERO,true)
   speeds.append(m.speed)
  g.weather_amount=wet
  g.check(speeds[1]>speeds[0]+.09,id+"loses braking grip in rain")
  m.art.position=m.spec.home
  m.speed=0.
  r.align_chassis(g,m)
  g.interact()
  step(g,112)
  g.check(g.mode=="foot" and not r.active and m.blocker.collision_layer==4 and m.stand.rotation.x==0.,id+"returns to stand with an accessible seat")
  if r.active:r.reset(g)
 var data=store.duplicate(true)
 data[0][3]=1.27
 r.restore(g,data)
 g.check(is_equal_approx(r.machines[0].fuel,1.27),"two-wheeler fuel survives save and reload")
 r.restore(g,store)
 for body in positions:
  body.position=positions[body]
  body.force_update_transform()
 g.leave_vehicle(g.START)
 g.hero.root.visible=true
 g.pose(g.hero,DT,0.)

