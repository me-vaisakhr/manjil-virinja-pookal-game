extends SceneTree

const Rooms=preload("res://campus_rooms.gd")
const Cast=preload("res://school_cast.gd")
const Visit=preload("res://classroom_visit.gd")
var g
var s

class Preview:
 var day=1
 var mode="foot"
 var board={}
 var left=0.
 var actor={"velocity":Vector3.ZERO}
 var pos=Rooms.door(1)+Vector3.FORWARD*1.1
 var notice=""
 func message(text,duration):
  notice=text
  left=duration

func _initialize():run.call_deferred()

func wait_steps(n):
 for k in n:
  g.left=maxf(0.,g.left-.1)
  s.tick(g,.1)

func enter(room,minute):
 g.mins=minute
 g.leave_vehicle(Rooms.door(room))
 wait_steps(1)
 g.leave_vehicle(Rooms.door(room)+Vector3.FORWARD*1.1)
 g.left=0.

func recalled(i,event):
 return g.social.recalled(g.social.id_for_school(i),event,g.day)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.raining=false
 g.weather_amount=0.
 s=g.school
 g.social.restore({})
 enter(1,590.)
 var teacher=s.teacher_for(1)
 # Standalone previews have no persistent village ledger.
 var preview=Preview.new()
 var temporary=Visit.new()
 for i in 40:temporary.tick(preview,s,.1,false)
 assert(preview.notice.contains("Can I help"))
 wait_steps(14)
 var regular=s.visitor.glance(8)
 wait_steps(4)
 var alert=s.visitor.glance(10)
 wait_steps(19)
 assert(s.visitor.level==0 and not recalled(teacher,"met"))
 wait_steps(3)
 assert(g.notice.contains("Can I help") and recalled(teacher,"met"))
 assert(not recalled(teacher,"disrupted"))
 wait_steps(72)
 assert(g.notice.contains("step outside") and recalled(teacher,"disrupted"))
 assert(recalled(8,"met") and recalled(10,"disrupted"))
 assert(not recalled(9,"disrupted") and not recalled(2,"met"))
 var standing=g.social.trust(g.social.id_for_school(teacher))
 wait_steps(240)
 assert(g.left==0. and g.social.trust(g.social.id_for_school(teacher))==standing)
 # Re-enter after the bell. The pupils remember their visitor, but their
 # new teacher wasn't in the room for the disruption.
 var saved=JSON.parse_string(JSON.stringify(g.social.snapshot()))
 g.social.restore({})
 s.visitor=Visit.new()
 g.social.restore(saved)
 assert(g.social.trust(g.social.id_for_school(teacher))==standing)
 enter(1,620.)
 assert(s.teacher_for(1)!=teacher)
 wait_steps(14)
 assert(s.visitor.glance(8)<regular)
 wait_steps(4)
 assert(s.visitor.glance(10)>alert)
 wait_steps(22)
 assert(g.notice.contains("Can I help"))
 var polite=s.teacher_for(1)
 g.leave_vehicle(Rooms.door(1))
 wait_steps(1)
 assert(recalled(polite,"respect") and not recalled(teacher,"respect"))
 enter(1,625.)
 wait_steps(40)
 assert(g.notice.contains("waiting last time"))
 # The original teacher remembers the interruption in the previous room.
 enter(0,640.)
 assert(s.teacher_for(0)==teacher)
 wait_steps(40)
 assert(g.notice.begins_with(Cast.NAMES[teacher]) and g.notice.contains("spoke before"))
 s.board_disturbed(0)
 wait_steps(10)
 assert(s.visitor.level==1)
 wait_steps(44)
 assert(s.visitor.level==2 and g.notice.contains("spoke about this"))
 # An office delivery is known to the recipient. A bell should not
 # count as politely leaving the room when asked.
 var janaki=Cast.PUPILS
 var letter=g.social.id_for_school(janaki)
 g.social.remember(letter,"helped",g.day,g.mins)
 var room=s._room(janaki)
 enter(room,649.)
 wait_steps(40)
 assert(g.notice.contains("letter"))
 g.message("Delivery receipt",2.)
 s.board_disturbed(room)
 wait_steps(1)
 assert(g.notice=="Delivery receipt" and recalled(janaki,"disrupted"))
 g.mins=655.
 wait_steps(1)
 assert(not recalled(janaki,"respect"))
 # Old incidents stop changing classroom warnings.
 g.day=5
 enter(1,590.)
 wait_steps(40)
 assert(g.notice.contains("Can I help"))
 print("PASS Classroom memory follows teachers and individual pupils across bells, respects exits and avoids repeated warnings")
 quit()
