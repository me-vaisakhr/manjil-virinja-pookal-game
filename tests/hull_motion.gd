# godot --headless --script tests/hull_motion.gd
extends SceneTree

const Hull=preload("res://hull_motion.gd")
const SOLO=Vector3(1,0,0)
const STEP=1./60.

class Water:
 var water_clock=0.
 var incline=Vector2.ZERO
 var swell=0.
 var disturbance=null
 func wave_height(p,t):
  return -.225+incline.dot(Vector2(p.x,p.z))+swell*sin(1.5*p.x+.9*p.z-3.1*t)

class Crest:
 func height_at(p):
  return .042 if p.z< -1. else 0.

var water=Water.new()
var model=Hull.new()
var boat=Node3D.new()
var failed=0

func check(ok,msg):
 if not ok:
  failed+=1
  printerr("FAIL ",msg)
 else:print("PASS ",msg)

func settle(crew,yaw=0.,edge=0.,speed=0.,turn=0.,blade=0.,thrust=0.):
 for i in 240:
  model.step(water,boat,yaw,STEP,crew,edge,speed,turn,blade,thrust)

func replay(hz):
 model.reset()
 boat.position=Vector3(0,-.08,0)
 boat.rotation=Vector3.ZERO
 water.water_clock=0.
 water.swell=.027
 for i in 3*hz:
  water.water_clock+=1./hz
  model.step(water,boat,0.,1./hz,SOLO)
 return model.state

func _initialize():
 boat.position.y=-.08
 settle(Vector3.ZERO)
 var light=boat.position.y
 settle(SOLO)
 var single=boat.position.y
 settle(Vector3(1,1,0))
 var loaded=boat.position.y
 check(light>single and absf((single-loaded)-.022)<.0001,"Extra passenger adds 22 mm of draft")
 check(boat.rotation.x>.012,"Stern load raises the bow")
 settle(Vector3.ONE)
 check(boat.position.y<loaded and absf(boat.rotation.x)<.0001,"Bow rider balances trim while increasing draft")
 water.incline=Vector2(.021,-.017)
 settle(SOLO)
 check(absf(boat.rotation.z-.021)<.0001 and absf(boat.rotation.x-.017)<.0001,"Support plane pitches and rolls with water")
 settle(SOLO,PI*.5)
 check(absf(boat.rotation.z-.017)<.0001 and absf(boat.rotation.x+.021)<.0001,"Wave slope follows heading")
 water.incline=Vector2.ZERO
 water.disturbance=Crest.new()
 settle(SOLO)
 check(boat.position.y>single and boat.rotation.x>.004,"Local crest lifts only the bow end")
 water.disturbance=null
 settle(SOLO,0.,1.)
 check(boat.rotation.z<-.09,"Weight on starboard gunwale lowers the boarding side")
 settle(SOLO,0.,0.,3.,.8)
 check(boat.rotation.z<-.02 and boat.rotation.x>0.,"Vallam heels outside a turn at speed")
 settle(SOLO,0.,0.,0.,0.,1.,900.)
 check(boat.rotation.z<-.03 and boat.rotation.x<-.01,"Hull reacts to a loaded paddle")
 model.step(water,boat,0.,STEP,SOLO)
 check(boat.rotation.z<-.02,"Carry momentum on blade release")
 settle(SOLO)
 check(absf(boat.position.y-single)<.00001 and model.velocity.length()<.0001 and boat.rotation.length()<.0001,"Resting water produces no scripted motion")
 var dry=true
 water.swell=.031
 water.disturbance=Crest.new()
 for i in 360:
  water.water_clock+=STEP
  model.step(water,boat,0.,STEP,Vector3.ONE,1. if i<180 else -1.,2.7,1.,1.,680.)
  for end in [-Hull.STATION,0.,Hull.STATION]:
   for side in [-.24,.24]:
    var sole=boat.transform*Vector3(side,-.043,end)
    var surface=Hull._water(water,water.disturbance,sole)
    if sole.y<surface:dry=false
 check(dry,"Laden hull keeps slats clear of steep crests under sudden loading")
 water.disturbance=null
 var high=replay(120)
 var low=replay(20)
 check(high.distance_to(low)<.004,"Damped response stays close across render rates")
 boat.free()
 quit(failed)
