extends SceneTree
const Parcel=preload("res://market_parcel.gd")
const ID=preload("res://identity.gd")
const DT=1./48.
class Trial extends "res://game.gd":
 func _ready():
  set_process(false)
  set_physics_process(false)
 func surface_height(_x,_z):return 0.
var failures={}
var checks=0
func check(ok,reason):
 checks+=1
 if not ok:failures[reason]=failures.get(reason,0)+1
func _initialize():run.call_deferred()

func run():
 var g=Trial.new()
 root.add_child(g)
 g.actor=CharacterBody3D.new()
 g.add_child(g.actor)
 g.rng.seed=31
 var max_error=0.
 for k in 20:
  var p=ID.preset(k)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,.27*k,p)
  g.hero=m
  g.flags={}
  m.avatar=true
  g.pose(m,DT,0.)
  Parcel.delivery(g)
  check(not m.has("market_parcel"),"mesh allocated before trip")
  g.flags.bundle=true
  for frame in 75:
   g.speed=[0.,1.41,4.51][frame/25]
   m.root.position-=m.root.basis.z*g.speed*DT
   g.pose(m,DT,g.speed)
   var feet=[m.feet[0].global_transform,m.feet[1].global_transform]
   Parcel.delivery(g)
   check(m.market_parcel.visible,"parcel hidden")
   for i in 2:
    var hand=m.hands[i]
    var wrist=m.market_parcel.to_local(hand.global_position)
    var gap=wrist.distance_to(Vector3((2*i-1)*.151,-.098,.058))
    max_error=maxf(max_error,gap)
    check(gap<.001,"grip drift")
    var contact=m.market_parcel.to_local(hand.to_global(Vector3((1-2*i)*.022,-.085,0.)))
    check(absf(contact.y+.077)<.006 and absf(contact.z)<.097 and absf(contact.x)<.144,"hand support")
    check(m.feet[i].global_transform==feet[i],"feet changed")
  for pair in [["tea",true],["mode","ride"],["hand_anim",.5],["board",{"kind":"bus"}],["call_gesture",.5]]:
   var old=g.get(pair[0])
   g.set(pair[0],pair[1])
   Parcel.delivery(g)
   check(not m.market_parcel.visible,"hands blocked during "+pair[0])
   g.set(pair[0],old)
   Parcel.delivery(g)
   check(m.market_parcel.visible,"parcel failed to resume")
  var people=g.incidents.people
  var n=g.person(Vector3(1.,0.,2.),p.shirt,p.cloth,p.hair,p.female,0.,p)
  g.pose(n,DT,0.)
  var feet=[n.feet[0].global_position,n.feet[1].global_position]
  var joints=[n.hands[0].transform,n.fore[1].transform]
  var curl=n.hands[0].get_blend_shape_value(1)
  check(people.startle(g,n.root,n.root.position+Vector3(.7,0.,-2.75)),"missing startle")
  people.tick(g,.31)
  for i in 2:
   check(n.root.to_local(n.hands[i].global_position).y>1.11,"guard too low")
   check(n.feet[i].global_position.distance_to(feet[i])<.0001,"foot slip")
  people.clear_pose()
  check(n.hands[0].transform==joints[0] and n.fore[1].transform==joints[1],"arm reset")
  check(absf(curl-n.hands[0].get_blend_shape_value(1))<.00001,"curl reset")
  people.tick(g,2.)
  check(people.reactions.is_empty(),"reaction not released")
  n.holding_cup=true
  var hand=n.hands[1].global_transform
  people.startle(g,n.root,n.root.position+Vector3(.7,0.,-2.75))
  people.tick(g,.34)
  check(n.hands[1].global_transform==hand,"cup grip changed")
  people.tick(g,2.)
  g.flags.delivered=true
  Parcel.delivery(g)
  check(not m.market_parcel.visible,"parcel left after payment")
  g.cast.clear()
  n.root.free()
  m.root.free()
 g.sight.shield.free()
 g.damage.effects.light.free()
 g.damage.effects.cloud.free()
 g.free()
 print("Street checks ",checks," maximum wrist error ",max_error," failures ",failures)
 quit(int(not failures.is_empty()))
