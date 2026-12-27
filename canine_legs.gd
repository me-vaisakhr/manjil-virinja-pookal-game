extends RefCounted
# Shape each rigid link around the existing hip, stifle/elbow and hock
# pivots. The stride solver still owns all four transforms per leg.
const COAT=Color("b46530")
const TAN=Color("d88a42")
const CREAM=Color("f7e3b8")
const HONEY=Color("e2a461")
const SOCK=Color("f1d5a7")
const PAD=Color("704638")
const CLAW=Color("8c6950")

# Keep the planted pad in world space until push-off. Large corrections
# indicate a teleport or a sharp change of direction, so let the paw step
# instead of stretching the limb back to its previous position.
static func contact_point(g,root,r,paw:Vector3,supported,moving,swing):
 var at=root.to_global(paw)
 var size=root.scale.y
 if supported and moving and swing<.26:
  if swing==0. and not r.has("plant"):
   r.plant=at
   r.erase("sample")
  if r.has("plant"):
   var drift=root.to_local(r.plant)-paw
   drift.y=0.
   paw+=drift*(1.-smoothstep(.045,.17,drift.length()))*(1.-smoothstep(0.,.26,swing))
   at=root.to_global(paw)
 else:r.erase("plant")
 if not supported:
  r.pitch=0.
  r.erase("sample")
  return paw
 var p=Vector2(at.x,at.z)
 if not r.has("sample") or p.distance_squared_to(r.sample)>.000225*size*size or absf(angle_difference(r.yaw,root.rotation.y))>.09:
  r.sample=p
  r.yaw=root.rotation.y
  r.ground=g.surface_height(at.x,at.z)
  var toe=at-root.global_basis.z*.061
  var rise=g.surface_height(toe.x,toe.z)-r.ground
  r.pitch=clampf(atan2(rise,.061*size),-.34,.34)
 paw.y+=clampf((r.ground-root.global_position.y)/size,-.067,.09)
 return paw

static func build(b,root,legs):
 for rear in [true,false]:
  for side in [-1,1]:
   var hip=Vector3(side*(.089 if rear else .096),.006,.188 if rear else -.191)
   var leg={"hip":hip,"rear":rear,"side":side}
   # Broad hamstrings sweep behind the stifle. The shoulder has a
   # longer, narrower blade and a small point behind the elbow.
   if rear:
    sections(b,side,12,[
     [-.090,.023,.036,.005,COAT,-.014],
     [-.063,.057,.073,.013,COAT,-.010],
     [-.019,.076,.098,.019,COAT,-.004],
     [.036,.079,.105,.017,COAT],
     [.083,.074,.099,.010,COAT],
     [.126,.061,.082,.007,COAT.lerp(TAN,.35)],
     [.161,.048,.061,.002,TAN],
     [.194,.039,.047,-.005,TAN],
     [.216,.030,.034,-.004,TAN],
     [.229,.013,.018,-.003,TAN]])
   else:
    sections(b,side,12,[
     [-.129,.022,.038,.033,COAT,-.026],
     [-.093,.045,.058,.021,COAT,-.013],
     [-.046,.059,.075,.002,COAT,-.005],
     [.015,.068,.081,-.013,COAT],
     [.070,.063,.073,-.009,COAT],
     [.119,.054,.060,.003,COAT.lerp(TAN,.46)],
     [.161,.044,.049,.010,TAN],
     [.197,.037,.043,.008,TAN],
     [.217,.029,.034,.006,TAN],
     [.231,.013,.014,.004,TAN]])
   # Short feathering on the shoulder and rear edge of the haunch.
   for j in range(2,8):
    for i in 12:
     var k=j*12+i
     if b.vertices[k].x*side<.01:continue
     for t in [.21,.68]:
      var at=b.vertices[k].lerp(b.vertices[k+12],t)
      var dir=Vector3(0.,-1.,.32 if rear else .18)
      preload("res://canine_shape.gd").tuft(b,at,b.normals[k],dir,b.colors[k],.039,k+int(18.*t))
   leg.upper=b.flush(root)
   sections(b,side,10,[
    [-.031,.014,.020,.001,TAN],
    [-.014,.033,.039,.001,TAN],
    [.010,.040,.047,.003,TAN],
    [.046,.038,.048 if rear else .042,.007,TAN],
    [.085,.031,.038 if rear else .033,.005,TAN],
    [.125,.025,.029,.002,HONEY],
    [.153,.026,.032,.004,HONEY],
    [.170,.027,.035 if rear else .029,.006,HONEY],
    [.184,.021,.024,.004,HONEY],
    [.192,.009,.010,.001,HONEY]])
   leg.lower=b.flush(root)
   # The hock projects backwards, then narrows into the pastern.
   sections(b,side,10,[
    [-.021,.014,.018,.009,HONEY],
    [-.008,.025,.031,.007,HONEY],
    [.011,.026,.029,.004,HONEY],
    [.038,.022,.022,.001,SOCK],
    [.062,.023,.023,0.,CREAM],
    [.082,.026,.028,-.005,CREAM],
    [.098,.020,.019,-.006,SOCK]])
   leg.ankle=b.flush(root)
   paw(b,side,rear)
   leg.paw=b.flush(root)
   legs.append(leg)

static func paw(b,side,rear):
 # Rounded heel, sloping instep and central pad. The pad and each
 # digital cushion share the solver's ground plane at local y=-.031.
 var w=.94 if rear else 1.
 sections(b,side,10,[
  [-.032,.017*w,.020,.002,CREAM],
  [-.021,.028*w,.035,-.006,CREAM],
  [-.009,.038*w,.045,-.012,CREAM],
  [.008,.040*w,.045,-.012,CREAM],
  [.020,.036*w,.040,-.010,SOCK],
  [.025,.029*w,.031,-.005,SOCK],
  [.026,.025*w,.027,-.005,PAD],
  [.031,.019*w,.022,-.005,PAD]])
 for j in [-1.5,-.5,.5,1.5]:
  var outer=absf(j)>1.
  var x=j*.020*w
  var z=-.046 if outer else -.056
  var depth=.018 if outer else .021
  sections(b,side,7,[
   [-.010 if outer else -.013,.006*w,.011,z+.004,CREAM,x],
   [-.005,.0105*w,depth-.002,z,CREAM,x],
   [.007,.0115*w,depth,z,CREAM,x],
   [.020,.010*w,depth-.001,z,SOCK,x],
   [.025,.009*w,.014,z+.002,SOCK,x],
   [.026,.008*w,.012,z+.002,PAD,x],
   [.031,.006*w,.009,z+.002,PAD,x]])
  # A small sloping keratin tip projects just beyond each toe.
  sections(b,side,5,[
   [.006,.0032,.004,z-depth+.005,CLAW,x],
   [.012,.0036,.005,z-depth+.001,CLAW,x],
   [.021,.001,.0015,z-depth-.005,CLAW,x]])

# Rings descend along local -Y. Each row gives height down the link,
# radii across/along, centre Z, colour and optional lateral offset.
static func sections(b,side,n,rows):
 var base=b.vertices.size()
 for row in rows:
  var shift=side*row[5] if row.size()>5 else 0.
  for i in n:
   var a=TAU*i/n
   b.vertices.append(Vector3(shift+row[1]*cos(a),-row[0],row[3]+row[2]*sin(a)))
   b.colors.append(row[4])
 for j in rows.size():
  var start=base+j*n
  for i in n:
   var k=start+i
   var next=start+(i+1)%n
   var across=b.vertices[next]-b.vertices[start+(i+n-1)%n]
   var along=b.vertices[k+n if j<rows.size()-1 else k]-b.vertices[k-n if j>0 else k]
   b.normals.append(across.cross(along).normalized())
   if j>0:
    b.indices.append(k-n)
    b.indices.append(next)
    b.indices.append(next-n)
    b.indices.append(k-n)
    b.indices.append(k)
    b.indices.append(next)
 # Close the caps with flat normals, sharing no vertices with the sides.
 for first in [true,false]:
  var start=base if first else base+(rows.size()-1)*n
  var cap=b.vertices.size()
  for i in n:
   b.vertices.append(b.vertices[start+i])
   b.normals.append(Vector3.UP if first else Vector3.DOWN)
   b.colors.append(b.colors[start+i])
  for i in range(1,n-1):
   b.indices.append(cap)
   b.indices.append(cap+i if first else cap+i+1)
   b.indices.append(cap+i+1 if first else cap+i)
