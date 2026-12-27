extends SceneTree
# A stop after sprinting must leave the feet and heading where the
# locomotion solver placed them, across pants, mundu and saree rigs.
const ID=preload("res://identity.gd")
const Rest=preload("res://sprint_recovery.gd")
const Nuance=preload("res://nuance.gd")
class Trial extends "res://cast.gd":
 var cam=Camera3D.new()
 var hero
 var distance_lod={"safe":false,"phone":true,"tier":0}

var errors=0
var checks=0
func _initialize():run.call_deferred()
func check(ok,reason):
 checks+=1
 if ok:return
 if errors<12:printerr("FAIL ",reason)
 errors+=1

func run():
 var g=Trial.new()
 root.add_child(g)
 g.add_child(g.cam)
 g.cam.current=true
 g.rng.seed=200
 var rest=Rest.new()
 for hz in [15,30,60]:
  var dt=1./hz
  for k in 8*hz:rest.travel(dt,true,.03,56.)
  rest.travel(dt,false,0.,56.)
  check(rest.elapsed<0.,"blocked sprint")
  for k in hz:rest.travel(dt,true,4.1,49.)
  rest.travel(dt,false,0.,49.)
  check(rest.elapsed<0.,"short dash")
  for k in 4*hz:rest.travel(dt,true,4.1,80.)
  for k in int(hz*.19):rest.travel(dt,false,1.6,80.)
  for k in hz:rest.travel(dt,false,0.,80.)
  check(rest.elapsed>.86,"post-run breath")
  rest.travel(dt,false,1.3,80.)
  check(rest.elapsed<0.,"step interrupts")
  for k in 4*hz:rest.travel(dt,true,4.1,75.)
  for k in 6*hz:rest.travel(dt,false,0.,76.)
  check(rest.elapsed<0. and rest.effort==0.,"settled")
 for i in 20:
  var p=ID.preset(i)
  var m=g.person(Vector3(.4,.05,3.),p.shirt,p.cloth,p.hair,p.female,.31*i,p)
  g.hero=m
  m.root.scale=Vector3.ONE*p.height/178.
  var start=m.root.transform
  for n in 41:
   rest.elapsed=.61+n*.05
   g.pose(m,.05,0.)
   g.small_motion(m,.05,false,false,false)
   var shoe=[m.feet[0].global_transform,m.feet[1].global_transform]
   var hips=m.hips.global_position
   var head=m.head.global_position
   var old=m.body.transform
   rest.brace(g,m,1.)
   g.finish_clothes(m)
   check(m.root.transform==start,"root moved")
   check(m.hips.global_position.distance_to(hips)<.0001,"waist moved")
   check(head.distance_to(m.head.global_position)>.32,"lean not visible")
   for side in 2:
    check(m.feet[side].global_transform.is_equal_approx(shoe[side]),"plant lost")
    check(m.hands[side].global_position.is_finite(),"invalid bracing pose")
    var knee=m.knees[side].global_position
    var wrist=m.hands[side].global_position
    check(wrist.y>knee.y and (wrist-knee).length()<.37,"brace missed thigh")
   Nuance.clear_pose(m)
   check(m.body.transform==old,"old bend persisted")
  m.root.free()
 print("NPC12 recovery, checks ",checks,", errors ",errors)
 g.free()
 quit(int(errors!=0))
