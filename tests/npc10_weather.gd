extends SceneTree
const Rain=preload("res://rain_reaction.gd")
const ID=preload("res://identity.gd")
const DT=1./60.
const X=Vector3.RIGHT
const F=Vector3.FORWARD
class Trial extends "res://cast.gd":
 var actor=Node3D.new()
 var umbrellas=preload("res://umbrella.gd").new()
 var rain_cover=preload("res://rain_cover.gd").new()
 var mode="foot"
 var board={}
 var hero={"root":null}
 var raining=true
 var weather_amount=1.
 var game_time=8.
 func surface_height(_x,_z):return 0.
var g
var checks=0
var failures={}
var weather=Rain.new()
func _initialize():run.call_deferred()
func check(ok,reason):
 checks+=1
 if not ok:failures[reason]=failures.get(reason,0)+1
func stance(m):
 return [m.feet[0].global_position,m.feet[1].global_position]
func planted(m,initial):
 for i in 2:check(m.feet[i].global_position.distance_to(initial[i])<.00005,"foot slip")
func shower(m,age,effort,free=true):
 weather.seen.clear()
 weather.age=age
 weather.intensity=effort
 weather._react(g,m,free)
func downpour(m):
 var prev=null
 var max_step=0.
 var peaks=0
 var high=false
 var reaches=0
 var start=.07+.48*absf(float(m.profile.seed%779))/779.
 for j in 300:
  g.pose(m,DT,0.)
  m.head.rotation=Vector3.ZERO
  var legs=stance(m)
  var normal=m.hands[1].global_transform
  var body=m.body.transform
  var t=j*DT
  shower(m,start+t,1.)
  planted(m,legs)
  var hand=m.head.to_local(m.hands[1].global_position)
  var wrist=m.root.to_local(m.hands[1].global_position)
  if hand.y>.28 and not high:peaks+=1
  high=hand.y>.28
  if t>2. and t<3.1:
   check(hand.y>.32 and hand.x>.08 and hand.x<.17 and absf(hand.z)<.095,"overhead shelter")
   reaches+=1
  if prev!=null:max_step=maxf(max_step,prev.distance_to(wrist))
  prev=wrist
  weather.clear_pose()
  check(m.body.transform==body and m.hands[1].global_transform==normal,"rain pose restore")
 check(peaks==1 and reaches>60 and max_step<.094,"rain blend")
 print("Crown height reached ",reaches," frames, max step ",max_step)
 shower(m,2.54,.4)
 check(m.head.to_local(m.hands[1].global_position).y<0.,"drizzle")
 weather.clear_pose()
 shower(m,2.54,1.,false)
 check(m.head.to_local(m.hands[1].global_position).y<0.,"busy hands")
 weather.clear_pose()
func splash(m,direction,high,occupied=false):
 g.pose(m,DT,0.)
 m.head.rotation=Vector3.ZERO
 var legs=stance(m)
 var body=m.body.transform
 var head=m.head.transform
 var grip=[m.hands[0].global_transform,m.hands[1].global_transform]
 var event=g.monsoon
 var id=m.root.get_instance_id()
 event.hit(m,m.root.global_position-direction,direction,F,4.,5. if high else 2.4)
 check(event.reactions.has(id) and event.reactions[id].high==high,"ballistic zone")
 var prev=null
 var max_step=0.
 var i=0 if direction.x>0. else 1
 for j in 90:
  event.react(g,DT)
  planted(m,legs)
  var hand=m.body.to_local(m.hands[i].global_position)
  if prev!=null:max_step=maxf(max_step,hand.distance_to(prev))
  prev=hand
  if j<10:check(m.body.transform==body and m.head.transform==head,"reaction before contact")
  if occupied:
   for k in 2:check(m.hands[k].global_transform==grip[k],"occupied grip broken")
  elif j in [25,26,27]:
   check(hand.y>1.44 if high else hand.y<1.15,"height response")
   check(m.body.to_local(m.hands[1-i].global_position).x*direction.x>.54,"balance direction")
   check((m.head.global_position-m.root.global_position).dot(direction)>.054,"wrong recoil")
 check(event.reactions.is_empty() and m.body.transform==body and m.head.transform==head,"spray release")
 check(max_step<.185,"spray discontinuity")
func occupied(m):
 g.pose(m,DT,0.)
 var grip=[m.hands[0].global_transform,m.hands[1].global_transform]
 for age in [.91,2.53]:
  shower(m,age,1.)
  for i in 2:check(m.hands[i].global_transform==grip[i],"occupied rain grip")
  weather.clear_pose()
 splash(m,-X,true,true)
func run():
 g=Trial.new()
 root.add_child(g)
 g.add_child(g.actor)
 await physics_frame
 for k in [0,2,7,13,16]:
  var p=ID.preset(k)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  g.walker=[{"m":m}]
  downpour(m)
  for axis in [X,-X]:
   for high in [true,false]:splash(m,axis,high)
  m.holding_cup=true
  occupied(m)
  m.holding_cup=false
  m.market_parcel=Node3D.new()
  m.root.add_child(m.market_parcel)
  occupied(m)
  m.market_parcel.hide()
  var shade=g.umbrellas._build(m)
  g.umbrellas._step(m,1.,true,false)
  g.umbrellas._place(g,m,shade,1.)
  var hold=shade.node.to_global(g.umbrellas.WRIST)
  var grip=m.hands[1].global_position
  check(grip.distance_to(hold)<.0001,"initial umbrella hold")
  g.monsoon.hit(m,-X,X,F,4.,5.)
  for j in 88:
   g.monsoon.react(g,DT)
   shower(m,2.51,1.)
   check(m.hands[1].global_position.distance_to(hold)<.0001,"umbrella moved")
   weather.clear_pose()
  m.root.free()
 print("H10 weather checks ",checks," failures ",failures)
 quit(int(not failures.is_empty()))
