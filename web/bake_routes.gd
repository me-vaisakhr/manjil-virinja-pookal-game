extends SceneTree
# Bake the centre lines against the same terrain lattice as the vehicle wheels.
class HeightOnly extends "res://survey.gd":
 func chunk(_g,_k,_i,_j):pass
func _initialize():bake.call_deferred()
func bake():
 var g=preload("res://country.gd").new()
 g.grade()
 g.floor_forms=StaticBody3D.new()
 g.add_child(g.floor_forms)
 g.survey=HeightOnly.new()
 await g.survey.build(g)
 var routes=preload("res://circuits.gd")
 var plans=[]
 for route in routes.ROUTES:plans.append(route[1])
 var extra=[]
 for run in routes.RUNS:extra.append(run[1])
 for pair in preload("res://road_services.gd").RUNS:extra.append_array(pair)
 for plan in extra:
  var corners=[]
  for i in range(0,plan.size(),2):corners.append(Vector2i(plan[i],plan[i+1]))
  plans.append(corners)
 var data={}
 for plan in plans:
  var path=routes.make_path(g,plan)
  var points=PackedVector3Array()
  for i in path.point_count:points.append(path.get_point_position(i))
  data[str(plan)]=points
 var file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 file.store_var(data)
 print("Baked routes ",data.size()," bytes ",file.get_position())
 file.close()
 g.free()
 quit()
