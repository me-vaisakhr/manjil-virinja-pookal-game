extends RefCounted
const Keys=preload("res://livery_checks.gd")
const Fleet=preload("res://fleet.gd")
const Bay=preload("res://service_bay.gd")
const Cab=preload("res://cab_driver.gd")
const Gauge=preload("res://instruments.gd")
const Dyn=preload("res://road_dynamics.gd")
const DT=1./60.

static func run(g):
 if not g.test:return
 g.rescue()
 var names=Gauge.GAUGES.keys()
 for key in names:
  var art=Fleet.mount(g,key)
  var primary=art.get_node("Fork/paint" if key in ["scooter","bullet"] else "Body/paint")
  var old=primary.mesh
  var c=Cab.new()
  var d=Dyn.new()
  var real=Dyn.AXLES.has(key)
  var block
  if real:
   c.setup(g,key,art)
   block=c.clocks
   d.setup(key)
   d.speed=3.8
   d.change(2)
  else:
   block=Gauge.new()
   block.attach(key,art)
  var zero=block.needle.transform
  var touch=false
  var travel=0.
  var left_error=0.
  var right_error=0.
  var start=block.knob() if block.lever else Vector3.ZERO
  for i in 58:
   if real:
    c.tick(DT,d,true)
    if block.grip==1.:
     touch=true
     if block.lever:left_error=maxf(left_error,c.grip_mesh[0].global_position.distance_to(block.knob()))
     var wheel=c.wheel.to_local(c.grip_mesh[1].global_position)
     if not c.bars:right_error=maxf(right_error,absf(wheel.length()-c.radius))
   else:block.tick(DT,3.8,2,.21,true)
   if block.lever:travel=maxf(travel,block.knob().distance_to(start))
  g.check(not zero.is_equal_approx(block.needle.transform) and absf(block.speed_kmh-3.8*3.6)<.032,key+" live speedometer tracks rolling speed")
  if real:
   g.check(touch and (c.bars or travel>.04) and left_error<.001 and right_error<.001 and block.grip<.01,key+" shifts and returns to steering")
   c.clear()
   var cover=Bay.new()
   cover.attach(art,key)
   cover.advance(1.,d)
   var moving=cover.pieces.size()>0 and cover.prop.visible and absf(cover.lid.rotation.x)>.88
   cover.opened=false
   cover.advance(1.,d)
   g.check(moving and cover.lid.rotation.x==0. and not cover.bay.visible,key+" original service panel and strut open and close")
   cover.clear()
  else:block.clear()
  g.check(primary.mesh==old and not art.has_node("ServiceCover"),key+" restores the original painted shell")
  art.free()
 var l=g.loan
 g.dialogue=""
 g.frozen=false
 g.help=false
 g.show_map=false
 var started=l.from_studio("taxi")
 if not started:
  g.check(false,"service test could take the taxi")
  return
 l.park()
 if l.active:
  g.check(false,"taxi can park to inspect the bonnet")
  l.release(true)
  return
 var before=l.dyn.fuel
 l.dyn.fuel=2.
 l.dyn.charge=.3
 l.dyn.coolant=.26
 Keys._key(g,KEY_O)
 l.idle(.9)
 var open=l.bay and l.bay.amount>.99
 Keys._key(g,KEY_U)
 g.check(open and l.dyn.fuel==l.dyn.capacity and l.dyn.charge==1. and l.dyn.coolant==1.,"parked driver's bonnet exposes refill and battery service")
 Keys._key(g,KEY_O)
 l.idle(.9)
 g.check(l.bay==null,"a closed panel returns to the original body")
 l.dyn.fuel=before
 l.release(true)
 g.rescue()
