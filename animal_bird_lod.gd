extends RefCounted
# A single surface per distant bird. Its independent bones copy the real
# feeding, wing, hock and neck transforms, so there is no second flight clock.
var coat:ShaderMaterial
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const F=Vector3.FORWARD
const U=Vector3.UP
const INK=Color("18202a")
const WHITE=Color("f4f5ef")
# Pond herons are stored separately from the village flock. Their skull
# and neck are siblings and their brown mantle stays on the torso in flight.
const POND=5
const LENGTH=[.56,.49,1.24,.52,.66,.77]
const WING=[Color("25304a"),Color("70442d"),WHITE,Color("b1bbca"),Color("202e42")]
const Perched=preload("res://perching_birds.gd")
const IRIS=[Color("090b0c"),Color("ffc732"),Color("efd165"),Color("c35025"),Color("c53522")]
# Reuse the live profiles at the crown, eye, nape, keel and rump.
const SECTIONS=[[0,2,4,7,10,12,-1],[0,2,4,7,10,12,-1],[],
 [0,2,4,6,8,10,12,14,16,-1],[0,2,4,6,9,11,-1]]
const ANKLE=Vector3(0.,-.526,.008)
const FOLDED=Transform3D(Basis(X*.001,U*.001,-F*.001),Vector3.ZERO)
var shapes={}
var far_count=0

func update(g,pixels_per_meter_at_unit_distance:float):
 far_count=0
 if pixels_per_meter_at_unit_distance<=0. or not g or not "cam" in g or not is_instance_valid(g.cam):return
 if not "wildlife" in g or not g.wildlife or not "village" in g.wildlife:return
 var birds=g.wildlife.village
 if not birds or not "flock" in birds:return
 var camera=g.cam.global_transform
 _flock(birds.flock,false,camera,pixels_per_meter_at_unit_distance)
 if "egret_flock" in g:_flock(g.egret_flock,true,camera,pixels_per_meter_at_unit_distance)

func _flock(flock,pond,camera,pixels_per_meter_at_unit_distance):
 for r in flock:
  if not r is Dictionary:continue
  var body=r.get("body")
  if not is_instance_valid(body) or not body.visible:continue
  # Use axial depth so the same animal has the same quality at both edges
  # of the screen, even on the wide lens. Off-axis Euclidean range would
  # downshift animals too early. Screen size includes species scale.
  var depth=(camera.origin-body.global_position).dot(camera.basis.z)
  if depth< -1.6:continue
  var state=r.get("a9_bird")
  if state==null:
   if not r.has_all(["torso","legs","wings","neck"]):continue
   if pond and not r.has("head"):continue
   var kind=POND if pond else r.get("kind",-1)
   if kind<0 or (not pond and kind>=POND):continue
   var extent=body.scale.y*LENGTH[kind]
   var enter=65. if kind==2 else 41.
   if depth*enter<=extent*pixels_per_meter_at_unit_distance:continue
   state=_build(r,kind)
   r.a9_bird=state
  if state.is_empty():continue
  var limit=state.exit if state.far else state.enter
  var far=depth*limit>state.extent*pixels_per_meter_at_unit_distance
  if state.far!=far:
   for i in state.parts.size():
    state.parts[i].layers=0 if far else state.masks[i]
   state.proxy.visible=far
   state.far=far
  if far:
   far_count+=1
   _sync(r,state)

func _sync(r,s):
 var rig:Skeleton3D=s.rig
 rig.set_bone_pose(0,r.torso.transform)
 rig.set_bone_pose(1,r.legs.transform)
 var open=r.wings[0].visible
 if open or s.open:
  for index in 2:
   var wing=r.wings[index]
   rig.set_bone_pose(2+index,wing.transform if wing.visible else FOLDED)
  s.open=open
 if s.pond:
  # The head moves during both flight and the feeding strike. Fit the
  # low neck from its shoulder to that same socket, including the yaw.
  var neck=r.neck.transform
  var end=neck.affine_inverse()*r.head.position
  var turn=atan2(end.z,end.y)-atan2(-.136,.18)
  var stretch=end.length()/Vector3(0.,.18,-.136).length()
  neck.basis=neck.basis*Basis(X,turn).scaled_local(Vector3(1.,stretch,stretch))
  rig.set_bone_pose(4,neck)
  rig.set_bone_pose(5,r.head.transform)
 elif r.neck:
  # Match the flight fold even though the near bird uses a blend shape.
  # Map the relaxed neck's upper endpoint onto the live skull attachment.
  var neck=r.neck.transform
  var end=s.head.position
  var y=sqrt(maxf(.001,end.length_squared()-.155*.155))
  var turn=atan2(end.z,end.y)-atan2(-.155,y)
  neck.basis=neck.basis*Basis(X,turn).scaled_local(Vector3(1.,y/.54,1.))
  rig.set_bone_pose(4,neck)
  rig.set_bone_pose(5,r.neck.transform*s.head.transform)
  var toe=Basis(X,-1.44*smoothstep(.09,.77,-r.legs.rotation.x/1.49))
  rig.set_bone_pose(6,r.legs.transform*Transform3D(toe,ANKLE-toe*ANKLE))
 else:
  # The small birds can look around while perched. Keep the same skull
  # pivot and drop their folded coverts while the fans are open.
  rig.set_bone_pose(4,r.torso.transform*r.gaze.get_bone_pose(1) if r.has("gaze") else r.torso.transform)
  rig.set_bone_pose(5,FOLDED if open else r.torso.transform)

func _build(r,kind):
 # Retain the full bird if its skeleton has been replaced by a different
 # layout. Newer or independently authored rigs should not lose their parts.
 var wader=kind==2
 var pond=kind==POND
 if r.wings.size()!=2:return {}
 var parts=[r.torso,r.legs,r.wings[0],r.wings[1]]
 if pond:
  parts.append_array([r.neck,r.head])
 elif wader:
  if not r.neck or r.neck.get_child_count()!=2:return {}
  parts.append_array(r.neck.get_children())
 elif r.neck:return {}
 var masks=[]
 for part in parts:
  if not part is MeshInstance3D:return {}
  masks.append(part.layers)
 if r.body.get_child_count()!= (6 if pond else (5 if wader else 4)):return {}
 var skeleton=Skeleton3D.new()
 skeleton.name="A9 distant bird"
 skeleton.set_meta("a9_proxy",true)
 for i in (7 if wader else 6):skeleton.add_bone("Part%d"%i)
 if not shapes.has(kind):shapes[kind]=_shape(kind)
 var proxy=MeshInstance3D.new()
 proxy.material_override=coat
 proxy.name="A9 flock silhouette"
 proxy.set_meta("a9_proxy",true)
 proxy.layers=r.torso.layers
 proxy.mesh=shapes[kind]
 proxy.skin=skeleton.create_skin_from_rest_transforms()
 proxy.skeleton=NodePath("..")
 var bound=1.17 if wader else (.57 if pond else .49)
 proxy.custom_aabb=AABB(Vector3.ONE*-bound,Vector3.ONE*bound*2.)
 proxy.hide()
 skeleton.add_child(proxy)
 r.body.add_child(skeleton)
 return {"parts":parts,"masks":masks,"rig":skeleton,"proxy":proxy,"open":true,"far":false,
  "head":r.neck.get_child(0) if wader else null,
  "pond":pond,"extent":r.body.scale.y*LENGTH[kind],
  "enter":65. if wader else 41.,"exit":80. if wader else 52.}

# A closed tapered shaft without caps. The shafts end inside plumage or
# taper to a point and only subtend a few pixels at this distance.
func _shaft(b,a,z,radius,tip,hue,sides=4):
 var axis=(z-a).normalized()
 var side=axis.cross(X)
 var n=X
 for j in range(1,sides+1):
  var m=X*cos(j*TAU/sides)+side*sin(j*TAU/sides)
  b.face(a+n*radius,a+m*radius,z+m*tip,z+n*tip,hue)
  n=m

# Horizontal sections, bottom pole to crown. Every ring shares normals with
# the next so the breast, neck and head read as one outline at 40 pixels.
# Rows are height, front Z, rear Z, half width and pigment.
func _contour(b,rows,n=8):
 var base=b.vertices.size()
 for i in rows.size():
  var row=rows[i]
  var pole=i==0 or i==rows.size()-1
  for j in (1 if pole else n):
   var phi=j*TAU/n
   var q=Vector3(row[3]*cos(phi),row[0],lerpf(row[1],row[2],.5+.5*sin(phi)))
   b.vertices.append(q)
   b.normals.append(-U if not i else U)
   var hue=row[4]
   if row.size()>5:
    hue=hue.lerp(row[5],smoothstep(-.72,.68,sin(phi)))
   b.colors.append(hue)
 var top=b.vertices.size()-1
 for ring in rows.size()-2:
  var offset=base+1+ring*n
  for j in n:
   var k=offset+j
   var right=offset+(j+1)%n
   var lower=k-n if ring>0 else base
   var higher=k+n if k+n<top else top
   var across=b.vertices[right]-b.vertices[offset+(j+n-1)%n]
   b.normals[k]=(b.vertices[higher]-b.vertices[lower]).cross(across).normalized()
   if lower==base:b.indices.append_array(PackedInt32Array([base,right,k]))
   b.indices.append_array(PackedInt32Array([k,right,higher]))
   if higher!=top:b.indices.append_array(PackedInt32Array([higher,right,right+n]))

func _body(b,kind):
 if kind==2:
  _contour(b,[[-.134,-.057,-.057,0.,Color("c1cbd0")],[-.107,-.178,.092,.091,WHITE],
   [-.041,-.251,.309,.136,WHITE],[.037,-.247,.221,.128,WHITE],
   [.111,-.161,.147,.101,WHITE],[.138,-.03,-.03,0.,WHITE]])
  _tail(b,.356,-.08,.087,.056,WHITE)
  return
 var rows=[]
 for index in SECTIONS[kind]:
  var row=Perched.PROFILES[kind][index]
  var front=Color(row[4])
  var rear=Color(row[5])
  if kind==3:
   if index==8:front=Color("885c88")
   if index==10:rear=Color("248575")
  rows.append([row[0],row[1],row[2],row[3],front,rear])
 _contour(b,rows)
 var eye=Perched.EYE[kind]
 var tip=Perched.TIP[kind]
 var base=Vector3(0.,eye.y-.004,eye.z-.015)
 _shaft(b,base,tip,.012 if kind==3 else .017,.002,Perched.BILL[kind])
 if kind==3:_shaft(b,base+U*.005,base.lerp(tip,.47)+U*.008,.01,.008,Color("eee3cf"))
 var tail=Perched.TAIL[kind]
 _tail(b,tail.z,tail.y,.047,.043,Color("525764") if kind==3 else WING[kind])
 for side in [-1.,1.]:
  var at=Vector3(side*(eye.x-.001),eye.y,eye.z)
  var size=.012 if kind==1 else .008
  var across=Vector3(-.38,0.,-side)*size
  b.face(at+U*size,at+across,at-U*size,at-across,IRIS[kind])
  if kind==1:
   at+=X*.001*side
   b.face(at+U*.007,at+across*.61,at-U*.007,at-across*.61,INK)

# Sample the same shoulder as the larger model. The bars are the pigment
# of the two corresponding strips and cannot detach as the torso turns.
func _cover(b,side,kind):
 var tint=WING[kind]
 var last=[]
 var steps=[.02,.255,.56,.79,.98]
 if kind==3:steps=[.02,.255,.51,.60,.69,.78,.98]
 for i in steps.size():
  var t=steps[i]
  var row=[]
  for v in [0.,.5,1.]:
   var u=t-(.193*v+.035*sin(v*PI))*smoothstep(0.,.5,t)*(1.-smoothstep(.81,1.,t))
   var p=Perched._cover_point(kind,side,u,v)
   p.x+=side*.005
   row.append(p)
  if i:
   var hue=tint
   if kind==3 and i in [3,5]:hue=INK
   elif kind==1 and i==3:hue=Color("e2ceb3")
   elif t>.9:hue=tint.darkened(.23)
   for j in 2:
    var start=b.normals.size()
    if side>0.:b.face(last[j],row[j],row[j+1],last[j+1],hue)
    else:b.face(row[j],last[j],last[j+1],row[j+1],hue)
    for k in 4:b.normals[start+k]=Vector3(side,1.-(j+int(k>=2)),t-.5).normalized()
  last=row
 var point=Vector3(.027*side,-.066,.186 if kind==1 else .214)
 var edge=Vector3(side*.034,-.084,.123)
 var primary=Vector3(side*.038,-.021,.062)
 var hue=Color("555c6a") if kind==3 else Color("252638")
 b.face(primary,point-U*.01,edge,Vector3(side*.05,-.051,.032),hue)
 b.face(primary,Vector3(side*.031,-.011,.12),point,point-U*.01,hue)

func _tail(b,z,y,w,t,hue):
 var base=Vector3(0.,-.004,.073)
 var end=Vector3(0.,y,z)
 var ridge=base.lerp(end,.78)
 b.face(base-X*w,ridge-X*t,ridge+X*t,base+X*w,hue)
 b.face(ridge-X*t,end-X*t*.8,end+X*t*.8,ridge+X*t,hue.darkened(.17))
 for side in [-1.,1.]:
  var offset=X*side
  b.face(base+offset*w,ridge+offset*t,end+offset*t*.8-U*.008,base+offset*w-U*.022,hue)

func _legs(b,kind):
 var wader=kind==2
 var toes=Perched.FOOT[kind]
 for side in [-1.,1.]:
  var toe=ANKLE+X*.047*side if wader else Vector3(.028*side,-.145,.004+side*.009)
  var joint=Vector3(.05*side,-.27,.05) if wader else Vector3(.032*side,-.09,.034+side*.005)
  if wader:_shaft(b,X*side*.047,joint,.015,.01,INK,3)
  else:_shaft(b,Vector3(.034*side,-.022,-.018),joint,.013,.007,toes,3)
  _shaft(b,joint,toe,.01 if wader else .008,.006,INK if wader else toes,3)
  if wader:continue
  var reach=.047
  b.face(toe-X*.009-F*.014,toe+X*.009-F*.014,toe+F*reach+X*.005,toe+F*reach-X*.005,toes)

func _wing(b,kind,out):
 var wader=kind==2
 var span=.973 if wader else Perched.SPAN[kind]
 var rows=[[0.,0.,-.081,.136],[.38,-.008,-.124,.163],[.64,-.019,-.104,.146],
  [.80,-.033,-.074,.110],[.94,-.05,-.027,.070],[1.,-.058,-.003,.028]]
 if wader:
  rows=[[0.,0.,-.17,.28],[.4,.012,-.13,.354],[.63,.0,-.15,.329],
   [.81,-.032,-.134,.193],[.95,-.077,-.114,.042],[1.,-.103,-.113,-.054]]
 var a
 var z
 for j in rows.size():
  var row=rows[j]
  var start=out*(span*row[0])+U*row[1]
  var leading=start+Vector3.BACK*row[2]
  var trailing=start+Vector3.BACK*row[3]
  if j:
   var hue=WING[kind]
   if not wader and j>=4:hue=Color("303747") if kind==3 else INK
   elif kind==1 and j==3:hue=WHITE
   if out.x<0.:b.face(a,leading,trailing,z,hue)
   else:b.face(z,trailing,leading,a,hue)
  a=leading
  z=trailing

func _pond_part(b,part):
 var ochre=Color("c88d56")
 var olive=Color("92813b")
 var cream=Color("f0d9ae")
 var brown=Color("87503d")
 match part:
  0:
   _contour(b,[[-.098,0.,0.,0.,WHITE],[-.064,-.116,.12,.073,cream,WHITE],
    [0.,-.188,.247,.104,cream,brown],[.067,-.141,.202,.079,ochre,brown],
    [.091,-.04,-.04,0.,brown]])
  1:
   for side in [-1.,1.]:
    var ankle=Vector3(.032*side,-.15,.041)
    var toe=Vector3(.036*side,-.28,.012)
    _shaft(b,X*side*.027,ankle,.011,.007,olive,3)
    _shaft(b,ankle,toe,.007,.005,olive,3)
    _shaft(b,toe,toe+F*.074,.008,.003,olive,3)
  2,3:
   # Both species use the same primary feather profile. The live transform
   # includes the shorter span of a pond heron.
   _wing(b,2,X*(-1. if part==2 else 1.))
  4:
   _contour(b,[[-.04,0.,0.,0.,cream],[0.,-.087,.05,.047,cream,ochre],
    [.048,-.12,-.043,.038,cream,ochre],[.117,-.094,-.04,.026,cream,ochre],
    [.162,-.111,-.06,.024,cream,ochre],[.18,-.158,-.09,.027,ochre],[.18,-.136,-.136,0.,ochre]],6)
  5:
   _contour(b,[[-.035,0.,0.,0.,cream],[0.,-.057,.059,.037,cream,ochre],
    [.029,-.034,.036,.023,ochre],[.038,0.,0.,0.,ochre]],6)
   _shaft(b,F*.031,F*.109-U*.012,.013,.006,Color("f2ac38"))
   _shaft(b,F*.109-U*.012,F*.155-U*.018,.006,.001,INK)

func _shape(kind):
 var b=Craft.new()
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 var wader=kind==2
 var starts=[]
 for part in (7 if wader else 6):
  starts.append(b.vertices.size())
  if kind==POND:
   _pond_part(b,part)
   continue
  if part>=4 and not wader:
   if part==5:
    for side in [-1.,1.]:_cover(b,side,kind)
   continue
  match part:
   0:_body(b,kind)
   1:_legs(b,kind)
   2,3:_wing(b,kind,X*(-1. if part==2 else 1.))
   4:
    _contour(b,[[-.028,0.,0.,0.,WHITE],[0.,-.083,.083,.069,WHITE],
     [.18,-.16,-.072,.043,WHITE],[.31,-.111,-.048,.032,WHITE],[.405,-.074,-.01,.031,WHITE],
     [.485,-.112,-.046,.03,WHITE],[.54,-.187,-.123,.028,WHITE],[.56,-.155,-.155,0.,WHITE]],6)
   5:
    _contour(b,[[-.05,0.,0.,0.,WHITE],[-.028,-.061,.06,.038,WHITE],
     [0.,-.081,.081,.046,WHITE],[.038,-.048,.048,.032,WHITE],[.05,0.,0.,0.,WHITE]],6)
    _shaft(b,F*.046+U*.003,F*.206-U*.013,.014,.001,INK)
   6:
    for side in [-1.,1.]:
     var toe=ANKLE+X*.047*side
     b.face(toe-X*.009-F*.014,toe+X*.009-F*.014,toe+F*.108+X*.005,toe+F*.108-X*.005,Color("e1c345"))
 bones.resize(4*b.vertices.size())
 weights.resize(bones.size())
 starts.append(b.vertices.size())
 for part in starts.size()-1:
  for j in range(starts[part],starts[part+1]):
   bones[j*4]=part
   weights[j*4]=1.
   if part==0 and not wader and kind!=POND:
    var p=b.vertices[j]
    var turn=smoothstep(.052,Perched.EYE[kind].y-.018,p.y)*smoothstep(.018,.091,-p.z)
    bones[j*4+1]=4
    weights[j*4]=1.-turn
    weights[j*4+1]=turn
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
