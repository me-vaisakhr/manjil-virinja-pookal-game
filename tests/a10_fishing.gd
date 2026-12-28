extends SceneTree
# Exercise a normal feeding pass from the open nursery through departure.
class Water:
 var rings=[]
 func paddy(_g,p):return p.z<10.41
 func ring(_g,p,_field):rings.append(p)

class Field extends Node3D:
 var day=1
 var mins=850.
 var weather_amount=0.
 var farm_level=.03
 var floodbeds=[1]
 var monsoon=Water.new()
 func surface_height(_x,_z):return 0.

var failures=0
var birds=preload("res://village_birds.gd").new()
var g=Field.new()

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 root.add_child(g)
 birds.setup(g)
 var egret=birds.flock[8]
 var other=birds.flock[9]
 check(egret.torso.mesh==other.torso.mesh and egret.torso!=other.torso,"Shared egret geometry with independent transforms")
 for i in 2:
  var wing=egret.wings[i]
  wing.set_blend_shape_value(0,.75)
  check(wing.mesh==other.wings[i].mesh and other.wings[i].get_blend_shape_value(0)==0.,"Independent wrist pose on a shared wing")
  wing.set_blend_shape_value(0,0.)
 for b in birds.flock:b.body.hide()
 birds.flock=[egret]
 var head=egret.neck.get_child(0)
 var fish=head.get_child(0)
 var transitions=[0]
 fish.visibility_changed.connect(func():transitions[0]+=1)
 var near=Vector3(8.,0.,13.75)
 var dt=1./24.
 for i in 48:birds.tick(g,dt,near,i*dt)
 check(fish.visible and g.monsoon.rings.size()==1,"The first wild egret fishes clear of the bund")
 for depth in [.013,.03,.096]:
  egret.body.position=Vector3(8.8,egret.feet-.003,9.85)
  egret.body.rotation=Vector3.ZERO
  egret.wait=20.
  egret.phase=0.
  egret.erase("hunger")
  egret.erase("hunt")
  g.farm_level=depth
  g.monsoon.rings.clear()
  transitions[0]=0
  var caught=0
  var first=INF
  var max_height=0.
  var angle=0.
  for i in 96:
   birds.tick(g,dt,near,i*dt)
   if fish.visible:
    if caught==0:first=fish.global_position.y
    caught+=1
    max_height=maxf(max_height,fish.global_position.y)
    angle=maxf(angle,head.global_rotation.x)
  print("Depth ",depth," first grip ",first," peak ",max_height," held ",caught)
  if depth<.022:
   check(caught==0 and g.monsoon.rings.is_empty(),"No fish or splash on a drained plot")
   continue
  check(caught>=48 and max_height>.68 and angle>.7,"Bird lifts and swallows the catch")
  check(transitions[0]==2,"Show the catch once and hide it only after swallowing")
  check(g.monsoon.rings.size()==1 and absf(first-depth)<.022,"A single strike at water level")
  check(not fish.visible and head.get_blend_shape_value(0)<.01,"Empty, closed bill after feeding")
 egret.erase("hunger")
 egret.erase("hunt")
 for i in 46:birds.tick(g,dt,near,i*dt)
 check(fish.visible,"Second catch in the bill")
 birds.tick(g,dt,egret.body.position,2.)
 check(egret.flight>0. and not fish.visible,"An approaching player interrupts feeding")
 quit(1 if failures else 0)
