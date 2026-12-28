# Compare all district outfits with the ordinary synchronous builder.
# A fresh cast lets us inspect models before animation or time of day changes.
extends SceneTree
class Cast:
 extends "res://cast.gd"
 var umbrellas=preload("res://umbrella.gd").new()
 var mins=940.

func _initialize():run.call_deferred()

func snapshot(m):
 var data=[m.profile,m.phase]
 var nodes=[m.root]+m.root.find_children("*","Node3D",true,false)
 for n in nodes:
  data.append([nodes.find(n.get_parent()),n.get_class(),n.transform,n.visible])
  if not (n is MeshInstance3D and n.mesh):continue
  data.append([n.custom_aabb,n.visibility_range_begin,n.visibility_range_end])
  for i in n.mesh.get_blend_shape_count():
   data.append([n.mesh.get_blend_shape_name(i),n.get_blend_shape_value(i)])
  for s in n.mesh.get_surface_count():
   data.append(n.mesh.surface_get_arrays(s))
   data.append(n.mesh.surface_get_blend_shape_arrays(s))
 return data

func compare(g,d,style):
 var start=d.body_rng
 d._make_body(g,style)
 var reference=d.pool[style].m
 var expected=snapshot(reference)
 var finish=d.body_rng
 reference.root.free()
 d.pool.erase(style)
 d.body_rng=start
 var rng=g.rng.state
 var batch=g.b
 var w={"social_id":"test/%d"%style}
 for i in 24:
  var cost=d._step(g,w,style)
  if g.b!=batch or g.rng.state!=rng or not g.cast.is_empty():return false
  if cost<0:
   if d.body_rng!=start or d.pool.has(style) or d.pending.m.root.visible:return false
   continue
  var actual=d.pool[style].m
  var ok=d.pending.is_empty() and d.body_rng==finish and snapshot(actual)==expected
  actual.root.free()
  d.pool.erase(style)
  return ok
 return false

func run():
 var g=Cast.new()
 var d=preload("res://district_life.gd").new()
 g.rng.seed=1323
 d.body_rng=g.rng.state
 d.staged=true
 d.cut=true
 for style in d.ACTORS:
  if not compare(g,d,style):
   push_error("Changed district outfit or builder state for style %d"%style)
   g.free()
   quit(1)
   return
 print("Matching district outfits ",d.ACTORS.size(),", passed=true")
 g.free()
 quit()
