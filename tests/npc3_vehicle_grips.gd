extends SceneTree
# Contact tests in metres. Sample the actual hand surfaces in the local
# control frame, then exercise the live driver and motorcycle IK.
const Cab=preload("res://cab_driver.gd")
const Fleet=preload("res://fleet.gd")
const Rider=preload("res://rider.gd")
const Moto=preload("res://moto_controls.gd")
const DT=1./60.
class Trial extends "res://cast.gd":
 var hero
 var mins=565.
 func surface_height(_x,_z):return 0.

var failures=0
var checks=0
var max_wrist=0.
var max_blade=0.
func _initialize():run.call_deferred()
func check(ok,msg):
 checks+=1
 if not ok:
  failures+=1
  if failures<12:printerr("FAIL ",msg)

# Allow a little compression of the pads. A hand simply positioned at
# the wheel pivot cannot pass without fingers on one side and a thumb
# on the other. Test triangle centres as well as vertices.
func surface(label,hand,side,thickness,radius=0.,fixed=4):
 var data=hand.mesh.surface_get_arrays(0)
 var v=data[Mesh.ARRAY_VERTEX]
 var ix=data[Mesh.ARRAY_INDEX]
 var sample=v.duplicate()
 for i in range(0,ix.size(),3):
  sample.append((v[ix[i]]+v[ix[i+1]]+v[ix[i+2]])/3.)
 var low=INF
 var thumb=INF
 var pads=[INF,INF,INF,INF]
 for p in sample:
  var x=p.x*side
  var h=p.y if radius==0. else Vector2(p.x,p.y+radius).length()-radius
  var gap=Vector2(h,p.z).length()-thickness
  low=minf(low,gap)
  if p.z>.64*thickness:
   for k in range(4-fixed,4):
    if absf(x-(k-1.5)*.019)<.0075:pads[k]=minf(pads[k],gap)
  if x<-.032 and h<.0 and p.z<-.002:thumb=minf(thumb,gap)
 print(label," gap ",low," fixed pads ",pads.slice(4-fixed)," opposed thumb ",thumb)
 check(low>-.002,label+" grip intrusion")
 for k in range(4-fixed,4):check(pads[k]<.003,label+" contact "+str(k))
 check(thumb<.003,label+" thumb")

func cab_grips(g,key):
 var art=Fleet.mount(g,key)
 var cab=Cab.new()
 cab.setup(g,key,art)
 for i in 2:
  var grip=cab.grip_mesh[i]
  if cab.bars:surface(key,grip,1.-2.*i,.020,0.,0 if i==0 else 4)
  else:surface(key,grip,1.-2.*i,.011,cab.radius)
 for n in 41:
  cab.tick(DT,{"speed":6.,"steer":.42*sin(n*PI/20.),"braking":n>30,"roll":.01},false)
  for i in 2:
   var grip=cab.grip_mesh[i]
   var wrist=grip.to_global(Vector3(0.,.040 if cab.bars else .031,-.054))
   max_wrist=maxf(max_wrist,wrist.distance_to(cab.m.hands[i].global_position))
   var point=cab.wheel.to_local(grip.global_position)
   if not cab.bars:check(absf(point.length()-cab.radius)<.001,key+" rim anchor")
   else:check(grip.global_position.distance_to(cab.auto_controls.sleeves[i].global_position)<.001,key+" rotating sleeve")
 cab.clear()
 art.free()

func bars(g,kind):
 var art=Fleet.mount(g,kind)
 var fork=art.get_node("Fork")
 var bike={"kind":kind,"art":art,"fork":fork,"gear":1,"state":"ride",
  "running":true,"shift":0.,"plant":0.,"clutch":1.,"side":1.,"speed":6.,"t":1.}
 var controls=Moto.new()
 controls.attach(bike)
 var m=g.hero
 var travel=0.
 var rest=Vector3.ZERO
 for n in 80:
  var turn=.14*sin(n*PI/40.)
  bike.throttle=.92 if n>8 and n<25 else 0.
  bike.brake=n>=38 and n<60
  bike.clutch=0. if n>=18 and n<41 else 1.
  controls.tick(bike,DT)
  fork.basis=Basis(Vector3(0.,1.,-.492).normalized() if controls.big else Vector3.UP,turn)
  Rider.place(g,m,art,kind,1.,6.,turn,0.,DT,1.,0.,0.,controls)
  for i in 2:
   var s=1.-2.*i
   var hand=m.gripping[i]
   if n==0:surface(kind,hand,s,.020 if controls.big else .018,0.,2)
   max_wrist=maxf(max_wrist,m.hands[i].global_position.distance_to(hand.to_global(Rider.BAR_WRIST)))
   check(hand.visible and not m.hands[i].visible,kind+" one grip per wrist")
   var lever=controls.bars[i]
   var start=Vector3(.291*s,1.025,.372) if controls.big else Vector3(.212*s,.980,.455)
   var end=Vector3(.384*s,1.016,.323) if controls.big else Vector3(.313*s,.974,.439)
   var pivot=lever.position+fork.position
   for k in 2:
    var digit=hand.get_child(k)
    if digit.get_child_count()<4:
     check(false,kind+" missing independent lever finger")
     continue
    var pad=digit.get_child(2)
    var palm=hand.to_local(pad.global_position)
    if i==1 and k==0:
     if n==0:rest=palm
     travel=maxf(travel,rest.distance_to(palm))
    if i==1 and controls.roll.y<-.04:continue
    var point=lever.to_local(pad.global_position)+pivot
    var nearest=Geometry3D.get_closest_point_to_segment(point,start,end)
    max_blade=maxf(max_blade,absf(point.distance_to(nearest)-(.015 if controls.big else .014)))
 check(travel>.027,kind+" brake finger flexion")
 art.free()

func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 g.hero=g.person(Vector3.ZERO,g.ivory,g.teal)
 for key in ["taxi","bus","auto"]:cab_grips(g,key)
 for kind in ["bullet","scooter"]:bars(g,kind)
 check(max_wrist<.001,"wrists stay on control sockets")
 check(max_blade<.002,"individual pads follow brake and clutch blades")
 print("H3 vehicle grips ",checks," checks, wrist ",max_wrist,", pad ",max_blade,", failures ",failures)
 g.free()
 quit(int(failures>0))
