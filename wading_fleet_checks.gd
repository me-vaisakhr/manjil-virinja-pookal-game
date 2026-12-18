extends SceneTree

# Headless regression through a real cut of both banks near Kadavu. Run
# godot --headless --fixed-fps 60 --script res://wading_fleet_checks.gd
# First ease into the shallows, brake and back out. Then keep driving until
# the engine takes water and verify the recovery and ignition interlock.
const DT=1./60.
const Contact=preload("res://wheel_contact.gd")
const Motor=preload("res://road_dynamics.gd")
var failures=0
var count=0

class Shore:
 extends "res://transport.gd"
 var service_model="bus"
 var riding=preload("res://riding.gd").new()
 var loan={}
 var actor:Node3D
 var mode="jeep"
 var left=0.
 var hero={}
 var muted=true
 var speed=0.
 var yaw=0.
 var gaze_return=0.
 var travel_view=false
 var game_time=0.
 var unexpected_rescue=false
 func message(_m,_time=0.):
  pass
 func rescue():
  unexpected_rescue=true
 func build():
  for obj in ["actor","bus","bicycle","yard_dog","walls","floor_forms"]:
   self[obj]=StaticBody3D.new() if obj in ["walls","floor_forms"] else Node3D.new()
   self[obj].visible=false
   add_child(self[obj])
  grade()
  survey=preload("res://survey.gd").new()
  for i in 42:survey.widths.append(.6*i)
  for j in 25:
   var z=(j-12)*.5
   survey.rows.append(z)
   for k in 2:
    var rim=bank_at(z,k==0)
    survey.rims[k].append(rim)
    var heights=PackedFloat32Array()
    for w in survey.widths:
     heights.append(land_sample(rim+w*(-1. if k==0 else 1.),z,w,k==0))
    survey.layers[k].append(heights)
   survey.middle.append((survey.rims[0][j]+survey.rims[1][j])*.5)
  for k in 2:
   survey.chunk(self,k,0,0)
   var bed=PackedVector3Array()
   for j in survey.rows.size()-1:
    for i in 4:
     var a=survey.section(k,j,i)
     var edge=survey.section(k,j+1,i)
     var c=survey.section(k,j+1,i+1)
     var d=survey.section(k,j,i+1)
     bed.append_array(PackedVector3Array([a,c,edge,a,d,c] if k==0 else [a,edge,c,a,c,d]))
   col_mesh(bed)
  truck_start=Vector3(12.,.84,0.)
  create_motor()
  riding.setup(self)

func _initialize():
 call_deferred("run")

func check(ok,label):
 count+=1
 if not ok:
  failures+=1
  push_error(label)

func evaluate(g,model,entered,retreated,vehicle):
 var w=g.wading
 check(entered and retreated,model+" enters the shallows and reverses out under its own power")
 check(w.stalled and w.depth>=w.LIMIT[model],model+" floods at the model's depth")
 check(w.request(g,KEY_I),model+" refuses submerged ignition")
 var before=vehicle.position.x
 check(w.request(g,KEY_R) and not g.unexpected_rescue and not w.stalled and w.depth==0. and vehicle.position.x<before-.5,model+" recovers on its own bank")
 check(not w.request(g,KEY_I),model+" allows a dry restart")
 print(model,"   reverse ",retreated,"   recover x %.2f to %.2f"%[before,vehicle.position.x])

func run():
 var g=Shore.new()
 root.add_child(g)
 g.build()
 var w=g.wading
 for i in 75:await physics_frame
 g.motor.start()
 var entered=false
 var retreated=false
 for i in 1600:
  var axis=1. if retreated or g.speed<1. else 0.
  if entered and not retreated:axis=-1.
  g.motor_tick(DT,Vector2(0.,axis),false,false)
  g.speed=g.car_velocity
  w.tick(g,DT)
  await physics_frame
  if w.depth>.03:entered=true
  if entered and w.depth==0.:retreated=true
  if w.stalled:break
 check(not g.motor.running,"jeep ignition switched off")
 evaluate(g,"jeep",entered,retreated,g.jeep)
 g.jeep.visible=false
 g.jeep.position=Vector3(4.,0.,-4.)
 g.jeep.collision_layer=0
 g.jeep.freeze=true
 for m in g.riding.machines:
  m.art.position=Vector3(13.,0.,0.)
  m.yaw=PI/2
  m.state="ride"
  m.t=1.
  m.running=true
  g.mode="moto"
  g.riding.active=m
  m.blocker.collision_layer=0
  entered=false
  retreated=false
  for i in 1600:
   var axis=1. if retreated or m.speed<1. else 0.
   if entered and not retreated:axis=-1.
   g.riding.tick(g,DT,Vector2(0.,axis),false)
   w.tick(g,DT)
   if w.depth>.03:entered=true
   if entered and w.depth==0.:retreated=true
   if w.stalled:break
  check(not m.running,m.kind+" ignition switched off")
  evaluate(g,m.kind,entered,retreated,m.art)
  m.art.visible=false
 g.mode="drive"
 for key in Motor.ENGINES:
  var body=Node3D.new()
  g.add_child(body)
  var art=g.Fleet.mount(body,key)
  var coach=key in ["bus","privatebus"]
  if coach:
   art.rotation.y=PI
   art.position.z=-.815
  body.global_transform=Transform3D(Basis(Vector3.UP,-PI*.5 if coach else PI*.5),Vector3(11.,.49,0.))
  var c=Contact.new()
  var d=Motor.new()
  d.setup(key)
  c.setup(g,key,body,art)
  g.loan={"contact":c,"body":body,"key":key,"dyn":d,"blocker":g.bus,"driver":{"seat":Vector3.ZERO},"coach":coach,"art":art}
  entered=false
  retreated=false
  for i in 1600:
   var axis=1. if retreated or d.speed<1. else 0.
   if entered and not retreated:axis=-1.
   d.update(DT,axis,0.,false,false,c.grade,c.grip)
   c.advance(DT,d)
   g.speed=d.speed
   w.tick(g,DT)
   if w.depth>.03:entered=true
   if entered and w.depth==0.:retreated=true
   if w.stalled or c.blocked!="":break
  check(not d.running and c.blocked=="",key+" ignition switched off before obstruction")
  evaluate(g,key,entered,retreated,body)
  c.clear()
  body.free()
 g.loan={}
 g.free()
 print("WADING FLEET   ",count," checks, ",failures," failures")
 quit(1 if failures else 0)
