extends RefCounted
const U=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
var rng=RandomNumberGenerator.new()
var school=[]

static func tail(parent,tint=Color("b86633")):
 var c=preload("res://craft.gd").new()
 for s in [-1,1]:
  c.face(Vector3.ZERO,Z*.127+U*.094*s,Z*.106,Z*.03-U*.012*s,tint)
  c.rod(Vector3.ZERO,Z*.12+U*.081*s,.009,tint.lightened(.25),.002,4)
 return c.flush(parent,Z*.166)

func setup(g):
 rng.seed=24704
 var b=preload("res://craft.gd").new()
 for i in 9:
  var color=[Color("87aa82"),Color("f8e7bd"),Color("f9a444")][i%3]
  var fin=[Color("af7341"),Color("495849"),Color("e47538")][i%3]
  b.egg(Vector3.ZERO,Vector3(.06,.088,.205),color,8,4)
  for s in [-1,1]:
   b.egg(X*.04*s+U*.022-Z*.135,Vector3.ONE*.012,Color("181f19"),5,3)
   for j in (4 if i%3==0 else 0):
    b.egg(X*.052*s+Z*(j*.049-.079),Vector3(.009,.068,.012),Color("324d3e"),5,3)
   b.face(X*.049*s,X*.112*s+Z*.087-U*.043,X*.056*s+Z*.06,X*.049*s,Color("b7824c"))
   # Translucent-looking ventral and dorsal fins and a catchlight.
   b.egg(X*.048*s+U*.026-Z*.136,Vector3.ONE*.004,Color("f1efb3"),5,3)
   b.face(X*.01*s+U*.068-Z*.08,X*.013*s+U*.108+Z*.014,X*.01*s+U*.072+Z*.12,X*.01*s+U*.051+Z*.094,fin)
   b.face(X*.014*s-U*.059,X*.024*s-U*.092+Z*.084,X*.021*s-U*.05+Z*.144,X*.01*s-U*.032+Z*.117,fin)
  var model=b.flush(g)
  tail(model,fin)
  # Share body and fin meshes between shoals, animate each fish locally.
  for k in 6:
   var pool=[Vector3(24.35,0,-5.6),Vector3(27.55,0,10.5),Vector3(31.76,0,13.6),Vector3(25.6,0,26.),Vector3(33.55,0,-4.5),Vector3(24.25,0,-16.5)][k]
   var u=model if k==0 else model.duplicate()
   if k!=0:g.add_child(u)
   u.position=pool+Vector3(rng.randf_range(-1.11,1.11),-.53-.084*(i%5),rng.randf_range(-2.1,2.1))
   u.rotation.y=rng.randf_range(-1.55,1.55)
   u.scale=Vector3.ONE*rng.randf_range(.66,1.18)*(1. if i%3==0 else .83)
   u.position.y=clampf(u.position.y,g.river_bed(u.position.x,u.position.z)+.19,-.429)
   g.fish_silhouettes.append(u)
   school.append({"body":u,"fin":u.get_child(0),"group":k,"center":pool,"goal":u.position,"time":0.,"beat":i,"speed":0.})

func tick(g,dt,p):
 if p.distance_squared_to(Vector3(28,0,6))>4096.:return
 for r in school:
  var u=r.body
  if u.position.distance_squared_to(p)>1296.:continue
  r.time-=dt
  var away=u.position-p
  var flee=away.length_squared()<2.4
  if r.time<=0. or r.goal.distance_to(u.position)<.44:
   r.goal=r.center+Vector3(rng.randf_range(-1.77,1.77),rng.randf_range(-1.08,-.459),rng.randf_range(-3.6,3.6))
   r.goal.y=maxf(r.goal.y,g.river_bed(r.goal.x,r.goal.z)+.29)
   r.time=rng.randf_range(2.2,6.)
   r.cruise=rng.randf_range(.34,.95)
  var flow=g.current_at(u.position)
  var dir=away if flee else r.goal-u.position-flow*1.28
  var probe=u.position-u.basis.z.normalized()*.81
  if g.river_depth(probe.x,probe.z)<.62 or u.position.distance_squared_to(r.center)>31.:
   dir=r.center-u.position
   dir.y=-.69-u.position.y
   flee=true
  r.speed=move_toward(r.speed,1.7 if flee else r.cruise,dt*3.4)
  r.beat+=dt*(5.+r.speed*12.)
  u.rotation.y=rotate_toward(u.rotation.y,atan2(-dir.x,-dir.z),dt*(5.2 if flee else 1.85))
  u.rotation.x=move_toward(u.rotation.x,clampf(dir.y,-.21,.21),dt*.62)
  r.fin.rotation.y=.56*sin(r.beat)
  var next=u.position+flow*dt-u.basis.z.normalized()*dt*r.speed*(.89+.11*cos(r.beat*2.))
  # Soft separation avoids two fish passing straight through each other.
  for j in range(r.group,school.size(),6):
   var other=school[j]
   if r.body==other.body:continue
   var delta=next-other.body.position
   var length2=delta.length_squared()
   if length2<.124 and length2>.00001:
    next+=delta.normalized()*(.352-sqrt(length2))*minf(1.,dt*4.9)
  var lower=g.river_bed(next.x,next.z)+.195
  var upper=g.wave_height(next,g.water_clock)-.152
  if lower>upper:continue
  next.y=clampf(next.y,lower,upper)
  u.position=next
