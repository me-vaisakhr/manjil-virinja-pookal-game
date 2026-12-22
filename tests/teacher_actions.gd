extends SceneTree
const Rooms=preload("res://campus_rooms.gd")
var g
var seen={}
var last_position
var errors=0
func _initialize():run.call_deferred()
func verify(ok,label):
 if ok:return
 if errors<15:printerr("FAIL ",label)
 errors+=1

func step(dt=.0833):
 g.left=maxf(0.,g.left-dt)
 g.school.tick(g,dt)
 g.slates.tick(g)
 var s=g.school
 for i in 5:
  var teacher=s.people.people[s.teacher_for(i)]
  var pose=teacher.school_pose
  seen[pose]=true
  verify(teacher.duster.visible==(pose=="wipe"),"duster visible during "+pose)
  verify(teacher.register.visible==(pose=="roll") and teacher.pen.visible==teacher.register.visible,"orphan register")
  if pose=="wipe":
   var d=teacher.duster.global_position
   verify(absf(d.z+52.64)<.24,"board gap "+str(d))
   if i==0:
    if last_position:verify(d.distance_to(last_position)<.56,"cloth skipped across board")
    last_position=d

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var s=g.school
 g.day=5
 g.mins=718.
 g.raining=false
 g.weather_amount=0.
 g.leave_vehicle(Rooms.door(0))
 var b=s.rooms.boards[0]
 for board in g.slates.boards:
  board.marks=[["t:test",2,[50,121]]]
  board.written=5
 step()
 for day in [5,6,7,8]:
  g.day=day
  g.mins=564.8 if day==8 else 985.
  step()
  for board in g.slates.boards:
   verify(board.written==5 and board.marks.size()==1,"writing disappeared early on day "+str(day))
 g.mins=565.
 var rubbed=false
 var salutes={}
 var warned=false
 var called=false
 var replies=false
 var clean_time=-1.
 for j in 1450:
  step()
  var a=s.actions
  if b.wiped>.15 and b.wiped<.88:
   rubbed=true
   verify(not b.marks.is_empty(),"letter should fade progressively")
  if b.written==-1 and clean_time<0.:clean_time=g.mins
  if s.people.people[s.teacher_for(0)].school_pose=="roll":
   for k in 8:
    if s.people.people[k].school_pose=="hand":salutes[k]=true
  if g.notice.contains("Present, teacher!"):replies=true
  if g.notice.contains("Anil?"):called=true
  if "correct" in seen:warned=true
  g.mins+=.0833*.24
 for r in 5:
  verify(s.actions.present[r]==255,"missing attendance in "+str(r)+" "+str(s.actions.present))
  verify(s.actions.roll[r]==8,"did not finish taking roll")
 verify(called and replies,"no local call and response")
 verify(salutes.size()==8,"not all pupils raised hands "+str(salutes))
 verify(warned and not s.actions.follow_up.is_empty(),"correction never happened")
 verify(rubbed and clean_time>565.,"duster did not wipe progressively")
 for board in g.slates.boards:verify(board.marks.is_empty() and board.wiped==0.,"dirty after cleaning")
 print("Friday to Monday cleanup ",clean_time,". Teacher poses ",seen.keys(),", answering hands ",salutes.size())
 # Editing the board after attendance should last through the next period
 # without causing a second roll call. Missing the morning resolves offsite.
 b.marks=[["draw",1,[12,14,50,205]]]
 b.written=8
 g.mins=647.
 step()
 verify(b.marks.size()==1 and s.actions.states[0].phase=="lesson","writing lost or duplicate roll")
 # A child who was talking is offered the next conversation by that
 # subject teacher. An unrelated child should not get the follow-up.
 var adult=s.teacher_for(0,2)
 var child=s.actions.states[0].pupil
 s.actions.follow_up.clear()
 s.actions.states[0].pause=0.
 for j in 61:
  g.mins+=.024
  step(.1)
 verify(s.actions.review(s,0,2)==child,"teacher forgot student")
 g.mins=660.
 step()
 verify(s.chats.pupil==child and s.chats.teacher==adult,"no personal follow-up "+str([s.chats.teacher,adult,s.chats.pupil,child]))
 verify(s.actions.review(s,0,2)==-1,"repeated follow-up")
 g.day=9
 g.leave_vehicle(Vector3(200.,0.,200.))
 g.mins=570.
 step()
 verify(b.marks.is_empty() and b.viewport==null,"unloaded slate left marks or held texture")
 print("Teacher action failures ",errors)
 quit(int(errors>0))
