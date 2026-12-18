extends RefCounted
const Dynamics=preload("res://road_dynamics.gd")
const DT=1./60.

static func drive(m,frames,axis=1.,turn=0.,brake=false,wet=false,grade=0.,grip=1.):
 for i in frames:m.update(DT,axis,turn,brake,wet,grade,grip)

static func stopping_distance(key,wet,grip):
 var m=Dynamics.new()
 m.setup(key)
 m.speed=10.
 var dist=0.
 for j in 360:
  m.update(DT,0.,0.,true,wet,0.,grip)
  dist+=m.speed*DT
  if m.speed==0.:return dist
 return INF

static func run(g):
 var accelerations={}
 for key in Dynamics.ENGINES:
  var m=Dynamics.new()
  m.setup(key)
  var label=key+" drivetrain "
  var initial=m.fuel
  drive(m,57)
  g.check(m.speed>1. and m.pitch<0. and m.rpm>m.idle and m.fuel<initial,label+"drives the wheels, consumes fuel and lifts the nose")
  drive(m,243)
  accelerations[key]=m.speed
  g.check(m.gear>1 and m.speed>5. and m.rpm<1.1*m.limit,label+"shifts up under load")
  g.check(not m.change(-1),label+"refuses reverse while moving")
  drive(m,62,1.,1.)
  g.check(m.yaw_rate>.04 and m.steer>.03 and m.side_accel>.35 and m.roll>.002,label+"builds yaw and body roll in a bend")
  drive(m,24,0.,0.,true)
  g.check(m.pitch>.003 and m.braking,label+"dives under braking")
  drive(m,270,0.,0.,true)
  g.check(m.speed==0. and absf(m.lateral)<.0001 and absf(m.yaw_rate)<.0001,label+"stops without residual slip")
  drive(m,134,-1.,.75)
  g.check(m.gear==-1 and m.speed<-.62 and m.yaw_rate<-.04,label+"selects reverse and inverts yaw")
  m.impact()
  g.check(m.speed==0. and m.lateral==0. and m.yaw_rate==0. and m.running,label+"contact releases clutch")
  var dry=stopping_distance(key,false,1.)
  var damp=stopping_distance(key,.5,1.)
  var wet=stopping_distance(key,true,1.)
  var loose=stopping_distance(key,true,.61)
  g.check(dry>5. and damp>=dry and wet>damp and wet>dry+.6 and loose>wet+2. and is_finite(loose),label+"brakes longer on wet and loose surfaces")
  m.setup(key)
  drive(m,43)
  var flat=m.speed
  m.setup(key)
  drive(m,43,1.,0.,false,false,.063)
  g.check(m.speed+.2<flat,label+"opposes gravity on inclines")
  m.setup(key)
  drive(m,30,0.,0.,true,true,.31,.97)
  var held=m.speed==0.
  drive(m,120,1.,0.,false,true,.31,.97)
  g.check(held and m.speed>.1,label+"holds and launches on wet bridge grade")
  m.setup(key)
  m.automatic=false
  m.change(3)
  drive(m,80)
  g.check(not m.running and m.status=="Stalled",label+"stalls on a high gear launch")
  m.setup(key)
  m.ignition()
  drive(m,60)
  g.check(not m.running and m.speed==0. and m.rpm==0.,label+"has no drive with ignition off")
  m.automatic=false
  var charge=m.charge
  m.ignition()
  drive(m,45,0.)
  g.check(m.charge<charge and m.running and m.change(0),label+"starter draws battery and manual neutral engages")
  drive(m,70)
  g.check(m.rpm>m.idle and m.speed==0. and m.change(-1),label+"revs in neutral and shifts into reverse")
  drive(m,70)
  g.check(m.speed<-.35,label+"manual reverse uses throttle")
  m.impact()
  m.lamps=true
  m.temp=96.
  drive(m,12,0.)
  g.check(m.fan!=m.air_cooled and m.temp<96.,label+"cooling model appropriate to engine")
  var saved=m.snapshot()
  m.setup(key)
  m.restore(saved)
  m.restore([0.,0.,NAN,0.,false,false])
  g.check(m.snapshot()==saved,label+"saves running costs, ignores damaged state")
  m.ignition()
  m.charge=.121
  drive(m,35,0.)
  m.ignition()
  g.check(m.crank==0. and m.status=="Battery low",label+"lamps can deplete the starter battery")
  m.setup(key)
  m.fuel=0.
  drive(m,3)
  m.ignition()
  g.check(not m.running and m.crank==0.,label+"empty tank cuts engine and blocks restart")
  m.service()
  m.ignition()
  drive(m,54,0.)
  g.check(m.running and m.fuel>m.capacity*.98,label+"can restart after service")
 g.check(accelerations.goods<accelerations.lorry and accelerations.lorry<accelerations.taxi,"loaded rice lorry accelerates more slowly than covered lorry and taxi")
 var a=Dynamics.new()
 var b=Dynamics.new()
 a.setup("saloon")
 b.setup("saloon")
 for j in 120:
  a.update(1./30.,1.,.33,false,false,0.,1.)
  for k in 4:b.update(1./120.,1.,.33,false,false,0.,1.)
 g.check(absf(a.speed-b.speed)<.01 and absf(a.yaw_rate-b.yaw_rate)<.01,"road dynamics consistent at 30 and 120 Hz")

