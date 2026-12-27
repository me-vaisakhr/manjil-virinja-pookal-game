extends RefCounted
# H3. All dimensions are metres in the local grip frame. Build the hand
# into one surface, including nails, so each finger needs no extra nodes.
const Craft=preload("res://craft.gd")
const SIDES=10
static var free_meshes={}

static func _tint(c:Color,value:float):
 return Color(c.r*value,c.g*value,c.b*value).clamp()

# Connect two rings, each ordered around the axis from wrist to fingertip.
static func _stitch(b,n:int):
 var start=b.vertices.size()-2*n
 for j in n:
  var a=start+j
  var h=start+(j+1)%n
  b.indices.append_array(PackedInt32Array([a,a+n,h,h,a+n,h+n]))

static func _cap(b,n:int,first:bool):
 var start=b.vertices.size()-n
 for j in range(1,n-1):
  if first:b.indices.append_array(PackedInt32Array([start,start+j,start+j+1]))
  else:b.indices.append_array(PackedInt32Array([start,start+j+1,start+j]))

static func _project(v:Vector3,dir:Vector3):
 var axis=v-dir*dir.dot(v)
 if axis.length_squared()<.000001:
  axis=dir.cross(Vector3.UP if absf(dir.y)<.93 else Vector3.RIGHT)
 return axis.normalized()

# A flattened, rounded cross-section widens over the metacarpals. The
# finger bases determine both the transverse arch and the end of the palm.
static func palm(b,wrist:Vector3,knuckles:Array,skin:Color,back:Vector3,depth:float=.021,thumb_side:float=0.):
 var centre:Vector3=(knuckles[0]+knuckles[1]+knuckles[2]+knuckles[3])*.25
 var dir=(centre-wrist).normalized()
 var side=_project(knuckles[3]-knuckles[0],dir)
 var out=side.cross(dir).normalized()
 if out.dot(back)<0.:
  out=-out
  side=-side
 var width=knuckles[0].distance_to(knuckles[3])*.5+depth*.52
 var length0=centre.distance_to(wrist)
 const N=24
 # Position along hand, breadth, thickness, normal tilt, skin tone.
 var sections=[[-.20,.50,.69,-.75,.91],[-.105,.73,1.12,-.34,.95],
  [.045,.81,1.20,-.1,.97],[.21,.85,1.14,0.,1.],[.45,.964,1.13,0.,1.],
  [.65,1.02,1.,.09,1.],[.82,1.012,.86,.14,.98],[.955,.994,.766,.28,.99],
  [1.045,.922,.594,.6,.96],[1.103,.81,.30,1.8,.87]]
 var slope=(knuckles[3]-knuckles[0]).dot(dir)*.5*signf(side.dot(knuckles[3]-knuckles[0]))
 for i in sections.size():
  var row=sections[i]
  var t=row[0]
  var pos:Vector3=wrist.lerp(centre,t)
  var spread=smoothstep(.22,.93,t)
  for j in N:
   var angle=j*TAU/N
   var c=cos(angle)
   var s=sin(angle)
   var u=signf(s)*pow(absf(s),.825)
   var d=signf(c)*pow(absf(c),.748)
   var tendon=cos(PI*(u*width/.00985+1.))*spread
   var hump=depth*(.051*tendon*maxf(c,0.)+.087*(1.-u*u))*spread
   var along=dir*(slope*u+length0*(.04-.114*u*u))*spread
   var pt=pos+along+out*(d*depth*row[2]+hump)+side*(width*u*row[1])
   # Blend the thenar pad into the palm. The web fades into the index
   # base so the thumb does not read as a cylinder stuck on the side.
   var thenar=exp(-pow((t-.49)*3.7,2.)-pow((u*thumb_side+.62)*1.99,2.))*absf(thumb_side)
   pt-=out*depth*thenar*(.23+.29*maxf(0.,-c))
   pt-=side*thumb_side*depth*thenar*.34
   var norm=out*c+side*s*lerpf(.78,.45,spread)+dir*row[3]
   var gain=row[4]+.048*tendon*maxf(c,0.)-.068*maxf(-c,0.)*(1.-u*u)
   norm+=side*.28*thenar*(u+.53*thumb_side)
   gain+=.09*thenar
   b.vertices.append(pt)
   b.normals.append(norm.normalized())
   b.colors.append(_tint(skin,gain))
  if i:_stitch(b,N)
  else:_cap(b,N,true)
 _cap(b,N,false)

# A convex nail plate with a curved cuticle and narrow, lighter free edge.
# It follows the last phalanx in every pose, including thumb opposition.
static func _nail(b,tip:Vector3,dir:Vector3,up:Vector3,r:float,skin:Color,thumb:bool):
 var side=dir.cross(up)
 var bed=skin.lerp(Color("edb29d"),.43)
 var sections=[[-1.,.42,.82],[-.88,.75,.86],[-.51,1.,.90],[.14,.99,.875],[.27,.88,.838],[.342,.65,.799]]
 var old=[]
 for i in sections.size():
  var spec=sections[i]
  var row=[]
  for j in 5:
   var u=(j-2.)*.5*spec[1]
   var lateral=u*(.605 if thumb else .577)
   var p=tip+dir*(r*spec[0])+side*r*lateral+up*r*(spec[2]-.218*u*u)
   row.append(p)
   if i and j:
    var dye=bed.lerp(Color("f6ddbf"),.45) if i==5 else _tint(bed,.91 if i==1 else 1.)
    var start=b.normals.size()
    b.face(old[j-1],old[j],row[j],row[j-1],dye)
    for k in 4:
     var v=(b.vertices[start+k]-tip).dot(side)/r
     b.normals[start+k]=(up+side*v+dir*.21*spec[0]).normalized()
  old=row

# Transport the nail direction back along the finger. This keeps a single
# continuous skin surface through each bend, even for a swept handlebar.
static func digit(b,points:Array,skin:Color,r:float,nail_up:Vector3,thumb:bool=false):
 var last=points.size()-1
 var tip:Vector3=points[last]
 var end:Vector3=(tip-points[last-1]).normalized()
 var up=_project(nail_up,end)
 var axes=[]
 var backs=[]
 axes.resize(last+1)
 backs.resize(last+1)
 var axis=end
 for i in range(last,-1,-1):
  var prev:Vector3=(points[i]-points[i-1]).normalized() if i else (points[1]-points[0]).normalized()
  var after:Vector3=(points[i+1]-points[i]).normalized() if i<last else end
  var bisector=(prev+after).normalized()
  if bisector.is_zero_approx():bisector=prev
  up=_project(Basis(Quaternion(axis,bisector))*up,bisector)
  axes[i]=bisector
  backs[i]=up
  axis=bisector
 var rows=[]
 for i in points.size():
  var t=float(i)/last
  var radius=1.-.19*t
  var p:Vector3=points[i]
  if i:
   var d:Vector3=(p-points[i-1]).normalized()
   var mid:Vector3=points[i-1].lerp(p,.52)
   rows.append([mid,d,_project(backs[i-1]+backs[i],d),radius*.976,0.,1.])
  else:
   rows.append([p-axes[i]*r*.48,axes[i],backs[i],.79,-.7,.87])
  rows.append([p,axes[i],backs[i],radius*(1.073 if i<last else 1.),0.,.962 if i<last else 1.])
 rows.append([tip+end*r*.39,end,backs[last],.695,.55,1.])
 rows.append([tip+end*r*.665,end,backs[last],.445,1.38,.98])
 rows.append([tip+end*r*.767,end,backs[last],.178,4.,.954])
 for i in rows.size():
  var row=rows[i]
  var dir:Vector3=row[1]
  var dorsal:Vector3=row[2]
  var side=dir.cross(dorsal)
  for j in SIDES:
   var a=j*TAU/SIDES
   var c=cos(a)
   var s=sin(a)
   var radial=dorsal*c+side*s*.945
   var v:Vector3=row[0]+radial*(r*row[3])
   var normal=(radial+dir*row[4]).normalized()
   var dye=row[5]-.044*s*s
   if i%2 and i>1 and i<rows.size()-4:
    dye-=.13*maxf(0.,-c)
   b.vertices.append(v)
   b.normals.append(normal)
   b.colors.append(_tint(skin,dye))
  if i:_stitch(b,SIDES)
  else:_cap(b,SIDES,true)
 _cap(b,SIDES,false)
 _nail(b,tip,end,backs[last],r,skin,thumb)

# A shallow fold connects adjacent finger roots. Its length follows the
# proximal bones, so it stretches slightly when a hand opens to wave.
static func _web(b,left:Array,right:Array,skin:Color,width:float):
 var a:Vector3=left[0]
 var z:Vector3=right[0]
 var along:Vector3=((left[1]-a)+(right[1]-z)).normalized()
 var axis=(z-a).normalized()
 var normal=axis.cross(along).normalized()
 # Eight samples around a flattened ellipse with a rounded leading edge.
 for i in 5:
  var t=i*.25
  var centre=a.lerp(z,t)+along*width*(.003+.003*cos(t*TAU))
  for k in 10:
   var angle=TAU*k/10.
   var p=centre+along*cos(angle)*width*.010+normal*sin(angle)*width*.0077
   b.vertices.append(p)
   b.normals.append((along*cos(angle)*.74+normal*sin(angle)).normalized())
   b.colors.append(_tint(skin,.924-.075*cos(angle)))
  if i:_stitch(b,10)

# Local hand coordinates. +X * side is dorsal, the thumb lies toward -Z.
# Both poses use the same vertex order, so interpolation moves the pads,
# nail plates and knuckles together without replacing the wrist instance.
static func _shape(s:float,skin:Color,f:float,pose:String):
 var b=Craft.new()
 var out=Vector3.RIGHT*s
 var tips=[]
 var joints=[]
 for i in 4:
  var z=(i-1.5)*.0204
  var y=[.074,.078,.074,.065][i]
  var joint=Vector3([.002,.003,.001,-.003][i]*s,-y,z)*f
  joints.append(joint)
  var points=[joint]
  var lengths=[.071,.078,.073,.057]
  var arc=[.14,.22,.30,.39][i]
  var fan=[-.072,-.012,.062,.157][i]
  var bends=[arc,arc+.34,arc+.58]
  if pose=="spread" or (pose=="point" and i==0):
   fan=[-.275,-.057,.164,.378][i] if pose=="spread" else 0.
   bends=[-.046+.019*i,.029+.013*i,.084+.021*i]
  elif pose=="stone":
   # Enclose the laterite pebble with a wider curve than an empty fist.
   bends=[.47+.055*i,1.54+.11*i,2.29+.14*i]
   fan*=-.3
  elif pose=="curl" or pose=="point":
   fan*=.36
   bends=[.71+.125*i,1.90+.104*i,2.74+.078*i]
  var direction=Vector3.DOWN
  for k in 3:
   direction=(Vector3.DOWN*cos(bends[k])-out*sin(bends[k])+Vector3.BACK*fan).normalized()
   points.append(points.back()+direction*lengths[i]*[.462,.308,.23][k]*f)
  tips.append([points,[.01085,.01115,.01038,.0093][i]*f,out*cos(bends[2])+Vector3.DOWN*sin(bends[2])])
 palm(b,Vector3.ZERO,joints,skin,out,.0227*f,s)
 for tip in tips:digit(b,tip[0],skin,tip[1],tip[2])
 for i in 3:_web(b,tips[i][0],tips[i+1][0],skin,f)
 # Thenar pad, thumb web and opposable thumb. The nail rotates to face
 # away from the palm as the thumb reaches across the index finger.
 var pad=Vector3(-s*.012,-.029,-.021)*f
 var thumb=[pad,Vector3(-s*.021,-.052,-.041)*f]
 var axis=Vector3(s*.38,.16,-.92)
 if pose=="spread":
  thumb[1]=Vector3(-s*.016,-.048,-.042)*f
  thumb.append(Vector3(-s*.022,-.062,-.064)*f)
  thumb.append(Vector3(-s*.029,-.078,-.079)*f)
  axis=Vector3(s,.27,-.54)
 elif pose=="stone":
  thumb[1]=Vector3(-s*.027,-.04,-.044)
  thumb.append(Vector3(-s*.051,-.051,-.054))
  thumb.append(Vector3(-s*.069,-.066,-.044))
  axis=Vector3(-s*.44,.16,-.86)
 elif pose=="curl" or pose=="point":
  thumb.append(Vector3(-s*.044,-.068,-.04)*f)
  thumb.append(Vector3(-s*.052,-.082,-.021)*f)
  axis=Vector3(-s,.1,-.38)
 else:
  thumb.append(Vector3(-s*.033,-.073,-.05)*f)
  thumb.append(Vector3(-s*.039,-.092,-.048)*f)
 digit(b,thumb,skin,.0146*f,axis,true)
 return b

static func mesh_for(s:float,skin:Color,width:float):
 var key=Vector3i(int(s),skin.to_rgba32(),roundi(width*1000.))
 if free_meshes.has(key):return free_meshes[key]
 var mesh=ArrayMesh.new()
 var base=_shape(s,skin,width,"relaxed")
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=base.vertices
 arrays[Mesh.ARRAY_INDEX]=base.indices
 arrays[Mesh.ARRAY_NORMAL]=base.normals
 arrays[Mesh.ARRAY_COLOR]=base.colors
 var poses=[]
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 for label in ["spread","curl"]:
  var target=_shape(s,skin,width,label)
  var blend=[]
  blend.resize(Mesh.ARRAY_MAX)
  blend[Mesh.ARRAY_VERTEX]=target.vertices
  blend[Mesh.ARRAY_NORMAL]=target.normals
  mesh.add_blend_shape(label)
  poses.append(blend)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,poses)
 mesh.surface_set_material(0,base.material)
 # Wardrobe changes may introduce arbitrary skin colours. Keep a bounded
 # working set. Existing characters retain their own resource references.
 if free_meshes.size()>=64:free_meshes.erase(free_meshes.keys()[0])
 free_meshes[key]=mesh
 return mesh

static func attach(m,s:float,skin:Color,width:float):
 var hand=MeshInstance3D.new()
 hand.mesh=mesh_for(s,skin,width)
 hand.custom_aabb=AABB(Vector3(-.122,-.20,-.125),Vector3(.244,.25,.25))
 m.fore.back().add_child(hand)
 hand.position=Vector3.DOWN*.23
 m.hands.append(hand)

# Specialised grasp meshes are still driven by their own prop frames.
# Blend weights belong to the instance so people sharing a skin can
# independently wave, reach, release and return to the base pose.
static func flex(hand,spread:float,curl:float):
 if not hand or not hand.mesh or hand.mesh.get_blend_shape_count()!=2:return
 hand.set_blend_shape_value(0,clampf(spread,0.,1.))
 hand.set_blend_shape_value(1,clampf(curl,0.,1.-clampf(spread,0.,1.)))

static func gait(m,speed:float,mode:int):
 var stride=smoothstep(.15,1.4,speed)
 var rush=smoothstep(1.6,4.2,speed)
 var swing=sin(m.phase*TAU)
 for i in 2:
  var curl=stride*(.118+(2*i-1)*swing*.11)+rush*.53
  flex(m.hands[i],.09 if mode==2 else 0.,curl if mode==0 else 0.)
