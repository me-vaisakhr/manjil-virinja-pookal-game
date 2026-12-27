extends RefCounted
# Build both silhouette resolutions once. The rig keeps its pivots and IK
# solver when a camera move changes which set of surfaces is displayed.
const COAT=Color("b46530")
const TAN=Color("d88a42")
const CREAM=Color("f7e3b8")
const MASK=Color("72351f")
const LIP=Color("2b1917")
const U=Vector3.UP
const F=Vector3.FORWARD
var b=preload("res://craft.gd").new()
var parts=[]
var near=true
var puppy=false

func _init():
 b.anatomical=true

func surface(parent,at,draw):
 var part=MeshInstance3D.new()
 part.position=at
 parent.add_child(part)
 parts.append([part,null,null])
 replace(part,draw)
 return part

func replace(part,draw):
 for entry in parts:
  if entry[0]!=part:continue
  for i in [1,2]:
   draw.call(i==1)
   entry[i]=mesh()
  part.mesh=entry[1 if near else 2]
  return

func mesh():
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=b.vertices
 arrays[Mesh.ARRAY_NORMAL]=b.normals
 arrays[Mesh.ARRAY_COLOR]=b.colors
 arrays[Mesh.ARRAY_INDEX]=b.indices
 var simple=ArrayMesh.new()
 simple.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 simple.surface_set_material(0,b.material)
 b.vertices=PackedVector3Array()
 b.normals=PackedVector3Array()
 b.colors=PackedColorArray()
 b.indices=PackedInt32Array()
 return simple

func detail(camera,root):
 if not is_instance_valid(camera):return
 var width=root.scale.x/maxf(.001,root.global_position.distance_to(camera.global_position)*tan(deg_to_rad(camera.fov)*.5))
 # Switch below about 20 pixels of head width at 720p. Separated
 # thresholds avoid flipping back and forth near a boundary.
 if (width>.17 if near else width<.215):return
 near=not near
 for item in parts:item[0].mesh=item[1 if near else 2]

# Longitudinal sections, from nose to nape or brisket to hip. Use upper
# and lower radii independently so the brow and jaw have different slopes.
# Each tuft shares the skin's draw call and vertex colours. Paired tapered
# tips follow the coat rather than the global vertical as the dog moves.
static func tuft(batch,p:Vector3,normal:Vector3,flow:Vector3,hue:Color,size:float,seed:int):
 var forward=flow.slide(normal)
 if forward.length_squared()<.001:forward=Vector3.BACK.slide(normal)
 var axis=forward.normalized()
 var span=axis.cross(normal)
 var k=batch.vertices.size()
 var jitter=sin(seed*38.73)
 var length=size*(.84+.19*cos(seed*9.16))
 var base=p-normal*.003
 var width=span*length*.115
 var tip=p+(axis+span*.18*jitter+normal*(.32+.09*sin(seed*17.43)))*length
 batch.vertices.append(base-width)
 batch.vertices.append(base+width)
 batch.vertices.append(tip)
 batch.vertices.append(tip-length*(axis*.18+width.normalized()*.14))
 batch.normals.append(normal)
 batch.normals.append(normal)
 batch.normals.append((normal+span*.16*jitter).normalized())
 batch.normals.append((normal-span*.20).normalized())
 var tint=hue.darkened(.11+.1*sin(seed*4.29))
 batch.colors.append(tint)
 batch.colors.append(tint)
 batch.colors.append(hue.lightened(.085+.07*jitter))
 batch.colors.append(hue)
 batch.indices.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+1]))

func coat(base,n,rows,zone):
 for j in range(1,rows-2):
  for i in n:
   var k=base+n*j+i
   var next=base+n*j+(i+1)%n
   var p=b.vertices[k]
   var length=.043
   var flow=Vector3(0.,-.31,1.)
   var count=4
   if zone==0:
    if p.z<-.21:
     length=.078
     flow=Vector3(0.,-1.,.38)
     count=9
    elif p.y>.10:length=.052
    elif p.z>.2:flow.y=-.88
   elif zone==1:
    if p.z<-.126 or (p.z<-.049 and p.y>-.018):continue
    length=.019
    flow.y=-.65 if p.y<0. else .15
    count=3
   else:
    length=.076 if p.y<0. else .055
    flow.y=-.62
    count=9
   for q in count:
    var seed=k*11+q
    var u=fposmod(seed*.618034,1.)
    var v=fposmod(seed*.414214,1.)
    var at=p.lerp(b.vertices[next],u).lerp(b.vertices[k+n].lerp(b.vertices[next+n],u),v)
    var hue=b.colors[k].lerp(b.colors[next],u).lerp(b.colors[k+n].lerp(b.colors[next+n],u),v)
    var normal=b.normals[k].lerp(b.normals[next],u).lerp(b.normals[k+n].lerp(b.normals[next+n],u),v).normalized()
    tuft(b,at,normal,flow,hue,length,seed)

func loft(profile,n,zone):
 var base=b.vertices.size()
 for row in profile:
  for i in n:
   var a=TAU*i/n
   var h=cos(a)
   var p=Vector3(sin(a)*row[2],row[1]+h*(row[3] if h>=0. else row[4]),row[0])
   var colour=TAN
   if zone==0:
    var y=h+.065*sin(19.*p.z+4.*p.x)+.039*sin(58.*p.z-22.*p.x)
    colour=COAT.lerp(TAN,1.-smoothstep(-.5,.89,y))
    colour=colour.lerp(Color("633321"),smoothstep(.16,.94,y)*.89)
    var bib=smoothstep(.16,.31,-p.z)
    colour=colour.lerp(CREAM,1.-smoothstep(-.69+.57*bib,-.47+.68*bib,y))
   elif zone==1:
    var t=smoothstep(.016,.104,-p.z)
    colour=TAN.lerp(COAT,smoothstep(.24,.97,h))
    var patch=smoothstep(.015,.10,-p.z)*smoothstep(-.006,.033,p.y)
    if puppy and p.x<0.:patch*=.13
    colour=colour.lerp(Color("492521"),patch)
    var brow=Vector2((absf(p.x)-.062)/.035,(p.y-.071)/.026).length()
    colour=colour.lerp(Color("f5c882"),.9*patch*(1.-smoothstep(.12,1.04,brow)))
    # The central blaze narrows between the eyes, then fans out into
    # two light cheek patches. The bridge stays tawny behind the nose.
    var stripe=1.-smoothstep(.008,.034 if puppy else .025,absf(p.x-.003*sin(p.z*54.)))
    stripe*=smoothstep(.022,.079,-p.z)*smoothstep(-.034,.020,p.y)
    var cheek=1.-smoothstep(-.045+.043*t,-.025+.052*t,p.y)
    cheek*=smoothstep(-.011,.077,-p.z)
    colour=colour.lerp(CREAM,maxf(stripe,cheek))
    if p.z<-.13:colour=colour.lerp(Color("dbb382"),smoothstep(.18,.217,-p.z)*.46)
    if p.z<-.096:colour=colour.lerp(LIP,1.-smoothstep(-.077,-.067,p.y))
   elif zone==2:
    colour=COAT.lerp(TAN,1.-smoothstep(.0,.94,h))
    colour=colour.lerp(CREAM,1.-smoothstep(-.22,.16,h))
   else:colour=Color("221c1c").lerp(Color("443130"),smoothstep(-.66,1.,h))
   b.vertices.append(p)
   b.colors.append(colour)
 join(base,n,profile.size())
 if n>=18 and zone!=3:coat(base,n,profile.size(),zone)

func join(base,n,count):
 for row in count:
  for i in n:
   var k=base+row*n+i
   var next=base+row*n+(i+1)%n
   var across=b.vertices[next]-b.vertices[base+row*n+(i+n-1)%n]
   var along=b.vertices[k+n if row+1<count else k]-b.vertices[k-n if row else k]
   b.normals.append(along.cross(across).normalized())
   if row:
    b.indices.append_array(PackedInt32Array([k-n,next-n,k, k,next-n,next]))
 # Close both ends with a triangle fan.
 var last=base+(count-1)*n
 for i in range(1,n-1):
  b.indices.append_array(PackedInt32Array([base,base+i+1,base+i,last,last+i,last+i+1]))

func trunk(high):
 loft([[-.344,-.002,.012,.026,.03],[-.318,-.004,.073,.096,.096],
  [-.288,-.007,.113,.151,.142],[-.24,.0,.134,.177,.18],[-.18,.0,.145,.19,.194],
  [-.118,0.,.147,.181,.191],[-.05,0.,.138,.169,.171],[.015,.006,.121,.153,.133],
  [.085,.021,.109,.139,.104],[.144,.025,.116,.14,.104],[.20,.021,.132,.148,.127],
  [.256,.021,.125,.135,.116],[.302,.017,.094,.105,.085],[.33,.019,.048,.066,.049],
  [.342,.027,.012,.024,.018]],24 if high else 10,0)

func throat(high):
 loft([[-.30,0.,.057,.073,.052],[-.244,.0,.090,.107,.087],[-.17,.007,.106,.104,.119],
  [-.106,.0,.125,.13,.138],[-.047,0.,.132,.144,.153],[.006,0.,.12,.133,.13],
  [.062,0.,.078,.08,.08]],18 if high else 9,2)

func skull(high):
 loft([[-.225,-.032,.022,.023,.026],[-.215,-.036,.047,.035,.036],[-.196,-.038,.06,.042,.041],
  [-.17,-.032,.067,.048,.047],[-.15,-.023,.069,.046,.055],[-.132,-.008,.077,.058,.074],
  [-.118,.0,.085,.079,.089],[-.099,.003,.101,.096,.104],[-.075,.003,.117,.11,.115],
  [-.04,.003,.127,.121,.121],[0.,.006,.128,.126,.118],[.043,.007,.12,.121,.107],
  [.079,.004,.105,.108,.089],[.11,.0,.076,.082,.07],[.138,.0,.021,.024,.022]],48 if high else 16,1)
 # Nose leather with a rounded bridge, paired nostrils and a centre groove.
 loft([[-.244,-.018,.019,.015,.012],[-.24,-.015,.035,.019,.019],[-.23,-.015,.044,.024,.027],
  [-.217,-.012,.043,.024,.025],[-.204,-.013,.034,.021,.017]],16 if high else 8,3)
 if high:
  b.rod(Vector3(0,-.024,-.244),Vector3(0,-.057,-.222),.0018,LIP,.0011,5)
  for side in [-1,1]:
   b.egg(Vector3(side*.023,-.015,-.2405),Vector3(.011,.006,.0044),Color("120e10"),10,5)
   b.egg(Vector3(side*.024,-.007,-.238),Vector3(.009,.0015,.0025),Color("6a5047"),8,4)
   for i in 3:
    for j in 2:
     var y=-.036-j*.012-i*.002
     var z=-.176-.012*i+.005*j
     var x=.066-.002*i-.003*i*i-.003*j
     b.egg(Vector3(side*x,y,z),Vector3.ONE*.00185,Color("764734"),6,4)
 b.egg(Vector3(0,-.077,-.157),Vector3(.058,.009,.065),LIP,12,5)

func chin(high):
 b.egg(Vector3(0,-.012,-.063),Vector3(.050,.021,.073),CREAM,14 if high else 8,6)
 b.egg(Vector3(0,.005,-.065),Vector3(.051,.012,.071),LIP,12,5)
 b.egg(Vector3(0,.011,-.101),Vector3(.033,.008,.043),Color("cf706b"),12,6)

func eye(high,side):
 b.egg(Vector3.ZERO,Vector3(.023,.017,.012),LIP,14 if high else 8,7 if high else 4)
 if high:
  # The dark limbal ring and iris follow the same curved glossy surface
  # as the pupil, so the A9 lighting highlight can travel across the eye.
  var start=b.vertices.size()
  for row in [[.0001,.0195],[.008,.0181],[.010,.0174],[.0104,.0172],[.014,.0147],[.015,.0137],[.017,.010]]:
   for j in 28:
    var a=TAU*j/28.
    var normal=Vector3(sin(a)*row[0],cos(a)*row[0]*.9,-row[1])
    b.vertices.append(normal+Vector3(-side*.0018,0.,0.))
    b.normals.append(normal.normalized())
    var c=Color("110f12")
    if row[0]>.010 and row[0]<.015:
     c=Color("6d3017").lerp(Color("e2993d"),.47-.28*cos(a)+.16*sin(j*7.2))
    b.colors.append(c)
  # Rings run outwards from the pupil.
  for row in 6:
   for j in 28:
    var k=start+row*28+j
    var next=start+row*28+(j+1)%28
    b.indices.append_array(PackedInt32Array([k,k+28,next,next,k+28,next+28]))
  b.egg(Vector3(-.005,.005,-.018),Vector3(.0021,.0017,.0017),Color("d6e5ed"),7,4)
  # Follow the eye rather than flattening the cheek during a blink.
  for edge in [-1,1]:
   var last=Vector3(-.022,-side*.004,.0)
   for i in range(1,9):
    var u=i*.25-1.
    var arc=sin(i*PI/8.)
    var end=Vector3(.022*u,side*u*.004+edge*.015*arc,-.012*arc)
    b.rod(last,end,.0026 if edge==1 else .0017,LIP,-1.,5)
    last=end

# A concave ear with a thick rolled rim. Young ears fold over the forehead.
func ear(high,side,youth):
 var base=b.vertices.size()
 var n=22 if high else 10
 var bands=[[-.018,.037],[.006,.058],[.026,.061],[.052,.054],[.078,.044],[.101,.032],[.123,.021],[.141,.012],[.15,.004]]
 for band in bands:
  var t=maxf(0.,band[0]/.15)
  var fold=smoothstep(.36,1.07,t)*youth
  for i in n:
   var a=TAU*i/n
   var x=sin(a)
   var h=cos(a)
   var w=band[1]
   var bowl=maxf(0.,h)*smoothstep(.0,.34,t)
   var p=Vector3(side*(.047*t+.052*fold)+x*w,band[0]*(1.-.12*youth)-.204*fold,
    .022*t-.117*fold-.58*w*h+.57*w*bowl*bowl)
   var c=COAT.lerp(Color("66311e"),.6*t)
   if h>0.:
    c=Color("df975a").lerp(Color("8b4838"),smoothstep(.32,.70,h))
    c=c.lerp(Color("552c24"),smoothstep(.6,1.,h)*(1.-t))
   b.vertices.append(p)
   b.colors.append(c)
 # Rings here grow along Y with their front at -Z.
 join(base,n,bands.size())
 if high:
  for j in range(1,7):
   for i in n:
    if i<4 or i>18:continue
    var k=base+j*n+i
    var flow=b.vertices[k+n]-b.vertices[k]
    tuft(b,b.vertices[k]+flow*fposmod(k*.39,1.),b.normals[k],flow.normalized(),b.colors[k],.018,k)

func brush(high,i):
 var a=.045-.0046*i
 var hue=COAT if i<4 else (TAN if i<5 else CREAM)
 b.egg(Vector3.ZERO,Vector3.ONE*a,hue,9 if high else 6,5 if high else 3)
 b.rod(Vector3.ZERO,-F*.063,a,hue,a-.0046)
 if not high:return
 for j in 56:
  var t=fposmod(j*.618034,1.)
  var normal=Vector3(cos(j*.83),sin(j*.83),0.)
  var p=normal*(a-.0046*t)-F*.063*t
  tuft(b,p,normal,-F,hue,.078 if i<6 else .047,j+56*i)
