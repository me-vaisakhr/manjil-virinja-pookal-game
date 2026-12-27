extends SceneTree
const Cast=preload("res://family_cast.gd")
const Home=preload("res://family_home.gd")
const Work=preload("res://family_work.gd")
const Identity=preload("res://identity.gd")
const Needs=preload("res://family_needs.gd")
const Beds=preload("res://paddy_beds.gd")
const DT=1./60.
class Village extends "res://cast.gd":
 var pos=Vector3.ZERO
 func surface_height(x,z):return Beds.bund(x,z)

var g
var cast=Cast.new()
var home=Home.new()
var work=Work.new()
var h={"frame":Transform3D.IDENTITY,"index":0}
var failures=0
var count=0
var max_step=0.
var max_tip=0.
func _initialize():run.call_deferred()
func check(ok,label):
 if ok:return
 if failures<10:printerr("FAIL ",label)
 failures+=1
func sample(id,task,energy):
 var p=Identity.preset(id)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 m.pedestrian=true
 var a={"m":m,"slot":0,"p":Vector3.ZERO,"task":task,"walking":false,"seed":417,"tool":null,"tool_kind":"","greet":0.,"mood":"neutral","pastime":"","needs":{"energy":energy}}
 var old=[]
 var feet=[]
 var apex=0.
 var broom
 var resting=task=="Resting"
 for n in 253:
  var t=n*DT
  if resting:home.pose(g,h,a,DT,t)
  else:
   m.head.rotation=Vector3.ZERO
   g.pose(m,DT,0.)
   cast.animate(g,h,a,t,DT)
   g.finish_clothes(m)
   var tip=a.tool.to_global(Vector3.DOWN*Cast.BROOM_LENGTH)
   check(tip.y>-.011 and tip.y<.05,"broom touches floor")
   check(a.tool.global_position.distance_to(m.hands[0].to_global(Cast.BROOM_GRIP))<.001,"broom grip")
   if energy<.3 and t>1. and t<2.42:
    if not broom:broom=tip
    check(tip.distance_to(broom)<.001,"broom stopped")
  if feet.is_empty():feet=m.feet.map(func(f):return f.global_position)
  var current=[]
  for i in 2:
   check(feet[i].distance_to(m.feet[i].global_position)<.007,"feet slide")
   var pos=m.hands[i].global_position
   var tip=m.hands[i].to_global(Vector3.DOWN*.16)
   current.append([pos,tip])
   if n>0:
    var step=old[i][0].distance_to(pos)
    var step2=old[i][1].distance_to(tip)
    max_step=maxf(max_step,step)
    max_tip=maxf(max_tip,step2)
  var height=m.body.to_local(m.hands[1].global_position).y
  apex=maxf(apex,height)
  if n==252:check(height<1.1,"restored hand")
  old=current
  count+=1
 check(apex>(1.74 if resting else 1.59) if energy<.3 else apex<1.1,"energy gates "+task)
 m.root.free()
func shift(job):
 var p=Identity.preset(7)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var a={"m":m,"walking":false,"task":"Working","trip":{"job":job},"seed":417,"greet":0.,"needs":{"energy":.25}}
 var field=job=="Field worker"
 if field:m.root.position=Vector3(9.,0.,Beds.work_z(false))
 var spacing=Work.GRIP if field else Work.PICK_GRIP
 var edge=Work.HOE_EDGE if field else Work.PICK_EDGE
 var held=0
 var resumed=false
 var at
 for n in 974:
  var t=DT*n
  g.pose(m,DT,0.)
  work.pose(g,a,DT,t)
  var tool=m.work_props[0]
  var tip=tool.to_global(edge)
  var age=t-a.recovery.start
  if age>=.51 and age<2.5:
   if not at:at=tip
   held+=1
   check(absf(tip.y-g.surface_height(tip.x,tip.z))<.004 and at.distance_to(tip)<.004,"tool leaves ground during break")
   for i in 2:
    var gap=m.hands[i].to_global(Work.PALM).distance_to(tool.to_global(Vector3.DOWN*spacing*i))
    check(gap<.002,"grip "+job+" "+str(i)+" distance "+str(gap))
  if held>100 and age>3.5 and tip.y>.3:resumed=true
  count+=1
 check(held>100 and resumed,"pause and restart "+job)
 m.root.free()

func run():
 g=Village.new()
 root.add_child(g)
 for task in ["Sweeping","Resting"]:
  for id in [2,7,8,16]:sample(id,task,.24)
  sample(2,task,.95)
 for job in ["Field worker","Road worker"]:shift(job)
 check(max_step<.054 and max_tip<.075,"discontinuous arm")
 var adult={"elder":false,"child":false}
 var tired=Needs._advance(Vector4(.3,.51,.4,0.),adult,"Working",565.,695.)
 var rested=Needs._advance(tired,adult,"Resting",695.,754.)
 check(tired.y<.4 and rested.y>tired.y,"work and rest energy")
 print("Family recovery ",count," poses, largest wrist step ",max_step,", finger step ",max_tip,", failures ",failures)
 g.free()
 quit(int(failures>0))
