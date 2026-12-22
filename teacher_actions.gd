extends RefCounted

const Rooms=preload("res://campus_rooms.gd")
const Cast=preload("res://school_cast.gd")
const BEAT=2.42
const SWEEP=5.8
const U=Vector3.UP
var states=[]
var period=""
var day=-1
var roll_day=[-1,-1,-1,-1,-1]
var roll=[0,0,0,0,0]
var present=[0,0,0,0,0]
# A child who missed the explanation gets first chance at a quiet follow-up.
var follow_up={}

func review(s,room,lesson):
 var i=follow_up.get(s.teacher_for(room,lesson),[])
 if i.is_empty() or i[0]!=s.current_day or i[1]!=lesson or i[2]/s.SEATS!=room:return -1
 return i[2]

func _say(g,s,r,who,words,seconds):
 # One exchange is audible at a time, only in this room or at its door.
 if absf(g.pos.x-Rooms.center_x(r))>3.86 or g.pos.z> -45.2 or g.pos.z< -53. or g.left>.05:return
 if s.visitor.room==r and s.visitor.teacher_pose!="":return
 g.message(Cast.NAMES[who]+"   “"+words+"”",seconds)

func _reset(g,s,r):
 var b=s.rooms.boards[r]
 var early=s.slot=="1" and g.mins<579.
 var overdue=b.written>=0 and b.due_day()<=g.day and (g.day>b.due_day() or g.mins>=565.)
 if overdue and (not early or b.due_day()<g.day):b.cleaned()
 var phase="lesson"
 if early:
  if roll_day[r]!=g.day:
   roll_day[r]=g.day
   roll[r]=0
   present[r]=0
  if roll[r]<s.SEATS:phase="roll"
  if b.written>=0 and b.due_day()<=g.day:phase="approach"
 # A different pair of neighbours gets distracted on different days.
 var seed=g.day*31+r*17+int(s.slot)*23
 states.append({"phase":phase,"time":0.,"line":-1,"pupil":r*s.SEATS+posmod(seed,8),
  "pause":31.+seed%46,"mischief":s.stage=="Lessons" and seed%4!=0})

func tick(g,s,dt,jump):
 if day!=g.day or period!=s.slot or jump:
  day=g.day
  period=s.slot
  states.clear()
  for r in s.STAFF:_reset(g,s,r)
 if s.stage!="Lessons":return
 for r in s.STAFF:
  var n=states[r]
  var i=s.teacher_for(r)
  if not s.walkers[i].queue.is_empty() or (s.visitor.room==r and s.visitor.teacher_pose!=""):continue
  if n.phase=="approach":
   if s.rooms.boards[r].written<0:n.phase="roll"
   continue
  if n.phase=="roll":
   if roll[r]>=s.SEATS:
    n.phase="lesson"
    n.time=0.
    continue
   var idx=r*s.SEATS+roll[r]
   if not s.walkers[idx].queue.is_empty():continue
   n.time+=dt
   if n.line<0 and n.time>.12:
    n.line=0
    _say(g,s,r,i,Cast.NAMES[idx]+"?",.9)
   if n.line==0 and n.time>1.04:
    n.line=1
    if s.on_campus(idx):
     present[r]|=1<<roll[r]
     _say(g,s,r,idx,"Present, teacher!",1.16)
   if n.time>=BEAT:
    roll[r]+=1
    n.line=-1
    n.time=0.
    if roll[r]==s.SEATS:n.phase="lesson"
  elif n.phase=="lesson" and n.mischief:
   n.pause-=dt
   if n.pause<=0.:
    n.phase="whisper"
    n.time=0.
    n.mischief=false
  elif n.phase in ["whisper","correct"]:
   n.time+=dt
   if n.phase=="whisper" and n.time>2.3:
    n.phase="correct"
    n.time=0.
    follow_up[i]=[g.day,int(s.slot),n.pupil]
    var line=["Eyes on the board!","Save the talking for break!","Listen, please! Open your book."][(r+day+n.pupil)%3]
    _say(g,s,r,i,Cast.NAMES[n.pupil]+", "+line,2.45)
   elif n.phase=="correct" and n.time>3.1:
    n.phase="lesson"
    n.time=0.

func seated(s,i):
 var r=i/s.SEATS
 var n=states[r]
 var p=s.walkers[i].p
 if n.phase=="roll":
  var called=i%s.SEATS==roll[r] and n.time>.68 and n.time<2.18
  s.people.show_person(i,p,0.,"hand" if called else "sit",s.clock,1.,-1)
  return true
 if n.phase not in ["whisper","correct"] or i not in [n.pupil,n.pupil^2]:return false
 if n.phase=="whisper":
  var other=s.walkers[i^2].p+U*.86
  s.people.show_person(i,p,0.,"glance",s.clock,.94*smoothstep(.02,.61,n.time),-1,other)
 elif n.time<1.26:
  var teacher=s.walkers[s.teacher_for(r)].p+U*1.48
  s.people.show_person(i,p,0.,"glance",s.clock,.96,-1,teacher)
 else:s.people.show_person(i,p,0.,"write",s.clock,1.,-1)
 return true

func teach(s,i,dt):
 if s.stage!="Lessons":return false
 var r=s._room(i)
 var n=states[r]
 var w=s.walkers[i]
 if n.phase in ["approach","wipe"]:
  var b=s.rooms.boards[r]
  var start=Rooms.teacher(r)+Vector3(-1.84,0.,-.762)
  if n.phase=="approach":
   var d=start-w.p
   if d.length()>.01:
    w.p=w.p.move_toward(start,dt*1.31)
    s.people.show_person(i,w.p,atan2(-d.x,-d.z),"walk",s.clock,1.31,-1)
    return true
   n.phase="wipe"
   n.time=0.
  n.time+=dt
  var f=clampf((n.time-.32)/SWEEP,0.,1.)
  w.p=start+Vector3.RIGHT*(3.91*f)
  s.people.show_person(i,w.p,0.,"wipe",s.clock,f,-1)
  # Refresh the slate in narrow strips, only as the cloth passes.
  if f>=1.:
   b.cleaned()
   n.phase="roll"
   n.time=0.
  elif f>b.wiped+.023:
   b.wiped=f
   b.refresh()
  return true
 if n.phase not in ["roll","correct"]:return false
 var id=r*s.SEATS+roll[r] if n.phase=="roll" else n.pupil
 var aim=s.walkers[id].p+U*.98
 var d=aim-w.p
 var facing=atan2(-d.x,-d.z)
 var progress=n.time/BEAT if n.phase=="roll" else n.time/3.1
 s.people.show_person(i,w.p,facing,n.phase,s.clock,progress,-1,aim)
 return true
