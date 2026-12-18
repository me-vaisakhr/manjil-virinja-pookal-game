extends SceneTree
# Standalone motion and framing checks on the actual coachwork.
# godot --headless --path . --script res://driver_controls_checks.gd
class Trial extends "res://cast.gd":
 var hero
 var mode="foot"
 var muted=true
 var board={}
 var inertia=preload("res://inertia.gd").new()
 var test=true
 var failures=0
 var car_velocity=0.
 var car_steer=0.
 var loan=preload("res://loan.gd").new()
 var JEEP_SEAT=Vector3(-.331,.282,.052)
 var motor=preload("res://powertrain.gd").new()
 var cam=Camera3D.new()
 var jeep_art
 var travel_view=false
 var ride=null
 var atmosphere={"night":0.}
 func message(_text,_hold):pass
 func check(ok,text):
  if not ok:
   failures+=1
   printerr("FAIL ",text)
func _init():call_deferred("go")
func go():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=13
 g.environment()
 g.grade()
 g.hero=g.person(Vector3.ZERO,g.ivory,g.teal)

 g.loan.g=g
 g.add_child(g.cam)
 g.cam.fov=61.
 var Cab=preload("res://cab_driver.gd")
 var Fleet=preload("res://fleet.gd")
 for k in ["jeep"]+Cab.SCALE.keys():
  g.mode="jeep" if k=="jeep" else "drive"
  var art=Fleet.mount(g,k)
  var d=Cab.new()
  if k=="jeep":
   g.jeep_art=art
   d.jeep(g)
   g.loan.jeep_cab=d
   g.hero.root.transform=Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*.844),g.JEEP_SEAT)
   g.pose(g.hero,.016,0.,2)
  else:
   d.setup(g,k,art,"Chacko")
   g.loan.driver=d
  var peak=0.
  var pedal_motion=Vector3.ZERO
  var angle=0.
  var lost=0
  var gap=0.
  for f in 303:
   var v=sin(f*.016)*10.
   d.traffic(.016,maxf(v,0.),sin(f*.047)*.58, f>=120,false)
   for i in 2:
    peak=maxf(peak,absf(d.m.fore[i].global_basis.y.length()/d.size0-1.))
   for j in [1,2]:
     g.loan.detail=j
     g.loan.view_mode=g.mode
     g.loan.controls_camera()
     if d.bars and j==1 and d.m.head.is_visible_in_tree():lost+=1
     var targets=[d.grip_mesh[0],d.grip_mesh[1]] if j==1 else d.clocks.pads
     for target in targets:
      if target and not g.cam.is_position_in_frustum(target.global_position):lost+=1
     if j==1 and d.clocks.lever and not g.cam.is_position_in_frustum(d.clocks.knob()):lost+=1
   pedal_motion=pedal_motion.max(d.clocks.effort)
   angle=maxf(angle,absf(d.wheel_angle))
   if d.clocks.lever and d.clocks.grip==1.:gap=maxf(gap,d.grip_mesh[0].global_position.distance_to(d.clocks.knob()))
  print(k," foot ",snappedf(d.foot_gap,.00001)," arm ",snappedf(peak,.001)," angle ",snappedf(angle,.001)," shifts ",d.shift_count," knob ",gap," lost ",lost)
  g.check(lost==0,k+" controls remain in frame")
  g.check(gap<.001 and peak<.06 and d.foot_gap<.001,k+" continuous contact")
  g.check((d.bars or angle>PI) and d.shift_count>=4,k+" steering travel, shifts and return")
  g.check(pedal_motion.x>.95 and pedal_motion.y>.95 and pedal_motion.z>.5,k+" clutch and brake travel, throttle response")
  g.loan.detail=0
  g.loan.controls_camera()
  g.check(g.cam.fov==61.,k+" camera restored")
  d.clear()
  g.loan.jeep_cab=null
  g.loan.driver=null
  art.free()
 var failures=g.failures
 print("DRIVER CONTROLS failures ",failures)
 g.free()
 quit(failures)
