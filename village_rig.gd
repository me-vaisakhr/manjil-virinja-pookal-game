extends RefCounted
# Reuse the expensive tailored model, keeping all skeleton, cloth and
# facial pose state private. Clone only an unposed, newly built rig.
static func _index(source,target,nodes):
 nodes[source]=target
 for i in source.get_child_count():_index(source.get_child(i),target.get_child(i),nodes)

static func _copy(v,nodes):
 if v is Node:
  return nodes[v]
 if v is Array:
  var a=[]
  for value in v:a.append(_copy(value,nodes))
  return a
 if v is Dictionary:
  var d={}
  for key in v:d[key]=_copy(v[key],nodes)
  return d
 return v

static func clone(g,source):
 var root=source.root.duplicate(0)
 var nodes={}
 _index(source.root,root,nodes)
 var m=_copy(source,nodes)
 if m.has_wrap:
  m.wrap.mesh=m.wrap.mesh.duplicate()
  m.wrap.mesh.surface_set_material(0,m.wrap.mesh.surface_get_material(0).duplicate())
 g.add_child(root)
 return m
