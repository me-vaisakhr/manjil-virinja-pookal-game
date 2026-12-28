# Run with --lab-rigs. Exercise the real kit and actor builders in an empty world.
extends SceneTree

class Village extends "res://cast.gd":
 var school={"people":preload("res://school_cast.gd").new()}
 var households={"cast":preload("res://family_cast.gd").new()}
 var distance_lod={"safe":true}
 var mins=940.

func _initialize():run.call_deferred()

func _meshes(m):
 var shapes=[]
 for node in m.root.find_children("*","MeshInstance3D",true,false):
  if not node.mesh:
   shapes.append(null)
   continue
  shapes.append([node.mesh.surface_get_array_len(0),node.get_blend_shape_count()])
 return shapes

func run():
 var g=Village.new()
 root.add_child(g)
 var family=g.households.cast
 var school=g.school.people
 var ok=g.lab_rigs
 var pupil={"child":true,"variant":1,"pupil":13,"who":"One"}
 var adult={"child":false,"preset":8,"pupil":-1,"who":"Two","seed":3,"elder":false}
 var batch=g.b
 var state=g.rng.state
 var stages=[]
 for i in 7:
  await process_frame
  var time=Time.get_ticks_usec()
  var done=family.lab_prepare(g,pupil)
  stages.append(Time.get_ticks_usec()-time)
  ok=ok and done==(i==6) and g.lab_rig_parts==i+1
  ok=ok and g.rng.state==state and g.b==batch and g.cast.is_empty()
  if not done:
   ok=ok and not family.lab_pending[101].m.root.visible
   ok=ok and not family.lab_prepare(g,pupil) and not family.lab_prepare(g,adult)
   ok=ok and g.lab_rig_parts==i+1
 var template=family.templates[101]
 ok=ok and g.lab_rig_parked>0 and template.anatomy.surface.mesh==null
 family.build(g,pupil)
 var m=pupil.m
 var original=family._template(g,pupil)
 ok=ok and _meshes(m)==_meshes(original) and m.root.visible
 ok=ok and m.anatomy.surface.get_node(m.anatomy.surface.skeleton)==m.anatomy.rig
 ok=ok and m.anatomy.surface.skin!=null and m.anatomy.rig.limbs[0].upper==m.arms[0]
 # A school copy reuses this style without inheriting the walker's pose.
 m.face_anim.mouth.set_blend_shape_value(0,.7)
 ok=ok and school.warm(g,[13],true) and g.lab_rig_parts==7
 var other=school.people[13]
 ok=ok and m.face_anim.mouth.mesh==other.face_anim.mouth.mesh and m.profile.seed==other.profile.seed
 ok=ok and other.face_anim.mouth.get_blend_shape_value(0)==0. and m.anatomy.rig!=other.anatomy.rig
 ok=ok and m.wrap.mesh.surface_get_material(0)!=other.wrap.mesh.surface_get_material(0)
 # Boarding can finish a partial template synchronously without duplication.
 await process_frame
 ok=ok and not family.lab_prepare(g,adult)
 family.build(g,adult)
 ok=ok and family.lab_pending.is_empty() and g.lab_rig_rushes==1 and g.lab_rig_parts==14
 ok=ok and _meshes(adult.m)==_meshes(family._template(g,adult))
 # A staged teacher has no visible partial model or addressable school ID.
 for i in 7:
  await process_frame
  var ready=school.warm(g,[40],true)
  ok=ok and ready==(i==6) and school.people[40].has("unloaded")==(i<6)
  ok=ok and g.lab_rig_parts==15+i
 ok=ok and g.rng.state==state and g.b==batch and g.cast.is_empty()
 print("Stages (us) ",stages," builds ",g.lab_rig_parts," parked ",g.lab_rig_parked)
 g.free()
 if ok:print("PASS staged construction, warm clones, handoff and independent poses")
 else:push_error("Rig construction checks failed")
 quit(0 if ok else 1)
