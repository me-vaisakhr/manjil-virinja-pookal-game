extends RefCounted
const Active=preload("res://active_travel.gd")
const DT=1./120.

static func fresh():
 return {"pull":0.,"stroke_phase":0.,"speed":0.,"boat_yaw":0.}

static func run(g):
 var model=Active.new()
 var flat=model.rolling(4.,DT,0.,false,0.,6.,0.,true)
 var uphill=model.rolling(4.,DT,0.,false,.13,6.,0.,true)
 var downhill=model.rolling(4.,DT,0.,false,-.13,6.,0.,true)
 g.check(uphill<flat and flat<4. and downhill>4.,"a freewheeling bicycle trades speed for height on a slope")
 g.check(model.rolling(4.,DT,0.,false,0.,6.,0.,false)<flat,"Atlas tyres coast farther on the road than on soft ground")
 var dry=model.rolling(4.,DT,0.,true,0.,6.,0.,true)
 var wet=model.rolling(4.,DT,0.,true,0.,4.,0.,true)
 var turning=model.rolling(4.,DT,0.,true,0.,6.,3.,true)
 g.check(dry<turning and turning<wet and wet<flat,"Atlas braking shares available traction with cornering and rain")
 var stroke=fresh()
 var passenger=fresh()
 var slow=Active.new()
 for i in 68:
  model.water_forces(stroke,DT,Vector2.DOWN,false,false)
  slow.water_forces(passenger,DT,Vector2.DOWN,false,true)
 g.check(stroke.speed>passenger.speed and passenger.speed>.25,"vallam accelerates less under passenger load")
 var a=stroke.speed
 model.water_forces(stroke,DT,Vector2.ZERO,false,false)
 g.check(stroke.speed<a and stroke.speed>.97*a,"vallam glides through the recovery with water drag")
 var side=fresh()
 model.tie()
 for i in 118:model.water_forces(side,DT,Vector2.LEFT,false,false)
 var rotation=side.boat_yaw
 g.check(rotation>.15 and side.speed==0. and side.pull>.3,"a planted sweep turns the stationary vallam without forward thrust")
 for i in 24:model.water_forces(side,DT,Vector2.ZERO,false,false)
 g.check(side.boat_yaw>0. and side.boat_yaw<rotation,"the canoe yaw rate decays after releasing the paddle")
 side.speed=2.
 for i in 180:model.water_forces(side,DT,Vector2.ZERO,true,false)
 g.check(side.speed==0.,"a sustained paddle brake arrests motion without accidental reversal")
 for m in g.riding.machines:
  var test=m.duplicate()
  test.speed=3.
  test.shift=0.
  test.automatic=false
  test.fuel=m.spec.tank
  test.running=true
  test.gear=1
  test.rpm=test.spec.idle
  test.clutch=0.
  test.throttle=0.
  var first=g.riding.motor(test,DT,1.,false)
  var full=0.
  for i in 42:full=g.riding.motor(test,DT,1.,false)
  g.check(full>first*3. and test.clutch>.95,m.label+" takes up drive progressively through the clutch")
  test.shift=.218
  var cut=g.riding.motor(test,DT,1.,false)
  g.check(cut==0.,m.label+" cuts wheel torque while shifting")

