extends SceneTree
# Test the real scheduler over a flat rice field, with a known tree and wire.
class Field extends Node3D:
 var day=1
 var mins=700.
 var weather_amount=0.
 var yard_dog=Node3D.new()
 var fauna={"herd":[]}
 var mango_sites=[{"center":Vector3(8.,0.,-4.)},{"center":Vector3(-12.,0.,1.)}]
 func surface_height(_x,_z):return 0.

const Colony=preload("res://village_birds.gd")
const WATCH=Vector3(0.,0.,13.)
var checks=0
var failed=0
var g=Field.new()
var seconds=0.
var birds
var dt

func _initialize():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  printerr("FAIL ",label)
  failed+=1

func setup():
 seconds=0.
 g.day=1
 g.mins=700.
 g.weather_amount=0.
 g.yard_dog.position=Vector3(30.,0.,30.)
 g.fauna.herd.clear()
 birds=Colony.new()
 birds.setup(g)
 var flock=birds.flock
 birds.flock=[flock[0],flock[4],flock[8],flock[12]]
 for r in flock:
  if not r in birds.flock:r.body.free()
 for i in birds.flock.size():
  var r=birds.flock[i]
  r.body.position=Vector3(4.*i,r.feet-.003,0.)
  r.phase=.86*i
  r.wait=60.
  r.sites=[Vector2.ZERO,Vector2(9,-11),Vector2(12,-15),Vector2(-8,1)]
  r.site=0

func advance(s):
 for f in roundi(s/dt):
  seconds+=dt
  birds.tick(g,dt,WATCH,seconds)

func clean():
 for r in birds.flock:r.body.free()

func alarm():
 setup()
 var r=birds.flock[0]
 var neighbor=birds.flock[1]
 var wader=birds.flock[2]
 g.yard_dog.position=Vector3(-1.,0.,0.)
 advance(dt)
 check(r.flight>0. and neighbor.flight==0.,"nearest bird leaves first")
 check(r.body.position.distance_to(r.start)<.1,"no jump at takeoff")
 advance(.41)
 check(neighbor.flight>0. and wader.flight==0.,"nearby birds follow once, without a chain")
 g.yard_dog.position=Vector3(30.,0.,30.)
 var cat=Node3D.new()
 cat.position=Vector3(6.,0.,0.)
 g.fauna.herd=[{"root":cat,"cat":true}]
 advance(.2)
 check(wader.flight>0.,"wader reacts to approaching cat")
 g.fauna.herd.clear()
 cat.free()
 var end=r.finish
 g.weather_amount=1.
 advance(.25)
 check(r.finish==end,"storm keeps committed landing point")
 clean()

func weather():
 setup()
 var r=birds.flock[0]
 var origin=r.body.position
 var wire=birds.flock[1]
 wire.perch=wire.body.position+Vector3.UP*4.
 wire.body.position=wire.perch
 wire.sit_yaw=0.
 wire.wire=true
 g.weather_amount=.9
 advance(9.)
 var covered=true
 for bird in birds.flock:
  covered=covered and bird.sheltered and bird.activity=="shelter" and not bird.wire
  var gap=INF
  for tree in g.mango_sites:gap=minf(gap,(tree.center-bird.body.position).length())
  covered=covered and gap<2.1
 check(covered and birds.routine.reserved.size()==4,"birds leave exposed sites and use separate canopy slots")
 var smallest=INF
 for a in birds.flock:
  for b in birds.flock:
   if a.body==b.body:continue
   var v=(a.body.position-b.body.position)*Vector3(1.,0.,1.)
   smallest=minf(smallest,v.length())
 check(smallest>.9,"grounded birds do not overlap under the same tree")
 var sheltered=r.body.position
 g.weather_amount=.49
 advance(2.)
 check(r.body.position==sheltered and r.flight==0.,"brief rain dip does not restart flight")
 g.weather_amount=.0
 advance(8.)
 check(r.body.position.distance_to(origin)<.01 and not r.sheltered,"return to feeding site after rain")
 check(birds.routine.reserved.is_empty(),"canopy spaces released in dry weather")
 clean()

func daily():
 setup()
 var r=birds.flock[0]
 var pigeon=birds.flock[3]
 pigeon.perch=pigeon.body.position+Vector3.UP*4.
 pigeon.sit_yaw=0.
 advance(dt)
 var before=r.hunger
 advance(7.)
 check(r.hunger<before and r.appetite<.1,"a full bird stops pecking")
 r.fatigue=.9
 r.wait=.1
 advance(2.)
 check(r.flight==0. and r.activity=="rest","fatigue postpones departure")
 g.mins=1093.
 advance(11.)
 check(pigeon.wire and pigeon.body.position==pigeon.perch and pigeon.activity=="roost","dusk return to assigned perch")
 g.mins=1230.
 advance(dt)
 check(not pigeon.body.visible,"night visibility follows the existing schedule")
 g.day+=1
 g.mins=360.
 advance(2.)
 check(pigeon.flight>0. and not pigeon.wire,"hungry bird departs for breakfast")
 clean()

func run():
 root.add_child(g)
 g.add_child(g.yard_dog)
 for rate in [30,60]:
  dt=1./rate
  alarm()
  weather()
  daily()
 print("Bird routines ",checks-failed," passed, ",failed," failed")
 quit(1 if failed else 0)
