extends RefCounted
# One closed skin, six rotating links. Coordinates are local to the torso
# with +Z aft. Each joint shares a ring instead of overlapping capped rods.
const N=6
const SIDES=10
const Z=Vector3.BACK
const X=Vector3.RIGHT
const Y=Vector3.UP
const DARK=Color("372622")
const BUFF=Color("efd3a1")
const COW_RADII=[.049,.043,.036,.032,.029,.026,.024,.023,.022,.021,.020,.019,.019,.021,.034,.042,.037,.024,.001]
const CAT_RADII=[.072,.068,.065,.062,.061,.060,.059,.058,.057,.056,.055,.054,.054,.053,.052,.050,.048,.037,.001]
const PALM_RADII=[.059,.064,.079,.086,.103,.113,.125,.136,.141,.148,.151,.148,.137,.128,.113,.102,.086,.060,.001]
const DRAPE=[.39,.97,1.315,1.45,1.51,1.64]
const SLEEP_DRAPE=[.41,.98,1.29,1.38,1.38,1.33]
const CAT_DOWN=[.27,.74,.86,.62,.16,-.27]
const CAT_UP=[-.43,-1.04,-1.32,-1.50,-1.85,-2.22]
const PLUME=[-.21,-.72,-1.15,-1.55,-1.98,-2.46]
const CURL=[.49,.74,.53,.28,.09,.02]
const WRAP=[.12,.57,1.35,2.15,2.66,3.05]

static func make(r,material):
 var skeleton=Skeleton3D.new()
 skeleton.name="Tail"
 r.body.add_child(skeleton)
 skeleton.position=Vector3(0,.146,.548) if r.bovine else Vector3(0,.134,.477)
 r.tail_rig=skeleton
 var link=.141 if r.bovine else (.169 if r.cat else .189)
 r.link=link
 for i in N:
  skeleton.add_bone("Tail%d"%i)
  if i>0:skeleton.set_bone_parent(i,i-1)
  skeleton.set_bone_rest(i,Transform3D(Basis.IDENTITY,Z*(link if i else 0.)))
  r.tail.append(Transform3D.IDENTITY)
 skeleton.reset_bone_poses()
 var radius=COW_RADII if r.bovine else (CAT_RADII if r.cat else PALM_RADII)
 var vertices=PackedVector3Array()
 var normals=PackedVector3Array()
 var colors=PackedColorArray()
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 var faces=PackedInt32Array()
 for j in radius.size():
  var along=j/3.
  var left=clampi(floori(along-.5),0,N-1)
  var right=mini(N-1,left+1)
  var mix=smoothstep(.5,1.5,along-left)
  var slope=(radius[maxi(0,j-1)]-radius[mini(radius.size()-1,j+1)])/(link*2./3.)
  for k in SIDES:
   var angle=TAU*k/SIDES
   var radial=X*cos(angle)+Y*sin(angle)
   var hue=r.coat
   if r.bovine:
    # A darker, flared switch with fine variations running lengthwise.
    hue=hue.lerp(DARK,smoothstep(11.7,14.25,j+.54*sin(k*6.91)))
    hue=hue.darkened(.14*absf(cos(k*4.81)))
   elif r.cat:
    var ring=.5+.5*cos(j*PI*.55+.33*sin(angle*2.))
    hue=hue.darkened(.415*ring+.045)
    if j>=16:hue=BUFF.lerp(Color("fcf2e1"),.48)
   else:
    hue=hue.lerp(BUFF,.17+.15*sin(4.*angle+.37*j)).darkened(.31*absf(sin(k*3.77+.48*j)))
   vertices.append(radial*radius[j]+Z*(along*link))
   normals.append((radial+Z*slope).normalized())
   colors.append(hue)
   bones.append_array(PackedInt32Array([left,right,0,0]))
   weights.append_array(PackedFloat32Array([1.-mix,mix,0.,0.]))
   if j>0:
    var a=(j-1)*SIDES+k
    var b=(j-1)*SIDES+(k+1)%SIDES
    faces.append_array(PackedInt32Array([a,a+SIDES,b,b,a+SIDES,b+SIDES]))
 for k in range(1,SIDES-1):
  var end=(radius.size()-1)*SIDES
  faces.append_array(PackedInt32Array([0,k,k+1,end,end+k+1,end+k]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_BONES]=bones
 arrays[Mesh.ARRAY_WEIGHTS]=weights
 arrays[Mesh.ARRAY_INDEX]=faces
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,material)
 var hide=MeshInstance3D.new()
 hide.name="Coat"
 hide.mesh=mesh
 hide.skin=skeleton.create_skin_from_rest_transforms()
 hide.skeleton=NodePath("..")
 hide.custom_aabb=AABB(Vector3.ONE*-1.32,Vector3.ONE*2.64)
 skeleton.add_child(hide)
 r.tail_mesh=hide
 if not r.bovine:_guard_hairs(r,hide,material,radius)

# Keep the continuous core and its bounding profile for contact and LOD.
# The outer coat shares the skin and bends at the same six joints.
static func _guard_hairs(r,hide,material,radius):
 var rng=RandomNumberGenerator.new()
 rng.seed=66571
 var b=preload("res://craft.gd").new()
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 for i in (364 if r.cat else 974):
  var u=rng.randf_range(.5,16.98)
  var ring=floori(u)
  var width=lerpf(radius[ring],radius[ring+1],u-ring)
  var a=TAU*rng.randf()
  var normal=X*cos(a)+Y*sin(a)
  var across=Y*cos(a)-X*sin(a)
  var base=normal*width*.907+Z*(u*r.link/3.)
  var spread=across*rng.randf_range(.004,.013)
  var length=rng.randf_range(.034,.078) if r.cat else rng.randf_range(.071,.167)
  var reach=rng.randf_range(.012,.023) if r.cat else rng.randf_range(.024,.057)
  var tip=base+Z*length+normal*reach+across*rng.randf_range(-.017,.017)
  var tone=r.coat
  if r.cat:
   tone=tone.darkened(.226+.212*cos(u*PI*.55+.33*sin(a*2.)))
   tone=tone.lerp(BUFF,smoothstep(14.1,16.,u))
  else:
   tone=DARK.lerp(BUFF,.12+.4*rng.randf())
  var idx=b.vertices.size()
  for p in [base-spread,base+spread,tip]:
   var along=p.z/r.link
   var left=clampi(floori(along-.5),0,N-1)
   var right=mini(N-1,left+1)
   var blend=smoothstep(.5,1.5,along-left)
   bones.append_array(PackedInt32Array([left,right,0,0]))
   weights.append_array(PackedFloat32Array([1.-blend,blend,0.,0.]))
   b.vertices.append(p)
   b.normals.append(normal)
   b.colors.append(tone.lerp(BUFF,.22 if r.cat else rng.randf_range(.32,.89)) if p==tip else tone)
  b.indices.append_array(PackedInt32Array([idx,idx+2,idx+1]))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=b.vertices
 data[Mesh.ARRAY_NORMAL]=b.normals
 data[Mesh.ARRAY_COLOR]=b.colors
 data[Mesh.ARRAY_INDEX]=b.indices
 data[Mesh.ARRAY_BONES]=bones
 data[Mesh.ARRAY_WEIGHTS]=weights
 var fur=MeshInstance3D.new()
 fur.name="GuardHairs"
 fur.mesh=ArrayMesh.new()
 fur.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 fur.mesh.surface_set_material(0,material)
 fur.skin=hide.skin
 fur.skeleton=hide.skeleton
 fur.custom_aabb=hide.custom_aabb
 r.tail_rig.add_child(fur)

# Control tangents in the body frame, then convert them to relative joint
# rotations. This prevents six uses of a single angle folding the tail back
# on itself. Parallel transport keeps stripes from twisting through a turn.
static func pose(g,r,t,stand):
 var origin=Vector3.ZERO
 var frame=Basis.IDENTITY
 var rig=r.tail_rig
 for i in N:
  var u=i/5.
  var d:Vector3
  if r.bovine:
   var lag=t-i*.076
   var wave=sin(lag*4.52+.31*sin(lag*2.))
   var burst=smoothstep(.46,.93,sin(lag*1.29+.57*sin(lag*.63)))
   var sway=.056*sin(lag*1.9)+wave*burst*(.24+.61*u)+.129*r.walk*sin(r.stride*TAU-i*.43)
   var pitch=lerpf(DRAPE[i]+.045*sin(lag*2.2)*u,SLEEP_DRAPE[i],r.nap)
   var roll=lerpf(sway,1.29*u,r.nap)
   d=Basis(Z,roll)*Basis(X,pitch)*Z
  else:
   var wave=sin(t*2.04-i*.39)
   var pitch:float
   var yaw:float
   if r.cat:
    pitch=lerpf(CAT_DOWN[i],CAT_UP[i],r.tail_up)+.11*u*wave
    yaw=(.17+.43*u)*wave+.11*u*sin(t*3.61-i*.64)
    var sit=r.get("wash_sit",0.)
    pitch=lerpf(pitch,CURL[i],sit)
    yaw=lerpf(yaw,-WRAP[i]+.17*u*u*wave,sit)
   else:
    # The plume stays aloft even when the animal rises onto its haunches.
    var twitch=smoothstep(.66,.96,sin(t*3.3))*sin(t*20.-i*.38)
    pitch=PLUME[i]+r.walk*.77*u+.12*twitch-.17*stand
    yaw=.22*wave+.12*twitch
   pitch=lerpf(pitch,CURL[i]*(1. if r.cat else .69),r.nap)
   yaw=lerpf(yaw,WRAP[i],r.nap)
   d=Basis(X,-r.body.rotation.x)*Basis(Y,yaw)*Basis(X,pitch)*Z
  # Keep the fur above the local ground on uneven verges as the body
  # settles. Redirect the link instead of shortening or detaching it.
  var point=rig.to_global(origin+d*r.link)
  if point.y-r.root.position.y<r.height*.31:
   var floor_y=g.surface_height(point.x,point.z)
   var pad=(.05 if r.bovine else (.061 if r.cat else .151))*r.height
   if point.y<floor_y+pad:
    var world=rig.global_basis.orthonormalized()
    var dir=world*d
    var y=clampf(dir.y+(floor_y+pad-point.y)/(r.height*r.link),-.999,.87)
    var flat=Vector3(dir.x,0,dir.z)
    if flat.length_squared()<.0001:flat=r.root.basis.z
    d=world.inverse()*(flat.normalized()*sqrt(1.-y*y)+Y*y)
  var next=Basis(Quaternion(frame.z,d.normalized()))*frame
  rig.set_bone_pose_rotation(i,(frame.transposed()*next).get_rotation_quaternion())
  r.tail[i]=Transform3D(next,origin)
  origin+=next.z*r.link
  frame=next
 r.tail_tip=origin
