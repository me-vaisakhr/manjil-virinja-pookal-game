extends SceneTree
# godot --headless --script res://van_checks.gd
const Hinge=preload("res://hinge.gd")
const Fleet=preload("res://fleet.gd")
const Gate=preload("res://coach_door.gd")

class Trial extends "res://cast.gd":
 var mode="foot"
 var muted=true
 var board={}
 var hero
 var contacts=preload("res://foley.gd").new()
 const StepIn=preload("res://stepin.gd")

var failures=0
func _init():call_deferred("go")

func check(ok,label):
 if not ok:
  failures+=1
  printerr("FAIL ",label)

func go():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=19840614
 g.environment()
 g.grade()
 var m=g.person(Vector3.ZERO,g.ivory,g.teal)
 g.hero=m
 var art=Fleet.mount(g,"matador")
 for seat in [Hinge.VAN_FRONT,Hinge.VAN_BENCH,Hinge.reflect(Hinge.VAN_FRONT,-1.)]:
  var side=signf(seat.x)
  var fit=.89 if side>0. else .879
  var h=Hinge.plan(art,"matador",side,-.46,seat,fit,2.41)
  for out in [false,true]:
   var worst=0.
   var low=2.
   var worst_tub=0.
   var inside=0.
   var max_head=0.
   var clear_other=true
   var contact_samples=[0,0]
   var other=art.get_node("FrontL" if seat.z>.8 else "CabL")
   for tick in ceili(h.duration*60.)+1:
    Hinge.play(g,m,h,tick/60.,out,1./60.)
    if h.grip>.999 and h.phase!="step":
     contact_samples[1 if h.phase=="inside" else 0]+=1
     if h.phase=="inside":inside=maxf(inside,h.gap)
     else:worst=maxf(worst,h.gap)
    if h.phase=="step" and seat.z>.8:
     var crown=art.to_local(m.body.to_global(Vector3.UP*1.798))
     if absf(crown.x)<.982:max_head=maxf(max_head,crown.y)
     for foot in m.feet:
      var ankle=art.to_local(foot.global_position)
      if absf(ankle.x)>.525 and ankle.z<1.60 and absf(ankle.x)<.89:
       if ankle.y<.285:worst_tub=maxf(worst_tub,minf(absf(ankle.x)-.525,1.60-ankle.z))
      if absf(ankle.x)>.777 and absf(ankle.x)<.921:
       low=minf(low,ankle.y)
    clear_other=clear_other and is_zero_approx(other.rotation.y)
   check(clear_other,"only selected leaf moves")
   check(contact_samples.min()>5 and maxf(worst,inside)<.008,"inside and outside pulls stay in reach")
   if seat.z>.8:
    check(low>=.349 and low<.36,"rubber step bears weight without sinking")
    check(worst_tub<.001,"heels clear inner edge of wheel tub")
    check(max_head<1.449,"head clears cab roof")
   check(is_zero_approx(h.hinge.rotation.y),"door latched")
   print(h.hinge.name," out ",out," grip gap outside ",worst," inside ",inside," low ",low," max head ",max_head, " tub ",worst_tub)
   if not out:
    var hip=art.to_local(m.hips.global_position)
    var head=art.to_local(m.body.to_global(Vector3.UP*1.798))
    check(hip.distance_to(seat+Vector3.UP*.101*fit)<.002 and head.y<1.449,"correct seat and roof clearance")
    for foot in m.feet:
     check(absf(art.to_local(foot.global_position).y-.078)<.002,"soles on floor pan")
 for key in ["bus","privatebus"]:
  var bus=Fleet.mount(g,key)
  var panel=bus.get_node("BusDoor")
  var bounds
  for part in panel.get_children():
   var a=part.transform*part.get_aabb()
   bounds=a if bounds==null else bounds.merge(a)
  print("Gate ",key," ",panel.transform*bounds)
  check(bounds.size.y>0.90 and bounds.size.y<1.15,"waist height")
  Gate.pose(bus,1.)
  var open=panel.transform*bounds
  check(open.position.z>Gate.entry(bus)+.30,"folds clear of boarding")
  Gate.pose(bus,0.)
  check(is_zero_approx(panel.rotation.y),"gate closes")
 print("Cabin checks finished with ",failures," failures.")
 quit(1 if failures else 0)
