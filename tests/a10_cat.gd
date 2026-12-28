extends SceneTree
# Exercise the real movement, foot solver and wash on adults and kittens.
class Yard extends "res://cast.gd":
 var day=1
 var mins=875.
 var mode="foot"
 var pos=Vector3(10.,0.,10.)
 var speed=0.
 var fish=0
 var raining=false
 var canine=CharacterBody3D.new()
 var dog_home=Vector3.ZERO
 var in_house=false
 var board={}
 var swimming={"wet":false}
 func surface_height(_x,z):return z*.06

var checks=0
var bad=0
const DT=1./24.

func check(ok,msg):
 checks+=1
 if not ok:
  bad+=1
  printerr("FAIL ",msg)

func _initialize():run.call_deferred()
func run():
 var g=Yard.new()
 root.add_child(g)
 g.add_child(g.canine)
 var f=preload("res://fauna.gd").new()
 f.setup(g)
 f.family(g)
 var actors=f.herd.duplicate()
 for r in actors:
  if not r.cat:continue
  f.herd=[r]
  r.root.position=Vector3.ZERO
  r.target=Vector3.ZERO
  r.timer=20.
  var s=f.routines.state(g,r)
  s.hunger=.2
  s.fatigue=.2
  var timer=r.timer
  var touches=0
  var licks=0
  var touching=false
  var licking=false
  var drift=0.
  var anchor=Vector3.ZERO
  for step in 120:
   f.update(g,r,DT)
   f.pose(g,r,DT)
   var foot=r.legs[0].foot
   var pad=foot.to_global(Vector3(0.,-.063,-.078))
   var cheek=r.head.to_local(pad)
   var at_ear=cheek.distance_to(Vector3(-.205,.152,-.143))<.05
   if at_ear and not touching:touches+=1
   touching=at_ear
   if r.tongue.visible and not licking:licks+=1
   licking=r.tongue.visible
   var support=r.legs[1].foot.global_position
   if step==0:anchor=support
   drift=maxf(drift,support.distance_to(anchor))
   if step==50:
    check(r.body.rotation.x>.78 and r.eyes[0].scale.y<.1,r.title+" seated and blinking")
    check(r.tail_tip.x<-.25,r.title+" tail wraps")
  check(touches==2 and licks==2,r.title+" two licks and cheek washes")
  check(drift<.001,r.title+" planted front paw")
  check(is_equal_approx(r.timer,timer-120.*DT),r.title+" unchanged routing")
  check(r.wash_sit==0. and r.wash_lift==0. and not r.tongue.visible,r.title+" stands again")
  for cause in ["chew","calm","walk","alarm","rain"]:
   r.erase("needs")
   s=f.routines.state(g,r)
   s.hunger=.2
   for step in 50:
    f.update(g,r,DT)
    f.pose(g,r,DT)
   check(r.wash_lift>.95,r.title+" quiet before "+cause)
   if cause=="rain":s.wet=1.
   else:r[cause]=1.
   for step in 6:
    f.artist.Small.groom_clock(g,r,DT,true)
    f.pose(g,r,DT)
   check(r.wash_sit==0. and r.wash_lift==0.,r.title+" releases paw for "+cause)
   if cause!="rain":r[cause]=0.
 print("A10 cat ",checks-bad," passed, ",bad," failed")
 quit(int(bad>0))
