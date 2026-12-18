extends SceneTree
class Trial extends "res://game.gd":
 func load_game(_path=SAVE):pass
 func save_game(_path=SAVE):pass
const Contact=preload("res://wheel_contact.gd")
var g
var tested=0
var errors={}
var dt=1./60.
func _init():call_deferred("go")
func go():
 g=Trial.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 g.jeep.freeze=true
 g.muted=true
 for c in g.traffic:c.body.visible=false
 for c in g.cast:c.root.visible=false
 for m in g.riding.machines:m.art.visible=false
 for obj in [g.bicycle,g.jeep,g.bus]:obj.visible=false
 g.yard_dog.position=Vector3(-20.,0.,21.)
 g.fowl=[]
 for key in ["privatebus","bus","lorry","classic","goods","auto","pinkauto","taxi","matador","saloon"]:
  var body=Node3D.new()
  g.add_child(body)
  var art=g.Fleet.mount(body,key)
  if key in ["privatebus","bus"]:
   art.rotation.y=PI
   art.position.z=-.815
  var contact=Contact.new()
  contact.setup(g,key,body,art)
  for side in [-1.,1.]:
   for i in range(5):
    for j in range(-950,951,1):
     var at=preload("res://circuits.gd")._lane(g,false,i,j,side,1.68)
     var dx=g.road_x(i,j+1.)-g.road_x(i,j-1.)
     scan(contact,Vector3(at.x,.49,at.y),atan2(side*dx,side*2.),key,"z",i,side)
     if absf(j)<=890:
      var at2=preload("res://circuits.gd")._lane(g,true,i,j,side,1.68)
      var dz=g.road_z(i,j+1.)-g.road_z(i,j-1.)
      scan(contact,Vector3(at2.x,.49,at2.y),atan2(side*2.,side*dz),key,"x",i,side)
  print(key,"  ",tested,"  ",errors)
  errors.clear()
  contact.clear()
  body.free()
 print("Complete ",tested)
 quit()
func scan(c,p,course,k,dir,idx,side):
 tested+=1
 var blocked=c.obstruction(p,course)
 if blocked=="" and not c._ground(p,course):blocked="steep"
 if blocked!="":
  var name="%s_%d_%d_%s"%[dir,idx,side,blocked]
  if not errors.has(name):errors[name]=[0,p,p]
  errors[name][0]+=1
  errors[name][2]=p
