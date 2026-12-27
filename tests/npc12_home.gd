extends SceneTree
const Day=preload("res://family_day.gd")
const Home=preload("res://family_home.gd")
const Family=preload("res://family_cast.gd")
const DT=1./48.
class Village extends "res://cast.gd":
 var pos=Vector3.ZERO
 var school={"people":preload("res://school_cast.gd").new()}
 func surface_height(_x,_z):return 0.
var errors=0
func check(ok,msg):
 if ok:return
 if errors<10:printerr("FAIL ",msg)
 errors+=1

func _initialize():run.call_deferred()

func run():
 var g=Village.new()
 root.add_child(g)
 var home=Home.new()
 var cast=Family.new()
 var h={"index":2,"preset":0,"k":1.,"who":"Venu","frame":Transform3D(Basis(Vector3.UP,.72),Vector3(-184.,1.3,352.))}
 Day.assign(h,0)
 for a in h.family:
  cast.build(g,a)
  a.task="Eating"
  a.p=Home.station(h,a.slot,a.task)
 var worst_grip=0.
 var worst_lip=0.
 var worst_step=0.
 var min_lift=10.

 for a in h.family:
  var m=a.m
  var prev
  var high=0.
  var bites=0
  var last=false
  var speed=.94+.024*(m.profile.seed%7)
  # Start a complete cycle including the next return to the leaf. The
  # greeting tests that a passing visitor cannot move the head off the cup.
  for j in 718:
   var t=j*DT
   var phase=fposmod(t*.274,4.)
   var clock=(t+4./.274-a.slot*1.27-h.index*.631)/speed
   a.greet=1. if phase>3. else 0.
   a.mood="warm" if a.greet else "neutral"
   home.pose(g,h,a,DT,clock)
   cast.react(g,a,clock,DT)
   home.props(g,h,true,false)
   var water=h.home_props["Water"+str(a.slot)]
   var local=m.root.to_local(water.global_position)
   check(water.visible and local.is_finite(),"hidden or invalid tumbler")
   if prev!=null:worst_step=maxf(worst_step,local.distance_to(prev))
   prev=local
   if phase<3.15 or phase>=3.9:
    check(local.distance_to(Home.CUP_SPOT)<.002,"tumbler not returned")
   else:
    high=maxf(high,local.y)
    var grip=water.to_local(m.hands[0].global_position)
    var error=grip.distance_to(Home.CUP_GRIP)
    worst_grip=maxf(worst_grip,error)
    if phase>3.45 and phase<3.68:
     var rim=water.to_global(Vector3(0.,.13,.05))
     var lips=m.head.get_node("Portrait").to_global(Vector3(-.008,.069,-.164))
     worst_lip=maxf(worst_lip,rim.distance_to(lips))
   var bite=phase<3. and m.food_lift>.99
   if bite and not last:
    bites+=1
    var lips=m.head.get_node("Portrait").to_global(Vector3(.033,.069,-.163))
    check(m.root.to_local(m.arms[1].global_position).x>0.,"arm must be on the diner’s right")
    check(m.hands[1].global_position.distance_to(lips)<.11 and m.hands[0].global_position.distance_to(lips)>.21,"rice to mouth with right hand")
   last=bite
  check(bites==3,"expected three mouthfuls between drinks")
  var leaf=h.home_props["Leaf"+str(a.slot)]
  var bounds=leaf.mesh.get_aabb()
  # The long wrap projects 231 mm beyond the furthest ankle.
  var ankle=minf(m.root.to_local(m.feet[0].global_position).z,m.root.to_local(m.feet[1].global_position).z)
  check(bounds.end.z<ankle-.231,"banana leaf under the seated mundu")
  var opposite=h.home_props["Leaf"+str(a.slot^2)]
  var corners=leaf.global_transform.affine_inverse()*opposite.global_transform*bounds
  check(not bounds.intersects(corners),"opposing banana leaves overlap")
  min_lift=minf(min_lift,high)
 check(min_lift>.52,"did not raise the cup")
 check(worst_grip<.004,"wrist separated from tumbler")
 check(worst_lip<.003,"lost rim contact")
 check(worst_step<.05,"cup teleported")
 for a in h.family:a.queue.append(Vector3.ZERO)
 home.props(g,h,false,false)
 for node in h.home_props.values():check(not node.visible,"prop remained visible after leaving")
 print("Family supper ",h.family.size()," diners, max wrist error ",worst_grip,", rim error ",worst_lip,", step ",worst_step,", minimum lift ",min_lift,", failures ",errors)
 g.free()
 quit(int(errors>0))
