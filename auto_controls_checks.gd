extends SceneTree
# Standalone. The same cab serves garage drivers and active passenger rides.
const Fleet=preload("res://fleet.gd")
const Dynamics=preload("res://road_dynamics.gd")
const Cab=preload("res://cab_driver.gd")
const DT=1./60.
class Trial extends "res://cast.gd":
 var hero
 var mode="drive"
 var muted=true
 var board={}
 var test=true
 var failures=0
 func check(ok,text):
  if not ok:
   failures+=1
   printerr("FAIL ",text)
  else:print("PASS ",text)

func _init():call_deferred("run")

func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=14
 g.environment()
 g.grade()
 g.hero=g.person(Vector3.ZERO,g.ivory,g.teal)
 for key in ["auto","pinkauto"]:
  for who in ["","Basheer"]:exercise(g,key,who)
 print("AUTO CONTROLS failures ",g.failures)
 var result=g.failures
 g.free()
 quit(result)

func exercise(g,key,who):
 var art=Fleet.mount(g,key)
 art.transform=Transform3D(Basis.from_euler(Vector3(.05,-.58,.013)),Vector3(-8.,2.,7.))
 var tag=key+(" NPC " if who!="" else " player ")
 var alloy=art.get_node("Body/alloy").mesh
 var matte=art.get_node("Body/matte").mesh
 var c=Cab.new()
 var d=Dynamics.new()
 d.setup(key)
 d.automatic=false
 c.setup(g,key,art,who)
 var rig=c.auto_controls
 var contact=0.
 var flex=0.
 var lever=0.
 var throttle=0.
 var selector=0.
 var pedal=0.
 var toe=0.
 var tip_gap=0.
 var heel_clearance=1.
 var rest=c.clocks.pads[1].global_position
 var extended=rig.fingers[3][3].position
 for i in 245:
  var slow=i>174 and i<226
  if who=="":
   if i==120:d.change(2)
   d.update(DT,1. if i<174 else 0.,.33*sin(i*.05),slow,0.,0.,1.)
   c.tick(DT,d,true)
  else:c.traffic(DT,minf(i*.063,8.) if i<174 else maxf(0.,8.-(i-174)*.20),.29*sin(i*.07),slow,false)
  lever=maxf(lever,rig.clutch.rotation.y+.295)
  throttle=maxf(throttle,absf(rig.throttle))
  selector=maxf(selector,absf(rig.selector-.255))
  pedal=maxf(pedal,rest.distance_to(c.clocks.pads[1].global_position))
  toe=maxf(toe,rest.distance_to(c.m.feet[1].to_global(Vector3(0.,-.057,-.122))))
  flex=maxf(flex,extended.distance_to(rig.fingers[3][3].position))
  for j in 2:
   var palm=c.grip_mesh[j].global_transform
   var grip=rig.sleeves[j].global_transform
   contact=maxf(contact,palm.origin.distance_to(grip.origin))
   contact=maxf(contact,palm.basis.y.distance_to(grip.basis.y))
  # Sample the sandal ellipse in the footwell at every pedal angle.
  for j in 32:
   var angle=j*PI/16.
   var sole=Vector3(0.,-.035+.026*sin(angle),-.051+.136*cos(angle))
   var floor_gap=art.to_local(c.m.feet[1].to_global(sole)).y-c.clocks.foot_floor
   heel_clearance=minf(heel_clearance,floor_gap)
  for chain in rig.fingers:
   var pad=chain[2].global_position
   var edge=Geometry3D.get_closest_point_to_segment(pad,rig.clutch.global_position,rig.clutch.to_global(Vector3.RIGHT*.133))
   tip_gap=maxf(tip_gap,absf(.014-pad.distance_to(edge)))
 print(tag, " shift ",selector," gas ",throttle," blade ",lever," pad ",pedal," toe ",toe," tip error ",tip_gap)
 g.check(throttle>.28 and selector>.24 and lever>.40 and flex>.028,tag+"throttle, indexed twist shift, clutch and fingers")
 g.check(tip_gap<.001 and contact<.001,tag+"hands rotate with sleeves and fingers follow the live blade")
 g.check(pedal>.042 and toe>.042 and c.foot_gap<.001 and heel_clearance>0.,tag+"right foot follows the brake pad")
 c.clear()
 g.check(art.get_node("Body/alloy").mesh==alloy and art.get_node("Body/matte").mesh==matte and not art.has_node("Handlebar"),tag+"restores parked control geometry")
 art.free()
