extends RefCounted
# Continuous skin over the existing gameplay rig. Three pose bones
# and one corrective bone per limb. The artwork follows the solved
# local joint frames and never drives gameplay IK.
const N=24
const ARM=.284
const LEG=.355
static var material:StandardMaterial3D

# Keep the original MeshInstance pivot type, even with no rigid geometry.
static func pivot(b,parent,at):
 if not b.vertices.is_empty():return b.flush(parent,at)
 var node=MeshInstance3D.new()
 parent.add_child(node)
 node.position=at
 return node

# The ordinary pose and action layers both write to the IK nodes. Sample
# once more after the rain/dining/swimming layers, before the renderer.
# Keep only the node references, not a cyclic reference to the cast record.
class FinalPose extends Skeleton3D:
 var limbs=[]
 func _process(_dt):
  if is_visible_in_tree():
   solve(false)
 func solve(force:bool):
  for chain in limbs:
   var u:Transform3D=chain.upper.transform
   var local:Transform3D=chain.lower.transform
   if not force and u==chain.last_upper and local==chain.last_lower:continue
   chain.last_upper=u
   chain.last_lower=local
   var l=u*local
   var a=u.basis.orthonormalized()
   var b=l.basis.orthonormalized()
   var mid=Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(),.5))
   # Include twist, but keep the joint cross section perpendicular to the
   # true bend bisector even when a reaching palm is strongly pronated.
   var axis=a.y+b.y
   if axis.length_squared()>.0001:
    mid=Basis(Quaternion(mid.y.normalized(),axis.normalized()))*mid
   set_bone_pose(chain.base,u)
   set_bone_pose(chain.base+1,Transform3D(mid,l.origin))
   set_bone_pose(chain.base+2,l)
   # Flex follows the angle between limb axes, independent of wrist twist.
   # A fourth bone gives local volume only to the central muscle belly.
   var bend=1.-clampf(a.y.dot(b.y),-1.,1.)
   var load=chain.tone*smoothstep(.08,1.35,bend)
   var correction=u if chain.arm else l
   var dilate=Vector3(.13,0.,.115) if chain.arm else Vector3(.075,0.,.066)
   var pull=Vector3(0.,.012,-.011) if chain.arm else Vector3(0.,.004,.003)
   correction.origin+=correction.basis*pull*load
   correction.basis=correction.basis.scaled_local(Vector3.ONE+dilate*load)
   set_bone_pose(chain.base+3,correction)

# Ankle-local sections, from the heel to the metatarsal heads. The two
# pressure points stay on the existing barefoot contact plane at -61 mm.
static func bare_foot(b,p,side):
 var rows=[
  [.060,.004,.005,-.039,-.029,0.],[.056,.021,.021,-.049,-.009,0.],
  [.045,.032,.033,-.058,.013,0.],[.028,.037,.038,-.061,.027,.001],
  [.008,.038,.039,-.061,.032,.002],[-.011,.036,.040,-.059,.030,.003],
  [-.031,.034,.041,-.056,.024,.004],[-.053,.034,.044,-.055,.014,.006],
  [-.073,.038,.049,-.056,.003,.006],[-.094,.046,.053,-.060,-.004,.004],
  [-.110,.052,.054,-.061,-.009,.002],[-.124,.054,.051,-.060,-.016,0.],
  [-.139,.049,.038,-.057,-.024,-.004],[-.149,.036,.024,-.053,-.03,-.010],
  [-.155,.006,.006,-.046,-.04,-.022]]
 var width=lerpf(1.,[1.,.91,1.06,1.08,1.][p.build],.64)
 var rings=[]
 var dyes=[]
 for row in rows:
  var ring=PackedVector3Array()
  var colours=PackedColorArray()
  for i in N:
   var theta=TAU*i/N
   var x=sin(theta)
   var y=cos(theta)
   var inner=maxf(0.,-x*side)
   var arch=_bell(row[0],-.054,.067)*inner
   var lift=.017*arch*(1.-maxf(y,0.))
   var u=x*(row[1] if x*side<0. else row[2])+side*row[5]
   var v=lerpf(row[3],row[4],(1.+signf(y)*pow(absf(y),.83))*.5)+lift
   ring.append(Vector3(u*width,v,row[0]))
   var light=.95+.085*y-.126*arch-.1*_bell(row[0],-.143,.023)
   colours.append(Color(p.skin.r*light,p.skin.g*light,p.skin.b*light))
  rings.append(ring)
  dyes.append(colours)
 var prev_normals=[]
 for j in rows.size():
  var normals=[]
  var lo=rings[maxi(j-1,0)]
  var hi=rings[mini(j+1,rows.size()-1)]
  var ring=rings[j]
  for k in N:
   var n=(ring[(k+1)%N]-ring[k-1]).cross(hi[k]-lo[k]).normalized()
   normals.append(n)
  if j:
   for k in N:
    var h=(k+1)%N
    var start=b.vertices.size()
    b.face(lo[k],lo[h],ring[h],ring[k],p.skin)
    b.normals[start]=prev_normals[k]
    b.normals[start+1]=prev_normals[h]
    b.normals[start+2]=normals[h]
    b.normals[start+3]=normals[k]
    b.colors[start]=dyes[j-1][k]
    b.colors[start+1]=dyes[j-1][h]
    b.colors[start+2]=dyes[j][h]
    b.colors[start+3]=dyes[j][k]
  prev_normals=normals
 # Taper and stagger the digits. The nail bed rests nearly flush.
 for k in 5:
  var toe_width=[.014,.0115,.0105,.0094,.0086][k]*width
  var height=.0125-.0011*k
  var length=.025-.0024*k
  var center=Vector3(side*[-.039,-.015,.006,.025,.042][k]*width,-.055+height,-.155+.0017*k*k)
  b.egg(center,Vector3(toe_width,height,length),p.skin,12,7)
  var nail=p.skin.lerp(Color("e4b3a0"),.34)
  b.egg(center+Vector3(0.,height*.887,-.34*length),Vector3(toe_width*.63,.00145,length*.30),nail,9,5)

static func profile(p,arm:bool):
 var age=smoothstep(48.,78.,float(p.age))
 var youth=1.-smoothstep(6.,18.,float(p.age))
 var volume=[1.,.86,1.11,1.16,1.08][p.build]
 if p.female:volume*=.92
 volume*=1.-.057*youth
 # Axial distance, half-width, front and rear radius, forward shift.
 if arm:
  var exposed=p.top in [2,8]
  var rows=[
   [-.075,.003,.004,.004,0.],[-.067,.037,.039,.040,0.],
   [-.049,.059,.057,.059,0.],[-.026,.072,.068,.070,0.],
   [.004,.077,.073,.075,0.],[.034,.075,.071,.074,.001],
   [.065,.067,.066,.069,.001],[.089,.060,.063,.066,.001],
   [.113,.057,.063,.065,.002],[.141,.057,.064,.064,.004],
   [.162,.056,.064,.062,.005],[.190,.052,.060,.058,.004],
   [.216,.046,.052,.050,.003],[.240,.042,.044,.045,0.],
   [.259,.041,.039,.043,-.002],[.274,.043,.037,.043,-.003],
   [.284,.043,.037,.044,-.003],[.296,.042,.041,.043,-.001],
   [.313,.044,.047,.045,.001],[.336,.047,.052,.049,.002],
   [.357,.046,.051,.049,.003],[.381,.043,.047,.045,.003],
   [.407,.039,.042,.041,.002],[.439,.033,.037,.037,.001],
   [.465,.029,.034,.034,0.],[.487,.027,.032,.033,0.],
   [.499,.028,.033,.034,0.],[.511,.029,.032,.034,0.],
   # Round the forearm under the wrist so a turned fist never exposes
   # the inside of a cut cylinder. Keep the original 514 mm wrist pivot.
   [.516,.027,.031,.032,0.],[.522,.023,.026,.027,0.],
   [.527,.016,.018,.019,0.],[.530,.007,.008,.009,0.]]
  if p.top in [3,6]:rows=rows.slice(21)
  for r in rows:
   var d=r[0]
   var soft=1.-smoothstep(.20,.48,d)
   var scale=volume*(1.-.08*age*soft-.035*youth*soft)
   if not exposed and d<0.:
    # Fit inside the existing cap, including on lean/child profiles.
    r[0]*=.80*minf(1.,scale)
   r[1]*=scale
   r[2]*=scale
   r[3]*=scale
  return rows
 # Two heads of the calf end at different heights. Below them the leg
 # narrows towards the Achilles tendon, then widens at the ankle bones.
 var rows=[
  [.215,.062,.065,.066,0.],[.267,.071,.073,.069,0.],
  [.292,.067,.069,.064,.001],[.315,.061,.062,.059,.002],
  [.334,.058,.057,.055,.003],[.346,.057,.055,.052,.004],
  [.355,.057,.054,.051,.004],[.366,.056,.053,.052,.004],
  [.381,.054,.050,.053,.002],[.398,.052,.049,.055,-.002],
  [.420,.052,.048,.060,-.004],[.444,.055,.048,.066,-.007],
  [.466,.056,.047,.069,-.008],[.487,.054,.046,.067,-.008],
  [.508,.051,.044,.062,-.007],[.536,.045,.041,.054,-.006],
  [.563,.039,.039,.044,-.004],[.592,.034,.036,.038,-.003],
  [.622,.030,.034,.034,-.002],[.646,.028,.033,.032,-.002],
  [.665,.029,.033,.033,-.002],[.681,.031,.033,.035,-.001],
  [.696,.031,.034,.036,0.],[.709,.032,.036,.037,.001],
  [.721,.033,.038,.037,.002]]
 var build=lerpf(1.,volume,.64)
 for r in rows:
  var scale=build*(1.-.064*age-.05*youth)
  if r[0]<.30:scale=lerpf(1.,scale,smoothstep(.23,.30,r[0]))
  r[1]*=scale
  r[2]*=scale
  r[3]*=scale
 return rows

# Compact support ensures neighbouring landmarks blend without sharp seams.
static func _bell(d:float,centre:float,width:float)->float:
 var a=(d-centre)/width
 var h=maxf(0.,1.-a*a)
 return h*h

static func _definition(p)->float:
 var amount=[.74,.81,.86,.42,1.][p.build]
 if p.female:amount*=.76
 return amount*lerpf(.32,1.,smoothstep(9.,22.,float(p.age)))*(1.-.25*smoothstep(52.,78.,float(p.age)))

static func weights(d:float,joint:float,zone:float)->Vector3:
 # The central ring rides entirely on the bisector, avoiding the
 # volume collapse of blending two oppositely rotated joint frames.
 var t=(d-joint)/zone
 if t<=0.:
  var u=smoothstep(-1.,0.,t)
  return Vector3(1.-u,u,0.)
 var u=smoothstep(0.,1.,t)
 return Vector3(0.,1.-u,u)

static func _tube(data,rows,origin,base:int,joint:float,zone:float,p,arm:bool,side:float):
 var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
 var colours:PackedColorArray=data[Mesh.ARRAY_COLOR]
 var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
 var weight:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
 var start=vertices.size()
 var rings=[]
 var seed=float(posmod(int(p.seed),97))*.37
 var tone=_definition(p)
 var open=p.top in [2,8]
 var shade=PackedColorArray()
 var flex=PackedFloat32Array()
 var phases=[]
 for k in N:
  var theta=TAU*k/N
  phases.append(Vector3(sin(theta),cos(theta),sin(theta*3.+seed)))
 for r in rows:
  var ring=PackedVector3Array()
  var d:float=r[0]
  var w=r[1]
  # Compute the longitudinal profiles once per ring. Local -Z is the
  # inside of a bending arm and the front of a bending knee.
  var cap=_bell(d,.021,.103)
  var biceps=_bell(d,.158,.092)
  var triceps=_bell(d,.139,.117)
  var elbow=_bell(d,.283,.031)
  var flexors=_bell(d,.349,.091)
  var tendons=_bell(d,.438,.074)
  var patella=_bell(d,.346,.047)
  var shin=_bell(d,.493,.181)
  var calf_in=_bell(d,.479,.102)
  var calf_out=_bell(d,.454,.084)
  for k in N:
   var s:float=phases[k].x
   var c:float=phases[k].y
   var outside=s*side
   var lateral=maxf(0.,outside)
   var medial=maxf(0.,-outside)
   var front=maxf(0.,c)
   var rear=maxf(0.,-c)
   var depth=r[2] if c>0. else r[3]
   var x=w*s
   var z=-c*depth-r[4]
   var gain=1.+.012*phases[k].z
   var warm=0.
   var contraction=0.
   if arm:
    var show=1. if open else smoothstep(.16,.234,d)
    var muscle=show*tone
    # Outer shoulder sweeps down into the insertion on the humerus.
    x+=side*muscle*(.007*cap*lateral-.003*_bell(d,.112,.04)*lateral)
    z+=muscle*(.006*triceps*rear-.009*biceps*front*front)
    x+=s*muscle*(.005*triceps*rear+.003*biceps*front)
    # Bony tip on the back of the elbow, epicondyles either side.
    z+=.009*elbow*rear*rear
    x+=.004*elbow*s*s*s
    var radial=maxf(0.,outside*.86+c*.5)
    var roll=radial*radial*flexors
    x+=side*tone*(.008*roll-.004*flexors*medial)
    z-=tone*(.006*roll+.003*flexors*front)
    x+=.003*s*_bell(d,.496,.014)*absf(s)
    var groove=_bell(outside,.75,.3)*front
    gain+=muscle*(.066*cap*lateral+.057*biceps*front-.088*groove*(biceps+triceps))
    gain-=.12*muscle*_bell(d,.103+.028*lateral,.042)*(.35+.65*lateral)
    gain+=tone*(.069*roll-.067*flexors*groove+.036*tendons*front)
    gain-=.115*elbow*(.44+.56*front)+.09*medial*_bell(d,.085,.142)
    var cuff=[.198,.258,-1.,.459,.149,.225,.459,.150,-1.][p.top]
    gain-=.16*_bell(d,cuff+.004,.040)
    warm=.081*elbow+.028*flexors
    contraction=biceps*show*(.16+.84*front)
   else:
    # Broad kneecap over a narrow tendon, shin offset slightly inward.
    var crest=maxf(0.,c*.985-outside*.17)
    var ridge=crest*crest*crest*crest
    z-=.012*patella*front*front*front+.006*shin*ridge*ridge
    x+=.004*patella*s*s*s
    var twin=calf_in*medial+calf_out*lateral
    x+=tone*s*(.010*twin+.003*shin*front)
    z+=tone*rear*(.013*twin+.006*calf_in)
    z+=.004*rear*rear*_bell(d,.607,.099)
    x+=s*s*s*.007*_bell(d,.677+.009*outside,.022)
    gain+=.073*patella*front-.115*_bell(d,.384,.03)*front
    gain+=tone*(.078*ridge*shin+.07*twin-.072*calf_in*rear*rear)
    gain-=.12*rear*_bell(d,.358,.055)+.085*medial*shin
    gain-=.14*_bell(d,.277 if p.bottom==8 else .31,.04)
    warm=.076*patella+.048*_bell(d,.68,.033)
    contraction=(.3*calf_out+.7*calf_in)*rear
   ring.append(origin+Vector3(x,-d,z))
   flex.append(contraction)
   shade.append(Color(p.skin.r*(gain+warm*.30),p.skin.g*(gain-warm*.55),p.skin.b*(gain-warm*.74)).clamp())
  rings.append(ring)
 for i in rows.size():
  var row=rows[i]
  var ring:PackedVector3Array=rings[i]
  var prev:PackedVector3Array=rings[maxi(0,i-1)]
  var next:PackedVector3Array=rings[mini(i+1,rows.size()-1)]
  var w=weights(row[0],joint,zone)
  for k in N:
   var n=(ring[(k+1)%N]-ring[k-1]).cross(next[k]-prev[k]).normalized()
   vertices.append(ring[k])
   normals.append(n)
   var index=i*N+k
   colours.append(shade[index])
   var correction=flex[index]*(w.x if arm else w.z)
   bones.append_array(PackedInt32Array([base,base+1,base+2,base+3]))
   weight.append_array(PackedFloat32Array([w.x-correction if arm else w.x,w.y,w.z if arm else w.z-correction,correction]))
   if i>0:
    var lo=start+(i-1)*N+k
    var hi=start+i*N+k
    var ln=start+(i-1)*N+(k+1)%N
    var hn=start+i*N+(k+1)%N
    indices.append_array(PackedInt32Array([lo,hi,hn,lo,hn,ln]))
 # Close the small opening at the pole of an exposed deltoid. Use
 # the existing rim so the cap shares the shoulder weights and normals.
 if arm and open:
  for k in range(1,N-1):
   indices.append_array(PackedInt32Array([start,start+k,start+k+1]))
 if arm:
  var rim=vertices.size()-N
  for k in range(1,N-1):
   indices.append_array(PackedInt32Array([rim,rim+k+1,rim+k]))
 data[Mesh.ARRAY_VERTEX]=vertices
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=colours
 data[Mesh.ARRAY_INDEX]=indices
 data[Mesh.ARRAY_BONES]=bones
 data[Mesh.ARRAY_WEIGHTS]=weight

static func build(m):
 var p=m.profile
 var skeleton=FinalPose.new()
 skeleton.process_priority=100
 skeleton.name="DeformationRig"
 m.body.add_child(skeleton)
 var skin=Skin.new()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=PackedVector3Array()
 data[Mesh.ARRAY_NORMAL]=PackedVector3Array()
 data[Mesh.ARRAY_COLOR]=PackedColorArray()
 data[Mesh.ARRAY_INDEX]=PackedInt32Array()
 data[Mesh.ARRAY_BONES]=PackedInt32Array()
 data[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array()
 var chains=[]
 for arm in [true,false]:
  if not arm and p.bottom in [4,6,7]:continue
  for i in 2:
   var upper=m.arms[i] if arm else m.legs[i]
   var lower=m.fore[i] if arm else m.knees[i]
   var j=ARM if arm else LEG
   var base=skeleton.get_bone_count()
   for k in 4:
    var at=upper.position if k==0 or (k==3 and arm) else upper.position+Vector3.DOWN*j
    var label=("arm" if arm else "leg")+str(i)+"_"+str(k)
    skeleton.add_bone(label)
    var rest=Transform3D(Basis.IDENTITY,at)
    skeleton.set_bone_rest(base+k,rest)
    skin.add_bind(base+k,rest.affine_inverse())
   _tube(data,profile(p,arm),upper.position,base,j,.060 if arm else .066,p,arm,float(i*2-1))
   chains.append({"arm":arm,"tone":_definition(p),"upper":upper,"lower":lower,"base":base,"last_upper":Transform3D.IDENTITY,"last_lower":Transform3D.IDENTITY})
 if material==null:
  material=StandardMaterial3D.new()
  material.vertex_color_use_as_albedo=true
  material.roughness=.83
  material.cull_mode=BaseMaterial3D.CULL_DISABLED
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,material)
 var surface=MeshInstance3D.new()
 surface.name="ContinuousSkin"
 surface.mesh=mesh
 surface.skin=skin
 m.body.add_child(surface)
 surface.skeleton=surface.get_path_to(skeleton)
 surface.custom_aabb=AABB(Vector3(-.95,-.55,-1.05),Vector3(1.9,2.7,2.1))
 skeleton.limbs=chains
 m.anatomy={"rig":skeleton,"surface":surface,"chains":chains}
 sync(m,true)

static func sync(m,force=false):
 if not m.has("anatomy"):return
 m.anatomy.rig.solve(force)
