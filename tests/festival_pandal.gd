extends SceneTree
const Pandal=preload("res://festival_pandal.gd")
var failures=0
func _initialize():run.call_deferred()

func check(condition,reason):
 if condition:return
 failures+=1
 if failures<9:printerr("FAIL ",reason)

func run():
 var venue=Node3D.new()
 venue.position=Vector3(-27.,.3,16.)
 venue.rotation.y=.8
 root.add_child(venue)
 var art=Pandal.new()
 var local=art.build(null,venue)
 check(local==art.build(null,venue) and venue.get_child_count()==1,"reuse stage")
 var mesh_count=local.get_child_count()
 var triangles=0
 var draw=0
 for kind in ["fair","wedding"]:
  for n in 4:
   art.show_stage(kind,"main",n,n==3)
   check(art.light.visible==(n==3) and art.bulb_material.emission_enabled==art.light.visible,"lamp switch")
   check(art.decor.wedding.visible==(kind=="wedding") and art.decor.fair.visible==(kind=="fair"),"event hangings")
   for i in 3:check(art.carpet[i].visible==(n>i),"flower progress")
   var count=0
   var total=0
   for mesh in local.get_children():
    if mesh is MeshInstance3D and mesh.visible:
     count+=mesh.mesh.get_surface_count()
     total+=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
   triangles=maxi(triangles,total)
   draw=maxi(draw,count)
 check(draw<=7 and triangles<24000,"geometry budget")
 check(local.get_child_count()==mesh_count,"stable nodes")
 var world=venue.get_world_3d().direct_space_state
 var body=PhysicsShapeQueryParameters3D.new()
 body.shape=CapsuleShape3D.new()
 body.shape.height=1.8
 body.shape.radius=.34
 body.collision_mask=4
 await physics_frame
 for x in [-2.1,0.,2.1]:
  for i in 33:
   body.transform.origin=venue.to_global(Vector3(x,.89,4.3-.216*i))
   check(world.intersect_shape(body,1).is_empty(),"clear walk-up")
 body.transform.origin=venue.to_global(Vector3(Pandal.POST,.89,3.65))
 check(not world.intersect_shape(body,1).is_empty(),"post collision")
 var shield=PhysicsRayQueryParameters3D.create(venue.to_global(Vector3.UP*1.5),venue.to_global(Vector3.UP*5.),32)
 check(not world.intersect_ray(shield).is_empty(),"protect camera from roof")
 venue.hide()
 await physics_frame
 check(world.intersect_ray(shield).is_empty() and world.intersect_shape(body,1).is_empty(),"no ghost obstacles")
 venue.show()
 await physics_frame
 check(not world.intersect_ray(shield).is_empty() and not world.intersect_shape(body,1).is_empty(),"collision restored")
 print("Pandal: ",triangles," triangles, ",draw," mesh draws, ",failures," failures")
 quit(int(failures>0))
