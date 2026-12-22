extends RefCounted

# Each face span comes from the original .kv exporter. Retain the source
# mesh (including custom paint) and only split one active instance. Never
# mutate a shared mesh, a paint mask or another example of the same model.
static var lookup={}
var originals=[]
var pieces=[]
var groups=[]

func detach(art,key,moving):
 if lookup.is_empty():
  lookup=JSON.parse_string(FileAccess.get_file_as_string("res://fleet/tooling.kv"))
 for path in lookup[key]:
  var record=lookup[key][path]
  var ranges=[]
  for row in record[1]:
   if moving.has(row[0]):ranges.append(row)
  if ranges.is_empty():continue
  var source=art.get_node(path)
  var old=source.mesh
  var arrays=old.surface_get_arrays(0)
  var mat=old.surface_get_material(0)
  var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  var faces:PackedInt32Array=old.get_meta("source_triangles",PackedInt32Array())
  if faces.is_empty() and indices.size()!=int(record[0]):
   push_warning("Regenerate fleet/tooling.kv for "+key)
   continue
  var stay=PackedInt32Array()
  var pieces_by_mark={}
  var cursor=0
  for span in ranges:
   var start=int(span[1])
   var end=int(span[2])
   if not faces.is_empty():
    start=3*faces.bsearch(start)
    end=3*faces.bsearch(end)
    if start==end:continue
   stay.append_array(indices.slice(cursor,start))
   cursor=end
   if moving[span[0]]:
    if not pieces_by_mark.has(span[0]):pieces_by_mark[span[0]]=PackedInt32Array()
    pieces_by_mark[span[0]].append_array(indices.slice(start,end))
  stay.append_array(indices.slice(cursor))
  arrays[Mesh.ARRAY_INDEX]=stay
  var fixed=ArrayMesh.new()
  fixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  fixed.surface_set_material(0,mat)
  if not faces.is_empty():
   var remaining=PackedInt32Array()
   var from=0
   for span in ranges:
    remaining.append_array(faces.slice(from,faces.bsearch(int(span[1]))))
    from=faces.bsearch(int(span[2]))
   remaining.append_array(faces.slice(from))
   fixed.set_meta("source_triangles",remaining)
  originals.append([source,old,fixed])
  if not source.has_meta(&"factory_mesh"):source.set_meta(&"factory_mesh",old)
  source.mesh=fixed
  for mark in pieces_by_mark:
   var compact=[]
   compact.resize(Mesh.ARRAY_MAX)
   var verts=PackedVector3Array()
   var normals=PackedVector3Array()
   var paint=PackedColorArray()
   var used=PackedInt32Array()
   var remap={}
   var vv=arrays[Mesh.ARRAY_VERTEX]
   var nn=arrays[Mesh.ARRAY_NORMAL]
   var cs=arrays[Mesh.ARRAY_COLOR]
   for j in pieces_by_mark[mark]:
    if not remap.has(j):
     remap[j]=verts.size()
     verts.append(vv[j])
     normals.append(nn[j])
     paint.append(cs[j])
    used.append(remap[j])
   compact[Mesh.ARRAY_VERTEX]=verts
   compact[Mesh.ARRAY_NORMAL]=normals
   compact[Mesh.ARRAY_COLOR]=paint
   compact[Mesh.ARRAY_INDEX]=used
   var part=ArrayMesh.new()
   part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,compact)
   part.surface_set_material(0,mat)
   var obj=MeshInstance3D.new()
   obj.mesh=part
   moving[mark].add_child(obj)
   obj.global_transform=source.global_transform
   pieces.append(obj)

func pivot(parent,at,name0):
 var obj=Node3D.new()
 parent.add_child(obj)
 obj.name=name0
 obj.position=at
 groups.append(obj)
 return obj

func changed():
 for original in originals:
  if not is_instance_valid(original[0]) or original[0].mesh!=original[2]:return true
 return false

func clear():
 for obj in groups:
  if is_instance_valid(obj):obj.free()
 groups.clear()
 for original in originals:
  if is_instance_valid(original[0]) and original[0].mesh==original[2]:original[0].mesh=original[1]
 originals.clear()
 pieces.clear()
