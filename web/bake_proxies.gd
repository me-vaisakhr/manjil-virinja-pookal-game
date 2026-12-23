extends SceneTree

# Make one light, fully articulated first-load mesh per original part.
# Input is the full web pack. Never use already reduced models as sources.
const Fleet=preload("res://fleet.gd")
const Freight=preload("res://freight.gd")

func cell_size(model:String,label:String,kind:String)->float:
 if model=="bike":return .012
 if label.begins_with("Driver") or kind=="skin":return .023
 if kind=="lens":return .018
 if kind=="glass":return .029
 if "Wheel" in label or kind=="tyre":return .031
 if model in ["bus","privatebus","classic","goods","lorry"]:return .060
 return .046

func original_mesh(mesh:ArrayMesh)->ArrayMesh:
 var vertices=PackedInt32Array()
 var triangles=PackedInt32Array()
 for i in mesh.surface_get_array_len(0):vertices.append(i)
 for i in range(0,mesh.surface_get_array_index_len(0),3):triangles.append(i)
 mesh.set_meta("source_vertices",vertices)
 mesh.set_meta("source_triangles",triangles)
 return mesh

func reduce_mesh(mesh:ArrayMesh,cell:float,cargo:Array,front:bool,wheel:bool)->ArrayMesh:
 var a=mesh.surface_get_arrays(0)
 var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 if points.size()<100:return original_mesh(mesh)
 # Collapse short edges as in bake_distance.py. Shared positions close
 # seams even where a sharp corner needs a separate normal or pigment.
 var cells={}
 # Preserve small metalwork and inset grille bars on the nose. A coarse
 # 6 cm voxel welds the chrome surround to the recessed backing plate.
 var trim={}
 var corners={}
 var positions=PackedInt32Array()
 var remap=PackedInt32Array()
 positions.resize(points.size())
 remap.resize(points.size())
 for i in points.size():
  var fine=front and points[i].z>2.61
  var key=Vector3i((points[i]/(.012 if fine else cell)).round())
  if wheel:
   # Both cars have a raised ivory sidewall just millimetres above the
   # rubber. Cartesian welding turns it into spikes. Reduce the lathed
   # profile in axle coordinates and keep the two layers separate.
   var p=points[i]
   var radius=Vector2(p.y,p.z).length()
   var angle=atan2(p.z,p.y)
   var sector=posmod(floori(angle*32./TAU+.5001),32)
   var snapped_angle=sector*TAU/32.
   key=Vector3i(roundi(p.x/.018),roundi(radius/.012),sector+(32 if colors[i].r>.5 else 0))
   points[i]=Vector3(p.x,radius*cos(snapped_angle),radius*sin(snapped_angle))
   normals[i]=normals[i].rotated(Vector3.RIGHT,snapped_angle-angle)
  var anchor:int=(trim if fine else cells).get_or_add(key,i)
  positions[i]=anchor
  var c=colors[i]
  var tint=roundi(c.r*4.)+8*roundi(c.g*4.)+64*roundi(c.b*4.)
  var n=normals[i].round()
  var corner=Vector3i(anchor,tint,int(n.x+3*n.y+9*n.z))
  remap[i]=corners.get_or_add(corner,i)
 var kept=PackedInt32Array()
 var triangles=PackedInt32Array()
 var compact=PackedInt32Array()
 compact.resize(points.size())
 var seen={}
 var ties=Vector2i.ZERO
 for i in range(0,indices.size(),3):
  if cargo:
   if i==cargo[1]:ties.x=kept.size()
   if i==cargo[2]:ties.y=kept.size()
  var p=positions[indices[i]]
  var q=positions[indices[i+1]]
  var r=positions[indices[i+2]]
  if p==q or p==r or q==r:continue
  var lo=mini(p,mini(q,r))
  var hi=maxi(p,maxi(q,r))
  var face=Vector3i(lo,p+q+r-lo-hi,hi)
  if seen.has(face):continue
  seen[face]=true
  triangles.append(i)
  for j in 3:
   var old=remap[indices[i+j]]
   kept.append(old)
   compact[old]=1
 # Tiny handles and bolts can fit entirely inside one cell.
 if kept.is_empty():return original_mesh(mesh)
 var verts=PackedVector3Array()
 var ns=PackedVector3Array()
 var cs=PackedColorArray()
 var sources=PackedInt32Array()
 for i in compact.size():
  if compact[i]==0:continue
  compact[i]=verts.size()
  verts.append(points[positions[i]])
  ns.append(normals[i])
  cs.append(colors[i])
  sources.append(i)
 for i in kept.size():kept[i]=compact[kept[i]]
 a.fill(null)
 a[Mesh.ARRAY_VERTEX]=verts
 a[Mesh.ARRAY_NORMAL]=ns
 a[Mesh.ARRAY_COLOR]=cs
 a[Mesh.ARRAY_INDEX]=kept
 var result=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 result.set_meta("source_vertices",sources)
 result.set_meta("source_triangles",triangles)
 if cargo:result.set_meta("tie_range",ties)
 return result

func bake(model:String,output:String)->bool:
 var src=ResourceLoader.load("res://fleet/"+model+".res","",ResourceLoader.CACHE_MODE_IGNORE)
 if not src or not src.has_meta("parts"):return false
 var parts=[]
 for row in src.get_meta("parts"):
  var mesh:ArrayMesh=row[3]
  if mesh.has_meta("source_vertices") or mesh.get_surface_count()!=1:return false
  var cargo=Freight.TIES.get(model,[]) if row[0]=="Body" and row[1]=="paint" else []
  if cargo and cargo[0]!=mesh.surface_get_array_index_len(0):return false
  var front=model in Freight.TIES and row[0]=="Body"
  var wheel=model in ["taxi","saloon"] and row[0].begins_with("Wheel")
  var reduced=reduce_mesh(mesh,cell_size(model,row[0],row[1]),cargo,front,wheel)
  if reduced.get_surface_count()!=1:return false
  # Stable subresource names keep identical builds byte-for-byte cacheable.
  reduced.resource_scene_unique_id="mesh_%04d"%parts.size()
  reduced.surface_set_material(0,null)
  parts.append([row[0],row[1],row[2],reduced])
 var proxy=Resource.new()
 proxy.resource_scene_unique_id="proxy_"+model
 proxy.set_meta("parts",parts)
 var path=output.path_join(model+".res")
 if ResourceSaver.save(proxy,path)!=OK:return false
 var check=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
 if not check or not check.has_meta("parts"):return false
 var saved=check.get_meta("parts")
 if saved.size()!=parts.size():return false
 for i in parts.size():
  if saved[i].slice(0,3)!=parts[i].slice(0,3):return false
  var mesh:ArrayMesh=saved[i][3]
  if mesh.surface_get_material(0)!=null or mesh.surface_get_array_index_len(0)==0:return false
  if mesh.has_meta("source_vertices"):
   var triangles:PackedInt32Array=mesh.get_meta("source_triangles")
   if triangles.size()*3!=mesh.surface_get_array_index_len(0):return false
   if triangles[-1]>=src.get_meta("parts")[i][3].surface_get_array_index_len(0):return false
   for j in range(1,triangles.size()):
    if triangles[j]<=triangles[j-1] or triangles[j]%3!=0:return false
   var sources:PackedInt32Array=mesh.get_meta("source_vertices")
   if sources.size()!=mesh.surface_get_array_len(0):return false
   if sources[-1]>=src.get_meta("parts")[i][3].surface_get_array_len(0):return false
   for j in range(1,sources.size()):
    if sources[j]<=sources[j-1]:return false
  if Freight.TIES.has(model) and saved[i][0]=="Body" and saved[i][1]=="paint":
   var ties:Vector2i=mesh.get_meta("tie_range")
   if ties.y<=ties.x or ties.y>mesh.surface_get_array_index_len(0):return false
 print(model," ",parts.size()," parts, ",FileAccess.open(path,FileAccess.READ).get_length()," bytes")
 return true

func _initialize():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1 or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
  push_error("Expected one output directory for fleet proxies")
  quit(1)
  return
 for model in Fleet.MODELS:
  if model in ["paddle","scooter","bullet"]:continue
  if not bake(model,args[0]):
   push_error("Failed to bake "+model)
   quit(1)
   return
 quit()
