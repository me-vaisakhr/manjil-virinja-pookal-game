extends RefCounted

# Yield to a passing canoe. If it stays put, check both sides before
# committing to a bend. Route time freezes when next() returns null.
const YIELD_SECONDS=2.4
const LOOK_AHEAD=4.8
const STEP=.18
var bank=-1
var previous=0.
var waiting=0.
var probe=0.
var obstruction=Vector3.ZERO
var impassable=false
var start=0.
var clear=0.
var finish=0.
var shift=Vector3.ZERO

func _blocked(g,f,pose:Transform3D)->bool:
 return f._overlap(pose.origin,pose.basis.get_euler().y,g.canoe.position,g.canoe.rotation.y)

# The sideways displacement and its velocity both vanish at the join.
# Use a fixed direction across the obstruction even as the river turns.
func _bend(pose:Transform3D,t:float,pace:float)->Transform3D:
 if t<=start or t>=finish:return pose
 var slope=1./(clear-start) if t<clear else -1./(finish-clear)
 var u=(t-start)*slope if t<clear else (t-finish)*slope
 var forward=-pose.basis.z*pace+shift*(6.*u*(1.-u)*slope)
 pose.origin+=shift*smoothstep(0.,1.,u)
 pose.basis=Basis(Vector3.UP,atan2(-forward.x,-forward.z))
 return pose

func _safe(g,f)->bool:
 var route=f.channel
 var last=route.sample(bank,start/route.duration)
 var n=ceili((finish-start)/STEP)
 var dt=(finish-start)/n
 for j in range(1,n+1):
  var t=start+j*dt
  var pose=_bend(route.sample(bank,t/route.duration),t,route.PACE)
  var course=pose.basis.get_euler().y
  if _blocked(g,f,pose) or not route.clear_of_jetties(pose.origin,course):return false
  if last.basis.z.angle_to(pose.basis.z)>1.4*dt or last.origin.distance_to(pose.origin)>3.65*dt:return false
  if not g.can_float(pose.origin,course,true):return false
  last=pose
 return true

func _plan(g,f,t:float,first:float):
 var route=f.channel
 # Centre the bend on the entire occupied interval, including the stern.
 var last=first
 while last<route.duration and _blocked(g,f,route.sample(bank,(last+STEP)/route.duration)):
  last+=STEP
 start=t
 clear=(first+last)*.5
 finish=minf(route.duration,clear+maxf(clear-start,5.5))
 if clear-start<2. or finish-clear<2.:return
 var mid=route.sample(bank,clear/route.duration)
 var away=mid.basis.x
 if away.dot(g.canoe.position-mid.origin)>0.:away=-away
 # On the bends a diagonal offset may clear the bank where a purely
 # lateral one would run aground. Reject obvious conflicts cheaply.
 for angle in [0.,.55,-.55]:
  var direction=away.rotated(Vector3.UP,angle)
  for width in [2.35,3.55,4.85,5.8]:
   for side in [1.,-1.]:
    shift=direction*(side*width)
    if _blocked(g,f,_bend(mid,clear,route.PACE)):continue
    if _safe(g,f):return
 shift=Vector3.ZERO

func _first_hit(g,f,t,pose):
 if _blocked(g,f,pose):return t
 if waiting==0. and t<probe:return -1.
 var route=f.channel
 var stop=minf(route.duration,t+LOOK_AHEAD)
 var at=t
 while at<stop:
  at=minf(at+STEP,stop)
  if _blocked(g,f,route.sample(bank,at/route.duration)):return at
 probe=t+.32
 return -1.

func next(g,f,progress:float,dt:float):
 var route=f.channel
 var t=progress*route.duration
 # The proposed time can move back by one variable timestep during a hold.
 if bank!=f.bank or t<previous-.5:
  bank=f.bank
  waiting=0.
  probe=0.
  shift=Vector3.ZERO
 previous=t
 var pose=route.sample(bank,progress)
 if t>=finish:shift=Vector3.ZERO
 if shift!=Vector3.ZERO:
  pose=_bend(pose,t,route.PACE)
  return null if _blocked(g,f,pose) else pose
 # Usually there is no personal canoe anywhere near this part of the run.
 if pose.origin.distance_squared_to(g.canoe.position)>21.*21.:
  waiting=0.
  return pose
 var canoe=Vector3(g.canoe.position.x,g.canoe.rotation.y,g.canoe.position.z)
 if waiting>0. and obstruction.distance_squared_to(canoe)<.0001:
  if impassable:return null
  if waiting+dt<YIELD_SECONDS:
   waiting+=dt
   return null
 var first=_first_hit(g,f,t,pose)
 if first<0.:
  waiting=0.
  return pose
 obstruction=canoe
 impassable=false
 waiting+=dt
 if waiting<YIELD_SECONDS:return null
 _plan(g,f,t,first)
 if shift==Vector3.ZERO:
  impassable=true
  return null
 waiting=0.
 return pose
