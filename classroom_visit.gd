extends RefCounted

# These are seconds of observable player behaviour. Fast-forwarding the
# village clock does not turn a moment in the doorway into a long visit.
const Rooms=preload("res://campus_rooms.gd")
const Cast=preload("res://school_cast.gd")
const FIRST_NOTICE=3.8
const LEAVE=11.
const PAUSE=3.2
const DELAYS=[.72,1.19,.5,.94,.37,.67,.15,.26]

var room=-1
var target=Vector3.ZERO
var teacher_pose=""
var gesture=0.
var pressure=0.
var level=0
var last_board=-1
var time=0.
var last_day=-1
var glance_at=-20.
var speaking_until=-20.
var quiet_until=0.
var next_look=[0.,0.,0.,0.,0.]
var next_request=[0.,0.,0.,0.,0.]

static func inside(p):
 # The office, staff room, veranda and threshold all sit outside this band.
 if p.z> -46.73 or p.z< -52.82 or p.y<.16 or p.y>2.44:return -1
 for r in Rooms.ROOMS.size():
  if absf(p.x-Rooms.center_x(r))<3.88:return r
 return -1

func leave():
 room=-1
 pressure=0.
 level=0
 teacher_pose=""
 glance_at=-20.
 speaking_until=-20.

func tick(g,school,dt,snap):
 time+=dt
 var edited=last_board
 last_board=-1
 if snap or last_day!=g.day:
  last_day=g.day
  quiet_until=0.
  next_look.fill(0.)
  next_request.fill(0.)
 var current=inside(g.pos) if school.stage=="Lessons" and g.mode=="foot" and g.board.is_empty() else -1
 if current!=room or snap:
  leave()
  room=current
  if current>=0 and time>=next_look[current]:
   glance_at=time
   next_look[current]=time+6.
 if room<0:return
 target=g.pos+Vector3.UP*1.46
 var teacher=school.teacher_for(room)
 teacher_pose=""
 if edited==room:pressure=maxf(pressure,LEAVE)
 # Wait for the staff member to get back from break before interrupting.
 if not school.walkers[teacher].queue.is_empty():return
 var disruptive=g.actor.velocity.length_squared()>7.84 or g.pos.z< -50.72
 pressure+=dt*(2.2 if disruptive else 1.)
 var desired=2 if pressure>=LEAVE else (1 if pressure>=FIRST_NOTICE else 0)
 if desired>level and time>=quiet_until and time>=next_request[room] and g.left<=0.:
  level=desired
  speaking_until=time+PAUSE
  quiet_until=speaking_until+1.5
  next_request[room]=time+22. if level==2 else quiet_until
  var line="Class has started. Can I help you?"
  if level==2:line="Please step outside. We can talk at the break."
  elif disruptive:line="Please keep the aisle clear."
  g.message(Cast.NAMES[teacher]+"   “"+line+"”",PAUSE)
 if time<speaking_until:
  teacher_pose="dismiss" if level==2 else "address"
  var t=PAUSE-(speaking_until-time)
  gesture=smoothstep(.26,.75,t)-smoothstep(1.58,2.45,t)
 elif time-glance_at>.42 and time-glance_at<2.13:teacher_pose="notice"

func glance(i):
 var k=i%DELAYS.size()
 var t=time-glance_at-DELAYS[k]
 # A few children check the commotion again when the teacher speaks.
 if level>0 and (i+level)%3==0:t=time-speaking_until+PAUSE-DELAYS[k]*.58
 var hold=.63+.17*(i%4)
 return smoothstep(0.,.29,t)-smoothstep(hold,hold+.48,t)
