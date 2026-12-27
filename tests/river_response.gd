# Exercise both boats, drifting foam and the spray budget on the same river.
# godot --headless --script tests/river_response.gd
extends SceneTree
const DT=1./30.
const ORIGIN=Vector3(28.75,-.225,22.)
const Response=preload("res://river_disturbance.gd")
var failures=0

class Reach extends Node3D:
 var water_mat:=ShaderMaterial.new()
 var actor:=Node3D.new()
 var canoe:=Node3D.new()
 var cam:=Node3D.new()
 var shuttle={"boat":Node3D.new(),"phase":"cross","power":0.}
 var atmosphere={"sun_axis":Vector3.UP}
 var swimming={"wet":false}
 var weather_amount=0.
 var water_clock=0.
 var mode="boat"
 var board={}
 var speed=3.
 func current_at(_p):return Vector3.BACK*.43
 func wave_height(_point,_clock):return -.225
 func _init():
  water_mat.shader=preload("res://river_surface.gdshader")
  for n in [actor,canoe,cam,shuttle.boat]:
   add_child(n)
   n.position=ORIGIN
  shuttle.boat.position.x+=4.

func check(ok:bool,label:String):
 if ok:print("PASS ",label)
 else:
  failures+=1
  push_error(label)

func _initialize():
 run.call_deferred()

func run():
 for detail in [0,1,2]:
  var g=Reach.new()
  root.add_child(g)
  g.water_mat.set_shader_parameter("water_detail",detail)
  var d=Response.new()
  for i in 65:
   g.water_clock+=DT
   g.canoe.position.z-=.09
   g.shuttle.boat.position.z-=.06
   d.tick(g,DT)
  check(d.player.count>5 and d.ferry.count>5 and d.ferry.points[0].x-d.player.points[0].x>3.9,"Two separate wake paths")
  var front=d.player.points[0]
  g.speed=0.
  g.shuttle.phase="wait"
  for i in 15:d.tick(g,DT)
  check(d.player.count>1 and is_equal_approx(d.player.points[0].z,.5) and absf(d.player.points[0].y-front.y-.215)<.0001,"Wake detaches and drifts after braking")
  g.speed=-1.
  d.tick(g,DT)
  check(d.player.count==1 and d.player.points[0].y>g.canoe.position.z and d.ferry.count>1,"Reversing cuts only the player trail")
  g.canoe.position.x+=4.
  d.tick(g,DT)
  check(d.player.count==0 and g.water_mat.get_shader_parameter("trail_a_count")==0,"Repositioning never draws a connecting stripe")
  g.speed=0.
  d.plunge(g,ORIGIN,Vector3.DOWN*3.)
  d.plunge(g,ORIGIN,Vector3.DOWN*10.)
  check(d.patches[0].w<d.patches[1].w,"Faster entry displaces more water")
  for i in 50:d.disturb(g,ORIGIN,Vector3.ZERO,.11)
  check(d.patches.size()==12 and d.patches[1].w>.95,"Small impacts respect foam budget and preserve hard landing")
  check(d.spray.count==[3,6,10][detail] and d.spray.impulses[1].z>.95,"Spray priority and preset budget")
  if detail==2:
   var original=d.spray.batch.mesh
   g.water_mat.set_shader_parameter("water_detail",0)
   d.tick(g,DT)
   check(d.spray.batch.visible_instance_count==3 and d.spray.batch.mesh!=original and d.spray.impulses[1].z>.95,"Lowering quality preserves the main splash and reduces geometry")
   g.water_mat.set_shader_parameter("water_detail",2)
   d.tick(g,DT)
   check(d.spray.batch.mesh==original and d.spray.count==3,"Raising quality reuses geometry without replaying expired spray")
  for i in 130:
   g.water_clock+=DT
   d.tick(g,DT)
  check(d.ferry.count==0 and d.spray.batch.visible_instance_count==0 and d.patches.is_empty() and d.height_at(ORIGIN)==0.,"Quiet reach returns to rest")
  d.disturb(g,ORIGIN,Vector3.FORWARD,.25)
  d.tick(g,DT)
  d.reset(g)
  check(d.spray.count==0 and d.height_at(ORIGIN)==0. and g.water_mat.get_shader_parameter("froth_count")==0,"Reset clears surface and spray together")
  g.free()
 quit(1 if failures else 0)
