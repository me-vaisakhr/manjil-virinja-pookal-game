extends RefCounted
# Manju, Malli and the three-striped palm squirrel. Heights are in units
# of the withers. +Z is aft. The existing behaviour and leg IK own poses.
const Tabby=preload("res://tabby_face.gd")
const Craft=preload("res://craft.gd")
const Tail=preload("res://fauna_tail.gd")
const MILK=Tabby.MILK
const CREAM=Color("f3dbad")
const DARK=Color("352320")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
# Each row describes distance along spine, centre height and two radii.
const TRUNK=[
 [-.604,.096,.006,.012],[-.555,.054,.116,.149],[-.474,.036,.173,.215],
 [-.357,.026,.201,.266],[-.235,.018,.203,.261],[-.079,.017,.197,.242],
 [.068,.029,.187,.217],[.196,.054,.185,.213],[.305,.058,.202,.243],
 [.405,.059,.209,.251],[.494,.063,.174,.231],[.556,.062,.108,.165],
 [.587,.058,.047,.09],[.595,.056,.003,.009]]
const RUFF=[
 [-.315,.015,.006,.01],[-.263,.002,.131,.143],[-.183,-.018,.164,.186],
 [-.106,-.027,.178,.205],[-.026,-.021,.182,.208],[.071,-.017,.164,.169],
 [.147,-.011,.082,.091],[.17,-.012,.002,.005]]
const PALM_HEAD=[
 [-.334,-.007,.009,.013],[-.305,-.015,.056,.054],[-.263,-.005,.094,.092],
 [-.216,.009,.118,.117],[-.168,.018,.144,.139],[-.084,.022,.163,.166],
 [-.014,.019,.164,.169],[.048,.015,.145,.147],[.089,.017,.107,.124],
 [.119,.023,.061,.087],[.132,.028,.003,.004]]

static func make(r,b):
 if r.cat and r.coat.r<.63:r.coat=r.coat.lerp(Color("747589"),.53)
 var rng=RandomNumberGenerator.new()
 rng.seed=1084 if r.cat else 334
 _hide(r,b,rng,TRUNK)
 r.body=b.flush(r.root)
 _hide(r,b,rng,RUFF)
 r.neck=b.flush(r.body,Vector3(0,.102,-.38))
 if r.cat:_cat(r,b,rng)
 else:_palm(r,b,rng)
 Tail.make(r,b.material)
 _paws(r,b)
 return r

# Clockwise triangles share both position and normal across seams.
static func _join(b,base,n,rows,limb=false):
 for j in rows:
  for i in n:
   var a=base+j*n+i
   var d=base+j*n+(i+1)%n
   var prev=base+j*n+(i+n-1)%n
   var around=b.vertices[d]-b.vertices[prev]
   var along=b.vertices[a+(n if j<rows-1 else 0)]-b.vertices[a-(n if j>0 else 0)]
   b.normals.append((around.cross(along) if limb else along.cross(around)).normalized())
   if j>0:
    var face=[a-n,d-n,a,d-n,d,a]
    if limb:face.reverse()
    b.indices.append_array(PackedInt32Array(face))
 for j in [0,rows-1]:
  var a=base+j*n
  for k in range(1,n-1):
   var face=[a,a+k,a+k+1]
   if (j==0)!=limb:face.reverse()
   b.indices.append_array(PackedInt32Array(face))

static func _pattern(r,z,a,part):
 var top=cos(a)
 var coat=r.coat
 if r.cat:
  var cream=smoothstep(.02,.68,-top)
  if part==RUFF:cream=smoothstep(.02,.53,-top)
  elif z<-.3:cream=maxf(cream,smoothstep(.31,.54,-z)*smoothstep(-.26,.37,-top))
  # Flow from the spine towards the rear. Broken, staggered mackerel bars
  # taper above the pale belly. No separate raised strip geometry.
  var fade=smoothstep(-.02,.47,top)
  var wave=z+.047*cos(a*2.)+.018*sin(18.*z+a)+.013*sin(a*5.)
  var width=absf(fposmod(wave+.05,.146)-.073)
  var bars=fade*(1.-smoothstep(.003,.012+.028*fade,width))
  var spine=smoothstep(.945,.998,top)
  return coat.darkened(.38*maxf(.86*spine,bars)).lerp(MILK,cream)
 var color=coat.lerp(CREAM,smoothstep(-.11,.24,-top))
 if part==PALM_HEAD:return color.lerp(CREAM,smoothstep(.167,.338,-z)*.86)
 var angle=acos(clampf(top,-1.,1.))
 var gap=minf(angle,absf(angle-.86))
 var strength=smoothstep(-.52,-.236,z)*(1.-smoothstep(.422,.569,z)) if part==TRUNK else .0
 color=color.lerp(DARK,strength*.79*(1.-smoothstep(.17,.49,gap))*smoothstep(.06,.18,gap))
 return color.lerp(CREAM,strength*(1.-smoothstep(.055,.19,gap)))

# Narrow tapered cards spring from inside the hide, with normals that
# follow the parent surface. Batch them into the same draw as the hide.
static func _tuft(b,p,n,dir,color,w):
 var a=n.cross(dir).normalized()*w
 var k=b.vertices.size()
 b.vertices.append(p-n*.006-a)
 b.vertices.append(p-n*.006+a)
 b.vertices.append(p+dir)
 b.colors.append(color)
 b.colors.append(color)
 b.colors.append(color.lightened(.075))
 for i in 3:b.normals.append(n)
 b.indices.append_array(PackedInt32Array([k,k+1,k+2]))

static func _hide(r,b,rng,part):
 var base=b.vertices.size()
 var n=32 if r.cat or part==PALM_HEAD else 48
 var slices=6 if part==TRUNK and r.cat else 2
 var rows=(part.size()-1)*slices+1
 for j in rows:
  var k=mini(part.size()-2,floori(float(j)/slices))
  var row=[]
  for d in 4:
   row.append(cubic_interpolate(part[k][d],part[k+1][d],part[maxi(0,k-1)][d],part[mini(part.size()-1,k+2)][d],float(j)/slices-k))
  for i in n:
   var a=TAU*i/n
   var p=Vector3(row[2]*sin(a),row[1]+row[3]*cos(a),row[0])
   if r.squirrel and part!=PALM_HEAD:
    p.x*=.71
    p.y*=.79
   b.vertices.append(p)
   b.colors.append(_pattern(r,row[0],a,part))
 _join(b,base,n,rows)
 var count=950 if part==TRUNK else (258 if part==RUFF else 81)
 for i in count:
  var j=base+rng.randi_range(n,(rows-1)*n-1)
  var next=j+1 if (j-base+1)%n else j+1-n
  var p=b.vertices[j].lerp(b.vertices[next],rng.randf())
  var normal=b.normals[j]
  if part==PALM_HEAD and p.z<-.135:continue
  var fall=(Z-Y*(.55 if part==RUFF else .28)).slide(normal)
  var d=fall*rng.randf_range(.03,.073)+normal*rng.randf_range(.011,.029)
  var color=b.colors[j].darkened(rng.randf_range(-.113,.155))
  _tuft(b,p,normal,d,color,rng.randf_range(.002,.009))

static func _cat(r,b,rng):
 var coat=r.coat
 Tabby.head(b,coat)
 for side in [-1.,1.]:
  for i in 47:
   var row=rng.randi_range(2,8)
   var a=side*rng.randf_range(1.,1.94)
   var p=Tabby._point(row,a)
   var n=Vector3(sin(a),p.y*3.,-cos(a)).normalized()
   var d=Vector3(side*rng.randf_range(.012,.047),rng.randf_range(-.06,-.015),.038)
   _tuft(b,p,n,d,Tabby._tone(p,a,coat),rng.randf_range(.004,.014))
 r.head=b.flush(r.neck,-Z*.27)
 for s in [-1.,1.]:
  Tabby.ear(b,coat,s)
  for i in 27:
   var p=Vector3(-.094*s,-.004,-.06).lerp(Vector3(.05*s,.16,-.003),rng.randf())
   _tuft(b,p,-Z,Vector3(s*rng.randf_range(-.02,.031),.032,-.009),coat.lerp(MILK,rng.randf()*.6),.007)
  r.ears.append(b.flush(r.head,Vector3(.129*s,.172,-.009)))
  r.eyes.append(Tabby.eye(b,r.head,s,coat.r<.63))
 b.egg(Vector3(0,-.012,-.049),Vector3(.084,.043,.081),MILK,10,6)
 r.jaw=b.flush(r.head,Vector3(0,-.079,-.159))

 b.egg(Vector3(0.,-.012,-.036),Vector3(.033,.014,.058),Color("de7880"),10,5)
 r.tongue=b.flush(r.jaw,Vector3(0.,.015,-.093))
 r.tongue.hide()

static func _palm(r,b,rng):
 _hide(r,b,rng,PALM_HEAD)
 b.egg(Vector3(0,.001,-.329),Vector3(.036,.023,.023),Color("653d37"),10,6)
 for s in [-1.,1.]:
  b.egg(Vector3(.039*s,-.031,-.274),Vector3(.05,.037,.056),CREAM)
  for i in 3:
   b.rod(Vector3(.057*s,-.013-.013*i,-.297),Vector3(.192*s,.026-.042*i,-.332),.002,MILK,.0003,4)
 r.head=b.flush(r.neck,-Z*.27)
 for s in [-1.,1.]:
  b.egg(Y*.046,Vector3(.055,.084,.034),r.coat.darkened(.23),10,6)
  b.egg(Y*.049-Z*.018,Vector3(.039,.061,.021),Color("ae7661"),10,6)
  r.ears.append(b.flush(r.head,Vector3(.104*s,.129,-.011),-.56*s))
  b.egg(Vector3(.0,.0,.015),Vector3(.056,.053,.026),CREAM,12,7)
  b.egg(Vector3.ZERO,Vector3(.042,.045,.026),Color("201716"),14,8)
  b.egg(Vector3(.009,.016,-.023),Vector3.ONE*.006,MILK,7,4)
  r.eyes.append(b.flush(r.head,Vector3(.133*s,.058,-.155),s*-1.084))
 b.egg(Vector3(0,.009,-.079),Vector3(.069,.036,.079),CREAM,10,6)
 r.jaw=b.flush(r.head,Vector3(0,-.081,-.159))

# A single armature uses the same fourteen IK controls as the old rigid
# segments. Blend across each joint and pin upper shoulders to the trunk.
const FORE=[
 [-.198,.007,.014,.016],[-.168,.056,.091,.018],[-.107,.086,.126,.012],
 [-.037,.098,.133,.004],[.058,.093,.122,0.],[.166,.077,.096,-.006],
 [.256,.064,.071,-.004],[.304,.057,.064,.003],[.331,.055,.064,.009],
 [.373,.054,.058,.004],[.437,.049,.051,-.002],[.548,.04,.043,-.004],
 [.604,.039,.041,0.],[.637,.041,.045,.003],[.652,.043,.047,.003]]
const HIND=[
 [-.235,.008,.021,-.005],[-.197,.066,.099,-.007],[-.123,.094,.144,-.003],
 [-.037,.108,.153,.002],[.068,.109,.151,.003],[.174,.093,.125,.008],
 [.253,.076,.092,.003],[.3,.066,.078,-.004],[.331,.06,.072,-.007],
 [.371,.062,.073,.004],[.424,.061,.069,.009],[.487,.055,.059,.011],
 [.584,.043,.051,.009],[.623,.04,.046,.006],[.652,.04,.048,.006],
 [.682,.04,.044,.002],[.738,.036,.038,.0],[.802,.034,.037,.0],
 [.836,.038,.04,.0],[.856,.041,.044,.0]]
const SOLE=[
 [.02,.046,.06,-.012],[.041,.061,.078,-.026],[.066,.066,.08,-.029],
 [.085,.058,.068,-.028],[.098,.04,.045,-.032],[.1,.031,.032,-.033]]

static func _weights(b,indices,weights,a,d,blend):
 while indices.size()<4*b.vertices.size():
  indices.append_array(PackedInt32Array([a,d,0,0]))
  weights.append_array(PackedFloat32Array([1.-blend,blend,0.,0.]))

static func _paws(r,artist):
 var b=Craft.new()
 b.anatomical=true
 var rig=Skeleton3D.new()
 rig.name="Limbs"
 r.body.add_child(rig)
 rig.add_bone("Withers")
 r.limb_rig=rig
 r.pivots=[null]
 var bones=PackedInt32Array()
 var weights=PackedFloat32Array()
 for i in 4:
  var rear=i>=2
  var side=1. if i%2 else -1.
  var start=Vector3(.125*side,-.075,.382 if rear else -.379)
  var leg={"origin":start,"rear":rear,"hock":null}
  var anchors=[0.,.331,.652,.856] if rear else [0.,.331,.652]
  var ankle=anchors.back()
  var base=rig.get_bone_count()
  for k in anchors.size():
   var name=["upper","lower","hock","foot"][k if k<anchors.size()-1 else 3]
   var pivot=Node3D.new()
   pivot.name=name+str(i)
   r.body.add_child(pivot)
   rig.add_bone(pivot.name)
   rig.set_bone_rest(base+k,Transform3D(Basis.IDENTITY,start-Y*anchors[k]))
   r.pivots.append(pivot)
   leg[name]=pivot
  r.legs.append(leg)
  var first=b.vertices.size()
  var shape=HIND if rear else FORE
  var count=shape.size()+SOLE.size()
  var n=14
  var size=1. if r.cat else (.64 if rear else .54)
  var light=MILK if r.cat else CREAM.lerp(r.coat,.32)
  for j in count:
   var pad=j>=shape.size()
   var row=SOLE[j-shape.size()] if pad else shape[j]
   var y=row[0]+(ankle if pad else 0.)
   var left=0
   while left<anchors.size()-1 and y>anchors[left]+.128:left+=1
   var reach=.156 if left==0 else (.041 if left==anchors.size()-1 else .075)
   var blend=smoothstep(-reach,reach,y-anchors[left])
   var width=row[1]*size
   var depth=row[2]
   if r.squirrel:depth*=.93 if pad else (.82 if rear else .65)
   for k in n:
    var a=TAU*k/n
    var p=Vector3(sin(a)*width,-y,row[3]-cos(a)*depth)
    if r.squirrel and not pad:
     # The palm squirrel has a narrow chest and small forearms. Blend the
     # proximal joint medially to keep the shoulder under the coat.
     p.x-=side*(.028 if rear else .04)*(1.-smoothstep(.02,.34,y))
    var color=r.coat
    if r.cat:
     var ink=1.-smoothstep(.006,.041,absf(fposmod(y+.013*cos(a)+.041*i,.156)-.078))
     var sock=smoothstep(ankle-.226+.086*cos(a+i),ankle-.113,y)
     color=color.darkened(.43*ink*smoothstep(-.031,.128,y)).lerp(light,sock)
    else:
     var fade=smoothstep(.024,.122,-p.x*side)*.65
     color=color.lerp(CREAM,fade).darkened(.27*smoothstep(.05,.36,y)).lerp(light,smoothstep(ankle-.05,ankle+.06,y))
     # The edge of the bib runs down the inside of the foreleg.
     if not rear:color=color.lerp(CREAM,(1.-smoothstep(.03,.29,y))*.45)
    b.colors.append(color)
    b.vertices.append(start+p)
   _weights(b,bones,weights,0 if left==0 else base+left-1,base+left,blend)
  _join(b,first,n,count,true)
  var pivot=start-Y*ankle
  for j in 4:
   var x=j-1.5
   var toe=pivot+Vector3(x*.0305*size,-.068,-.101+.016*absf(x))
   if r.cat:
    b.egg(toe,Vector3(.022,.032,.042),light.darkened(.027*absf(x)),8,4)
   else:
    var tip=toe+Vector3(x*.013,-.019,-.063+.014*absf(x))
    b.rod(toe+Z*.032,tip,.014,light,.012,6)
    b.rod(tip,tip-Z*.022-Y*.01,.009,DARK,.001,5)
  _weights(b,bones,weights,base+anchors.size()-1,0,0.)
 rig.reset_bone_poses()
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
 mesh.surface_set_material(0,artist.material)
 var skin=MeshInstance3D.new()
 skin.name="Paws"
 skin.mesh=mesh
 skin.skin=rig.create_skin_from_rest_transforms()
 skin.skeleton=NodePath("..")
 skin.custom_aabb=AABB(Vector3(-.55,-1.31,-1.21),Vector3(1.1,1.86,2.42))
 rig.add_child(skin)
 r.paw_mesh=skin

static func sync(g,r,stand):
 var baby=clampf((r.head.scale.x-1.)/.23,0.,1.) if r.cat else 0.
 if r.has("young"):
  for ear in r.ears:ear.scale=Vector3.ONE*(1.+.075*baby)
 for leg in r.legs:
  var foot=leg.foot
  var size=1.+.173*baby
  foot.scale=Vector3(size,1.,size)
  # Align planted toes to the grade while retaining swing and stand lift.
  if r.squirrel and not leg.rear and stand>.01:
   foot.rotation.x-=.53*stand
   continue
  if foot.global_position.y-leg.floor_y>r.height*.108:continue
  var spot=foot.global_position-r.root.global_basis.z*(.114*size)
  if not leg.has("toe") or leg.toe.distance_squared_to(spot)>.00034:
   leg.toe=spot
   leg.grade=clampf(atan2(g.surface_height(spot.x,spot.z)-leg.floor_y,r.height*.114*size),-.33,.33)
  foot.rotation.x=leg.grade-r.body.rotation.x
 for i in range(1,r.pivots.size()):
  r.limb_rig.set_bone_pose(i,r.pivots[i].transform)

# Fit the wash to a natural pause, leaving the route timer and herd RNG
# untouched. Give way early to a visitor, passing dog, rain or a meal.
static func groom_clock(g,r,dt,allowed):
 var s=r.needs
 var quiet=allowed and r.nap<.01 and r.chew<=0. and r.calm<=0. and r.alarm<=0. and r.walk<.01
 quiet=quiet and not s.interested and s.wet<=0. and s.hunger<.7 and r.root.position.distance_squared_to(r.target)<.002
 s.wash_delay=maxf(0.,s.get("wash_delay",0.)-dt)
 s.wash_wait=s.get("wash_wait",0.)+dt if quiet and s.wash_delay<=0. else 0.
 if s.wash_wait>=.55:
  if s.get("wash_weight",0.)<=0.:
   var pause=4.3 if s.activity=="Watch" else minf(4.3,r.timer)
   if pause<3.:return
   # Do not balance on three paws over a ledge or a steep bank.
   for local in [Vector3(-.13,0.,-.86),Vector3(.13,0.,-.42),Vector3(0.,0.,.4)]:
    var at=r.root.to_global(local)
    if absf(g.surface_height(at.x,at.z)-at.y)>r.height*.19:
     s.wash_wait=0.
     return
   s.wash_rate=4.3/pause
  s.wash_time=(s.wash_wait-.55)*s.wash_rate
  s.wash_weight=1.
  if s.wash_time<4.3:return
  s.wash_wait=0.
 if s.get("wash_weight",0.)>0.:
  s.wash_weight=maxf(0.,s.wash_weight-dt*5.)
  s.wash_delay=19.+fposmod(r.clock,11.)

# Keep the muzzle and the raised forepaw in the same frame. The kitten's
# head scale then changes the arc of the paw automatically as she grows.
static func groom_pose(r):
 r.tongue.hide()
 r.wash_sit=0.
 r.wash_lift=0.
 var s=r.get("needs",{})
 var blend=s.get("wash_weight",0.)
 if blend<=0.:return
 var t=s.wash_time
 var sit=smoothstep(0.,.59,t)*(1.-smoothstep(3.71,4.3,t))*blend
 var lift=smoothstep(.45,.96,t)*(1.-smoothstep(3.32,3.79,t))*blend
 var stroke=fposmod(t-1.,1.1)
 var rub=smoothstep(.29,.61,stroke)*(1.-smoothstep(.61,1.08,stroke)) if t>=1. and t<3.2 else 0.
 var lick=(1.-smoothstep(.025,.17,absf(stroke-.147))) if t>=1. and t<3.2 else 0.
 r.wash_sit=sit
 r.wash_lift=lift
 r.body.position.y-=.115*sit
 r.body.rotation.x=(.846+.033*rub)*sit
 r.neck.rotation.y=lerpf(r.neck.rotation.y,.14,sit)
 r.neck.rotation.x=lerpf(r.neck.rotation.x,-.66-.106*lick,sit)
 r.head.rotation.y=lerpf(r.head.rotation.y,.13-.22*rub,sit)
 r.head.rotation.z+=lift*(.12+.45*rub)
 r.head.rotation.x=lerpf(r.head.rotation.x,-.43-.265*lift-.137*lick,sit)
 r.ears[0].rotation.x+=rub*.49*lift
 r.jaw.rotation.x-=lick*.32*lift
 if lick*lift>.1:
  r.tongue.show()
  r.tongue.scale.z=lick*lift
 for eye in r.eyes:eye.scale.y=lerpf(eye.scale.y,.046,lift)
 var contact=Vector3(-.053,-.138,-.321).lerp(Vector3(-.205,.152,-.143),rub)
 contact.z-=.062*sin(PI*rub)
 r.wash_pitch=1.91+.47*rub
 var pad=Vector3(0.,-.063,-.078)
 var aim=r.body.to_local(r.head.to_global(contact))
 r.wash_target=aim-Basis(X,r.wash_pitch-r.body.rotation.x)*pad
