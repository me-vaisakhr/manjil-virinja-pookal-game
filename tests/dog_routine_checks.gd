extends SceneTree
# godot --headless --fixed-fps 60 --script res://tests/dog_routine_checks.gd
# Optional -- --village uses the actual tea shop bench, palm, pole and stalls.
class Trial extends "res://living.gd":
 var mins=900.
 var raining=false
 var weather_amount=0.
 var day=1
 var flags={}
 var fish=0
 var fauna={"herd":[]}
 var board={}
 var rain_cover=preload("res://rain_cover.gd").new()
 func surface_height(_x,_z):return 0.

const DT=1./60.
var g
var dog
var daily
var errors=0
var count=0
var player=Vector3(15,0,10)
var jumped=false

func _initialize():run.call_deferred()

func check(ok,title):
 if not ok:
  printerr("FAIL ",title,", state ",dog.state,", reason ",daily.reason,", position ",g.yard_dog.position)
  errors+=1
 else:count+=1

func place(p):
 g.yard_dog.position=p
 g.canine.position=p
 g.canine.velocity=Vector3.ZERO
 g.nervous=0.
 daily.at_home=false

func advance(seconds):
 for i in roundi(seconds/DT):
  var p=g.yard_dog.position
  dog.tick(g,DT,player,true,false,false)
  var jump=p-g.yard_dog.position
  if Vector2(jump.x,jump.z).length()>.09:jumped=true

func run():
 var village="--village" in OS.get_cmdline_user_args()
 if village:
  g=load("res://village.tscn").instantiate()
  root.add_child(g)
  current_scene=g
  if not g.ready_to_play:await g.village_loaded
  g.test=true
  g.set_physics_process(false)
 else:
  g=Trial.new()
  root.add_child(g)
  var floor_body=StaticBody3D.new()
  var collision=CollisionShape3D.new()
  collision.shape=BoxShape3D.new()
  collision.shape.size=Vector3(65.,.2,65.)
  collision.position.y=-.10
  floor_body.add_child(collision)
  g.add_child(floor_body)
  g.village_dog.make(g)
 dog=g.village_dog
 daily=dog.daily
 await physics_frame
 await physics_frame
 g.mins=900.
 g.raining=true
 place(Vector3(-5.7,0.,-3.63))
 advance(3.5)
 check(daily.at_home and dog.state=="lie" and dog.rig.down>.95,"takes shelter")
 g.rain_cover.count=0
 daily.roof(g.rain_cover)
 check(g.rain_cover.covered_below(g.yard_dog.position),"mat covered")
 check(not g.rain_cover.covered_below(g.dog_home),"rain falls in open yard")
 g.raining=false
 g.weather_amount=0.
 g.mins=1320.
 advance(2.)
 check(dog.rig.sleep>.96 and dog.state=="sleep","sleeps under eaves")
 place(g.dog_home)
 advance(12.)
 check(daily.at_home and dog.state=="sleep","route from yard")
 g.mins=400.
 g.day+=1
 advance(8.)
 check(g.flags.has("yard_dog_last_meal") and daily.hunger<.1 and not daily.rice.visible,"eats at dawn")
 if not village:
  place(g.dog_home)
  var pup=Node3D.new()
  g.add_child(pup)
  pup.position=g.dog_home+Vector3.BACK*2.1
  g.fauna.herd.append({"root":pup,"pup":true,"alarm":0.,"nap":0.})
  advance(1.4)
  check(daily.reason=="puppy" and dog.state=="greet","greets Kuttu")
  advance(2.)
  check(daily.reason=="puppy" and dog.state=="sit","settles with Kuttu")
  g.mins=920.
  g.fish=1
  player=g.yard_dog.position+Vector3.BACK*3.1
  advance(.45)
  check(daily.reason=="ask" and g.fish==1,"asks without taking a fish")
  daily.fed(g)
  check(daily.hunger==0. and g.fish==1,"fed, inventory only via player interaction")
  player=Vector3(15,0,10)
  daily.fatigue=.98
  advance(11.)
  check(daily.at_home and dog.state=="sleep","fatigue sends dog home")
  g.nervous=1.5
  g.dog_target=g.yard_dog.position+Vector3.RIGHT*4.
  advance(.25)
  check(dog.state=="run","traffic takes priority")
 check(not jumped,"no horizontal teleports")
 dog.voice.stop()
 print("Dog routine checks ",count," passed, ",errors," failed")
 quit(int(errors>0))
