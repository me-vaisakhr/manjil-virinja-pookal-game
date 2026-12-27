extends RefCounted
# Use the same instep and forefoot dimensions to build the skin and to
# fit the straps. All geometry is rigid in the ankle's local space.
const ARCH=Vector3(.059,.052,.092)
const BALL=Vector3(.065,.027,.061)
const UP=Vector3.UP
const X=Vector3.RIGHT

static func skin_height(x,z):
 var arch=1.-pow(x/ARCH.x,2)-pow((z+.022)/ARCH.z,2)
 var ball=1.-pow(x/BALL.x,2)-pow((z+.093)/BALL.z,2)
 return maxf(ARCH.y*sqrt(maxf(0.,arch)),-.012+BALL.y*sqrt(maxf(0.,ball)))

# Both branches meet at the same asymmetric toe post. The strap sweeps up
# the sidewall first, then follows the surface over the top of the foot.
static func edge(j,side,k,t,across):
 var thong=k<0
 var start=-.027 if thong else -.108+.035*k
 var width=.0145 if thong else .012
 var join=-.029*j if thong else 0.
 var run=smoothstep(.16,1.,t)
 var x=lerpf(side*.065,join,run)
 var z=lerpf(start,-.124 if thong else start,smoothstep(.04,1.,t))+across*width
 if thong:
  x-=side*across*.007*sin(PI*run)
 var height=skin_height(x,z)+.0045
 if thong:height=maxf(height,.011+.006*run)
 var y=lerpf(-.027,height,smoothstep(0.,.235,t))
 if t>.14:y=maxf(y,skin_height(x,z)+.0045)
 var normal=(X*side*(1.-smoothstep(.12,.46,t))+UP*smoothstep(.12,.46,t)).normalized()
 return Vector3(x,y,z)+normal*(.0035 if absf(across)<.5 else .001)

static func band(b,j,side,k,dye):
 var prior=[]
 for n in 21:
  var t=n/20.
  var row=[]
  var normal=(X*side*(1.-smoothstep(.12,.46,t))+UP*smoothstep(.12,.46,t)).normalized()
  for w in [-1.,0.,1.]:row.append(edge(j,side,k,t,w))
  row.append(row[2]-normal*.0055)
  row.append(row[0]-normal*.0055)
  if n>0:
   for q in 5:
    var nxt=(q+1)%5
    var colour=dye if q<2 else dye.darkened(.3)
    if side>0:b.face(prior[q],row[q],row[nxt],prior[nxt],colour)
    else:b.face(prior[q],prior[nxt],row[nxt],row[q],colour)
  prior=row

# Add a rounded footbed under the five toes. Keep the original underside
# and its heel-to-toe roll profile, including the two ground contact points.
static func make(b,p,j,empty,leather,brass,dark):
 var prev=[]
 for item in [[.078,.024],[.055,.052],[.028,.064],[-.04,.072],[-.093,.075],[-.13,.074],[-.159,.065],[-.177,.047],[-.183,.021]]:
  var z=item[0]
  var c=j*minf(0.,z+.121)*.45
  var w=item[1]
  var pos=Vector3(c,-.026,z)
  var row=[pos-X*w,pos+X*w,pos+X*w-UP*.01,pos-X*w-UP*.01]
  if prev:
   for l in 4:
    var r=(l+1)%4
    b.face(prev[l],prev[r],row[r],row[l],leather if l==0 else dark)
  else:b.face(row[0],row[3],row[2],row[1],dark)
  prev=row
 b.face(prev[0],prev[1],prev[2],prev[3],dark)
 if not empty:
  b.egg(Vector3(0.,0.,-.022),ARCH,p.skin,18,10)
  b.egg(Vector3(0.,-.012,-.093),BALL,p.skin,16,8)
  for k in 5:
   var w=.015-.0013*k
   var toe=Vector3(j*(-.046+.025*k+(.009 if k>0 else 0.)-.00475*maxf(k-2.,0.)),-.013,-.153+.002*k*k)
   b.egg(toe,Vector3(w,w,.026-.0018*k),p.skin,10,6)
   b.egg(toe+Vector3(0,w*.81,-.01),Vector3(.6*w,.002,.54*w),p.skin.lightened(.23),9,5)
 if p.footwear==0:
  var rubber=Color("422b24")
  for s in [-1,1]:band(b,j,s,-1,rubber)
  var join=Vector3(-.029*j,.019,-.13)
  b.rod(join,Vector3(-.029*j,-.03,-.15),.0053,rubber,.004)
  b.egg(join,Vector3(.012,.006,.011),rubber,10,6)
 else:
  for k in 3:
   for s in [-1,1]:band(b,j,s,k,leather)
  b.egg(edge(j,j,2,.26,0.),Vector3(.006,.009,.009),brass)
