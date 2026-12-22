extends SceneTree
const Hours=preload("res://school_hours.gd")
const Rooms=preload("res://campus_rooms.gd")
const Cast=preload("res://school_cast.gd")
const STEP=preload("res://atmosphere.gd").STEP

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var s=g.school
 var chat=s.chats
 g.day=1
 g.atmosphere.rate=0
 g.weather_amount=0.
 g.raining=false
 g.leave_vehicle(Vector3(-39.2,.44,-40.85))
 g.mins=654.97
 s.tick(g,.03)
 var phases=[]
 var lines=[]
 var adult=-1
 var child=-1
 var door=false
 var returned=false
 for j in 622:
  g.mins=655.+j*.1*STEP
  g.left-=.1
  s.tick(g,.1)
  if chat.teacher>=0:
   adult=chat.teacher
   child=chat.pupil
   if s.walkers[adult].p.distance_to(Rooms.staff_door())<.16:door=true
   assert(s.teacher_for(child/8,2)==adult)
   assert(chat.subject==Hours.subjects(1,"2")[child/8])
   if chat.phase not in phases:
    phases.append(chat.phase)
    print(g.mins," ",chat.phase," ",adult," ",child," ",chat.subject)
   if chat.phase!="walk":
    assert(s.walkers[child].p.distance_to(s.walkers[adult].p)<1.7)
    assert(s.describe(adult).place=="School courtyard")
    if g.notice not in lines:lines.append(g.notice)
   if chat.phase=="think":
    assert(s.people.people[child].school_pose=="notice")
   elif chat.phase=="answer":
    assert(s.people.people[child].school_pose=="address")
    assert(s.people.people[adult].school_pose=="notice")
  elif adult>=0 and s.walkers[adult].queue.is_empty() and s.walkers[child].queue.is_empty():
   assert(s.walkers[adult].p.is_equal_approx(Rooms.staff_seat(adult-Cast.PUPILS)))
   assert(s.walkers[child].p.is_equal_approx(s._spot(child)))
   returned=true
 print("Morning ",phases," ",lines," door ",door," back ",returned)
 assert(door and returned and phases==["walk","ask","think","answer","affirm"])
 assert(lines.size()==3)
 # A lunch discussion interrupted by rain returns both participants via the doors.
 g.mins=764.
 s.tick(g,.05)
 adult=chat.teacher
 child=chat.pupil
 assert(adult>=0 and s.teacher_for(child/8,4)==adult)
 for i in 32:s.tick(g,.1)
 g.raining=true
 for i in 140:s.tick(g,.1)
 assert(chat.teacher<0)
 assert(s.walkers[adult].p.is_equal_approx(s._spot(adult)))
 assert(s.walkers[child].p.is_equal_approx(s._spot(child)))
 print("Lunch return in rain")
 # Check the shorter afternoon break, starting in the staff room.
 g.mins=881.
 g.raining=false
 s.tick(g,.02)
 assert(chat.teacher>=0 and s.teacher_for(chat.pupil/8,6)==chat.teacher)
 for j in 367:
  g.mins+=STEP*.1
  s.tick(g,.1)
 assert(chat.teacher<0 and g.mins<890.)
 for i in Cast.N:assert(s.walkers[i].p.is_equal_approx(s._spot(i)))
 print("Afternoon conversation back before bell")
 # The spectator remains out of the match. Coaching must not edit the ball,
 # teams, score, or player's notifications from outside hearing distance.
 g.mins=944.
 g.raining=false
 g.leave_vehicle(s.COURT)
 s.tick(g,.05)
 g.notice="Quiet"
 g.left=0.
 var sport=s.pitch.field
 var watched=false
 var original=s.sim
 for j in 335:
  g.mins+=STEP*.1
  s.tick(g,.1)
  if chat.teacher>=0:
   assert(chat.pupil==s.lineup[9] and chat.teacher==Cast.PUPILS)
   assert(s.sim==original and chat.subject==sport)
   if chat.phase=="answer":watched=true
   assert(g.notice=="Quiet")
 print("Coaching ",sport," watched ",watched)
 assert(watched)
 g.leave_vehicle(Vector3.ZERO)
 s.tick(g,.05)
 assert(chat.teacher<0)
 print("PASS school conversations, roles, listening, wet returns and off-pitch coaching")
 quit()
