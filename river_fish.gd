extends RefCounted
const U=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
var rng=RandomNumberGenerator.new()
var school=[]

static func tail(parent):
 var c=preload("res://craft.gd").new()
 for s in [-1,1]:
  c.face(Vector3.ZERO,Z*.127+U*.094*s,Z*.106,Z*.03-U*.012*s,Color("b86633"))
  c.rod(Vector3.ZERO,Z*.12+U*.081*s,.009,Color("ffa454"),.002,4)
 return c.flush(parent,Z*.166)

func setup(g):
 rng.seed=24704
 var b=preload("res://craft.gd").new()
 for i in 12:
  b.egg(Vector3.ZERO,Vector3(.06,.088,.205),Color("648972"),8,4)
  for s in [-1,1]:
   b.egg(X*.04*s+U*.022-Z*.135,Vector3.ONE*.012,Color("181f19"),5,3)
   for j in 4:
    b.egg(X*.052*s+Z*(j*.049-.079),Vector3(.009,.068,.012),Color("324d3e"),5,3)
   b.face(X*.049*s,X*.112*s+Z*.087-U*.043,X*.056*s+Z*.06,X*.049*s,Color("b7824c"))
  var u=b.flush(g)
  u.position=Vector3(25.+i*.49,-.42,8.+i*.63)
  u.scale=Vector3.ONE*rng.randf_range(.64,1.05)
  g.fish_silhouettes.append(u)
  school.append({"body":u,"fin":tail(u),"goal":u.position,"time":0.,"beat":i,"speed":0.})

func tick(g,dt,p):
 if p.distance_squared_to(Vector3(28,0,12))>2500.:return
 for r in school:
  var u=r.body
  r.time-=dt
  var away=u.position-p
  var flee=away.length_squared()<3.
  if r.time<=0. or r.goal.distance_to(u.position)<.49:
   r.goal=Vector3(rng.randf_range(24.6,32.),rng.randf_range(-.75,-.34),rng.randf_range(6.8,19.))
   r.time=rng.randf_range(2.,6.)
   r.cruise=rng.randf_range(.27,1.21)
  var flow=g.current_at(u.position)
  var dir=away if flee else r.goal-u.position-flow*1.45
  r.speed=move_toward(r.speed,2.35 if flee else r.cruise,dt*3.4)
  r.beat+=dt*(5.+r.speed*12.)
  u.rotation.y=rotate_toward(u.rotation.y,atan2(-dir.x,-dir.z),dt*(5.2 if flee else 1.85))
  u.rotation.x=move_toward(u.rotation.x,clampf(dir.y,-.21,.21),dt*.62)
  r.fin.rotation.y=.59*sin(r.beat)
  u.position+=flow*dt
  u.position-=u.basis.z.normalized()*dt*r.speed*(.89+.11*cos(r.beat*2.))
  u.position=u.position.clamp(Vector3(24.,-.93,5.),Vector3(32.9,-.316,21.))
