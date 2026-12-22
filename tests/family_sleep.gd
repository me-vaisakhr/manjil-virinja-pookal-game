extends SceneTree
# Sample the same cloned outfits and body chains used by the live households.
const Cast=preload("res://family_cast.gd")
const Home=preload("res://family_home.gd")
const Day=preload("res://family_day.gd")
const Step=1./60.
class Village extends "res://cast.gd":
 var school={"people":preload("res://school_cast.gd").new()}
 func surface_height(_x,_z):return 0.

var cast=Cast.new()
var home=Home.new()
var errors=0

func check(ok,reason):
 if not ok:
  if errors<10:printerr("FAIL ",reason)
  errors+=1

func _initialize():run.call_deferred()

func sample(g,h,a):
 cast.build(g,a)
 var m=a.m
 var size=m.root.scale.y
 var room=h.frame.affine_inverse()
 var mark=Home.station(h,a.slot,"Sleeping")
 var cot=a.slot<2
 var task="Getting ready"
 var joints=[m.head,m.hips,m.feet[0],m.hands[1],m.knees[0]]
 m.root.transform=h.frame*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),mark)
 a.task=task
 a.p=mark
 a.queue.append(mark)
 a.task=Home.sleep_task(a,"Sleeping",false,0.)
 a.task=Home.sleep_task(a,"Sleeping",false,8.)
 check(m.bed_motion.u==0.,"lying down before arrival")
 a.queue.clear()
 var last=[]
 var max_step=0.
 var first_open=0.
 var seat=false
 for i in 600:
  var waking=i>=300
  var time=9.+Step*i
  a.task=Home.sleep_task(a,task if waking else "Sleeping",false,time)
  if a.task!="Sleeping":break
  home.pose(g,h,a,Step,time)
  var current=joints.map(func(bone):return room*bone.global_position)
  for j in current.size():
   check(current[j].is_finite(),"non-finite pose")
   if last:max_step=maxf(max_step,last[j].distance_to(current[j]))
  last=current
  check(a.p==mark,"moved floor target")
  if i==0:
   check(m.root.position.distance_to(h.frame*mark)<.003 and m.face_anim.shell.visible,"bad initial stand")
  if m.has("bed_motion") and absf(m.bed_motion.u-.39)<.02:
   seat=true
   check(absf(current[1].y-(.879 if cot else .391))<.16 and current[0].y-current[1].y>.53*size,"missed sitting stage")
  if i==299:
   check(not m.has("bed_motion") and not m.face_anim.shell.visible,"eyes open or sleep unfinished")
   check(absf(current[0].z-(-2.37 if cot else -1.848))<.13,"missed pillow")
   check(absf(current[1].y-(.879 if cot else .391)-.139*size)<.004,"floating in bed")
   check(current[2].z>current[1].z+.59*size,"legs still tucked")
  if waking and i>300 and first_open==0. and m.face_anim.shell.visible:first_open=time
 check(seat and first_open>14. and first_open<14.85,"missing sit or late wake")
 check(a.task==task and not m.has("bed_motion"),"wake did not release task")
 check(m.root.position.distance_to(h.frame*mark)<.004,"wake ended away from mark")
 check(absf(last[2].y-mark.y-.08*size)<.003,"ankles not planted at handoff")
 check(max_step<.089,"sharp transition %s %s"%[a.who,max_step])
 # A jump immediately settles the rig. A clock skip out of bed must
 # discard the pending rise instead of delaying the next schedule.
 a.task=Home.sleep_task(a,"Sleeping",true,30.)
 home.pose(g,h,a,Step,30.)
 check(not m.has("bed_motion") and not m.face_anim.shell.visible,"late streaming played entry")
 a.task=Home.sleep_task(a,task,false,30.1)
 check(m.has("bed_motion"),"no wake after streaming")
 a.task=Home.sleep_task(a,task,true,30.2)
 check(a.task==task and not m.has("bed_motion"),"time jump retained wake")
 print(a.who," ",a.slot," peak joint step ",snappedf(max_step,.001))

func run():
 var g=Village.new()
 root.add_child(g)
 for k in [-1.,1.]:
  var h={"preset":8,"who":"Thankamma","frame":Transform3D(Basis(Vector3.UP,.74*k),Vector3(-81.,2.,162.)),"k":k,"index":6}
  Day.assign(h,0 if k<0. else 3)
  for a in h.family:sample(g,h,a)
 print("Family sleep ",errors," problems")
 quit(int(errors>0))
