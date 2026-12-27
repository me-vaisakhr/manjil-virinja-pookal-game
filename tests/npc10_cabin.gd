extends SceneTree
# Independent contact checks against coachwork.py's vinyl plane and grab.
const ID=preload("res://identity.gd")
const Fleet=preload("res://fleet.gd")
const Step=preload("res://stepin.gd")
const Stairs=preload("res://bus_steps.gd")
class Trial extends "res://cast.gd":
 var inertia
 var mode="ride"
 var mins=600.
 var board={}
 var hero
 func bus_entry(art):return preload("res://coach_door.gd").entry(art)
 func surface_height(_x,_z):return 0.
var checks=0
var failed=0
var g
func _initialize():run.call_deferred()

func check(value,title):
 checks+=1
 if value:return
 failed+=1
 if failed<12:printerr("FAIL ",title)

func contact(hand,art,key,seat):
 var mesh=hand.mesh
 var v=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var poses=mesh.surface_get_blend_shape_arrays(0)
 var spread=poses[0][Mesh.ARRAY_VERTEX]
 var curl=poses[1][Mesh.ARRAY_VERTEX]
 var a=hand.get_blend_shape_value(0)
 var b=hand.get_blend_shape_value(1)
 var xf=art.global_transform.affine_inverse()*hand.global_transform
 var nearest=INF
 for j in v.size():
  var p=xf*(v[j]*(1.-a-b)+spread[j]*a+curl[j]*b)
  if key=="jeep":
   nearest=minf(nearest,Vector2(p.y-.476,p.z-.384).length()-.012)
  else:
   var h=.432 if key=="taxi" else .579
   var center=seat+Vector3(0.,h*.415,(.764 if key=="taxi" else .815)-.245)
   var local=Basis(Vector3.RIGHT,.129)*(p-center)
   if absf(local.y)<h*.5-.057:nearest=minf(nearest,-local.z-.0605)
 print(key," hand to support ",nearest*1000.," mm")
 check(nearest>-.005 and nearest<.005,key+" hand on support")

func ride(key,seat,scale0,who,rate,injured=false):
 var dt=1./rate
 var p=ID.preset(who)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 var sim=preload("res://inertia.gd").new()
 g.inertia=sim
 var art=Fleet.mount(g,key)
 var bus=key in ["bus","privatebus"]
 var axis=Basis(Vector3.UP,1.36)
 art.basis=axis
 var feet=[]
 var rest=[]
 var first=0.
 var max_jump=0.
 var last=[]
 for j in range(-rate,5*rate):
  var t=float(j)*dt
  var peak=5.88 if bus else 8.3
  var decel=3.6 if bus else 4.95
  var v=minf(t,peak/decel)
  var z=(v*peak-.5*decel*v*v if t>0. else peak*t)
  art.position=Vector3(18.,1.,-4.)+axis.z*(0. if injured else z)
  sim.begin_frame()
  if injured and j==0:sim.jolt(art,Vector3.FORWARD,6.6)
  sim.update_vehicle(art,dt)
  if bus:
   Stairs.place(g,m,art,Vector3(2.22,0.,1.),seat,scale0,1.,false,dt)
  else:
   g.pose(m,dt,0.,2)
   m.root.global_transform=art.global_transform*Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*scale0),seat)
   m.body.position=Vector3.UP*.101-m.body.basis*(Vector3.UP*.79)
   Step.seated(g,m,art,seat,scale0,key,1.)
   sim.apply_live(art,m,.81)
   g.rest_lap(m)
  check(art.to_local(m.hips.global_position).distance_to(seat+Vector3.UP*.101*scale0)<.001,key+" hip lock")
  for i in 2:
   var hand=m.hands[i]
   var shoe=art.to_local(m.feet[i].global_position)
   var pt=art.to_local(hand.global_position)
   if j==-rate:
    feet.append(shoe)
    rest.append(pt)
    last.append(pt)
   max_jump=maxf(max_jump,last[i].distance_to(pt))
   last[i]=pt
   check(shoe.distance_to(feet[i])<.001,key+" ankle lock")
   check(absf(hand.global_position.distance_to(m.fore[i].global_position)-.23*scale0)<.001,key+" forearm length")
   if j>0 and first==0. and pt.distance_to(rest[i])>.125:first=t
   if j==rate:
    if bus or key=="taxi" or key=="jeep" and i==0:contact(hand,art,key,seat)
    if injured and i==1:
     var near=m.head.get_node("Portrait").to_local(hand.global_position)
     check(near.distance_to(Vector3(.155,.052,-.205))<.002,key+" protects brow")
   if j==5*rate-1:check(pt.distance_to(rest[i])<.025,key+" hands return to lap")
  if j==rate:check(sim.condition(art).count==int(injured),key+" no phantom injury")
 print(key," max step ",max_jump," at ",rate," Hz, lift at ",first)
 check(first>.06 and first<.45,key+" response timing")
 check(max_jump<4.8/rate,key+" smooth reach")
 sim.begin_frame()
 art.free()
 m.root.free()

func exceptions():
 var art=Fleet.mount(g,"jeep")
 var sim=preload("res://inertia.gd").new()
 var dt=1./60.
 for i in 160:
  var t=i*dt
  art.position.z=10.*t-1.2*t*t
  sim.update_vehicle(art,dt)
 check(sim.sample(art).brake==0.,"ordinary slowdown")
 art.position.z+=40.
 sim.update_vehicle(art,dt)
 check(sim.sample(art).brake==0.,"route reset")
 var p=ID.preset(0)
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
 sim.sample(art).brake=1.
 sim.apply_live(art,m,.53)
 check(not m.has("cabin_brace"),"driver keeps steering")
 sim.apply_live(art,m,.81)
 check(m.has("cabin_brace"),"passenger eligible")
 sim.begin_frame()
 g.pose(m,dt,0.)
 check(not m.has("cabin_brace"),"no pending brace on exit")
 art.free()
 m.root.free()

func run():
 g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 ride("bus",Vector3(.761,1.324,-.309),.896,7,30)
 ride("privatebus",Vector3(-.761,1.324,-1.939),.889,2,60)
 ride("taxi",Vector3(.321,.219,-.552),.761,0,60)
 ride("jeep",Vector3(.331,.282,.052),.836,0,60,true)
 ride("auto",Vector3(.192,.16675,-.63861),.765,6,30)
 exceptions()
 g.free()
 print("H10 passenger checks ",checks," failures ",failed)
 quit(1 if failed else 0)
