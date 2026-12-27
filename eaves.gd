extends RefCounted

# One draw for the open pans of the nearest clay roofs. Heights and pan
# spacing follow land.house, scenery._roof and campus_rooms._roof.
const PAN=preload("res://tiled_roof.gd").PAN
const LIMITS=[48,88,164]
const U=Vector3.UP
var material=ShaderMaterial.new()
var batch:MultiMesh
var focus=Vector3.INF
var level=-1
var age=0.
var sites=[]
var cache={}
var placed=0

func _geometry():
 var mesh=ArrayMesh.new()
 var p=PackedVector3Array()
 var tex=PackedVector2Array()
 var idx=PackedInt32Array()
 # A tapered stream sampled at equal time intervals, a ground footprint
 # and six small ballistic ejecta. XZ encodes the glyph, Y is flight time.
 for part in range(-1,7):
  var n=12 if part==-1 else 1
  var first=p.size()
  for i in n+1:
   for s in [-1.,1.]:
    p.append(Vector3(s,float(i)/n,float(part)))
    tex.append(Vector2(s,float(i)/n))
   if i<n:
    for k in [0,1,2,2,1,3]:idx.append(first+i*2+k)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=p
 arrays[Mesh.ARRAY_TEX_UV]=tex
 arrays[Mesh.ARRAY_INDEX]=idx
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

func _setup(g):
 if batch:return
 material.shader=preload("res://eaves.gdshader")
 batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=_geometry()
 batch.instance_count=LIMITS.back()
 batch.visible_instance_count=0
 var node=MultiMeshInstance3D.new()
 node.name="TileRunoff"
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.extra_cull_margin=6.
 node.multimesh=batch
 node.material_override=material
 g.add_child(node)

func prime(g):
 _setup(g)
 if placed:return
 material.set_shader_parameter("flow",0.)
 batch.set_instance_transform(0,Transform3D(Basis.IDENTITY,g.cam.to_global(Vector3(0.,1.,-3.))))
 batch.set_instance_custom_data(0,Color(.2,.4,.3,.2))
 batch.visible_instance_count=1

func finish_prime():
 if batch:batch.visible_instance_count=placed

func _roof(frame:Transform3D,w:float,d:float,h:float):
 var local=frame.affine_inverse()*focus
 if absf(local.x)>w+18. or absf(local.z)>d+18.:return
 for s in [-1.,1.]:
  _edge(frame*Vector3(0.,h-.031,d*s),frame.basis.x*s,w)
  _edge(frame*Vector3(w*s,h-.031,0.),-frame.basis.z*s,d)

func _edge(mid:Vector3,axis:Vector3,span:float):
 var count=roundi(2.*span/PAN)
 var out=axis.cross(U)
 # Prefer the visible eave when outdoors. Both sides can be seen from
 # underneath the ridge. Long school blocks are clipped to nearby pans.
 var rel=focus-mid
 if rel.dot(out)<-6.6:return
 var step=2.*span/count
 var along=rel.dot(axis)
 var rank=mid+axis*clampf(along,-span,span)
 var dist=rank.distance_squared_to(focus)
 if dist>18.*18.:return
 var ix=clampi(floori((along+span)/step),0,count-1)
 var stride=3 if level<2 else 2
 for i in range(0,count,stride):
  if absi(i-ix)*step>11.:continue
  var at=mid+axis*((i+.54)*step-span)+out*.016
  var ds=at.distance_squared_to(focus)
  if ds>18.*18.:continue
  sites.append([ds,at,axis,out])

func _rebuild(g,observer,tier):
 focus=observer
 level=tier
 sites.clear()
 for i in g.house_sites.size():
  var rot=Basis(U,g.VILLAGE_PLAN[i][2]*PI*.5)
  _roof(Transform3D(rot,g.house_sites[i]),5.,4.1,3.145)
 for h in g.households.near:
  if h.index<1000:continue
  # The regional household frame starts at the raised inner floor.
  var frontage=g.frontages[h.index-1000]
  _roof(h.frame,4.77,3.65,frontage.eave_y-.245)
 _roof(Transform3D(Basis.IDENTITY,Vector3(-30.,0.,-48.65)),20.4,4.95,3.623)
 _roof(Transform3D(Basis.IDENTITY,Vector3(-40.5,0.,-34.4)),8.8,4.,3.623)
 sites.sort_custom(func(a,b):return a[0]<b[0])
 var keep={}
 placed=mini(sites.size(),LIMITS[level])
 for i in placed:
  var s=sites[i]
  var at=s[1]
  var key=at
  var source=cache.get(key)
  if not source:
   var r=RandomNumberGenerator.new()
   r.seed=hash(key)
   var custom=Color(r.randf(),r.randf(),r.randf(),r.randf())
   var end=at+s[3]*(.055+.105*custom.b)
   var drop=at.y-g.surface_height(end.x,end.z)-.012
   source=[Transform3D(Basis(s[2],U*clampf(drop,.1,6.),s[3]),at),custom]
  keep[key]=source
  batch.set_instance_transform(i,source[0])
  batch.set_instance_custom_data(i,source[1])
 cache=keep
 batch.visible_instance_count=placed

func tick(g,dt):
 var rate=g.monsoon.roof_flow
 if rate<.008:
  if placed:
   batch.visible_instance_count=0
   placed=0
   focus=Vector3.INF
  return
 _setup(g)
 var detail=int(g.water_mat.get_shader_parameter("water_detail"))
 var observer=g.actor.global_position
 if focus.distance_squared_to(observer)>2.25 or detail!=level:_rebuild(g,observer,detail)
 if placed==0:return
 age+=dt
 material.set_shader_parameter("flow",rate)
 material.set_shader_parameter("clock",age)
 material.set_shader_parameter("light",.25+.75*smoothstep(-.14,.32,g.atmosphere.sun_axis.y))
