extends RefCounted
const RIDER=preload("res://rider.gd")

static func run(g):
 var r=g.riding
 for m in r.machines:
  var c=m.controls
  var big=m.kind=="bullet"
  var id=m.label+" "
  var dt=1./60.
  g.check(c.count==7 and c.bars[0].get_child_count()==1 and c.bars[1].get_child_count()==1,id+"authored levers are articulated")
  r.active=m
  m.t=1.
  m.state="ride"
  m.speed=6.
  m.plant=0.
  m.running=true
  m.automatic=false
  m.clutch=1.
  r.place(g,dt)
  var pedal=0 if big else 1
  var right=g.hero.gripping[1].global_basis
  var foot=g.hero.feet[pedal].global_basis.orthonormalized()
  for j in 17:
   r.motor(m,dt,1.,false)
   r.place(g,dt)
  g.check(right.z.dot(g.hero.gripping[1].global_basis.z)<.90,id+"right wrist rolls open")
  g.check(c.sleeves[1].basis.get_rotation_quaternion().get_angle()>.49,id+"rubber grip rotates around the same axis")
  m.gear=2
  m.shift=.218
  for j in 6:
   r.motor(m,dt,1.,false)
   r.place(g,dt)
  g.check(c.bars[0].rotation.y>.165 and c.bars[1].rotation.y==0.,id+"clutch closes independently")
  g.check((c.toes[1].rotation.x>.085 if big else c.sleeves[0].basis.get_rotation_quaternion().get_angle()>.19),id+"gear selection moves the correct control")
  for i in 2:
   var point=RIDER.GRIP[m.kind]*Vector3(1.-2.*i,1.,1.)
   g.check(m.fork.to_global(point-m.neck).distance_to(g.hero.gripping[i].global_position)<.014,id+"hand "+str(i)+" remains anchored")
  for j in 20:
   r.motor(m,dt,0.,true)
   r.place(g,dt)
  g.check(c.bars[1].rotation.y<-.2 and absf(c.roll.y)<.001 and c.bars[0].rotation.y<.001,id+"front brake closes with throttle released")
  g.check(not foot.is_equal_approx(g.hero.feet[pedal].global_basis.orthonormalized()) and not c.toes[pedal].basis.is_equal_approx(Basis.IDENTITY),id+"rear pedal and rider ankle move")
  m.automatic=true
  r.park(g,m,m.spec.home,m.spec.yaw)
  g.check(c.bars[0].basis.is_equal_approx(Basis.IDENTITY) and c.toes[pedal].basis.is_equal_approx(Basis.IDENTITY),id+"controls return on park")
 r.active=null
