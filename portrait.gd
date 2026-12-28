extends RefCounted

# Local portrait coordinates. The chin rests just below the head pivot,
# with the nose facing -Z. The hair artist samples the same cranial curve.
const JAW=[.0,.006,-.006,.018,-.012,-.004]
const CHEEK=[.0,.004,-.003,.008,-.002,.005]
const CHIN=[.0,.008,-.006,.001,-.002,-.008]

# Ratios change continuously from primary school age into adulthood.
# Only the visible mesh is enlarged. The neck socket, gaze pivot and
# vehicle inertia targets stay in the unscaled coordinate frame.
static func youth(p)->float:
 return 1.-smoothstep(6.,18.,float(p.get("age",24)))

static func proportions(p)->Vector3:
 # Keep the authored facial features proportional to the body, rather
 # than giving every adult a deliberately oversized stylised head.
 var adult=Vector3(.80,.79,.82)
 var child=Vector3(.93,.90,.94)
 return adult.lerp(child,youth(p))

static func mount(p)->Vector3:
 # Seat the back of the skull over the neck instead of above it.
 # Keep ears, hair, eyes and mouth on this same shortened mount.
 return Vector3(0.,lerpf(.001,.005,youth(p)),-.006)

# The neck pivot remains the exact same rigid transform used by seating,
# swimmer balance, and vehicle inertia. Only the visible head is fitted.
static func fit(head:Node3D,node:Node3D):
 var face=head.get_node("Portrait")
 node.position=face.position+node.position*face.scale
 node.scale*=face.scale

static func point(m,local:Vector3)->Vector3:
 return m.head.get_node("Portrait").to_global(local)

static func _skull(p,y:float)->Vector3:
 # Radius, front and back planes, swept from chin to crown.
 if y>=.190:
  var t=clampf((y-.190)/.133,0.,1.)
  var radius=sqrt(maxf(0.,1.-t*t))
  return Vector3(.122*radius,.0095+.1465*radius,-.0095+.1465*radius)
 var i=int(p.get("face",0))%JAW.size()
 var jaw=1.-smoothstep(.035,.129,y)
 var cheek=smoothstep(.044,.115,y)*(1.-smoothstep(.115,.186,y))
 var chin=-.024+CHIN[i]
 var t=clampf((y-chin)/(.190-chin),0.,1.)
 var radius=sqrt(maxf(0.,t*(2.-t)))
 var width=.122*pow(radius,.69)+JAW[i]*jaw*radius+CHEEK[i]*cheek
 var young=youth(p)
 var soft=.122*pow(radius,.902)+.0036*cheek+.25*(JAW[i]*jaw*radius+CHEEK[i]*cheek)
 width=lerpf(width,soft,young)
 var front=.156-.031*(1.-smoothstep(chin,.128,y))-.024*(1.-smoothstep(chin,chin+.016,y))
 var curved=.156-.056*(1.-pow(radius,.83))-.015*(1.-smoothstep(chin,.095,y))
 front=lerpf(front,curved,young)
 var back=.137-.078*(1.-smoothstep(.01,.172,y))-.16*(1.-sqrt(smoothstep(chin,chin+.002,y)*smoothstep(chin,.043,y)))
 return Vector3(width,front,back)

static func scalp(p,y:float,angle:float)->Vector3:
 var s=_skull(p,y)
 var c=cos(angle)
 var f=signf(c)*pow(absf(c),.82 if c>0. else 1.)
 return Vector3(s.x*sin(angle),y,.5*(s.z-s.y)-.5*(s.y+s.z)*f)

# Variants have matching skin, orbit and facial hair attachment points.
# A common root keeps expression offsets separate from the bus sway rig.
const EYE_Y=.150
const SPACING=[.047,.049,.046,.046,.050,.046]
const EYE_W=[.025,.026,.023,.025,.025]
const EYE_H=[.0105,.0126,.0085,.011,.0102]
const EYE_SLOPE=[.001,.0006,.0005,.0035,-.0018]
const LIP_W=[.035,.037,.030,.041,.035]
const LIP_H=[.0062,.0084,.0059,.0065,.0074]
const ALA=[.017,.022,.014,.019,.016]
const NOSE_H=[.023,.021,.021,.024,.028]
const BRIDGE=[.014,.010,.013,.011,.019]
const GOLD=Color("e1ae56")
const IRON=Color("46362d")

static func _tone(c:Color,f:float)->Color:
 return Color(clampf(c.r*f,0.,1.),clampf(c.g*f,0.,1.),clampf(c.b*f,0.,1.))
static func _sq(x:float)->float:return x*x
static func _bell(x:float,y:float)->float:return exp(-x*x-y*y)

static func _relief(p,x:float,y:float)->float:
 if y>.204 or y< -.012:return 0.
 var i=p.nose
 var a=absf(x)
 var age=smoothstep(30.,76.,p.age)
 var young=youth(p)
 y+=.008*young*smoothstep(.053,.101,y)
 var wing=ALA[i]*(1.-.14*young)
 var brow=BRIDGE[i]
 var w=wing*lerpf(1.,.72,smoothstep(.116,.169,y))
 var tip=NOSE_H[i]+age*.002
 var point=.111-(.004 if i==4 else 0.)-age*.002
 # Superimposed lobes form the bridge, alae, tip and philtrum.
 var nose=brow*_bell(a/(w*.91),(y-.142)/.034)
 nose+=tip*_bell(a/(w*1.1),(y-point)/(.019 if i==3 else .016))
 nose+=.013*_bell((a-wing*.99)/(wing*.57),(y-.103)/.009)
 nose+=.003*_bell(a/.007,(y-.096)/.012)
 nose+=.002*_bell((a-.006)/.004,(y-.086)/.01)
 var orbit=a-SPACING[p.face]
 var brow_bone=.0058*_bell(orbit/.039,(y-.174)/.012)
 var temple=.0052*_bell(orbit/.03,(y-.151)/.015)
 var cheek=(.011-age*.002)*_bell((a-.066)/.036,(y-.116+age*.012)/.032)
 var jaw=.012*_bell(a/.042,(y-.015)/.024)
 var lips=.009*_bell(a/.043,(y-.064)/.019)
 cheek+=young*.006*_bell((a-.069)/.046,(y-.097)/.046)
 return nose*(1.-.27*young)+brow_bone*(1.-.48*young)-temple*(1.-.29*young)+cheek+jaw*(1.-.52*young)+lips

static func _front(p,x:float,y:float,raise:float=0.)->Vector3:
 var s=_skull(p,y)
 var z=.5*(s.z-s.y)-.5*(s.y+s.z)*pow(maxf(.00001,1.-_sq(x/maxf(.0001,s.x))),.41)
 return Vector3(x,y,z-_relief(p,x,y)-raise)

static func _skin(p,x:float,y:float,surface:float,old:float)->Color:
 var a=absf(x)
 var young=youth(p)
 var shadow=.075*(1.-smoothstep(-.002,.035,y))+.085*(1.-surface)
 var blush=_bell((a-.071)/.031,(y-.109)/.023)
 y+=.008*young*smoothstep(.053,.101,y)
 var eye=_bell((a-SPACING[p.face])/.033,(y-.154)/.020)
 var bag=_bell((a-SPACING[p.face])/.032,(y-.133)/.007)
 var shade=.26*_bell(a/.023,(y-.096)/.008)
 var warm=blush*(.15+.032*young)+.13*_bell(a/.025,(y-.111)/.02)
 shadow+=(1.-.32*young)*surface*(eye*.145+bag*(.06+.11*old)+shade+.092*_bell(a/.032,(y-.05)/.009))
 return _tone(p.skin,1.-shadow)*Color(1.+.41*warm,1.-.52*warm,1.-.30*warm)

static func _facial_hair(p):
 return p.hair_color.lerp(Color("bab3a7"),.69*smoothstep(35.,77.,p.age))

static func _skinning(b,p):
 var hair=_facial_hair(p)
 var start=b.vertices.size()
 var old=smoothstep(33.,76.,p.age)
 var base=-.024+CHIN[p.face]
 var rings=[base,base+.0016,base+.0048,base+.008,base+.013,.0002,.006,.014,.024,.034,.045,.053,.059,.065,.071,.077,.082,.087,.091,.095,.098,.101,.104,.107,.110,.113,.116,.12,.125,.13,.136,.143,.15,.157,.164,.170,.176,.182,.19,.20,.214,.23,.247,.263,.28,.292,.302,.31,.317,.321,.323]
 var n=68
 for row in rings.size():
  var y=rings[row]
  var s=_skull(p,y)
  for col in n:
   var f=float(col-n/2)/(n*.5)
   var a=f*(1.17+absf(f)*(PI-1.17))
   var c=cos(a)
   var x=s.x*sin(a)
   var z=.5*(s.z-s.y)-.5*(s.y+s.z)*signf(c)*pow(absf(c),.82 if c>0. else 1.)
   var front=smoothstep(0.,.38,c)
   z-=front*_relief(p,x,y)
   b.vertices.append(Vector3(x,y,z))
   var color=_skin(p,x,y,front,old)
   # Low-frequency melanin, vascular warmth and age-specific mottling
   # are baked into the existing vertex stream. No new texture or draw.
   var seed=float(posmod(int(p.seed),997))*.037
   var patch=sin(x*63.+seed+sin(y*41.))*cos(y*53.-seed*.73+sin(a*3.))
   var fine=sin(x*139.-y*83.+seed*2.)*sin(y*167.+a*4.)
   var mottling=(.024+.038*old)*patch+.014*fine
   var sun=.038*front*smoothstep(.16,.24,y)
   color=_tone(color,1.+mottling-sun)
   var warm=.035*front*_bell((absf(x)-.065)/.047,(y-.118)/.045)
   color*=Color(1.+warm,1.-warm*.56,1.-warm*.8)
   # Graded stubble follows the chin and temples, not the lips.
   if p.beard>=4 and p.age>=18:
    var amount=_beard_mask(p,x,y,c)
    color=color.lerp(hair,(.47 if p.beard==4 else .88)*amount)
   b.colors.append(color)
 for row in rings.size():
  for col in n:
   var i=start+row*n+col
   var next=i+1 if col+1<n else i+1-n
   var prev=i-1 if col else i+n-1
   var u=b.vertices[next]-b.vertices[prev]
   var v=b.vertices[mini(i+n,start+(rings.size()-1)*n+col)]-b.vertices[maxi(i-n,start+col)]
   var normal=v.cross(u).normalized()
   if row==0:normal=Vector3.DOWN
   elif row==rings.size()-1:normal=Vector3.UP
   b.normals.append(normal)
   if row:
    b.indices.append_array(PackedInt32Array([i-n,next-n,i,next-n,next,i]))

static func _beard_mask(p,x:float,y:float,c:float)->float:
 if c<-.15 or y>.156:return 0.
 var beard=p.beard
 var a=absf(x)
 var side=1.-smoothstep(.09,.45,c)
 var line=.038+.053*smoothstep(.036,.087,a)+.061*side
 if beard==6:line+=.012
 if beard==7:line=.049-.032*smoothstep(.019,.044,a)
 var mask=(1.-smoothstep(line-.008,line+.005,y))*smoothstep(-.15,.11,c)
 if beard==7:mask*=1.-smoothstep(.028,.052,a)
 return mask

# Small convex strips pressed onto the skin. A column contains its two
# edges and a raised crest. Cross sections share vertices and normals.
static func _ribbon(b,rows):
 var start=b.vertices.size()
 var span=rows[0].size()
 for row in rows.size():
  for j in span:
   var t=rows[row][j]
   b.vertices.append(t[0])
   b.colors.append(t[1])
   var along=rows[mini(row+1,rows.size()-1)][j][0]-rows[maxi(row-1,0)][j][0]
   var across=rows[row][mini(j+1,span-1)][0]-rows[row][maxi(0,j-1)][0]
   var normal=across.cross(along).normalized()
   if normal.z>0.:normal=-normal
   if normal.length_squared()<.2:normal=Vector3.FORWARD
   b.normals.append(normal)
   if row and j:
    var k=start+row*span+j
    if across.cross(along).z<0.:
     b.indices.append_array(PackedInt32Array([k-span-1,k-1,k,k-span-1,k,k-span]))
    else:
     b.indices.append_array(PackedInt32Array([k-span-1,k,k-1,k-span-1,k-span,k]))

static func _ears(b,p):
 for side in [-1.,1.]:
  var ear=Vector3(side*.116,.126,.002)
  b.egg(ear,Vector3(.025,.039,.026),_tone(p.skin,.98),14,9)
  b.egg(ear+Vector3(.012*side,.002,-.008),Vector3(.0138,.025,.016),_tone(p.skin,.82),10,6)
  b.egg(ear+Vector3(.013*side,-.001,-.015),Vector3(.008,.013,.011),p.skin,9,6)
  b.egg(ear+Vector3(.008*side,-.026,-.004),Vector3(.014,.015,.014),p.skin,9,6)
  if p.earring>0:
   var stud=ear+Vector3(side*.013,-.028,-.015)
   b.egg(stud,Vector3.ONE*.007,GOLD,9,6)
   b.egg(stud+Vector3(side*.003,.001,-.005),Vector3.ONE*.0039,Color("ffeabc"),8,5)
   if p.earring==2:
    b.rod(stud,stud+Vector3.DOWN*.021,.0018,GOLD)
    b.rod(stud+Vector3.DOWN*.015,stud+Vector3.DOWN*.028,.005,GOLD,.011,12)
    b.egg(stud+Vector3.DOWN*.031,Vector3.ONE*.004,Color("fff5cd"))

static func _creases(b,p):
 var aged=smoothstep(34.,72.,p.age)
 var shadow=_tone(p.skin,.82)
 for side in [-1.,1.]:
  var nostril=ALA[p.nose]*.77*side*(1.-.14*youth(p))
  var at=_front(p,nostril,.099-.008*youth(p),-.0012)
  b.egg(at,Vector3(.0055,.0026,.0033)*(1.-.24*youth(p)),_tone(p.skin,.44),10,5)
  if aged>.04:
   var tint=p.skin.lerp(shadow,aged*.88)
   var fold=[]
   for k in 12:
    var t=k/11.
    var x=side*(.027+t*.022+.005*sin(PI*t))
    var y=.093-t*.041
    var w=.00135*sin(PI*t)*aged
    fold.append([[_front(p,x-w,y,.00055),p.skin],[_front(p,x,y,.00091),tint],[_front(p,x+w,y,.00052),p.skin]])
   _ribbon(b,fold)
   for j in 2:
    var row=[]
    for k in 16:
     var t=k/15.
     var x=side*(.026+.062*t)
     var y=.14-.011*sin(PI*t)-.005*j+.0035*t
     var h=.0015*aged*sin(PI*t)
     var under=_tone(p.skin,.935)
     row.append([[_front(p,x,y-h,.00042),under],[_front(p,x,y,.00076),_tone(tint,.89)],[_front(p,x,y+h,.00042),under]])
    _ribbon(b,row)
 if aged>.19:
  for j in 2:
   var crease=[]
   for k in 20:
    var f=k/19.*2.-1.
    var x=f*(.071-.01*j)
    var y=.198+.011*j+.006*f*f
    var w=.00124*aged*(1.-f*f)
    crease.append([[_front(p,x,y-w,.00079),p.skin],[_front(p,x,y,.00113),p.skin.lerp(shadow,.73*aged)],[_front(p,x,y+w,.00074),p.skin]])
   _ribbon(b,crease)
 if p.bindi:
  b.egg(_front(p,0.,.179,.0016),Vector3(.0064,.0064,.002),Color("982820"),13,7)

# The cornea stays put during a blink. Both lids slide over it, with
# most of the displacement in the upper lid. The crease stays above it.
static func _eyelids(b,p,shape):
 var blink=float(shape=="Blink")
 var wide=float(shape=="Wide")
 var pinch=float(shape=="Pinch")
 var tense=float(shape=="Glare")
 var ex=SPACING[p.face]
 var w=EYE_W[p.eyes]*(.91+.16*youth(p))
 var h=EYE_H[p.eyes]*(.91+.28*youth(p))
 var tilt=EYE_SLOPE[p.eyes]
 var ink=_tone(p.hair_color,.58).lerp(Color("2c1714"),.66)
 var crease=_tone(p.skin,.77)
 for s in [-1.,1.]:
  var lower=[]
  var upper=[]
  for i in 23:
   var u=i/11.-1.
   var arch=pow(maxf(.0001,1.-u*u),.72)
   var x=s*(ex+w*u)
   var y=EYE_Y-.008*youth(p)+tilt*u
   var top=y+h*(.79+.71*wide-.19*pinch-.40*tense*(1.-u))*arch
   var low=y-h*arch*(.77+.27*wide-.53*pinch-.19*tense)
   var contact=y-h*.28*arch
   var bottom=lerpf(low,contact+.0006,blink)
   var edge=lerpf(top,contact-.0006,blink)
   var lash=.0017*arch+.00028
   var fold=top+lash+(.005-.001*wide)*arch
   var z=.0021+.0085*pow(arch,.65)
   var low_z=lerpf(.00215+.0078*arch,z,blink)
   var depth=.0006+.00175*arch
   lower.append([
    [_front(p,x,y-h*arch-.008*arch,.00035),_tone(p.skin,.91)],
    [_front(p,x,lerpf(y-h*arch-.007*arch,bottom,.52),depth*1.5),_tone(p.skin,.93)],
    [_front(p,x,bottom-.0016*arch,low_z),_tone(p.skin,.88)],
    [_front(p,x,bottom,low_z+.0002),_tone(crease,.83)]])
   upper.append([
    [_front(p,x,edge,z+.0011),ink],
    [_front(p,x,edge+lash,z+.0012),_tone(ink,1.17)],
    [_front(p,x,edge+lash+.00015,z+.0005),_tone(p.skin,.83)],
    [_front(p,x,lerpf(edge+lash,fold,.45),z*(.68+.36*blink)),p.skin],
    [_front(p,x,fold-.0008*arch,depth),_tone(p.skin,.86)],
    [_front(p,x,fold,depth),_tone(crease,.87)],
    [_front(p,x,fold+.0019*arch,.0002),_tone(p.skin,.95)]])
  _ribbon(b,lower)
  _ribbon(b,upper)

static func _orbit(b,p,shape):
 var ex=SPACING[p.face]
 var w=EYE_W[p.eyes]*(.91+.16*youth(p))
 var h=EYE_H[p.eyes]*(.91+.28*youth(p))
 var tilt=EYE_SLOPE[p.eyes]
 for s in [-1.,1.]:
  var orbit=[]
  for i in 23:
   var u=i/11.-1.
   var arch=pow(maxf(.0001,1.-u*u),.72)
   var x=s*(ex+w*u)
   var y=EYE_Y-.008*youth(p)+tilt*u
   var peak=.81
   if shape=="Wide":peak=1.51
   elif shape=="Pinch":peak=.64
   elif shape=="Glare":peak=.83-.39*(1.-u)
   var top=y+h*peak*arch
   var low=y-h*arch*(1.05 if shape=="Wide" else .8)
   var z=.0008+.0015*arch
   var paper=Color("c9bcae").lerp(Color("b88673"),.87*(1.-arch))
   orbit.append([
    [_front(p,x,low,z+.0004),_tone(paper,.74)],
    [_front(p,x,lerpf(low,top,.12),z+.0008),paper],
    [_front(p,x,y,z+.0014),paper],
    [_front(p,x,lerpf(low,top,.88),z+.0008),_tone(paper,.92)],
    [_front(p,x,top,z+.0006),_tone(paper,.7)]])
  _ribbon(b,orbit)

static func _eyes(b,face,p):
 var ex=SPACING[p.face]
 var h=EYE_H[p.eyes]*(.91+.28*youth(p))
 var shell=_expression_mesh(b,face,p,"Eyes",["Rest","Wide","Pinch","Glare"])
 var lid=_expression_mesh(b,face,p,"Eyelids",["Rest","Blink","Wide","Pinch","Glare"])
 var iris=[]
 for s in [-1.,1.]:
  var point=_front(p,s*ex,EYE_Y-.008*youth(p)+.0004,.00534)
  var col=p.eye_color
  var r=.0115*(.73+.27*h/.0105)*(1.+.09*youth(p))
  var y=minf(r,h*1.04)
  b.egg(Vector3.ZERO,Vector3(r,y,.0022),_tone(col,.46),16,6)
  b.egg(Vector3(0.,0.,-.0011),Vector3(r*.86,y*.87,.0018),_tone(col,1.23),16,7)
  b.egg(Vector3(0.,.0005,-.0021),Vector3(r*.56,y*.69,.00125),Color("150f0e"),12,6)
  b.egg(Vector3(-.0028,.0035,-.0033),Vector3(.00167,.00167,.00076),Color("eee1d4"),8,5)
  b.egg(Vector3(.0026,-.0028,-.00336),Vector3(.00077,.00072,.00033),Color("b9a28b"),6,4)
  var pupil=b.flush(shell,point,-s*.36)
  pupil.name="IrisL" if s<0. else "IrisR"
  iris.append([pupil,point,s])
 var brows=_expression_mesh(b,face,p,"Brows",["Rest","Scowl","Grief","Arch","Skew","Firm","Soft"])
 return {"shell":shell,"lids":lid,"pupils":iris,"brows":brows}

static func _brows(b,p,shape):
 var ex=SPACING[p.face]
 var ink=_tone(p.hair_color,.58).lerp(Color("2c1714"),.66)
 var old=smoothstep(36.,76.,p.age)
 for side in [-1.,1.]:
  var points=[]
  var tint=_tone(_facial_hair(p),.83).lerp(ink,.22)
  for j in 18:
   var t=j/17.
   var x=side*(ex+lerpf(-.028,.035,t))
   var arch=sin(PI*pow(t,1.26))
   var y=.171-.003*youth(p)+arch*[.008,.007,.007,.013,.002][p.brow]*(1.-.36*youth(p))-.002*t-.002*old-.004*t*youth(p)
   # The inner ends move towards one another under tension. They lift
   # independently of the tails in grief and tip down sharply in anger.
   match shape:
    "Scowl":
     x-=side*.007*(1.-t)
     y+=-.008+.025*t-.002*arch
    "Grief":
     x-=side*.003*(1.-t)
     y+=.014-.025*t-.003*arch
    "Arch":y+=.008+.008*arch-.002*t
    "Skew":y+=side*(.010-.003*t)+.003
    "Firm":y+=.012*t-.004-.003*arch
    "Soft":y+=.004-.008*t+.001*arch
   var r=[.005,.0031,.007,.0045,.0057][p.brow]*(1.-.22*youth(p))*(1.-.83*pow(t,2.))*(.53+.58*smoothstep(.0,.14,t))
   points.append([[_front(p,x,y-r,.0033),_tone(tint,.72)],[_front(p,x,y,.0054),_tone(tint,1.13)],[_front(p,x,y+r,.003),tint]])
  _ribbon(b,points)

static func _eyewear(b,p):
 var glasses=p.glasses
 if glasses<=0:return
 var wire=glasses!=2
 var col=IRON if glasses==1 else (Color("432621") if glasses==2 else GOLD)
 var stroke=.0020 if wire else .0035
 var ex=SPACING[p.face]
 var z=-.170
 for side in [-1.,1.]:
  var a
  for i in 37:
   var t=TAU*i/36.
   var u=cos(t)
   var v=sin(t)
   if glasses==2:
    u=signf(u)*pow(absf(u),.56)
    v=signf(v)*pow(absf(v),.55)
   var h=.034 if glasses==1 else .028
   if glasses==3:h*=1.-.16*u
   var dx=u*(.038 if glasses>1 else .034)
   var f=Vector3(side*(ex+dx),EYE_Y-.008*youth(p)+h*v,z+.007*u)
   if i:b.rod(a,f,stroke,col,-1.,6)
   a=f
  # Start both temples on actual ring vertices, including angular frames.
  var rim=PI/6. if glasses==2 else .349066
  var u0=pow(cos(rim),.56) if glasses==2 else cos(rim)
  var v0=pow(sin(rim),.55) if glasses==2 else sin(rim)
  var joint=Vector3(side*(ex+(.038 if glasses>1 else .034)*u0),EYE_Y-.008*youth(p)+v0*(.034 if glasses==1 else .028)*(1.-.16*u0 if glasses==3 else 1.),z+.007*u0)
  var hinge=Vector3(side*.098,.165-.008*youth(p),-.155)
  var bend=Vector3(side*.126,.164,.001)
  b.rod(joint,hinge,stroke*1.3,col)
  b.rod(hinge,bend,stroke*1.1,col)
  b.rod(bend,Vector3(side*.128,.136,.03),stroke*1.3,col)
  b.egg(hinge,Vector3.ONE*.004,GOLD)
  var a0=Vector3(side*(ex-(.038 if glasses>1 else .034)*u0),EYE_Y-.008*youth(p)+v0*(.034 if glasses==1 else .028)*(1.+.16*u0 if glasses==3 else 1.),z-.007*u0)
  b.rod(a0,Vector3(0,a0.y+.005,-.181),stroke*1.24,col)
  b.egg(joint,Vector3.ONE*stroke*1.35,col)
 if glasses==3:b.rod(Vector3(-.035,.175-.008*youth(p),-.173),Vector3(.035,.175-.008*youth(p),-.173),stroke,col)

# Lipped opening with separate upper and lower relief. Smile raises the
# corners. Talking parts the lips from behind the bottom of the moustache.
# The lip seam, oral cavity and upper teeth share the same rails. At
# closure the tooth strip has zero height. It opens with the lips instead
# of leaving a detached white object over a closed mouth.
static func _mouth(b,p,shape):
 var lip=p.skin.lerp(Color("ae5046"),.31)*Color(.96,.71,.78)
 var upper=_tone(lip,.73)
 var lower=_tone(lip,1.16)
 var rows=[]
 var young=youth(p)
 for i in 25:
  var u=i/12.-1.
  var a=absf(u)
  var arch=pow(maxf(.0002,1.-u*u),.72)
  var base=.064+.0015*young+(.0013+.002*young)*u*u
  var x=u*LIP_W[p.mouth]*(1.-.09*young)
  var top=base
  var gap=.0019*arch
  var h=LIP_H[p.mouth]*arch
  var teeth=0.
  var push=0.
  match shape:
   "Smile":
    x*=1.125
    top+=.012*u*u+.001*arch
   "Speak":
    top+=.0017*arch
    gap+=.024*arch
    teeth=.0034
   "Frown":
    top+=.002-.016*pow(a,1.7)
    x*=.95
    h*=1.12
   "Round":
    x*=.59
    top+=.0024*arch
    push=.0044*arch
    h*=1.15
   "Spread":
    x*=1.24
    top+=.003*arch
    gap+=.004*arch
    teeth=.003
   "Sneer":
    top+=.009*exp(-pow((u-.43)/.52,2.))-.008*u*u
    gap+=.006*arch*(.5+.5*u)
    teeth=.003
    x+=.0032*arch
   "Clench":
    x*=1.12
    top-=.006*u*u
    gap+=.006*arch
    h*=.78
    teeth=.0052
   "Grin":
    x*=1.11
    top+=.004*arch
    gap+=.010*arch
    teeth=.0076
  var bottom=top-gap
  var dip=1.-(.33 if p.mouth==4 else .18)*_bell(u/.22,0.)
  var w=.00145+arch*.0044+push
  var tooth=top-teeth*arch*(1.-smoothstep(.65,.96,a))*(1.-.084*float(i%3==2))
  var ivory=Color("e4c9ab").lerp(Color("936660"),smoothstep(.33,.97,a))
  if i%3==2:ivory=_tone(ivory,.92)
  var deep=Color("351616")
  var tongue=Color("843337")
  rows.append([
   [_front(p,x,bottom-h,w*.49),lip.lerp(p.skin,.56)],
   [_front(p,x,bottom-h*.61,w*1.45),lower],
   [_front(p,x,bottom,w),_tone(lip,.73)],
   [_front(p,x,bottom+.00012,w),tongue],
   [_front(p,x,lerpf(bottom,tooth,.31),w*.94),deep],
   [_front(p,x,tooth,w),deep],
   [_front(p,x,tooth,w),_tone(ivory,.93)],
   [_front(p,x,top,w),ivory],
   [_front(p,x,top,w),upper],
   [_front(p,x,top+h*.57,w*1.42),upper],
   [_front(p,x,top+h*dip,w*.55),upper.lerp(p.skin,.33)]])
 _ribbon(b,rows)

# Build each target once per template. The running rig changes only blend
# weights, including on villagers that share the same ArrayMesh.
static func _expression_mesh(b,face,p,label,targets):
 var mesh=ArrayMesh.new()
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
 var shapes=[]
 var base=[]
 for shape in targets:
  match label:
   "Eyes":_orbit(b,p,shape)
   "Eyelids":_eyelids(b,p,shape)
   "Brows":_brows(b,p,shape)
   "Lips":_mouth(b,p,shape)
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=b.vertices
  a[Mesh.ARRAY_NORMAL]=b.normals
  if shape=="Rest":
   base=a
   a[Mesh.ARRAY_COLOR]=b.colors
   a[Mesh.ARRAY_INDEX]=b.indices
  else:
   mesh.add_blend_shape(shape)
   for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
    for j in b.vertices.size():a[k][j]-=base[k][j]
   shapes.append(a)
  b.vertices=PackedVector3Array()
  b.normals=PackedVector3Array()
  b.colors=PackedColorArray()
  b.indices=PackedInt32Array()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
 mesh.surface_set_material(0,b.material)
 var obj=MeshInstance3D.new()
 obj.name=label
 obj.mesh=mesh
 face.add_child(obj)
 return obj

static func _moustache(b,p):
 var style=p.beard
 if style==0 or style==4 or p.age<18:return
 var span=[0.,.044,.038,.059,0.,.043,.045,.036][style]
 var height=[0.,.008,.0033,.007,0.,.0075,.009,.0048][style]
 var tint=_facial_hair(p)
 for side in [-1.,1.]:
  var row=[]
  for j in 23:
   var t=j/22.
   var x=side*(.0003+span*t)
   var wave=sin(PI*t)
   var center=.080-.011*t+.003*wave
   if style==3:center+=.014*smoothstep(.78,1.,t)
   if style==2 or style==7:center-=.003
   if style==5 or style==6:center-=.012*pow(t,3.)
   var w=height*(.53+.56*pow(maxf(.001,wave),.68))
   var depth=.0018+w*.69
   if style<=3 or style==7:
    w*=1.-.92*smoothstep(.8,1.,t)
    depth+=.007*smoothstep(.65,1.,t) if style==3 else 0.
   row.append([
    [_front(p,x,center-w,-.0018),_tone(tint,.62)],
    [_front(p,x,center-w*.45,depth),tint],
    [_front(p,x,center+w*.38,depth*1.15),_tone(tint,1.11+.085*cos(PI*j))],
    [_front(p,x,center+w,-.0018),_tone(tint,.86)]])
  _ribbon(b,row)
 if style>=5:
  for side in [-1.,1.]:
   var row=[]
   for j in 22:
    var t=j/21.
    var x=side*t*(.037 if style==7 else .076)
    var bottom=-.024+CHIN[p.face]-(.006 if style==5 else .012)*(1.-t*t)+.046*t*t
    var y0=.044-.013*sin(t*PI*1.62)+.017*t
    if style==7:y0=.046-.016*t
    var y1=lerpf(bottom,y0,.32)
    var y2=lerpf(bottom,y0,.68)
    var edge=(.004 if style==5 else .009)*(1.-smoothstep(.7,1.,t))
    var end=Vector3(x,bottom,-.089+.037*t*t)
    row.append([
     [Vector3(x,bottom+.026,-.041+.029*t*t),_tone(tint,.68)],
     [end,_tone(tint,.81)],
     [_front(p,x,maxf(-.006,y1),edge+.006*(1.-t)),_tone(tint,.92)],
     [_front(p,x,y2,edge),_tone(tint,1.12+.084*sin(j*2.1))],
     [_front(p,x,y0,.0017),tint]])
   _ribbon(b,row)

# Hinge about the jaw, leaving the hairline, spectacle frame, ear sockets
# and nose fixed. The same displacement carries the lower beard. A second
# target gathers the cheek volume below the eyes when a smile spreads.
static func _skin_mesh(b,head):
 var mesh=ArrayMesh.new()
 # Absolute targets keep normals at unit length even in the zero-motion
 # region. Tiny relative normals quantize poorly on the WebGL renderer.
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 var base=[]
 base.resize(Mesh.ARRAY_MAX)
 base[Mesh.ARRAY_VERTEX]=b.vertices
 base[Mesh.ARRAY_NORMAL]=b.normals
 base[Mesh.ARRAY_COLOR]=b.colors
 base[Mesh.ARRAY_INDEX]=b.indices
 var shapes=[]
 for channel in ["Jaw","Cheek"]:
  var delta=[]
  delta.resize(Mesh.ARRAY_MAX)
  var verts=b.vertices.duplicate()
  var normals=b.normals.duplicate()
  for i in b.vertices.size():
   var v=b.vertices[i]
   if channel=="Jaw":
    if v.y>.065:continue
    var weight=(1.-smoothstep(.014,.065,v.y))*(1.-smoothstep(-.094,.032,v.z))
    verts[i]+=Vector3(0.,-.018,.0054)*weight
    normals[i]=(normals[i]+Vector3(0.,-.112,.027)*weight).normalized()
   else:
    if v.y<.045 or v.y>.134 or v.z>-.04:continue
    var side=signf(v.x)
    var d=Vector2((absf(v.x)-.069)/.031,(v.y-.101)/.026)
    var w=exp(-d.length_squared())*smoothstep(.037,.059,absf(v.x))*(1.-smoothstep(.115,.134,v.y))
    verts[i]+=Vector3(.005*side,.012,-.007)*w
    normals[i]=(normals[i]+Vector3(.29*side*d.x,.40*d.y,0.)*w).normalized()
  delta[Mesh.ARRAY_VERTEX]=verts
  delta[Mesh.ARRAY_NORMAL]=normals
  shapes.append(delta)
  mesh.add_blend_shape(channel)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
 mesh.surface_set_material(0,b.material)
 var obj=MeshInstance3D.new()
 obj.mesh=mesh
 head.add_child(obj)
 b.vertices=PackedVector3Array()
 b.normals=PackedVector3Array()
 b.colors=PackedColorArray()
 b.indices=PackedInt32Array()
 return obj

static func build(g,m,p):
 build_skin(g,m,p)
 build_eyes(g,m,p)
 build_lips(g,m,p)

static func build_skin(g,m,p):
 var b=g.b
 var smooth=b.anatomical
 b.anatomical=true
 _skinning(b,p)
 _ears(b,p)
 _creases(b,p)
 _eyewear(b,p)
 _moustache(b,p)
 var face=_skin_mesh(b,m.head)
 face.name="Portrait"
 face.scale=proportions(p)
 face.position=mount(p)
 b.anatomical=smooth

static func build_eyes(g,m,p):
 var b=g.b
 var smooth=b.anatomical
 b.anatomical=true
 var face=m.head.get_node("Portrait")
 var controls=_eyes(b,face,p)
 controls.skin=face
 m.face_anim=controls
 b.anatomical=smooth

static func build_lips(g,m,p):
 var b=g.b
 var smooth=b.anatomical
 b.anatomical=true
 m.face_anim.mouth=_expression_mesh(b,m.face_anim.skin,p,"Lips",["Rest","Smile","Speak","Frown","Round","Spread","Sneer","Clench","Grin"])
 b.anatomical=smooth

static func animate(m,blink:float,look:Vector2,smile:float,talk:float,brow:float,expression:Dictionary={}):
 if not m.has("face_anim"):return
 var f=m.face_anim
 var joy=expression.get("joy",0.)
 var anger=expression.get("anger",0.)
 var grief=expression.get("sorrow",0.)
 var alarm=expression.get("fear",0.)
 var distaste=expression.get("disgust",0.)
 var resolve=expression.get("resolve",0.)
 var wonder=expression.get("wonder",0.)
 var love=expression.get("love",0.)
 var peace=expression.get("peace",0.)
 var opening=clampf(talk,0.,1.)
 var close=clampf(blink,0.,1.)
 var wide=wonder+.87*alarm
 var narrow=.81*joy+.32*love+.69*distaste+.59*peace+.32*grief
 var tension=anger+.74*resolve
 f.lids.set_blend_shape_value(0,close)
 f.lids.set_blend_shape_value(1,wide*(1.-close))
 f.lids.set_blend_shape_value(2,narrow*(1.-close))
 f.lids.set_blend_shape_value(3,tension*(1.-close))
 f.shell.visible=close<.935
 # Follow the upper lid with the white of the eye. In particular there
 # must be no second white rim above a squint or below a raised lash.
 f.shell.set_blend_shape_value(0,wide*(1.-close))
 f.shell.set_blend_shape_value(1,narrow*(1.-close))
 f.shell.set_blend_shape_value(2,tension*(1.-close))
 var jaw=.68*opening
 var lift=minf(1.-jaw,smile*.49+.24*joy+.42*distaste)
 f.skin.set_blend_shape_value(0,jaw)
 f.skin.set_blend_shape_value(1,lift)
 for entry in f.pupils:
  var offset=clampf(look.x,-1.,1.)*.0079
  var rise=clampf(look.y,-1.,1.)*.0031
  var base:Vector3=entry[1]
  var old_surface=_front(m.profile,base.x,base.y)
  var new_surface=_front(m.profile,base.x+offset,base.y+rise)
  entry[0].position=base+(new_surface-old_surface)
 f.brows.position=Vector3(0.,.006*brow,-.0024*absf(brow))
 f.brows.set_blend_shape_value(0,anger)
 f.brows.set_blend_shape_value(1,grief+.55*alarm)
 f.brows.set_blend_shape_value(2,wonder+.55*joy+.44*alarm)
 f.brows.set_blend_shape_value(3,distaste)
 f.brows.set_blend_shape_value(4,resolve)
 f.brows.set_blend_shape_value(5,love+.42*peace)
 f.mouth.set_blend_shape_value(0,clampf(smile,0.,1.))
 f.mouth.set_blend_shape_value(1,opening)
 f.mouth.set_blend_shape_value(2,grief+.46*alarm+.29*anger)
 f.mouth.set_blend_shape_value(3,minf(1.,wonder+.79*expression.get("round",0.)))
 f.mouth.set_blend_shape_value(4,minf(1.,.82*alarm+expression.get("spread",0.)*(1.-.66*joy)))
 f.mouth.set_blend_shape_value(5,distaste)
 f.mouth.set_blend_shape_value(6,anger+.13*resolve)
 f.mouth.set_blend_shape_value(7,joy)
