extends SceneTree

var food=preload("res://refreshments.gd").new()
var failures=0
var total=0
func _init():
 call_deferred("_run")

func check(test,desc):
 total+=1
 if not test:
  print("FAIL ",desc)
  failures+=1

func bounds(m):
 var result=AABB()
 for part in m.get_children():
  if part is MeshInstance3D and part.visible:
   for vertex in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
    result=result.expand(part.transform*vertex)
 return result

func _run():
 var scene=Node3D.new()
 root.add_child(scene)
 var when=Time.get_ticks_msec()
 for i in 4:
  var id=["banana","biscuit","murukku","unda"][i]
  var m=food.bunch(scene) if i==0 else food.jar(scene,id)
  var box=bounds(m)
  print(id,"  ",box)
  if i==0:check(box.size.y<.83 and box.size.x<.46 and box.size.y>.7,"fruit fits alcove")
  else:check(box.size.y<.34 and box.size.x<.24,"jar fits shelf")
  m.position=Vector3(i*.33-.48,.845 if i==0 else 0.,-.46)
  m.rotation.y=.42
  for j in range(-1,8):
   food.set_stock(m,j)
   var n=0
   for child in m.get_children():
    if child.has_meta("stock") and child.visible:n+=1
   check(n==clampi(j,0,6),id+" displayed stock")
  food.set_stock(m,6)
 var offset=0
 for id in food.PORTIONS.keys()+food.SIP:
  var m=food.make(scene,id)
  var bite=food.bite(scene,id)
  var box=bounds(m)
  var bite_box=bounds(bite)
  print(id,"  ",box,"  bite ",bite_box.size)
  check(m.get_meta("food_id")==id,"tray identification")
  check(box.position.y>-.003 and box.size.y<.109,id+" plated height")
  if id in food.DISH:
   check(box.size.x<.331 and box.size.z<.331,id+" rim")
   m.position=Vector3(offset*.34-.34,0.,-.10)
  elif id in food.SIP:
   check(box.size.x<.061 and box.size.z<.061,id+" grip")
   m.position=Vector3((offset-food.PORTIONS.size())*.105+.213,0.,.156)
  else:
   m.position=Vector3([-.51,-.307,-.153,-.049,.053][offset-food.DISH.size()],0.,.156)
  for j in range(31):
   var f=1.-j/30.
   food.remaining(m,f,f*1.35,Vector3.BACK)
   food.remaining(bite,f)
   if id in food.SIP:
    check(m.get_node("Drink").visible==(j<30),"tumbler level")
   else:
    var n=0
    for piece in m.get_children():
     if piece.has_meta("piece") and piece.visible:n+=1
    check(n==roundi(food.PORTIONS[id]*f),id+" pieces")
  food.remaining(m,1.)
  bite.free()
  offset+=1
 print("Initial mesh & animation pass ",Time.get_ticks_msec()-when," ms")
 when=Time.get_ticks_usec()
 for j in 10:
  for id in food.PORTIONS.keys()+food.SIP:
   food.make(scene,id).free()
   food.bite(scene,id).free()
 print("Cached per-item make+bite ",(Time.get_ticks_usec()-when)/110.," us")
 if OS.has_environment("KADAVU_FOOD_STUDIO"):
  var mesh=load(ProjectSettings.globalize_path("res://../look15/preview_mesh.gd"))
  mesh.write(scene,scene,"../look18/food.bin")
  var pivot=Node3D.new()
  root.add_child(pivot)
  scene.reparent(pivot)
  scene.rotation.x=.71
  scene.position=Vector3(0,.565,.04)
  mesh.write(pivot,pivot,"../look18/foodhigh.bin")
 print("REFRESHMENTS ",total," checks, ",failures," failures")
 quit(failures)
