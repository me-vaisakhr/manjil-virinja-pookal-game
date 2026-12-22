extends SceneTree
const Safety=preload("res://market_safety.gd")
class Village extends Node3D:
 var day=5
 var mins=535.
 var cash=10
 var actor=Node3D.new()
 var jeep=StaticBody3D.new()
 var loan={}
 var riding={}
 var board={}
 var speed=7.
 var mode="jeep"
 var warnings=[]
 var saves=0
 var social=preload("res://village_memory.gd").new()
 func message(line,_time):warnings.append(line)
 func save_game():saves+=1

var g=Village.new()
var safety=Safety.new()
var officer={"root":Node3D.new()}
var porter={"root":Node3D.new()}
var cart=Node3D.new()
var errors=0
func check(ok,reason):
 if not ok:
  errors+=1
  printerr("FAIL ",reason)

func tick(dt=.05):
 g.jeep.position=g.actor.position
 return safety.tick(g,dt,officer,porter,cart)

func _initialize():run.call_deferred()
func run():
 root.add_child(g)
 for n in [g.actor,g.jeep,officer.root,porter.root,cart]:g.add_child(n)
 g.loan={"active":true,"body":g.jeep,"art":g.jeep,"blocker":g.jeep,"contact":{"half_size":Vector2(.96,2.17),"offset":0.}}
 g.riding={"active":{"state":"ride","kind":"bullet","art":g.jeep,"blocker":g.jeep}}
 g.actor.position=Vector3(-52.,0.,0.)
 officer.root.position=Vector3(-55.,0.,5.97)
 porter.root.position=Vector3(-52.,0.,3.1)
 cart.position=Vector3(-45.,0.,-2.)
 for mode in ["foot","ride","bus","bike","boat"]:
  g.mode=mode
  check(not tick(),"innocent "+mode)
 g.mode="jeep"
 g.actor.position.z=-11.
 porter.root.position.z=-8.
 check(not tick(),"highway")
 g.actor.position.z=0.
 porter.root.position.z=3.1
 g.speed=2.4
 check(not tick(),"walking pace")
 g.speed=-7.
 check(not tick(),"driving away")
 g.speed=7.
 porter.root.position.x=-54.4
 check(not tick(),"safe pass")
 porter.root.position.x=-52.
 officer.root.hide()
 check(not tick(),"no witness")
 officer.root.show()
 officer.root.rotation.y=PI
 check(not tick(),"behind officer")
 officer.root.rotation.y=0.
 officer.root.position.x=-63.
 check(not tick(),"distant officer")
 officer.root.position.x=-55.
 var wall=StaticBody3D.new()
 var shape=CollisionShape3D.new()
 shape.shape=BoxShape3D.new()
 shape.shape.size=Vector3(2.,3.,.3)
 wall.add_child(shape)
 g.add_child(wall)
 wall.position=Vector3(-53.5,1.,3.)
 await physics_frame
 check(not tick(),"behind wall")
 wall.queue_free()
 await physics_frame
 check(tick() and g.cash==10 and g.warnings.size()==1 and g.saves==0,"first warning")
 check(g.social.recalled(Safety.POLICE,"disrupted",g.day),"memory")
 safety.restore(JSON.parse_string(JSON.stringify(safety.snapshot())))
 g.speed=0.
 tick()
 g.speed=7.
 g.mins=537.
 check(not tick() and g.cash==10,"cooldown")
 g.mins=541.
 check(not tick() and g.cash==10,"one sustained incident")
 g.speed=0.
 tick()
 g.speed=7.
 g.mode="drive"
 check(tick() and g.cash==8 and g.saves==1,"second incident")
 safety.restore(JSON.parse_string(JSON.stringify(safety.snapshot())))
 g.mins+=20.
 check(not tick() and g.cash==8 and g.saves==1,"one ticket per day")
 g.day+=1
 g.mode="moto"
 cart.position=Vector3(-52.,0.,4.6)
 porter.root.hide()
 check(tick() and g.cash==8,"next day resets and moving toward team")
 g.cash=1
 g.speed=0.
 tick(3.)
 g.speed=7.
 g.mins+=5.
 check(tick() and g.cash==0 and g.saves==2,"no debt")
 g.day+=1
 cart.hide()
 check(not tick(),"hidden team")
 g.riding.active.state="mount"
 cart.show()
 check(not tick(),"not riding")
 g.riding.active.state="ride"
 check(tick(),"new warning")
 g.speed=0.
 check(not tick(3.),"warning hand relaxes")
 g.speed=7.
 g.mins+=5.
 check(tick() and g.cash==0 and g.warnings.back().contains("waived"),"no cash")
 print("Market near misses: ",errors," errors")
 quit(int(errors>0))
