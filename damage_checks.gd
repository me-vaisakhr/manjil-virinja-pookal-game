extends SceneTree
# godot --headless --fixed-fps 60 --script res://damage_checks.gd
# Minimal test road. Exercise real art, tyre contacts, drivetrain and U service.
class Trial:
 extends "res://transport.gd"
 var loan=preload("res://loan.gd").new()
 var riding=preload("res://riding.gd").new()
 var damage=preload("res://damage.gd").new()
 var service_model="bus"
 var mode="foot"
 var muted=true
 var speed=0.
 var yaw=0.
 var gaze_return=0.
 var bus_speed=0.
 var cam=Camera3D.new()
 var actor=Node3D.new()
 var left=0.
 var note=""
 var saves=0
 var offroad=0.
 func message(msg,_duration=2.):note=msg
 func save_game():saves+=1
 func road_distance(_x,_z):return offroad
 func surface_height(_x,_z):return 0.
 func tyre_height(_x:float,_z:float)->float:return 0.
 func river_depth(_x:float,_z:float)->float:return 0.

const Road=preload("res://road_dynamics.gd")
const Fleet=preload("res://fleet.gd")
const Contact=preload("res://wheel_contact.gd")
const DT=1./60.
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  push_error(label)

func _initialize():
 call_deferred("run")

func stage():
 var g=Trial.new()
 root.add_child(g)
 g.walls=StaticBody3D.new()
 g.bus=Node3D.new()
 g.bicycle=Node3D.new()
 g.yard_dog=Node3D.new()
 for node in [g.walls,g.bus,g.bicycle,g.yard_dog,g.actor,g.cam]:g.add_child(node)
 g.bus.hide()
 g.bicycle.hide()
 g.yard_dog.position=Vector3(-110.,0.,-123.)
 var wall=CollisionShape3D.new()
 wall.position=Vector3(0.,1.1,6.)
 wall.shape=BoxShape3D.new()
 wall.shape.size=Vector3(45.,2.2,.2)
 g.walls.add_child(wall)
 var ground=CollisionShape3D.new()
 ground.position=Vector3(0.,-.5,0.)
 ground.shape=BoxShape3D.new()
 ground.shape.size=Vector3(100.,1.,100.)
 g.walls.add_child(ground)
 g.create_motor()
 g.riding.setup(g)
 g.loan.g=g
 g.damage.setup(g)
 return g

func road_test(g,key):
 var d=g.damage
 var l=g.loan
 g.mode="drive"
 l.key=key
 l.slot=key
 l.active=true
 l.body=Node3D.new()
 l.blocker=Node3D.new()
 g.add_child(l.body)
 g.add_child(l.blocker)
 l.art=Fleet.mount(l.body,key)
 if key in ["bus","privatebus"]:l.art.position.z=.815
 l.dyn=Road.new()
 l.dyn.setup(key)
 l.dyn.speed=12.
 l.contact=Contact.new()
 l.contact.setup(g,key,l.body,l.art)
 l.driver={"seat":Vector3.ZERO}
 l.front=Node3D.new()
 l.rear=Node3D.new()
 l.art.add_child(l.front)
 l.art.add_child(l.rear)
 var overlay=l.art.get_node("Body/paint")
 for i in 40:
  l.step(DT,Vector2.DOWN,false)
  d.tick(g,DT)
  if l.contact.blocked!="":break
 check(l.contact.blocked=="Building",key+" contacts building")
 check(overlay.material_overlay!=null,key+" has scuffs")
 check(d.loss(key)>.15 and d.loss(key)<1.,key+" moderate damage")
 check(d.effects.batch.visible_instance_count>0,key+" sparks")
 check(not d.hit(g,key,key,l.art,13.,0.,"Building"),key+" avoids repeat collision")
 var clean=Road.new()
 var worn=Road.new()
 for v in [clean,worn]:v.setup(key)
 worn.condition_loss=d.loss(key)
 for i in 360:
  for v in [clean,worn]:v.update(DT,1.,0.,false,0.,0.,1.)
 check(worn.speed<clean.speed-.1,key+" slower when damaged")
 var state=d.snapshot()
 d.restore({})
 check(overlay.material_overlay==null and d.loss(key)==0.,key+" reset removes paint")
 d.restore(state)
 d.tick(g,DT)
 check(overlay.material_overlay!=null and d.loss(key)==worn.condition_loss,key+" save restores paint and loss")
 l.control(KEY_U)
 check(d.loss(key)>0.,key+" running engine blocks repair")
 l.control(KEY_I)
 l.control(KEY_U)
 check(overlay.material_overlay==null and d.loss(key)==0.,key+" U repairs damage")
 l.contact.clear()
 l.body.free()
 l.blocker.free()
 l.art=null
 l.body=null
 l.slot=""
 l.active=false

func test_bike(g,m):
 var d=g.damage
 g.mode="moto"
 g.riding.active=m
 m.state="ride"
 m.art.position=Vector3(-17.,0.,4.6)
 m.yaw=0.
 m.running=true
 m.speed=15.
 for i in 18:
  g.riding.integrate(g,m,DT,Vector2.DOWN,false)
  d.tick(g,DT)
  if m.speed==0.:break
 check(d.loss(m.kind)>.33 and m.speed==0.,m.kind+" impact")
 m.running=false
 g.riding.control(g,KEY_U)
 check(d.loss(m.kind)==0.,m.kind+" service")
 m.art.position=Vector3(-130.,0.,0.)
 g.riding.active=null

func test_jeep(g):
 var d=g.damage
 g.mode="jeep"
 g.jeep.position=Vector3(6.,.55,-5.)
 g.jeep.rotation=Vector3.ZERO
 for i in 60:await physics_frame
 check(g.jeep.get_contact_count()==0,"Jeep rests on tyres")
 g.jeep.linear_velocity=Vector3(0.,0.,22.)
 for i in 60:
  g.motor_tick(DT,Vector2.DOWN,false,false)
  d.tick(g,DT)
  await physics_frame
  if d.loss("jeep")>0.:break
 check(d.loss("jeep")==1.,"Jeep wall collision")
 check(d.effects.light.visible,"Engine fire casts light")
 check(g.jeep.engine_force==0. and not g.motor.running,"Engine disabled")
 g.weather_amount=1.
 for i in 120:d.tick(g,DT)
 check(not d.effects.light.visible,"Rain extinguishes flames")
 g.weather_amount=0.
 check(d.repair(g,"jeep") and d.loss("jeep")==0.,"Jeep service")
 g.mode="foot"

func test_effects(g):
 var d=g.damage
 var fx=d.effects
 for heavy in [false,true]:
  var wave=d._impact_sound(heavy)
  check(wave.data.size()>14000 and wave.get_length()>.3,"Impact sound generated")

 d.restore({"jeep":{"wear":"invalid"},"fake":{"wear":2.}})
 check(d.records.is_empty(),"Ignores invalid save fields")
 for why in d.Soft:check(not d.hit(g,"jeep","jeep",g.jeep_art,20.,0.,why),"No damage for "+why)
 check(not d.hit(g,"jeep","jeep",g.jeep_art,1.5,0.,"Wall"),"Parking contact")
 for i in 120:fx.tyre(g,Transform3D.IDENTITY,15.,-1.,1.26,DT)
 check(fx.live.is_empty(),"No dust on tarmac")
 g.offroad=5.
 g.weather_amount=.8
 for i in 120:fx.tyre(g,Transform3D.IDENTITY,15.,-1.,1.26,DT)
 check(fx.live.is_empty(),"No dust in downpour")
 g.weather_amount=0.
 for i in 120:
  fx.tyre(g,Transform3D.IDENTITY,15.,-1.,1.26,DT)
  d.tick(g,DT)
 check(fx.cloud.visible and fx.batch.visible_instance_count>0,"Dry earth throws dust")
 for i in 300:d.tick(g,DT)
 check(not fx.cloud.visible and fx.live.is_empty(),"Effects settle without orphan particles")
 g.offroad=0.
 d.cooldown=0.
 check(d.hit(g,"taxi_2","taxi",null,-7.,.04,"Wall"),"Reverse contact")
 check(d.loss("taxi")==0. and d.records["taxi_2"].rear,"Individual taxi slots")
 d.restore({})

func run():
 var g=stage()
 await physics_frame
 for key in Road.AXLES:road_test(g,key)
 for m in g.riding.machines:test_bike(g,m)
 await test_jeep(g)
 test_effects(g)
 print("Vehicle damage checks ",checks,", failures ",failures)
 g.free()
 quit(1 if failures else 0)
