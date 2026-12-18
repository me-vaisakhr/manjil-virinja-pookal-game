# Kadavu | coachwork workshop. Run Blender 5 in background with this script from the project folder.
import math,random,os,struct,array
from math import sin,cos,tau,pi,sqrt,atan2
from collections import defaultdict
try:
 import bpy,bmesh
 from mathutils import Vector as P, Matrix
 bpy.ops.wm.read_factory_settings(use_empty=True)
 scene=bpy.context.scene
except ImportError:
 import meshio4
 from meshio4 import P,Matrix
 bpy=None
rnd=random.Random(851)
white='f4e6c7'; metal='c1c5bc'; gun='596160'; black='1d2123'; rub='19191b'; lamp='fff2c4'; scarlet='b72718'; amber='f9a91d'; pane='9cc6c6'
walnut='6a3a26'; oak='a06639'; leather='713e2d'; ochre='efaa13'; dark='202e2c'; teal='176667'; mint='a8c7b2'
X=P((1,0,0));Y=P((0,1,0));Z=P((0,0,1))
def xyz(p):return (p[0],-p[2],p[1])
def togame(p):return (p[0],p[2],-p[1])
def clr(h):return tuple(int(h[i:i+2],16)/255 for i in [0,2,4])
def linear(h):return tuple((x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4) for x in clr(h))
def tint(h,k):return ''.join('%02x'%max(0,min(255,round(c*k*255))) for c in clr(h))
def sgnpow(x,k):return math.copysign(abs(x)**k,x)
data=defaultdict(lambda:[[],[],[],[]])
pivots={}
def part(name='Body',p=(0,0,0)):
 global key
 key=name;pivots[name]=P(p)
def surface(points,faces,h,smooth=False,material=None):
 kind=material or ('matte' if h in ['171817','111414','191b1a','10171b','393530'] else 'alloy' if h in [metal,gun] else 'glass' if h==pane else 'matte' if h in [black,rub,leather] else 'paint')
 verts,polys,col,shade=data[key,kind]
 n=len(verts);verts.extend([xyz(P(p)-pivots[key]) for p in points])
 polys.extend([tuple(n+x for x in poly) for poly in faces]);col.extend([h]*len(faces));shade.extend([smooth]*len(faces))
def loft(rings,h,smooth=True,caps=True,loop=True,mat=None):
 n=len(rings[0]);l=len(rings);f=[]
 for i in range(l-1):
  for j in range(n if loop else n-1):
   a=i*n+j;b=i*n+(j+1)%n
   f.append((a,b,b+n,a+n))
 if caps:f.extend([list(range(n-1,-1,-1)),list(range((l-1)*n,l*n))])
 points=[P(x) for row in rings for x in row]
 if caps or loop:
  # Signed volume in a translated coordinate system.
  centre=sum(points,P((0.,0.,0.)))*(1./len(points))
  ps=[p-centre for p in points]
  if sum(ps[a].dot(ps[b].cross(ps[c])) for face in f for a,b,c in [face[:3]])<0:
   f=[poly[::-1] for poly in f]
 surface(points,f,h,smooth,mat)
def axes(v):
 v=P(v).normalized();a=(Y if abs(v.y)<.96 else X).cross(v).normalized()
 return a,v.cross(a)
def tube(a,b,r,h,r2=None,n=10,mat=None):
 u,v=axes(P(b)-P(a))
 loft([[P(p)+(u*cos(tau*i/n)+v*sin(tau*i/n))*rad for i in range(n)] for p,rad in [(a,r),(b,r if r2 is None else r2)]],h,True,mat=mat)
def line(ps,r,h,n=7):
 for a,b in zip(ps,ps[1:]):tube(a,b,r,h,n=n)
def ring(center,u,v,r,t,h,n=28,m=7):
 a=P(u).normalized();b=P(v).normalized();d=a.cross(b)
 rs=[]
 for i in range(n+1):
  f=a*cos(tau*i/n)+b*sin(tau*i/n)
  rs.append([P(center)+f*(r+t*cos(tau*j/m))+d*t*sin(tau*j/m) for j in range(m)])
 loft(rs,h,True,False)
def blob(p,r,h,n=14,m=8,mat=None):
 loft([[P(p)+P((r[0]*cos(a)*cos(tau*i/n),r[1]*sin(a),r[2]*cos(a)*sin(tau*i/n))) for i in range(n)] for a in [pi*((j+.01)/(m+.02)-.5) for j in range(m+1)]],h,mat=mat)
def rr(x,y,z,w,d,r,n=4):
 r=min(r,w-.0001,d-.0001)
 return [(x+sx*(w-r)+r*cos(a),y,z+sz*(d-r)+r*sin(a)) for k,(sx,sz) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]) for a in [(k+j/n)*pi*.5 for j in range(n+1)]]
def stack(profiles,h,n=5,mat=None):
 loft([rr(*p,n=n) for p in profiles],h,True,mat=mat)
def box(p,d,h,b=0,rot=None,mat=None):
 x,y,z=[v*.5 for v in d]; b=min(b,x*.93,y*.93,z*.93)
 if b>0:
  rings=[rr(0,j,0,x-k,z-k,r,n=3) for j,k,r in [(-y,b*.76,b*.24),(-y+b*.37,b*.13,b*.87),(-y+b,0,b),(y-b,0,b),(y-b*.37,b*.13,b*.87),(y,b*.76,b*.24)]]
 else:rings=[[(x,j,z),(-x,j,z),(-x,j,-z),(x,j,-z)] for j in [-y,y]]
 loft([[P(p)+(rot@P(q) if rot else P(q)) for q in row] for row in rings],h,b>0,mat=mat)
def quad(a,b,c,d,h,mat=None):surface([a,b,c,d],[(0,1,2,3)],h,False,mat)
def rectside(x,y,z,w,h,color):
 quad((x,y-h/2,z-w/2),(x,y-h/2,z+w/2),(x,y+h/2,z+w/2),(x,y+h/2,z-w/2),color)
def rot(a,k='X'):return Matrix.Rotation(a,3,k)
def panel(x,y,z,w,h,r,col,depth=.02,mat=None):
 loft([[(a,b+y,d+z) for a,_,b in rr(x,0,0,w/2,h/2,r,7)] for d in [-depth,0]],col,True,mat=mat)
def welt(x,y,z,w,h,r,radius,col):
 ps=[(a,b+y,z) for a,_,b in rr(x,0,0,w/2,h/2,r,6)]
 line(ps+ps[:1],radius,col,8)
def headlight(x,y,z,r):
 p=P((x,y,z))
 tube(p-Z*.046,p+Z*.03,r*1.13,rub,r*1.09,36)
 tube(p,p+Z*.041,r*1.089,metal,r*.991,40)
 ring(p+Z*.041,X,Y,r*.954,r*.083,metal,44,9)
 ring(p+Z*.046,X,Y,r*.842,r*.024,black,40,6)
 blob(p+Z*.042,(r*.825,r*.825,.026),'ced3ce',28,14,'lens')
 ring(p+Z*.053,X,Y,r*.72,.0025,metal,32,6)
 for i in range(-2,3):
  a=i*.211
  line([p+P((r*.652*u/4,r*a,.042+.027*sqrt(max(.02,1-((.652*u/4)**2+a*a)/.7)))) for u in range(-4,5)],.0019,'9a9e99',5)
 for j in range(-5,6):
  a=.143*j
  d=sqrt(.652-a*a)
  line([(x+a*r,y+d*r*k/3,z+.042+.027*sqrt(max(0,1-(a*a+(d*k/3)**2)/.69))) for k in range(-3,4)],.0019,'a8a79b',4)
 for j in range(3):
  a=tau*j/3
  blob((x+r*cos(a),y+r*sin(a),z+.051),(.005,.005,.005),gun,7,4)
letters={'A':'064086 2363','B':'0600608182630384856606','C':'80000686','D':'06006081856606','E':'80000686 0373','H':'0006 0383 8086','I':'1070 4046 1676','K':'0006 0380 0386','L':'000686','M':'0600438086','N':'06008680','O':'0006868000','R':'0600608182630386','S':'800003838606','T':'0080 4046','U':'00068680','V':'004680','X':'0086 0680','Y':'004380 4346','1':'214046 2686','2':'008083030686','3':'00808606 0383','4':'000383 6066','5':'800003838606','6':'800006868303','7':'008046','8':'0006868000 0383','9':'068680000383','0':'0006868000'}
def script(text,x,y,z,h,col,aspect=.61):
 step=h*aspect*1.41
 for i,c in enumerate(text):
  if c not in letters:continue
  for seq in letters[c].split():
   line([(x+step*(i-(len(text)-1)*.5)+h*aspect*(int(a)/8-.5),y+h*(.5-int(b)/6),z) for a,b in zip(seq[::2],seq[1::2])],h*.061,col,6)
def plate(text,y,z,w=.445):
 panel(0,y,z,w,.119,.012,'111517',.022)
 welt(0,y,z+.002,w-.012,.106,.01,.003,metal)
 script(text,0,y,z+.005,.068,'f6f3df',w/.75)
def wiper(x,y,z,s=1):
 line([(x,y,z),(x+.21*s,y+.089,z-.028)],.01,gun)
 tube((x+.06*s,y+.058,z-.019),(x+.387*s,y+.139,z-.045),.013,black)
def mirror(s,x,y,z):
 tube((s*x,y-.082,z),(s*(x+.17),y,z),.014,metal)
 box((s*(x+.185),y+.036,z),(.14,.114,.044),gun,.02)
 box((s*(x+.185),y+.036,z-.021),(.125,.097,.008),metal)
# Body builders work in metres in the local vehicle frame (+z forward).
# Piecewise cubic interpolation through the coachbuilder's stations.
def span(n):return (j/n for j in range(n+1))
def mix(a,b,u):return a+(b-a)*u
def section(rows,t):
 k=len(rows)-2
 for i in range(len(rows)-1):
  if rows[i+1][0]>=t:k=i;break
 a,b=rows[k],rows[k+1]
 left=rows[max(0,k-1)];right=rows[min(k+2,len(rows)-1)]
 dt=b[0]-a[0]; v=min(1,max(0,(t-a[0])/dt))
 return [mix(a[j],b[j],v*v*(3-2*v))+dt*v*(1-v)*((1-v)*(b[j]-left[j])/(b[0]-left[0])-v*(right[j]-a[j])/(right[0]-a[0])) for j in range(1,len(a))]
def patch(fn,h,n=18,m=8,mat=None):
 loft([[fn(u,v) for u in span(n)] for v in span(m)],h,True,False,False,mat)
def boundary(corner,n=7):
 # Parameter-space rounded window. Corresponding points on adjoining panels
 # share the same tessellation, even where the waist or roof line bends.
 for k,(a,b) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
  rx,ry=corner
  for u in span(n):
   theta=(k+u)*pi/2
   yield (.5+a*(.5-rx)+rx*cos(theta),.5+b*(.5-ry)+ry*sin(theta))
  for j in range(1,9):
   v=j/9
   yield (.5+a*((.5-rx)*(1-2*v) if k%2==0 else .5),.5+b*((.5-ry)*(1-2*v) if k%2 else .5))
def outline(points,radius,h,n=6):line(points+points[:1],radius,h,n)
def frame(fn,c,corner=(.07,.12),inset=(.06,.08),glass=True,seal=.011,trim=False,mat=None):
 # Concentric contours carry glass, gasket, folded edges and bodywork.
 contours=[]
 for i in range(6):
  v=i/5
  ring0=[P(fn(mix(u,inset[0]+u*(1-2*inset[0]),v),mix(t,inset[1]+t*(1-2*inset[1]),v))) for u,t in boundary((corner[0]*v+.0001,corner[1]*v+.0001))]
  contours.append(ring0)
 loft(contours,c,True,False,True,mat)
 if glass:
  ctr=P(fn(.5,.5))
  rings=[[P(fn(.5+(u-.5)*(1-2*inset[0])*t,.5+(v-.5)*(1-2*inset[1])*t)) for u,v in boundary(corner)] for t in [1,.76,.53,.26,.001]]
  loft(rings,pane,True,False,True)
 if seal: outline(contours[-1],seal,'191b1a')
 if trim:outline(contours[-2],.004,metal,5)
def oval_lamp(x,y,z,w,h,base='99251a',turn=True):
 for dx,dy,d,col in [(.016,.016,.018,black),(.011,.012,.027,metal),(0,0,.034,base)]:
  loft([[(x+(w+dx-a)*sgnpow(cos(tau*i/32),.84),y+(h+dy-a)*sgnpow(sin(tau*i/32),.78),z-b) for i in range(32)] for a,b in [(0,d-.026),(0,d-.004),(.005,d),(.027,d+.003)]],col,True,mat='lens' if col==base else None)
 if turn:
  blob((x,y+h*.512,z-.036),(w*.817,h*.279,.008),'cd641a',18,7,'lens')
 for k in range(5):
  v=-.63+k*.155
  tube((x-w*.765,y+v*h,z-.038),(x+w*.765,y+v*h,z-.038),.002,'cf4730',n=5)
def registration(number,x,y,z,w=.433,h=.126):
 box((x,y,z),(w,h,.026),'10171b',.012)
 # Facing negative Z. Mirror the entire spot lettering, not just the reading order.
 start={k:len(a[0]) for k,a in data.items()}
 script(number,-x,y,-z+.017,h*.544,'f8edce',w/.773*.125/h)
 for k,a in data.items():
  v=a[0]
  for i in range(start.get(k,0),len(v)):
   p=togame(v[i]);v[i]=xyz((-p[0],p[1],-p[2]))
 for s in [-1,1]:tube((x+.47*w*s,y,z-.012),(x+.47*w*s,y,z-.019),.006,metal,n=7)
def glass_wiper(x,y,z,sgn=1,grade=.15):
 p=P((x,y,z))
 q=p+P((.22*sgn,.086,-grade*.086))
 tube(p-Z*.04,p+Z*.01,.017,gun)
 tube(p+Z*.01,q+Z*.009,.008,gun)
 tube(q-P((sgn*.196,.051,-.051*grade)),q+P((sgn*.196,.051,-.051*grade)),.009,black)
def spring(x,y,z,length):
 for i in range(4):
  line([(x,y+.012*i+.097*(t*2-1)**2,z+(t-.5)*(length-i*.111)) for t in span(8)],.013,gun)
 for k in [-1,1]:
  tube((x,y+.076,z+k*length/2),(x,y+.19,z+k*length/2),.024,black)
def underframe(w,front,rear,r,floor,heavy=False):
 for s in [-1,1]:
  x=s*(w-.156)
  box((x,floor,(front-rear)/2),(.119,.109,front+rear+.74),'302e29',.021)
  for z in [front,-rear]:
   spring(x,r-.493,z,1.22 if heavy else .87)
   tube((x,r-.49,z),(s*(w-.28),floor+.14,z-.19),.032,gun)
   tube((0,r-.49,z),(s*w,r-.49,z),.063,black)
 for z in [front,-rear]:blob((0,r-.49,z),(.13,.123,.18),gun,18,9)
 tube((0,r-.49,front),(0,r-.49,-rear),.049,'363539')
def period_mirror(s,x,y,z,rad=.075):
 p=P((s*x,y,z))
 q=p+P((s*.138,.078,.006))
 tube(p-X*s*.034,p+X*s*.019,.028,metal,.019,12)
 line([p,p+X*s*.063,q-Y*rad*.66],.009,metal)
 blob(q,(rad,rad,.027),metal,22,11)
 tube(q-Z*.019,q-Z*.023,rad*.898,gun,n=24)
 tube(q-Z*.023,q-Z*.024,rad*.844,'b3c0bc',n=24,mat='alloy')
def wheel(label,center,r,w,style='disc'):
 part(label,center)
 p=P(center);s=-1 if p.x<0 else 1
 n=64;commercial=style!='classic'
 # Turned rim, rolled bead. Tyre shoulder grooves keep the tread off the sidewalls.
 def lathe(profile,h,mat=None):
  loft([[p+X*(w*a*s)+(Y*sin(i*tau/n)+Z*cos(i*tau/n))*r*b for i in range(n)] for a,b in profile],h,True,False,True,mat)
 lathe([(-.66,.55),(-.92,.59),(-1,.74),(-.94,.856),(-.82,.951),(-.67,.986),(-.49,.996),(-.42,.997),(-.39,.976),(-.34,.998),(-.07,1),(-.021,.978),(.023,1),(.34,.998),(.39,.976),(.42,.997),(.49,.996),(.67,.986),(.82,.951),(.94,.856),(1,.74),(.92,.59),(.66,.55)],'262326','tyre')
 lathe([(-.79,.01),(-.78,.52),(-.73,.576),(.81,.576),(.964,.586),(.97,.567),(.797,.53),(.719,.49),(.696,.437),(.767,.363),(.925,.299),(.902,.015)],'595954' if commercial else 'd6cebb','alloy')
 for v,b,col in [(.964,.629,'383536'),(.993,.725,'3c3938'),(.97,.824,'1a1918')]:
  ring(p+X*s*w*v,Y,Z,r*b,.002,col,48,4)
 a=p+X*s*w
 ring(a-X*s*.004,Y,Z,r*.574,.008,gun if commercial else metal,48,6)
 for j in range(10 if commercial else 8):
  theta=tau*j/(10 if commercial else 8)
  c=p+X*s*w*.749+(Y*cos(theta)+Z*sin(theta))*r*.448
  tube(c-X*s*.005,c+X*s*.004,r*(.064 if commercial else .046),'181818',n=9)
 if style=='classic':
  lathe([(.81,.37),(.93,.382),(1.12,.359),(1.205,.305),(1.27,.26),(1.34,.17),(1.392,.01)],metal)
  tube(a+X*s*w*.335,a+X*s*w*.401,r*.153,metal,n=26)
  ring(a+X*s*w*.35,Y,Z,r*.177,.004,gun,32,5)
 else:
  tube(a-X*s*.028,a+X*s*.039,r*.191,'3a3730',r*.151,18)
  tube(a+X*s*.037,a+X*s*.049,r*.14,gun,r*.107,18)
  for j in range(6 if style=='mud' else 8):
   t=tau*j/(6 if style=='mud' else 8)
   c=a+(Y*cos(t)+Z*sin(t))*r*.258
   tube(c-X*s*.025,c+X*s*.008,.015,metal,n=6)
 if style=='mud':
  for i in range(34):
   for k in [-1,1]:
    t=(i+.34*k)*tau/34
    box(p+X*w*k*.44+(Z*cos(t)-Y*sin(t))*(r-.009),(w*.97,.039,.033),'262326',rot=rot(t),mat='tyre')
 part()


def cushion(x,y,z,w,color=leather,tall=.5,waterfall=False):
 # Round bolsters, piped welt, pleated back and pair of support feet.
 # On the saloon benches the padded nose curves away from the back of
 # the knees. Piping, stitching and foam share the rolled profile.
 if waterfall:
  def lower(a):
   d=max(0,min(1,((a-z)-.055)/.131))
   return .042*d*d*(3-2*d)
  sections=[(-.221,.051,.042),(-.215,.023,.071),(-.198,.006,.099),(-.158,.0,.116),(.021,.0,.117),(.055,0.,.117),(.082,0.,.117),(.115,0.,.117),(.132,0.,.116),(.148,0.,.114),(.168,.001,.108),(.181,.009,.096),(.186,.023,.079),(.185,.032,.068)]
  rings=[]
  for dz,r,b in sections:
   top=r+lower(z+dz)
   rings.append([(x+dx,y-dy,z+dz) for dx,dy in [(-w/2+.024,top),(w/2-.024,top),(w/2-.008,top+.005),(w/2,top+.011),(w/2,b-.008),(w/2-.023,b),(-w/2+.023,b),(-w/2,b-.008),(-w/2,top+.011),(-w/2+.008,top+.005)]])
  loft(rings,color,True,mat='vinyl')
  for sign in [-1,1]:
   line([(x+sign*(w/2-.001),y-r-lower(z+dz)-.011,z+dz) for dz,r,b in sections[:-1]],.003,tint(color,1.27),6)
  tube((x-w/2+.009,y-.073,z+.186),(x+w/2-.009,y-.073,z+.186),.003,tint(color,1.26),n=6)
 else:box((x,y-.059,z),(w,.117,.451),color,.054,mat='vinyl')
 for s in [-1,1]:
  box((x+s*w*.338,y-.161,z),(.053,.155,.343),gun,.012)
 if not waterfall:outline(rr(x,y-.034,z,w/2-.008,.223,.055,5),.004,tint(color,1.33),4)
 box((x,y+tall*.415,z-.245),(w,tall,.121),color,.057,rot(-.129),mat='vinyl')
 for j in range(1,int(w/.089)):
  xx=x-w*.5+w*j/int(w/.089)
  tube((xx,y+.055,z-.188),(xx,y+tall*.826,z-.188-.102*tall),.003,tint(color,.65),n=5)
  if waterfall:line([(xx,y+.001-lower(z+a),z+a) for a in [-.124,.055,.082,.115,.132,.148,.168]],.0027,tint(color,.834),5)
  else:tube((xx,y+.006,z-.124),(xx,y+.003,z+.189),.0028,tint(color,.834),n=5)
 tube((x-w*.441,y+tall*.86,z-.238),(x+w*.441,y+tall*.86,z-.238),.007,tint(color,1.24))
def steering(x,y,z,rad=.176):
 global grips
 p=P((x,y,z))
 a=P((0,.82,.57));f=X.cross(a)
 tube(p,p+f*.299,.022,gun)
 tube(p+f*.216,p+f*.327,.036,black)
 for s in [-1,1]:
  line([p+f*.143,p+f*.142+X*s*.144,p+f*.102+X*s*.208],.008,gun)
  blob(p+f*.102+X*s*.21,(.031,.016,.016),rub)
 part("Steering",p)
 ring(p,X,a,rad,.011,'241d1a',56,8)
 for t in [.126,pi-.126,pi*1.5]:
  u=X*cos(t)+a*sin(t)
  tube(p+f*.02,p+u*rad,.015,gun,.01,9)
  tube(p,p+u*rad,.005,metal,.003,7)
 tube(p-f*.02,p+f*.066,.044,rub,n=24)
 tube(p-f*.024,p-f*.018,.037,metal,n=24)
 tube(p-f*.026,p-f*.024,.029,'4b3930',n=24)
 grips=[p+X*rad*s for s in [-1,1]]
 part()
def dial(x,y,z,r,zero=.18):
 p=P((x,y,z))
 tube(p,p-Z*.016,r*1.08,metal,n=28)
 tube(p-Z*.017,p-Z*.02,r,rub,n=36)
 for k in range(19):
  a=(k-9)*.245
  u=Y*cos(a)+X*sin(a)
  tube(p-Z*.022+u*r*.915,p-Z*.022+u*r*(.678 if k%3==0 else .791),.00135,white if k<16 else 'c4502c',n=4)
 tube(p-Z*.024,p-Z*.024+(Y*cos(zero)+X*sin(zero))*r*.724,.0026,'d56c36',.0016,5)
 blob(p-Z*.027,(.006,.006,.004),metal,8,6)
def dashboard(x,y,z,w):
 jeep=w==1.352;bus=w>2;truck=1.55<w<2
 trim='304e58' if jeep else ('594132' if truck else ('622e24' if bus else ('354849' if w<1.3 else '2c3031')))
 width=w*.5
 # End panels extend back to the windscreen. Coach and truck have a
 # separate binnacle, parcel box and freestanding shifter over the tunnel.
 depth=.39 if bus else (.31 if truck else .102 if jeep else .204)
 box((0,y-.079,z+.045+depth/2),(w,.258,depth),trim,.026)
 box((0,y+.046,z+.032+depth/2),(w+.016,.041,depth+.025),'302b26' if truck else '212422',.018,mat='vinyl')
 if jeep:
  dial(0,y-.039,z+.019,.078)
  for j in [-1,1]:dial(j*.143,y-.062,z+.019,.037,j*.685)
  for j in range(3):
   tube((-.206-j*.071,y-.086,z+.054),(-.206-j*.071,y-.086,z-.013),.013,gun)
   blob((-.206-j*.071,y-.086,z-.02),(.018,.018,.021),black)
  line([(.291,y-.064,z+.055),(.291,y-.064,z-.038),(.541,y-.064,z-.038),(.541,y-.064,z+.055)],.012,gun)
 elif bus or truck:
  box((x,y-.039,z+.032),(.509,.171,.064),gun,.018)
  dial(x,y-.03,z-.012,.071,-.894)
  for s in [-1,1]:
   dial(x+.132*s,y-.035,z-.012,.044,-.155*s)
   dial(x+.215*s,y-.035,z-.012,.028,.564*s)
  for i in range(5):
   a=P((x+.349+.047*i,y-.084,z+.038))
   tube(a,a-Z*.031,.017,gun,n=9)
   tube(a-Z*.031,a-Z*.043,.011,scarlet if i==0 else rub,n=8)
  # engine cover with access lid
  box((0,y-.452,z-.239),(.441,.357,.897),trim,.073)
  box((0,y-.263,z-.198),(.429,.043,.712),rub,.019)
  for i in range(8):tube((-.171,y-.238,z-.513+i*.087),(.171,y-.238,z-.513+i*.087),.004,gun,n=5)
 else:
  if w<1.3:
   box((x,y+.021,z+.025),(.37,.127,.129),black,.047)
   box((x,y+.022,z-.038),(.327,.085,.014),metal,.006)
   box((x,y+.022,z-.049),(.317,.078,.012),black,.004)
   for j in range(27):
    u=x-.141+j*.01084
    tube((u,y+.052,z-.056),(u,y+.041-.009*(j%4==0),z-.056),.0016,white,n=4)
   tube((x,y-.009,z-.058),(x-.08,y+.031,z-.058),.003,'cc3914')
  else:
   box((x,y+.008,z+.038),(.331,.144,.113),rub,.035)
   dial(x,y+.009,z-.023,.062,-1.23)
   for j in [-1,1]:dial(x+.111*j,y+.005,z-.023,.035,j*.719)
  box((.033,y-.064,z+.026),(.25,.089,.052),metal,.012)
  box((.033,y-.059,z-.003),(.161,.047,.017),black)
  for j in range(9):box((-.03+.016*j,y-.054,z-.013),(.003,.019,.005),white)
  for j in [-1,1]:tube((.032+j*.103,y-.062,z+.01),(.032+j*.103,y-.062,z-.026),.017,black)
 if not jeep:
  box((width*.634,y-.071,z+.043),(width*.543,.154,.014),black,.005)
  box((width*.634,y-.071,z+.03),(width*.532,.141,.018),trim,.008)
  tube((width*.634,y-.038,z+.025),(width*.634,y-.038,z+.006),.013,metal)
  for i in range(3):tube((width*.493,y-.106+.017*i,z+.019),(width*.771,y-.106+.017*i,z+.019),.004,rub)
 for j in range(3):
  a=P((x-.118+j*.118,y-.139,z+.091))
  tube(a,a+P((0,-.264,-.111)),.012,gun)
  box(a+P((0,-.264,-.111)),(.068,.082,.023),rub,.008,rot(.38))
 steering(x,.622 if jeep else y,.361 if jeep else z-.128,.216 if bus or truck else (.18 if jeep else .163))
 sx=x+.284 if truck or bus else 0.
 tube((sx,y-.544,z-.11),(sx,y-.133,z-.255),.012,gun)
 for i in range(4):ring((sx,y-.477+i*.019,z-.133-i*.007),X,Z,.064-.009*i,.009,rub,16,4)
 blob((sx,y-.129,z-.255),(.031,.035,.032),black)
def occupant(label,x,y,z,color,style=0,driver=False,scale=1.):
 # Articulated heads and relaxed shoulders. Hands meet the actual local
 # rim diameter, with a separate handlebar pose for the three-wheeler.
 p=P((x,y,z))
 skin=['975634','975634','88462b','9b5e3a'][style%4]
 hair='241c19' if style!=3 else '454139'
 def v(a,b,c):return p+P((a,b,c))*scale
 def dims(a,b,c):return (a*scale,b*scale,c*scale)
 part(label,p)
 def oval(c,d,h,mat='fabric',n=14):blob(c,dims(*d),h,n,8,mat)
 oval(v(0,.105,0),(.189,.101,.176),white)
 # Head and chest are siblings of the seated pelvis. Pivot the shirt at
 # waist level while the load stays on the cushion. The neck travels
 # with the chest. Driver forearms must remain on the wheel through lean.
 chest=v(0,.156,0)
 part(label+'Chest',chest)
 loft([[v(w*sgnpow(cos(tau*i/24),.773),dy+wr*sin(i*tau/8+dy*23),dz+l*sgnpow(sin(tau*i/24),.881)) for i in range(24)] for dy,dz,w,l,wr in [(.11,0,.164,.114,.004),(.146,.009,.192,.146,.009),(.207,.006,.178,.137,.012),(.232,0,.173,.131,.006),(.251,0,.182,.145,.008),(.32,.009,.17,.125,.008),(.442,.009,.195,.129,.004),(.505,.016,.188,.116,.003),(.558,.014,.105,.094,.004)]],color,True,mat='fabric')
 tube(v(0,.501,.013),v(0,.666,.028),.059*scale,skin,.056*scale,14,'skin')
 for s in [-1,1]:
  part(label,p)
  tube(v(.082*s,.115,.01),v(.105*s,.094,.357),.098*scale,white,.081*scale,12,'fabric')
  tube(v(.105*s,.089,.352),v(.111*s,-.235,.42),.066*scale,skin,.041*scale,12,'skin')
  oval(v(.111*s,-.241,.471),(.058,.041,.118),rub,'matte')
  a=v(.188*s,.46,.014);b=v(.222*s,.272,.141)
  c=(P((s*.219,.54,.622)) if x==0 else grips[int(s>0)]) if driver else v(.116*s,.179,.289)
  # Shoulder caps follow the torso. The cuff nestles around the elbow
  # joint, absorbing moderate movement as seated riders sway.
  if not driver:part(label+'Chest',chest)
  tube(a,b,.076*scale,color,.059*scale,12,'fabric')
  if driver:part(label+'Chest',chest)
  oval(a,(.073,.076,.073),color)
  if driver:part(label,p)
  q=mix(a,b,.861)
  tube(q,b,.063*scale,tint(color,.832),.064*scale,12,'fabric')
  part(label,p)
  tube(b,c,.052*scale,skin,.031*scale,12,'skin')
  oval(b,(.052,.048,.049),skin,'skin')
  oval(c,(.039,.047,.045),skin,'skin')
  oval(c+Y*.019-X*(.027*s)-Z*.022,(.017,.021,.029),tint(skin,1.073),'skin',8)
  for j in range(3):
   u=c+P((.002*s,.019-j*.015,.037))
   tube(u,u-X*s*.029,.006,tint(skin,1.04),.006,6,'skin')
  part(label+'Chest',chest)
  quad(v(.021*s,.507,.135),v(.056*s,.561,.052),v(.112*s,.532,.086),v(.094*s,.449,.132),tint(color,1.135),'fabric')
 if style==2:
  for a,b in [(-.145,-.119),(-.115,.035)]:
   quad(v(.148,.541,.101),v(.193,.49,.083),v(b,.183,.169),v(a,.188,.164),white,'fabric')
  tube(v(.177,.513,.113),v(-.141,.178,.172),.007,ochre)
 for j in range(4):oval(v(0,.441-j*.061,.142),(.006,.006,.006),white,'matte',6)
 part(label+'Head',v(0,.6,.03))
 # Delineate the chin, jawline, temples, ears and hairline with curved rings.
 loft([[v(w*cos(a),h,z0+d*sin(a)+.011*max(0,sin(a))**4) for a in [i*tau/24 for i in range(24)]] for h,z0,w,d in [(.582,.087,.039,.049),(.599,.067,.063,.07),(.644,.052,.091,.094),(.687,.045,.101,.113),(.726,.04,.101,.105),(.764,.039,.101,.111),(.818,.037,.082,.073),(.838,.037,.038,.035)]],skin,True,mat='skin')
 for s in [-1,1]:
  oval(v(.101*s,.68,.028),(.017,.031,.018),tint(skin,.925),'skin',9)
  oval(v(.04*s,.704,.149),(.015,.005,.005),'4a3126','matte',8)
  oval(v(.048*s,.72,.142),(.024,.006,.008),hair,'matte',9)
  if driver or style==1:oval(v(.021*s,.643,.153),(.024,.009,.009),hair,'matte',9)
  oval(v(.095*s,.74,.059),(.012,.039,.017),hair,'matte',10)
 oval(v(0,.673,.163),(.018,.017,.021),tint(skin,1.024),'skin',10)
 oval(v(0,.691,.15),(.011,.027,.019),skin,'skin',9)
 oval(v(0,.627,.151),(.029,.005,.007),'633425','skin',9)
 oval(v(0,.764,.002),(.112,.109,.123),hair,'matte',19)
 oval(v(0,.709,-.026),(.096,.111,.072),hair,'matte',18)
 for i in range(6):
  a=i/5
  oval(v(-.088+.17*a,.782+.032*sin(pi*a),.088+.007*sin(4*a)),(.029,.039,.052),tint(hair,1.04-.073*sin(3*a)),'matte',10)
 if style==2:oval(v(0,.653,-.113),(.066,.061,.064),hair,'matte')
 part()


# Per-part Blender meshes, with colour attributes and shared physical finishes.
# Compact corner-indexed export retains pivots, smoothing and material assignments.
import sys
studio={}
def finish(name):
 global data,pivots
 if len(sys.argv)>1 and not bpy and name not in sys.argv[1:]:
  data.clear();pivots.clear();part()
  return
 if name=='auto':
  # Scale the assembled Type 24 to the museum's estimated envelope.
  # Mirrors and boarding footboard protrude. The three wheels stay round.
  for (node,material),(verts,polys,col,smooths) in data.items():
   verts[:]=[(x*.897,y*(.925 if node.startswith('Wheel') else .956),z*.925) for x,y,z in verts]
  for node,p in pivots.items():pivots[node]=P((p.x*.897,(p.y+.49)*.925-.49,p.z*.956))
 if not bpy:
  meshio4.store(name,data,pivots,togame,clr,linear)
  data.clear();pivots.clear();part()
  return
 collection=bpy.data.collections.new(name)
 scene.collection.children.link(collection)
 studio[name]=collection
 out=open('fleet/'+name+'.kv','wb')
 def I(i):out.write(struct.pack('<I',i))
 def word(s):
  b=s.encode();I(len(b));out.write(b)
 I(len(data))
 for (label,kind),(verts,polys,col,smooths) in data.items():
  mesh=bpy.data.meshes.new(name+'_'+label+'_'+kind)
  mesh.from_pydata(verts,[],polys)
  mesh.update()
  bm=bmesh.new();bm.from_mesh(mesh)
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
  bm.to_mesh(mesh);bm.free()
  mesh.polygons.foreach_set('use_smooth',smooths)
  mesh.set_sharp_from_angle(angle=math.radians(48))
  mesh.update()
  co=mesh.color_attributes.new(name='Colour',type='BYTE_COLOR',domain='CORNER')
  colors={h:linear(h)+(1.,) for h in set(col)}
  co.data.foreach_set('color',[v for h,poly in zip(col,polys) for _ in poly for v in colors[h]])
  obj=bpy.data.objects.new(mesh.name,mesh)
  collection.objects.link(obj)
  obj.location=xyz(pivots[label]);obj['part']=label
  mat=bpy.data.materials.get(kind)
  if not mat:
   mat=bpy.data.materials.new(kind);mat.use_nodes=True
   nodes=mat.node_tree.nodes;bs=nodes.get("Principled BSDF")
   attr=nodes.new("ShaderNodeVertexColor");attr.layer_name='Colour'
   mat.node_tree.links.new(attr.outputs[0],bs.inputs['Base Color'])
   bs.inputs['Roughness'].default_value={'matte':.77,'alloy':.26,'glass':.14,'wood':.61}.get(kind,.34)
   bs.inputs['Metallic'].default_value=.69 if kind=='alloy' else .045
   if kind=='glass':
    bs.inputs['Alpha'].default_value=.14
    mat.surface_render_method='BLENDED'
  mesh.materials.append(mat)
  word(label);word(kind);out.write(struct.pack('<3f',*pivots[label]))
  mesh.calc_loop_triangles()
  normals=[togame(c.vector) for c in mesh.corner_normals]
  vs=[togame(v.co) for v in mesh.vertices]
  lookup={};buf=array.array('f');indices=array.array('I')
  for tri in mesh.loop_triangles:
   rgb=clr(col[tri.polygon_index])
   for j in reversed(tri.loops):
    v=mesh.loops[j].vertex_index
    normal=normals[j]
    ident=(v,normal,rgb)
    if ident not in lookup:
     lookup[ident]=len(lookup)
     buf.extend((*vs[v],*normal,*rgb,1.))
    indices.append(lookup[ident])
  I(len(lookup));I(len(indices));buf.tofile(out);indices.tofile(out)
 out.close()
 print('Built',name,len(data),'surfaces')
 data.clear();pivots.clear();part()
os.makedirs('fleet',exist_ok=True)
part()
def arch_panel(x,s,axle,r,cy,top,base,h):
 # Vertical skirts cut away at each tyre and returned into the wheel well.
 points=[]
 for i in range(21):
  a=pi*i/20.
  points.append(P((s*x,cy+sin(a)*r,axle+cos(a)*r)))
 for a,b in zip(points,points[1:]):
  def hi(p):return P((p.x,top,p.z))
  quad(a,b,hi(b),hi(a),h)
  quad(a,b,b-X*s*.184,a-X*s*.184,black)
 for p in [points[0],points[-1]]:
  if p.y>base:line([p,(p.x,base,p.z)],.015,h)
 line(points,.022,h)
def tyres(span,axles,r,w,style='disc'):
 for i,z in enumerate(axles):
  for s in [-1,1]:wheel('Wheel%d%s'%(i,'R' if s<0 else 'L'),(s*span,r-.49,z),r,w,style)
import json
with open('markings.json') as signage:
 markings=json.load(signage)
def marking(key,xyz,w,h,col,facing=1):
 # Stencils use measured glyph runs. No runtime font fallback is required.
 spans=markings[key]
 x0=min(a for a,b,v in spans);dx=max(b for a,b,v in spans)-x0
 y0=min(v for a,b,v in spans);dy=max(v for a,b,v in spans)-y0+1
 axis={1:X,-1:-1*X,2:-1*Z,-2:Z}[facing]
 p=P(xyz)
 for a,b,v in spans:
  q=p+axis*(((a-x0)/dx-.5)*w)+Y*((.5-(v-y0+1)/dy)*h)
  u=axis*((b-a)*w/dx);t=Y*(h/dy*1.007)
  quad(q,q+u,q+u+t,q+t,col,'matte')
def pull_bar(x,y,z,wall,finish,bar=.15,r=.014):
 # A continuous grab with a hand-width clear span between screws. All parts
 # belong to the door pivot. Wrist markers can ride the straight centre.
 for k in [-1,1]:
  base=P((wall,y,z+k*(bar*.5+.024)))
  end=P((x,y,z+k*bar*.5))
  elbow=mix(base,end,.64)+Z*(k*.007)
  sign=1 if x>wall else -1
  tube(base-X*sign*.007,base+X*sign*.005,.026,gun,n=14)
  tube(base,elbow,r,finish,n=9)
  tube(elbow,end,r,finish,n=9)
  blob(elbow,(r,r,r),finish,n=8,m=5)
  blob(end,(r,r,r),finish,n=8,m=5)
 tube((x,y,z-bar*.5),(x,y,z+bar*.5),r,finish,n=14)

def mudguard(x,y,z,r,w,h,a=-.25,b=pi+.25):
 loft([[(x+dx,y+rad*sin(t),z+rad*cos(t)) for dx,rad in [(-w,r),(-w,r+.035),(w,r+.035),(w,r)]] for t in [a+(b-a)*i/26 for i in range(27)]],h)
def source(path):
 with open(path,encoding='utf-8') as f:
  exec(compile(f.read(),path,'exec'),globals())

def requested(*names):
 return bpy or len(sys.argv)==1 or any(name in sys.argv[1:] for name in names)

for module,variants in [
 ('cars',[('taxi','saloon',(True,)),('saloon','saloon',(False,))]),
 ('autorickshaw',[('auto','auto',())]),
 ('trucks',[('lorry','lorry',()),('goods','lorry',(True,))]),
 ('matador',[('matador','matador',())]),
 ('pinkauto',[('pinkauto','pinkauto',())]),
 ('scooter',[('scooter','scooter',())]),
 ('bullet',[('bullet','bullet',())]),
 ('coach',[('bus','bus',())]),
 ('cj',[('jeep','jeep',())]),
 ('handcraft',[('bike','roadster',()),('canoe','vallam',()),('paddle','vallam',())]),
 ('heritage',[('classic','classic',()),('privatebus','privatebus',())])
]:
 if not requested(*(v[0] for v in variants)):continue
 source(module+'.py')
 done=set()
 for name,fn,args in variants:
  if requested(name) and (fn,args) not in done:
   rnd.seed(851+sum(map(ord,fn)))
   globals()[fn](*args)
   done.add((fn,args))

if bpy:
 for i,c in enumerate(studio.values()):
  for obj in c.objects:obj.location+=P(((i%3)*4,(i//3)*8,0))
 bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath("../Kadavu-Coachwork.blend"),compress=True)

