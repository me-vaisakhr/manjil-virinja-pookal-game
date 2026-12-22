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
var instructor=-1
var previous=""
var board_changed=false
var familiar=0
var watchful=0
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

func _end_exchange():
 pressure=0.
 level=0
 instructor=-1
 previous=""
 board_changed=false
 teacher_pose=""
 speaking_until=-20.

func leave():
 _end_exchange()
 room=-1
 familiar=0
 watchful=0
 glance_at=-20.

# Recall the people present before recording the encounter. A different
# teacher can teach the same class after the bell, or meet us in another room.
func _recall(g,teacher):
 instructor=teacher
 if not "social" in g or not g.social:return
 var memory=g.social
 var id=memory.id_for_school(teacher)
 if memory.recalled(id,"disrupted",g.day) and memory.trust(id)<=0:previous="disrupted"
 elif memory.recalled(id,"respect",g.day):previous="respect"
 elif memory.recalled(id,"helped",g.day):previous="helped"
 elif memory.recalled(id,"met",g.day):previous="met"
 for k in DELAYS.size():
  var child=memory.id_for_school(room*DELAYS.size()+k)
  if memory.recalled(child,"disrupted",g.day):watchful|=1<<k
  elif memory.recalled(child,"met",g.day) or memory.trust(child)>0:familiar|=1<<k

func _remember(g,school):
 if not "social" in g or not g.social:return
 var memory=g.social
 var event="disrupted" if level==2 else "met"
 if not board_changed:memory.remember(memory.id_for_school(instructor),event,g.day,g.mins)
 if not school.has_method("on_campus"):return
 # Only pupils at their desks who look up during this exchange witness it.
 for k in DELAYS.size():
  var i=room*DELAYS.size()+k
  if (i+level)%3!=0 or not school.on_campus(i) or not school.walkers[i].queue.is_empty():continue
  memory.remember(memory.id_for_school(i),event,g.day,g.mins)

func _respected(g,school):
 if level!=1 or board_changed or time>speaking_until+1.5 or school.stage!="Lessons":return
 if g.mode!="foot" or not g.board.is_empty() or school.teacher_for(room)!=instructor:return
 if not "social" in g or not g.social:return
 # Leaving through this classroom's doorway in response to a request
 # counts. Teleporting to another activity or fast-forwarding does not.
 var offset=g.pos-Rooms.door(room)
 if absf(offset.x)>1.26 or absf(offset.y)>.9 or offset.z<-.34 or offset.z>1.28:return
 g.social.remember(g.social.id_for_school(instructor),"respect",g.day,g.mins)

func _line(disruptive):
 if level==2:
  if previous=="disrupted":return "We spoke about this. Please step outside."
  if board_changed:return "Please step outside. We need that board for class."
  return "Please step outside. We can talk at the break."
 if disruptive:
  return "Please keep the aisle clear this time." if previous=="disrupted" else "Please keep the aisle clear."
 match previous:
  "disrupted":return "We spoke before. Please wait on the veranda."
  "helped":
   if instructor==Cast.PUPILS:return "Thanks for bringing the letter. See you at the break?"
   return "Thanks for your help. Can we talk at the break?"
  "respect":return "Thanks for waiting last time. I’ll be out at the bell."
  "met":return "Back again? I’ll be free at the break."
 return "Class has started. Can I help you?"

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
  if current<0 and room>=0 and not snap:_respected(g,school)
  leave()
  room=current
  if current>=0 and time>=next_look[current]:
   glance_at=time
   next_look[current]=time+6.
 if room<0:return
 target=g.pos+Vector3.UP*1.46
 var teacher=school.teacher_for(room)
 teacher_pose=""
 if instructor>=0 and instructor!=teacher:_end_exchange()
 if edited==room:pressure=maxf(pressure,LEAVE)
 # Wait for the staff member to get back from break before interrupting.
 if not school.walkers[teacher].queue.is_empty():return
 if instructor<0:_recall(g,teacher)
 # A teacher can see the board even when another notice has the screen.
 # Record the edit now, without speaking over that notice.
 if edited==room and not board_changed:
  board_changed=true
  if "social" in g and g.social:
   g.social.remember(g.social.id_for_school(teacher),"disrupted",g.day,g.mins)
 var disruptive=g.actor.velocity.length_squared()>7.84 or g.pos.z< -50.72
 pressure+=dt*(2.2 if disruptive else 1.)
 var desired=2 if pressure>=LEAVE else (1 if pressure>=FIRST_NOTICE else 0)
 if desired>level and time>=quiet_until and time>=next_request[room] and g.left<=0.:
  level=desired
  speaking_until=time+PAUSE
  quiet_until=speaking_until+1.5
  next_request[room]=time+22. if level==2 else quiet_until
  _remember(g,school)
  g.message(Cast.NAMES[teacher]+"   “"+_line(disruptive)+"”",PAUSE)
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
 # Regular visitors get a quick glance. A child who saw an earlier
 # interruption watches a little longer before resuming their work.
 if watchful & (1<<k):hold+=.38
 elif familiar & (1<<k):hold*=.63
 return smoothstep(0.,.29,t)-smoothstep(hold,hold+.48,t)
