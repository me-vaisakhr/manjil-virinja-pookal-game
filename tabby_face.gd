extends RefCounted
# All dimensions are in withers units, matching the existing neck, ear,
# eyelid and jaw joints. Markings live entirely on the skull's vertices.
const MILK=Color("f5e9d0")
const LINE=Color("493027")
const PUPIL=Color("1b1919")
# Y, half-width, front and back of a horizontal head section.
const PROFILE=[
 [-.152,.016,-.106,-.065],[-.132,.108,-.166,.063],
 [-.095,.162,-.196,.124],[-.056,.196,-.226,.157],
 [-.033,.209,-.240,.171],[-.014,.216,-.25,.179],
 [.0,.217,-.255,.184],[.016,.216,-.252,.188],
 [.033,.213,-.248,.19],[.049,.208,-.246,.19],
 [.066,.205,-.245,.189],[.083,.203,-.244,.186],
 [.10,.20,-.242,.181],[.118,.198,-.236,.174],
 [.134,.193,-.229,.168],[.157,.185,-.215,.156],
 [.18,.171,-.196,.138],[.203,.148,-.168,.116],
 [.221,.118,-.139,.089],[.235,.079,-.105,.059],
 [.242,.046,-.077,.032],[.245,.001,-.023,-.022]]
const STEPS=48

static func _tone(p,angle,coat):
 var y=p.y
 var x=absf(p.x)
 var a=absf(angle)
 var color=coat
 # Pale lower cheeks and a narrow cream blaze running down the bridge.
 var bib=(1.-smoothstep(-.12,.014,y))*(1.-smoothstep(.45,1.94,a))
 var bridge=(1.-smoothstep(.018,.083,x))*(1.-smoothstep(.0,.104,y))*(1.-smoothstep(.5,1.,a))
 color=color.lerp(MILK,maxf(.86*bib,.45*bridge))
 # A broken M on the crown. Offset and widen each strand towards the nape.
 var band=smoothstep(.111,.207,y)
 var fork=absf(a-(.105+.078*band))
 var outer=absf(a-(.55+.15*band))
 var ink=(1.-smoothstep(.013,.045+.114*band,fork))*smoothstep(.103,.162,y)
 ink+=.82*(1.-smoothstep(.014,.061+.118*band,outer))*smoothstep(.127,.204,y)
 # Soft taper over the top, two curved stripes at the side of each cheek.
 ink*=1.-smoothstep(.221,.247,y)
 var t=smoothstep(.63,1.8,a)
 var cheek=absf(y-.042-.031*t+.025*sin(t*PI))
 var lower=absf(y+.013-.048*t+.023*sin(t*PI))
 ink+=smoothstep(.64,.94,a)*(1.-smoothstep(1.27,1.89,a))*((1.-smoothstep(.001,.018,cheek))+.84*(1.-smoothstep(.001,.017,lower)))
 var orbit=Vector2((x-.08)/.067,(y-.065)/.047).length()
 var rim=(1.-smoothstep(.53,1.4,orbit))*(1.-smoothstep(.75,.94,a))
 return color.darkened(.35*ink+.27*rim)

static func _point(section,angle):
 var a=PROFILE[section]
 var z=lerpf(a[2],a[3],.5-.5*cos(angle))
 # The bridge rises gradually out of the brow into the nose leather.
 var bridge=1.-smoothstep(.004,.067,absf(a[0]+.008))
 z-=.037*bridge*(1.-smoothstep(.003,.31,absf(angle)))
 return Vector3(a[1]*sin(angle),a[0],z)

static func skull(b,coat):
 var base=b.vertices.size()
 # More samples on the face than on the back of the skull.
 for row in PROFILE.size():
  for i in STEPS:
   var j=i if i<=STEPS/2 else i-STEPS
   var angle=j*.087 if absi(j)<=16 else signi(j)*lerpf(1.392,PI,(absi(j)-16)/8.)
   var point=_point(row,angle)
   var across=_point(row,angle+.01)-_point(row,angle-.01)
   var rise=_point(mini(PROFILE.size()-1,row+1),angle)-_point(maxi(0,row-1),angle)
   b.vertices.append(point)
   b.colors.append(_tone(point,angle,coat))
   b.normals.append(rise.cross(across).normalized())
   if row>0:
    var k=base+row*STEPS+i
    var n=base+row*STEPS+(i+1)%STEPS
    b.indices.append_array(PackedInt32Array([k-STEPS,n-STEPS,k,n-STEPS,n,k]))

 # Close both ends so a low camera cannot see inside the chin.
 for row in [0,PROFILE.size()-1]:
  var ring=base+row*STEPS
  var mid=b.vertices.size()
  b.vertices.append((b.vertices[ring]+b.vertices[ring+STEPS/2])*.5)
  b.colors.append(b.colors[ring])
  b.normals.append(Vector3.DOWN if row==0 else Vector3.UP)
  for i in STEPS:
   var a=ring+i
   var next=ring+(i+1)%STEPS
   b.indices.append_array(PackedInt32Array([mid,next,a] if row==0 else [mid,a,next]))

static func head(b,coat):
 skull(b,coat)
 # Two small whisker pads meet the bridge without obscuring the mouth.
 for side in [-1.,1.]:
  var pad=b.vertices.size()
  b.egg(Vector3(.05*side,-.045,-.239),Vector3(.07,.05,.058),MILK,14,7)
  for j in range(pad,b.vertices.size()):
   var p=b.vertices[j]
   var tone=smoothstep(-.045,.009,p.y)
   b.colors[j]=MILK.lerp(coat,.36*tone+.28*smoothstep(.078,.122,absf(p.x)))
  for i in 4:
   var start=Vector3(side*(.067+.009*(i%2)),-.028-i*.012,-.239)
   var uv=Vector2((absf(start.x)-.05)/.07,(start.y+.045)/.05)
   start.z-=.057*sqrt(1.-uv.length_squared())
   b.egg(start,Vector3.ONE*.0034,Color("9b6953"),5,3)
   var turn=start+Vector3(side*.104,.015-.012*i,-.012)
   var tip=start+Vector3(side*(.244-.011*i),.022-.027*i,-.005)
   b.rod(start,turn,.0024,MILK,.00165,4)
   b.rod(turn,tip,.00165,MILK,.00035,4)
  var bend=Vector3(side*.028,-.074,-.284)
  b.rod(Vector3(0,-.064,-.284),bend,.003,LINE,.0026,5)
  b.rod(bend,Vector3(side*.059,-.076,-.278),.0026,LINE,.001,5)
 b.rod(Vector3(0,-.022,-.295),Vector3(0,-.064,-.284),.0027,LINE,.0027,5)
 var tip=Vector3(0,-.033,-.297)
 var nose=Vector3(0,-.006,-.305)
 var top=Vector3(0,.005,-.286)
 for s in [-1.,1.]:
  var corner=Vector3(.031*s,-.007,-.295)
  var edge=Vector3(.031*s,-.003,-.273)
  var back=Vector3(0,-.033,-.272)
  b.face(top,edge,corner,nose,Color("d27a67"))
  b.face(corner,nose,tip,tip,Color("b6574b"))
  b.face(edge,corner,tip,back,Color("964139"))
  b.egg(Vector3(.017*s,-.011,-.299),Vector3(.006,.003,.002),LINE,7,4)

# Concentric eyelid and iris rings follow the same almond outline. All
# parts flatten with the existing blink animation.
static func eye(b,head_node,side,sea_green=false):
 const N=24
 var base=b.vertices.size()
 var radii=[1.,.935,.863,.46,.05]
 var depths=[.01,-.001,-.003,-.009,-.01]
 for row in radii.size():
  for i in N:
   var t=i*TAU/N
   var h=sin(t)
   var x=cos(t)
   var size=radii[row]
   var y=h*(1.-.22*x*x)
   var p=Vector3(.049*x*size,(.032*y+.006*x*side)*size,depths[row])
   var tint=LINE
   if row==1:tint=PUPIL
   if row>1:
    var top=Color("497276") if sea_green else Color("92702c")
    var bottom=Color("b6e6d8") if sea_green else Color("e2cf75")
    tint=top.lerp(bottom,.5-.5*h).darkened(.08*cos(9.*t))
   b.vertices.append(p)
   b.colors.append(tint)
   b.normals.append(Vector3(.56*x*size,.49*y*size,-1.).normalized())
   if row:
    var k=base+row*N+i
    var next=base+row*N+(i+1)%N
    b.indices.append_array(PackedInt32Array([k-N,next-N,k,next-N,next,k]))
 b.egg(Vector3(-.007*side,0.,-.009),Vector3(.0107,.023,.005),PUPIL,12,6)
 b.egg(Vector3(.008-.007*side,.012,-.014),Vector3.ONE*.0053,Color.WHITE,7,4)
 return b.flush(head_node,Vector3(.084*side,.059,-.227),side*-.437)

static func ear(b,coat,s):
 var inside=Color("b87666")
 var edge=coat.lerp(MILK,.32)
 var low=Vector3(-.117*s,-.073,-.062)
 var high=Vector3(.073*s,-.068,-.017)
 var apex=Vector3(.066*s,.172,.012)
 var back=Vector3(0,-.042,.112)
 var center=Vector3(.016*s,.048,.012)
 var border=[low,Vector3(-.083*s,.043,-.065),Vector3(.017*s,.145,-.022),Vector3(.05*s,.17,.001),apex,Vector3(.078*s,.15,.01),Vector3(.087*s,.062,-.006),Vector3(.088*s,-.006,-.014),high]
 for i in border.size():
  var a=border[i]
  var d=border[(i+1)%border.size()]
  var j=a.lerp(center,.23)
  var k=d.lerp(center,.23)
  var lip=edge if i<3 else coat
  var shade=inside.darkened(.04*i)
  if s>0:
   b.face(a,d,k,j,lip)
   b.face(j,k,center,center,shade)
   b.face(d,a,back,back,coat)
  else:
   b.face(d,a,j,k,lip)
   b.face(k,j,center,center,shade)
   b.face(a,d,back,back,coat)
