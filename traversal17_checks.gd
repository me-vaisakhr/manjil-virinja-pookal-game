extends RefCounted
static func run(g):
 var dt=1./60.
 var right=Vector2(1.,0.)
 var start=g.stamina
 var scale0=clampf(g.hero.profile.height/178.,.65,1.)
 var walked=false
 var animated=false
 var centre=false
 var swam=false
 var max_y=-100.
 var min_y=100.
 var stepped=false
 var dry=false
 # The paddy is slower than an open road. Profile the dry transition,
 # immersion, stroke, resting buoyancy and the climb at the opposite bank.
 g.leave_vehicle(Vector3(20.42,.12,6.))
 for i in 1150:
  g.on_foot(dt,right,false)
  if i==28:walked=g.speed>=1.43*scale0 and g.speed<1.62*scale0
  if g.swimming.wet and g.swimming.blend<.1:stepped=true
  if g.swimming.blend>.999:
   swam=true
   if not centre and g.actor.position.x>28.48:
    centre=true
    for j in 100:
     g.on_foot(dt,Vector2.ZERO,false)
     max_y=maxf(max_y,g.actor.position.y)
     min_y=minf(min_y,g.actor.position.y)
   g.hero.root.position=g.actor.position
   g.pose(g.hero,dt,0.)
   g.swimming.animate(g,dt)
   animated=animated or g.swimming.strokes.splash
  if g.actor.position.x>36.5 and not g.swimming.wet:
   dry=true
   break
 print("Cross river end ",g.actor.position," full stroke ",animated," walking ",walked," float ",min_y,"..",max_y)
 g.check(walked,"Default player walk on the dry strip is about 1.55 metres per second")
 g.check(stepped and swam and animated,"Shin-deep wading leads to swimming and a water contact stroke")
 g.check(centre and max_y-min_y<.05 and min_y> -1.6,"Resting midstream keeps the swimmer afloat")
 g.check(dry,"Swim right across and climb the opposite bank")
 g.leave_vehicle(Vector3(28.75,-1.495,-5.))
 g.yaw=0.
 for j in 236:g.on_foot(dt,Vector2(0,1),true)
 g.check(g.actor.position.z< -9. and g.swimming.wet and g.actor.position.y<-.7,"Swim beneath a bridge without snapping up to road level")
 g.leave_vehicle(Vector3(28.75,g.DECK+.06,-11.))
 for j in 40:g.on_foot(dt,right,true)
 g.check(not g.swimming.wet and g.actor.position.y>2.4 and g.speed>4.4*scale0,"Shift runs across the dry bridge")
 # Same input must end the sprint when Shift is released.
 for j in 30:g.on_foot(dt,right,false)
 g.check(g.speed<1.65*scale0 and g.speed>1.4*scale0,"Shift release returns to walking speed")
 g.stamina=start
 g.leave_vehicle(g.START)
 var journal=g.journal
 var old=g.cam.global_transform
 g.leave_vehicle(Vector3(-4.1,.07,5))
 g.cam.position=Vector3(-2.4,1.77,5)
 g.cam.look_at(g.cast[1].root.position+Vector3.UP*1.36)
 journal.toggle(g)
 g.check(journal.target.get("who","")=="Rajan" and journal.info.has_all(["current","next"]),"5 selects the tea vendor under the camera and explains his shift")
 journal.toggle(g)
 g.check(journal.target.is_empty(),"Stop following without changing the delivery objective")
 g.cam.global_transform=old
 for i in range(2,7):
  g.check(g.staff_jobs.describe(g,i).has_all(["current","next"]),"Staff workday for "+journal.NAMES[i])
 for w in g.walker:
  g.check(journal.describe(g,{"kind":"walker","subject":w}).has_all(["current","next"]),"Walking job for "+w.who)
