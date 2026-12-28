extends RefCounted
# One skinned draw for a small animal. The original nodes still animate
# every joint, including the planted feet. Non-canine tails already have a
# single skinned surface and can be shared at both resolutions.
var coat:ShaderMaterial
const ENTER=40.
const LEAVE=52.
const CREAM=Color("f3dfbe")
const DARK=Color("372822")
const DOWN=Vector3.DOWN
const F=Vector3.FORWARD
const Build=preload("res://craft.gd")
var entries={}
var built=false

func is_far(root:Node3D)->bool:
 return entries.has(root) and entries[root].far

func update(g,scale:float):
 if scale<=0. or not "cam" in g or not is_instance_valid(g.cam):return
 built=false
 var eye=g.cam.global_transform
 var forward=-eye.basis.z
 if "fauna" in g and g.fauna and "herd" in g.fauna:
  var handling=g.fauna.handling if "handling" in g.fauna else {}
  for r in g.fauna.herd:
   if not r is Dictionary or not r.has("root") or not is_instance_valid(r.root):continue
   if not r.has("dog") and (not r.has("legs") or not r.has("head") or not r.has("tail_mesh")):continue
   _select(r.get("dog",r),r.has("dog"),eye.origin,forward,scale,handling is Dictionary and handling.get("root")==r.root)
 if "village_dog" in g and g.village_dog and "rig" in g.village_dog:
  var dog=g.village_dog
  if dog.rig and "root" in dog.rig and is_instance_valid(dog.rig.root) and "spine" in dog.rig:
   _select(dog.rig,true,eye.origin,forward,scale,"petting" in dog and dog.petting)

func _select(r,canine,eye,forward,scale,force):
 var root=r.root
 if not root.visible:return
 var height=root.scale.y*(.79 if canine else (1.32 if r.bovine else 1.06))
 # Use positive camera-space depth, not distance to the camera. A wide
 # field of view should not lose detail along its left and right edges.
 var depth=forward.dot(root.global_position+Vector3.UP*height*.5-eye)
 if depth< -height and not force:return
 var e=entries.get(root)
 var far=not force and height*scale<depth*(LEAVE if e and e.far else ENTER)
 # Amortise construction over several frames. Refit the puppy's folded
 # ears on a change of age, retaining the same skeleton and render mask.
 if not e:
  if not far or built:return
  e=_make(r,canine)
  entries[root]=e
  built=true
 elif far and canine and not built and e.youth!=r.youth:
  e.proxy.mesh=_geometry(r,true,e)
  built=true
 if far!=e.far:
  for n in e.parts.size():
   var part=e.parts[n]
   if is_instance_valid(part):part.layers=0 if far else e.layers[n]
  e.proxy.visible=far
  e.far=far
 if not far:return
 # The root carries world motion. Far animals often hold the same local
 # pose for several draws, so only dirty bones that actually changed.
 var joints:Array=e.joints
 var previous:Array=e.last_pose
 var skeleton:Skeleton3D=e.skeleton
 for n in joints.size():
  var pose:Transform3D=joints[n].transform
  if previous[n]==pose:continue
  previous[n]=pose
  skeleton.set_bone_pose(n,pose)

func _collect(node,e,tail):
 if node==tail or node.has_meta("a9_proxy") or node.has_meta("a9_contact"):return
 if node is MeshInstance3D:
  e.parts.append(node)
  e.layers.append(node.layers)
 for child in node.get_children():_collect(child,e,tail)

func _make(r,canine):
 var e={"far":false,"parts":[],"layers":[],"joints":[],"skeleton":Skeleton3D.new()}
 _collect(r.root,e,null if canine else r.tail_mesh)
 var sk=e.skeleton
 sk.name="DistantPose"
 sk.set_meta("a9_proxy",true)
 r.root.add_child(sk)
 var mesh=_geometry(r,canine,e)
 e.last_pose=[]
 e.last_pose.resize(e.joints.size())
 var proxy=MeshInstance3D.new()
 proxy.material_override=coat
 proxy.name="DistantCoat"
 proxy.set_meta("a9_proxy",true)
 proxy.mesh=mesh
 proxy.custom_aabb=AABB(Vector3(-1.,-.24,-1.7),Vector3(2.,2.4,3.7))
 proxy.skin=sk.create_skin_from_rest_transforms()
 proxy.skeleton=NodePath("..")
 sk.add_child(proxy)
 e.proxy=proxy
 return e

func _geometry(r,canine,e):
 var sk=e.skeleton
 var joints=[]
 if canine:e.youth=r.youth
 var b=Build.new()
 b.anatomical=true
 var ends=[]
 if canine:_dog(b,r,joints,ends)
 else:_herd(b,r,joints,ends)
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 bones.resize(b.vertices.size()*4)
 weights.resize(bones.size())
 var start=0
 if e.joints.is_empty():
  # Match the hierarchy so puppy head scaling and ear rotation compose
  # correctly without decomposing a sheared global transform.
  e.joints=joints
  for n in joints.size():
   sk.add_bone(str(n))
   sk.set_bone_parent(n,joints.find(joints[n].get_parent()))
 for n in joints.size():
  for vertex in range(start,ends[n]):
   bones[vertex*4]=n
   weights[vertex*4]=1.
  start=ends[n]
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=b.vertices
 arrays[Mesh.ARRAY_NORMAL]=b.normals
 arrays[Mesh.ARRAY_COLOR]=b.colors
 arrays[Mesh.ARRAY_INDEX]=b.indices
 arrays[Mesh.ARRAY_BONES]=bones
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,b.material)
 return mesh

# Rings across the back retain the taper at the shoulder, waist and rump.
func _back(b,rows,coat,belly):
 const N=8
 for row in rows:
  for j in N:
   var phi=j*TAU/N
   var up=cos(phi)
   var v=Vector3(sin(phi)*row[2],row[1]+up*row[3],row[0])
   b.vertices.append(v)
   b.colors.append(coat.lerp(belly,smoothstep(.15,.92,-up)))
 for i in rows.size():
  for j in N:
   var k=i*N+j
   var next=i*N+(j+1)%N
   var lateral=b.vertices[next]-b.vertices[i*N+(j+N-1)%N]
   var along=b.vertices[k+N if i<rows.size()-1 else k]-b.vertices[k-N if i else k]
   b.normals.append(along.cross(lateral).normalized())
   if i:b.indices.append_array(PackedInt32Array([k-N,next-N,k,k,next-N,next]))

func _end(b,joints,ends,node):
 joints.append(node)
 ends.append(b.vertices.size())

func _dog(b,r,joints,ends):
 var coat=Color("b46530")
 var tan=Color("d88a42")
 _back(b,[[-.344,0.,.001,.001],[-.246,0.,.13,.18],[-.145,0.,.148,.19],[.07,.02,.11,.141],
  [.22,.02,.137,.149],[.304,.019,.091,.103],[.34,.02,.001,.001]],coat,CREAM)
 _end(b,joints,ends,r.spine)
 b.rod(Vector3.ZERO,F*.295,.132,coat,.074,7)
 _end(b,joints,ends,r.neck)
 b.egg(F*.009,Vector3(.129,.126,.146),tan,7,5)
 b.rod(F*.085+DOWN*.015,F*.22+DOWN*.031,.083,CREAM,.046,6)
 b.egg(F*.219+DOWN*.018,Vector3(.045,.027,.026),DARK,5,3)
 for s in [-1.,1.]:
  b.egg(Vector3(.067*s,.026,-.132),Vector3.ONE*.021,DARK,4,3)
 _end(b,joints,ends,r.head)
 for i in 2:
  var s=i*2.-1.
  var tip=Vector3(s*.048,.15,.022)
  if r.growing:tip+=Vector3(s*.052,-.222,-.117)*r.youth
  b.rod(Vector3.ZERO,tip,.057,coat.darkened(.26),.008,4)
  _end(b,joints,ends,r.ears[i])
 for leg in r.legs:
  b.rod(-DOWN*.04,DOWN*.213,.084 if leg.rear else .072,coat,.034,6)
  _end(b,joints,ends,leg.upper)
  b.rod(-DOWN*.015,DOWN*.182,.037,tan,.026,5)
  _end(b,joints,ends,leg.lower)
  b.rod(Vector3.ZERO,DOWN*.102,.027,CREAM,.024,5)
  _end(b,joints,ends,leg.ankle)
  b.egg(F*.018,Vector3(.042,.031,.056),CREAM,5,3)
  _end(b,joints,ends,leg.paw)
 for i in r.tail.size():
  var radius=.045-i*.0046
  b.rod(F*.011,-F*.071,radius,coat if i<5 else CREAM,radius-.0046,5)
  _end(b,joints,ends,r.tail[i])

func _herd(b,r,joints,ends):
 var coat=r.coat
 var flank=coat.lerp(CREAM,.53)
 if r.bovine:
  _back(b,[[-.64,.1,.001,.001],[-.52,-.01,.194,.26],[-.23,-.045,.236,.323],[.1,-.07,.269,.336],
   [.38,-.042,.23,.3],[.564,-.046,.17,.259],[.637,.02,.001,.001]],coat,flank)
  b.egg(Vector3(0,.211,-.346),Vector3(.173,.213 if r.ox else .113,.221),coat.darkened(.18 if r.ox else 0.),6,4)
 else:
  _back(b,[[-.62,.1,.001,.001],[-.35,.04,.201,.253],[-.05,.011,.185,.225],[.13,.01,.17,.199],
   [.36,.06,.211,.265],[.492,.045,.164,.235],[.58,.06,.001,.001]],coat,CREAM)
 _end(b,joints,ends,r.body)
 if r.bovine:b.rod(Vector3.ZERO,F*.624,.172,coat,.107,7)
 else:b.rod(Vector3.ZERO,F*.29,.203,coat,.14,6)
 _end(b,joints,ends,r.neck)
 if r.bovine:
  b.egg(F*.055,Vector3(.136,.154,.152),coat,7,4)
  b.rod(F*.052,F*.32+DOWN*.08,.126,coat,.092,6)
  b.egg(F*.348+DOWN*.084,Vector3(.096,.066,.046),DARK,6,4)
  for s in [-1.,1.]:
   var base=Vector3(.089*s,.083,.013)
   var corner=base.lerp(Vector3(.212*s,.242,.029),1. if r.ox else .381)
   var end=base.lerp(Vector3(.133*s,.4,-.005),1. if r.ox else .381)
   b.rod(base,corner,.052,Color("bda07b"),.03,4)
   b.rod(corner,end,.03,DARK,.002,4)
   b.egg(Vector3(.185*s,.034,-.018),Vector3(.117,.048,.058),coat,5,3)
   b.egg(Vector3(.112*s,.045,-.137),Vector3.ONE*.029,DARK,4,3)
 else:
  b.egg(Vector3(.0,.04,-.032),Vector3(.222,.213,.233),coat,7,5)
  b.egg(F*.216+DOWN*.034,Vector3(.125,.074,.09),CREAM,5,3)
  for s in [-1.,1.]:
   b.rod(Vector3(.129*s,.172,-.009),Vector3(.19*s,.367,.0),.102,coat,.009,4)
   b.egg(Vector3(.097*s,.08,-.235),Vector3.ONE*.038,DARK,4,3)
 _end(b,joints,ends,r.head)
 for i in 4:
  var leg=r.legs[i]
  var color=CREAM if r.cat and i==0 else coat
  b.rod(-DOWN*.067,DOWN*.35,.126 if leg.rear else .105,color,.059,5)
  _end(b,joints,ends,leg.upper)
  b.rod(-DOWN*.024,DOWN*.352,.057,color,.041,5)
  _end(b,joints,ends,leg.lower)
  if leg.hock:
   b.rod(-DOWN*.025,DOWN*.235,.049,color,.034,5)
   _end(b,joints,ends,leg.hock)
  b.egg(DOWN*.049+F*.032,Vector3(.066,.051,.094),DARK if r.bovine else flank,5,3)
  _end(b,joints,ends,leg.foot)
