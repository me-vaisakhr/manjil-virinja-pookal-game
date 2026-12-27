extends SceneTree
const Cast=preload("res://family_cast.gd")
const Identity=preload("res://identity.gd")
const Step=1./60.
class Village extends "res://cast.gd":
 var pos=Vector3(.04,0.,-1.57)
 var social=preload("res://village_memory.gd").new()
 var hero={"profile":{"age":68}}
 func surface_height(_x,_z):return 0.

var g
var timer=6.
var cast=Cast.new()
var failures=0
var total=0
var worst=0.
var wrist_step=0.

func _initialize():run.call_deferred()
func check(ok,msg):
 if ok:return
 if failures<12:printerr("FAIL ",msg)
 failures+=1
func tick(a):
 timer+=Step
 var m=a.m
 g.pose(m,Step,0.)
 m.head.rotation=Vector3.ZERO
 cast.animate(g,{},a,timer,Step)
 var before=[m.feet[0].global_transform,m.feet[1].global_transform]
 var grip=m.hands[1].global_transform
 cast.react(g,a,timer,Step)
 for i in 2:check(before[i].is_equal_approx(m.feet[i].global_transform),"foot moved during greeting")
 if a.walking or a.task=="Playing":check(grip.is_equal_approx(m.hands[1].global_transform),"task hand moved")
 a.greet=maxf(0.,a.greet-Step)
 total+=1
 return m.body.to_local(m.hands[1].global_position)

func sample(id):
 var p=Identity.preset(id)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var a={"m":m,"mood":"warm","seed":417,"walking":false,"task":"Waiting for the bus","tool":null,"tool_kind":"","greet":3.4,"id":"home/family/%d"%id}
 m.pedestrian=true
 var prev=Vector3.ZERO
 var prior=Vector3.ZERO
 var presses=0
 var joined=false
 var tip_step=0.
 for n in 300:
  if n in [47,185]:a.greet=3.4
  var wrist=tick(a)
  var tip=m.body.to_local(m.hands[1].to_global(Vector3.DOWN*.148))
  if n>0:
   tip_step=maxf(tip_step,tip.distance_to(prior))
   wrist_step=maxf(wrist_step,wrist.distance_to(prev))
  prior=tip
  prev=wrist
  var near=wrist.distance_to(m.body.to_local(m.hands[0].global_position))<.082
  if near and not joined:presses+=1
  joined=near
  if n==42:
   check(near and tip.y>wrist.y+.116,"namaskaram wrist and fingers")
   check(m.head.rotation.x<-.08,"a small bow")
   var hand=m.hands[1]
   var pts=hand.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   var open=hand.mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
   var pose=m.body.global_transform.affine_inverse()*hand.global_transform
   var inner=1.
   var outer=1.
   for i in pts.size():
    var x=(pose*pts[i].lerp(open[i],hand.get_blend_shape_value(0))).x
    if i<240:inner=minf(inner,x)
    else:outer=minf(outer,x)
   check(absf(inner)<.002,"palms do not meet")
   check(outer>-.0015,"finger overlap")
   check(tip.y<1.5,"fingertips reached the face")
  if n>145:check(not near,"arrival repeated")
 check(presses==1,"repeated greeting")
 worst=maxf(worst,tip_step)
 m.root.free()

func exchange():
 var p=Identity.preset(7)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var a={"m":m,"mood":"warm","seed":417,"walking":false,"task":"Waiting for the bus","tool":null,"tool_kind":"","greet":3.4,"id":"home/guest/1"}
 m.pedestrian=true
 # Trust, role and age must come from the resident and visitor, not
 # from a reused mesh or an unrelated speech line.
 g.social.remember(a.id,"helped",1,812.)
 for n in 70:tick(a)
 check(m.family_reaction.arrival=="welcome","trusted guest given a first meeting")
 var palm=m.body.global_basis.inverse()*m.hands[0].global_basis
 check(palm.x.y>.91,"invitation palm not open")
 a.greet=0.
 a.mood="neutral"
 for n in 125:tick(a)
 a.exchange={"point":Vector3(0.,1.5,-1.6),"elder":true,"close":true,"second":true,"mood":"warm","speaking":false,"seconds":6.45}
 var last=Vector3.ZERO
 var dip=0.
 var step=0.
 for n in 380:
  a.exchange.seconds=6.45-n*Step
  a.exchange.speaking=n*Step>3.43 and n*Step<6.23
  tick(a)
  var hand=m.body.to_local(m.hands[0].global_position)
  if n>0:step=maxf(step,hand.distance_to(last))
  if n in range(24,90):dip=minf(dip,m.head.rotation.x)
  if n==65:
   check(m.nuance.mouth<.01,"listener speaking")
   check(hand.y<1.22,"listener repeated wave")
  if n==261:
   check(hand.z<-.32,"no explanation when taking turn")
   check(m.nuance.speaking,"second turn not speaking")
  last=hand
 check(step<.116,"turn transition jerk")
 check(dip<-.09,"listener missed the nod")
 a.erase("exchange")
 a.task="Playing"
 a.greet=3.4
 a.mood="warm"
 for n in 65:tick(a)
 a.walking=true
 for n in 65:tick(a)
 m.root.free()

func run():
 g=Village.new()
 root.add_child(g)
 for i in [7,2,0,5,13,14]:sample(i)
 exchange()
 check(wrist_step<.08 and worst<.105,"hand discontinuity")
 print("H8 family ",total," poses, max wrist/hand step ",wrist_step," / ",worst,", ",failures," failures")
 g.free()
 quit(int(failures>0))
