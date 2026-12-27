# godot --headless --path . --script tests/egret_checks.gd
extends SceneTree
var art=preload("res://egret_art.gd").new()
var b=preload("res://craft.gd").new()
var failures=0

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func make():
 var u=Node3D.new()
 root.add_child(u)
 var neck=art.torso(b,u)
 var torso=b.flush(u)
 return {"body":u,"neck":neck,"torso":torso,"legs":art.legs(b,u),"flight":0.}

func run():
 b.anatomical=true
 var wading=make()
 var flying=make()
 var head=wading.neck.get_child(0)
 var throat=wading.neck.get_child(1)
 var floor_y=0.
 for p in wading.legs.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:floor_y=minf(floor_y,p.y)
 check(absf(floor_y+.53)<.005,"Toes rest at the terrain offset")
 art.pose(wading,0.,1.)
 var vertices=head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var tip=vertices[0]
 for p in vertices:
  if p.z<tip.z:tip=p
 check(absf(head.to_global(tip).y+.53)<.015,"Bill reaches the water during a full dip")
 art.pose(wading,0.,0.)
 var pitched_head=flying.neck.get_child(0)
 var folded=flying.neck.get_child(1)
 var level=true
 var continuous=true
 for i in 21:
  var flight=i/20.
  flying.body.rotation.x=.17*sin(flight*TAU)
  art.pose(flying,flight,0.)
  level=level and absf(pitched_head.global_rotation.x+.064)<.002
  continuous=continuous and absf(folded.get_blend_shape_value(0)-flight)<.001
 check(level and continuous,"Head stays level through the neck fold and body pitch")
 check(pitched_head.global_position.y<head.global_position.y*.4,"Flight posture tucks the neck against the breast")
 check(flying.legs.get_blend_shape_value(0)>.99,"Toes stream behind the legs in flight")
 check(throat.mesh==folded.mesh and throat.get_blend_shape_value(0)==0.,"Shared mesh leaves nearby wading birds upright")
 art.pose(flying,0.,0.)
 check(flying.legs.get_blend_shape_value(0)==0. and pitched_head.position==head.position,"Toes spread and neck straightens on landing")
 var bounds=[]
 for side in [-1.,1.]:
  art.wing(b,side)
  bounds.append(b.flush(flying.body).mesh.get_aabb())
 check(bounds[0].position.x<-.96 and absf(bounds[0].position.x+bounds[1].end.x)<.001,"Extended primary feathers have matching reach")
 quit(int(failures>0))
