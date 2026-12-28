# Validate the actual character meshes and expression targets for all presets.
extends SceneTree
var ok=true
var points=0
var triangles=0
var targets=0

func _initialize():run.call_deferred()

func inspect_mesh(n):
 if n is MeshInstance3D and n.mesh is ArrayMesh:
  var shapes=n.mesh.get_blend_shape_count()
  for surface in n.mesh.get_surface_count():
   var data=n.mesh.surface_get_arrays(surface)
   var size=data[Mesh.ARRAY_VERTEX].size()
   points+=size
   triangles+=data[Mesh.ARRAY_INDEX].size()/3
   for index in data[Mesh.ARRAY_INDEX]:
    if index<0 or index>=size:ok=false
   if shapes:
    var morphs=n.mesh.surface_get_blend_shape_arrays(surface)
    if morphs.size()!=shapes:ok=false
    for morph in morphs:
     if morph[Mesh.ARRAY_VERTEX].size()!=size:ok=false
     targets+=size
 for child in n.get_children():inspect_mesh(child)

func run():
 var g=load("res://cast.gd").new()
 root.add_child(g)
 var start=Time.get_ticks_msec()
 for i in 20:
  var p=preload("res://identity.gd").preset(i)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,p)
  inspect_mesh(m.root)
  if m.face_anim.skin.mesh.get_blend_shape_count()!=2 or m.face_anim.mouth.mesh.get_blend_shape_count()!=8:ok=false
  if m.anatomy.rig.get_bone_count() not in [8,16]:ok=false
  preload("res://portrait.gd").animate(m,.24,Vector2(.5,.5),.6,.21,.1)
  g.cast.pop_back()
  m.root.free()
 g.free()
 print("20 profiles ",ok," vertices ",points," triangles ",triangles," morph vertices ",targets," test ms ",Time.get_ticks_msec()-start)
 quit(0 if ok and points>0 and targets>0 else 1)
