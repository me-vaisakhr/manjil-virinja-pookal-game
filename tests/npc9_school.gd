extends SceneTree
const School=preload("res://school_day.gd")
const Prayer=preload("res://kadavu_prayer.gd")
const Rooms=preload("res://campus_rooms.gd")
const DT=1./48.
class Village extends "res://cast.gd":
 var pos=Vector3.ZERO
 var test=true
 func surface_height(_x,_z):return 0.

var errors=0
func _initialize():run.call_deferred()
func check(ok,text):
 if ok:return
 if errors<15:printerr("FAIL ",text)
 errors+=1

func lesson(g):
 var s=School.new()
 s.people.build(g)
 s.current_day=1
 s.last_minute=590.
 s.stage="Lessons"
 s.slot="1"
 for i in 45:
  var p=Rooms.seat(i/8,i%8) if i<40 else Rooms.teacher(i-40)
  s.walkers.append({"p":p,"attends":true,"delay":0.,"dismissal":930.,"transfer":null,"queue":[]})
 for r in 5:s.actions.states.append({"phase":"lesson"})
 var m=s.people.people[0]
 var other=s.people.people[2]
 var peaks=0
 var spoken=false
 var high=false
 var closest=0.
 var look=0.
 var peak=0.
 for n in 241:
  s.clock=26.2+n*DT
  for j in [0,2,40]:s._routine(j,DT)
  check(m.root.position==Rooms.seat(0,0) and m.lap_mix>.99,"answer moved off the bench")
  check(not (m.school_pose=="hand" and m.pencil.visible),"pencil in open palm")
  var top=m.hands[0].to_global(Vector3.DOWN*.15)
  var lift=top.y-m.head.global_position.y
  if lift>.195 and not high:peaks+=1
  high=lift>.195
  peak=maxf(peak,lift)
  if n>74 and n<101:
   look=maxf(look,absf(other.head.rotation.y))
   closest=maxf(closest,s.people.people[40].head.rotation.x*-1.)
  if n>140 and n<183 and m.nuance.mouth>.06:spoken=true
 check(peaks==1 and peak>.25,"one palm above the head")
 check(look>.4,"bench mate turned towards the reply")
 check(closest>.15,"teacher attended to the pupil")
 check(spoken and m.school_pose!="hand","response finished")
 print("Classroom peaks ",peaks," fingertip lift ",peak," attention ",look," teacher ",closest)
 s.clock=27.9
 for r in 5:
  var i=s.teacher_for(r)
  for n in 8:
   var who=s._volunteer(r,i)
   check(who>=r*8 and who<(r+1)*8,"called the wrong classroom")
   s.walkers[who].attends=false
   check(s._volunteer(r,i)<0,"called an absent pupil")
   s.walkers[who].attends=true
   s.clock+=11.
 s.visitor.room=0
 s.visitor.teacher_pose="notice"
 check(s._volunteer(0,40)==-1,"visitor interruption")
 s.visitor.room=-1
 s.actions.states[0].phase="roll"
 check(s._volunteer(0,40)==-1,"interrupting roll call")

func courts(g):
 var prayers=Prayer.new()
 prayers.host=g
 for k in 3:
  var m=prayers._place(_site(),Vector3.ZERO,k,[5,2,7][k],"396775")
  m.root.show()
  var first=[]
  for n in 121:
   var elapsed=float(n)/120.
   prayers._settle(m,0.,elapsed,true)
   for foot in m.feet:
    if n==0:first.append(foot.global_position)
    else:check(foot.global_position.distance_to(first[m.feet.find(foot)])<.004,"prayer feet shifted")
   if n==30 and k==2:
    for hand in m.hands:
     check(hand.global_position.y>m.body.to_global(Vector3.UP*1.45).y,"raised palms")
   if n==42 and k==1:
    check(m.hands[0].global_position.distance_to(m.hands[1].global_position)<.062,"joined palms")
    check(m.body.rotation.x<-.21,"temple arrival bow")
   if n==42 and k==0:
    check(m.beads.visible and m.body.rotation.x<-.17,"church arrival and rosary")
  if k==2:check(m.hands[1].global_position.y<m.body.to_global(Vector3.UP*1.2).y,"hands folded again")
  prayers._settle(m,0.,.25,false)
  check(m.body.rotation.x>-.17,"replayed bow on leaving")

func _site():
 var site=Node3D.new()
 root.add_child(site)
 return site

func run():
 var g=Village.new()
 root.add_child(g)
 lesson(g)
 courts(g)
 print("H9 school and prayer failures ",errors)
 quit(int(errors>0))
