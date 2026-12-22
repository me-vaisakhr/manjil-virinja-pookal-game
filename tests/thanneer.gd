extends SceneTree
const Water=preload("res://thanneer.gd")
var failures=0
func _initialize():run.call_deferred()

func check(condition,label):
 if condition:return
 failures+=1
 printerr("FAIL ",label)

func run():
 var village=Node3D.new()
 root.add_child(village)
 village.position=Vector3(17.,.1,-5.)
 village.rotation.y=1.28
 var water=Water.new()
 var station=water.build(null,village)
 check(station==water.build(null,village) and village.get_child_count()==1,"reuses station")
 var sign=water.shade.get_child(-1)
 var width=sign.font.get_string_size(sign.text,HORIZONTAL_ALIGNMENT_LEFT,-1,sign.font_size).x*sign.pixel_size
 check(width>0. and width<1.05,"text within board")
 check(not station.visible,"starts empty")
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=CapsuleShape3D.new()
 query.shape.height=1.8
 query.shape.radius=.34
 query.collision_mask=4
 var world=village.get_world_3d().direct_space_state
 var overhead=PhysicsRayQueryParameters3D.create(station.to_global(Vector3.UP*1.52),station.to_global(Vector3.UP*3.),32)
 for level in [0,1,2,1,2,0,2]:
  water.update(level)
  await physics_frame
  check(water.cup.is_visible_in_tree()==(level>0),"cup at stand")
  check(sign.is_visible_in_tree()==(level==2),"completed shade")
  query.transform.origin=station.to_global(Vector3(0.,.91,0.))
  check(world.intersect_shape(query,1).is_empty()==(level==0),"stand collision")
  query.transform.origin=station.to_global(Vector3(.945,.91,-.05))
  query.shape.radius=.16
  check(world.intersect_shape(query,1).is_empty()==(level<2),"bamboo collision")
  query.shape.radius=.34
  query.transform.origin=station.to_global(Vector3(0.,.91,.87))
  check(world.intersect_shape(query,1).is_empty(),"walk up to pot")
  check(world.intersect_ray(overhead).is_empty()==(level<2),"shade protects camera")
 village.hide()
 await physics_frame
 check(water.stand.collision_layer==0 and water.poles.collision_layer==0 and water.roof.collision_layer==0,"no hidden obstruction")
 village.show()
 await physics_frame
 check(water.stand.collision_layer==4 and water.poles.collision_layer==4 and water.roof.collision_layer==32,"collision returns")
 var triangles=0
 for mesh in station.find_children("*","MeshInstance3D",true,false):
  var bounds=(station.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  check(bounds.position.x> -1.15 and bounds.end.x<1.15 and bounds.position.z> -.65 and bounds.end.z<.65,"site footprint")
  triangles+=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
 print("Water station: ",triangles," triangles, sign width ",width," m, ",failures," failures")
 quit(int(failures>0))
