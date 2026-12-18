def vallam():
 # Hull laminae from a common station table. The gunwale rises towards each carved stem.
 timber=['141a19','181f1e','212724','2b302d','323631','333a35']
 shape=[(0.,0.),(.326,.026),(.568,.103),(.762,.238),(.89,.472),(.955,.734),(1.,1.)]
 def point(z,side,j,inside=False):
  t=abs(z/3.04)
  w=(.544*(1.-t**1.965)+.012)
  # A rising sheer and a fine, near-vertical cutwater on each end.
  # Keep the mid-ship paddle path clear and the riding section at the original depth.
  keel=-.216+.112*t*t+.232*t**6+.432*t**18
  rim=.342+.064*t*t+(.656 if z<0 else .57)*t**5.85
  assert keel < rim
  a,b=shape[j]
  return P(((w-min(w*.27,.031)*int(inside))*a*side,keel+(rim-keel)*b+(.032*(1-b) if inside else 0),z))
 zs=[3.04*sin(pi*i/144) for i in range(-72,73)]
 def strip(z,s,j,t):
  return mix(point(z,s,j),point(z,s,j+1),t)
 # Fine growth lines, sand scuffs and a narrow belt of lighter weathered tar.
 # These follow the planks, fading down toward the waterline.
 def scar(z,s,j,t,w):
  d=X*.0014*s
  return (strip(z,s,j,t-w)+d,strip(z,s,j,t+w)+d)
 for s in [-1,1]:
  for j in range(6):
   loft([[point(z,s,j),point(z,s,j+1),point(z,s,j+1,True),point(z,s,j,True)] for z in zs],timber[j],True,mat='wood')
   for i in range(39 if j>2 else 7):
    start=rnd.uniform(-2.92,2.84)
    length=min(2.93-start,rnd.uniform(.089,.91))
    r=rnd.uniform(.068,.916)
    width=rnd.uniform(.004,.032)
    phase=rnd.uniform(0,6.28)
    loft([scar(start+length*v,s,j,r+.018*sin(phase+v*4),width*(.01+sin(pi*v))) for v in span(7)],
     tint(timber[j],rnd.choice([.69,.84,1.137,1.475])),False,False,False,'wood')
  # The gunwale is a bevelled plank bedded along the sheer, with inset joining pins.
  profile=[(-.031,-.024),(-.031,.003),(-.026,.009),(.015,.009),(.02,.004),(.02,-.019),(.015,-.023)]
  loft([[point(z,s,6)+X*(dx*s)+Y*h for dx,h in profile] for z in zs if abs(z)<2.934],'887962',True,mat='wood')
  for j,h,r,delta in [(6,'4f483b',.005,-.019),(5,'232b26',.006,.002),(5,'252b27',.005,-.009)]:
   loft([[point(z,s,j)+Y*delta+X*(s*.001)+P((r*cos(i*tau/8),r*sin(i*tau/8),0)) for i in range(8)] for z in zs],h,True,mat='wood')
  for i in range(-13,14):
   p=point(.207*i,s,6)
   tube(p-Y*.001,p+Y*.01,.0065,'44362b',n=7,mat='wood')
  for i in range(3):
   loft([[point(z,s,6)+Y*.0095+X*s*(i*.009-.017+v+.002*sin(z*9+i)) for v in [-.0008,.0008]] for z in zs if abs(z)<2.92],['786953','a69173','645743'][i],False,False,False,'wood')
  # Sewn planking. The upper seams have countersunk lashings over compressed coir.
  for i in range(-33,34):
   z=i*.081
   for j in (4,5):
    sign=1 if i%2 else -1
    a0=point(z-.027,s,j)
    a1=point(z+.027,s,j)
    p=point(z,s,j)
    r=P((.003*s,-.026*sign,0))
    q=P((.011*s,.026*sign,0))
    # The tarred external stitches sit close to the hull. Coir packing
    # inside is a warm fibrous roll, compressed between zig-zag lashings.
    line([a0+r,p+X*.012*s,a1+q],.0027,'51473a',4)
    if j==5:
     line([a1+r,p+X*.011*s,a0+q],.0025,'4a4335',4)
    k=point(z,s,j,True)
    for direction in [-1,1]:
     tube(k-X*(s*.011)-Y*.025-Z*(direction*.029),k-X*(s*.022)+Z*(direction*.003),.003,'9a7c50',n=4)
     tube(k-X*(s*.022)+Z*(direction*.003),k+X*.007*s+Y*.026+Z*(direction*.028),.003,'9a7c50',n=4)
  for j in [4,5]:
   loft([[point(z,s,j,True)-X*s*.006+P((s*.012*cos(k*tau/9),.013*sin(k*tau/9),0)) for k in range(9)] for z in zs if abs(z)<2.738],'685033',True,mat='fabric')
  for j in [1,2,3,4,5]:
   line([point(z,s,j)+X*s*.001 for z in zs],.0019,'191d1a',4)
  for z in [-1.122,0,1.122]:
   x=point(abs(z)+.145,s,5,True).x-.032*s
   box((x,.256,z),(.087,.068,.279),walnut,.013,mat='wood')
   for d in [-.082,-.067,.067,.082]:
    q=point(z+d,s,6)
    line([q+X*.023*s-Y*.052,q+X*.023*s+Y*.006,q+Y*.015,P((q.x-.072*s,.335,z+d)),P((q.x-.12*s,.335,z+d)),P((q.x-.141*s,.333,z+d*.794)),P((q.x-.148*s,.306,z+d*.001)),P((q.x-.159*s,.278,z+d*.004)),P((q.x-.084*s,.275,z+d))],.0055,'ac925f',6)
  for j in [2,3,4]:
   line([point(z,s,j,True) for z in zs],.006,'311b14',5)
 for z in [-2.438,-2.112,-1.651,-1.104,-.59,0,.57,1.104,1.651,2.112,2.438]:
  line([point(z,-1,j,True) for j in range(5,0,-1)]+[point(z,1,j,True) for j in range(6)],.018,'61513f')
 for j in range(5):box(((j-2)*.097,-.06,0),(.092,.034,2.65),['845332','71412b'][j%2],.006,mat='wood')
 for z in [-1.122,0,1.122]:
  for off in [-.068,.068]:
   d=z+off
   w=min(abs(point(q,1,5,True).x) for q in [d-.065,d+.065])-.014
   for q in [d-.065,d+.065]:
    assert w<point(q,1,5,True).x and point(q,1,5,True).y<.277
   grey=['a7987e','928773'][int(off>0)]
   box((0,.308,d),(2*w,.044,.13),grey,.0065,mat='wood')
   for k in range(17):
    a=rnd.uniform(-w+.01,w-.18)
    b=rnd.uniform(a+.075,w-.009)
    v=d+rnd.uniform(-.058,.058)
    loft([[P((mix(a,b,t),.3303,v+.003*sin(t*6+k)+dv*sin(pi*t))) for dv in [-.0011,.0011]] for t in span(8)],tint(grey,rnd.choice([.73,.82,1.136])),False,False,False,'wood')
   for s in [-1,1]:
    for u in [-.031,.031]:
     tube((s*(w-.055),.329,d+u),(s*(w-.055),.3315,d+u),.008,'423c32',n=8)
     tube((s*(w-.055),.331,d+u),(s*(w-.055),.332,d+u),.004,'6a6051',n=6)
  for s in [-1,1]:
   x=s*(point(z,1,5,True).x-.047)
   tube((x,.299,z),(s*.211,-.064,z),.027,'583e2e',.021)
 for s in [-1,1]:
  # The end post beds over the converging strakes. The top edge sweeps
  # into its horn, with no box-like end cap standing above the sheer.
  h=point(3.04*s,1,6).y
  bow=[(2.899,.271,.009,.006),(2.94,.333,.019,.015),(2.977,.401,.027,.02),
       (3.008,.474,.029,.023),(3.03,.554,.03,.027),(3.043,.64,.031,.03),
       (3.047,.722,.032,.032),(3.05,h-.065,.03,.032),(3.063,h+.024,.026,.025),
       (3.08,h+.071,.018,.014),(3.085,h+.078,.009,.006)]
  loft([[(w*sgnpow(cos(a),.68),y,s*(z+d*sgnpow(sin(a),.68))) for a in [tau*i/16 for i in range(16)]] for z,y,w,d in bow],'30332c',True,mat='wood')
  # Fill the triangles up to the end post, maintaining the rake on both edges.
  cap=[]
  for j in range(26):
   z=2.665+.015*j
   q=point(z*s,1,6);w=q.x+.012
   cap.append([(v*w,q.y+h0,s*z) for v,h0 in [(-1,-.039),(1,-.039),(1,.009),(-1,.009)]])
  loft(cap,'4b473b',True,mat='wood')
  for i in range(5):
   z=s*(2.679+i*.014)
   a=point(z,1,6)
   line([a+X*.022-Y*.062,a+X*.025+Y*.008,P((a.x,.017+a.y,z)),P((-a.x,a.y+.017,z)),P((-a.x-.025,a.y+.008,z)),P((-a.x-.022,a.y-.062,z))],.006,'ac9464',6)
  # The painter runs to a single irregular spiral. It rests on a slat
  # instead of being a stack of disconnected rings above the floor.
  a=point(2.707*s,1,6)
  base=2.005
  for dz in [-.087,.087]:
   width=point(base+dz+.084,1,3,True).x+.007
   box((0,.043,(base+dz)*s),(width*2,.021,.169),'5d4a37',.006,mat='wood')
   for side in [-1,1]:
    a0=point(s*(base+dz),side,2,True)
    tube(a0,(a0.x,.037,a0.z),.014,'594835',n=7,mat='wood')
  coil=[]
  for t in span(133):
   r=.126-.099*t
   a0=tau*4.18*t
   coil.append(P((r*cos(a0),.0634+.001*cos(a0*3),s*(base+1.11*r*sin(a0)))))
  line([(0,a.y+.026,2.707*s),(.079,a.y-.05,2.595*s),(.101,.274,2.354*s),(.122,.21,2.213*s),(.126,.076,2.068*s)]+coil,.009,'907653',6)
 # A beaten aluminium basin on the rear grate echoes the overhead study.
 # Rolled lip, turned ribs and a scuffed inside are modelled on both sides.
 dish=P((-.008,-.035,1.584))
 wall=[(.002,.0),(.116,.0),(.133,.015),(.172,.097),(.178,.126),(.181,.139),(.176,.145),(.169,.139),(.164,.103),(.125,.022),(.113,.009),(.002,.009)]
 loft([[dish+P((r*cos(t*tau),y,r*sin(t*tau))) for t in span(42)] for r,y in wall],'959a91',True,False,False,mat='alloy')
 for r,h,radius in [(.155,.055,.002),(.161,.066,.002),(.178,.141,.0045),(.108,.009,.003)]:
  ring(dish+Y*h,X,Z,r,radius,metal,40,5)
 tube(dish,dish+Y*.009,.106,gun,n=30)
 for i in range(16):
  phi=i*2.399
  rad=.079 if i<9 else (.04 if i<14 else .016)
  c=dish+P((rad*cos(phi),.021+(.019 if i>=14 else 0.),rad*sin(phi)))
  blob(c,(.031,.013,.027),['604432','554634','574f43'][i%3],12,5,'matte')
 # Handwoven basket and wet outer floor.
 centre=P((0,-.036,-1.587))
 def wicker(t,v):
  angle=tau*t
  a=.165+v*.031+.0045*cos(14*angle+v*14*pi)
  return centre+P((a*cos(angle),.289*v,a*1.25*sin(angle)))
 patch(wicker,'744d2c',56,14,'wood')
 for k in range(15):
  outline([wicker(j/52,k/14) for j in range(52)],.008 if k<14 else .013,['b18654','947044','c39659'][k%3])
 for k in range(28):
  line([wicker(k/28,t)+P((.004*cos(k*tau/28),0,.004*sin(k*tau/28))) for t in span(14)],.005,'936436',5)
 line([centre+P((.196*cos(t*pi),.294+.14*sin(t*pi),0)) for t in span(31)],.011,'89623b',7)
 # Fish compartment and a slatted grate beneath the creel.
 for z in [-1.795,-1.605,-1.414,1.414,1.604,1.794]:
  w=point(abs(z)+.087,1,2,True).x-.005
  box((0,-.046,z),(w*2,.019,.174),'58412e',.007,mat='wood')
 for z in [-2.212,2.212]:
  loft([[(point(z,s,j,True).x,point(z,s,j,True).y,z+k) for s,k in [(-1,-.011),(1,-.011),(1,.011),(-1,.011)]] for j in (1,2,3,4)],'473022',False,mat='wood')
 for i in range(3):
  c=centre+P((.079*(i-1),.183+.018*i,(i-1)*.018))
  blob(c,(.039,.049,.14),'526c67',14,8,'matte')
  for k in range(-2,3):tube(c+P((-.021,.041,k*.036)),c+P((.021,.041,k*.036)),.004,'293c37',n=5)
  for s in (-1,1):
   blob(c+P((s*.026,.023,.092)),(.005,.007,.008),'151918',8,5)
   tube(c-Z*.103,c-Z*.177+Y*s*.031,.017,'3d4a42',.009,n=6)
 finish('canoe')
 tube((0,0,0),(0,-1.524,0),.023,'9e7046',.019,n=18,mat='wood')
 for i in range(9):
  n=X*cos(tau*i/9)+Z*sin(tau*i/9)
  tube(n*.023-Y*.064,n*.021-Y*1.175,.0009,'775032',n=4,mat='wood')
 loft([[(x,.023*sin(a),.031*cos(a)) for a in [tau*k/16 for k in range(16)]] for x in [-.091,.091]],'6e4526',True,mat='wood')
 for x in [-.091,.091]:blob((x,0,0),(.012,.023,.031),'754524',12,7,'wood')
 line([(.023*cos(9*t*tau),-.451-.085*t,.023*sin(9*t*tau)) for t in span(152)],.0045,'b5915c',5)
 loft([[(w*cos(tau*j/18),-y,d*sin(tau*j/18)) for j in range(18)] for y,w,d in [(1.211,.021,.021),(1.369,.044,.022),(1.568,.091,.017),(1.768,.113,.012),(1.862,.101,.011),(1.901,.074,.01),(1.91,.038,.009)]],oak,mat='wood')
 for s in [-1,1]:tube((0,-1.326,.014*s),(0,-1.849,.009*s),.016,walnut,.003)
 for side in [-1,1]:
  for i in [-2,-1,1,2]:
   line([(i*.027*t,-y,side*d*sqrt(1-(i*.027*t/r)**2)) for y,r,d,t in [(1.37,.044,.022,.12),(1.568,.091,.017,1.),(1.768,.113,.012,1.24),(1.862,.101,.011,1.1),(1.901,.074,.01,.84)]],.0013,'754723',4)
 finish('paddle')
def roadster():
 frame='17191b';seat=P((0,.93,.21));bar=P((0,1.06,-.45));bb=P((0,.32,.01))
 a=P((0,.357,.565));f=P((0,.357,-.565))
 for i,p in enumerate([a,f]):
  part('Wheel'+str(i),p)
  # Wire-bead road tyres and narrow chromed Westwood-style rolled rims.
  loft([[p+X*x+(Y*cos(t*tau)+Z*sin(t*tau))*r for x,r in [(-.012,.313),(-.021,.326),(-.021,.34),(-.016,.35),(-.008,.355),(0,.355),(.008,.355),(.016,.35),(.021,.34),(.021,.326),(.012,.313)]] for t in span(88)],'211f1c',True,False,mat='tyre')
  for k in range(104):
   t=k*tau/104
   for side in [-1,1]:
    tube(p+Y*cos(t)*.355+Z*sin(t)*.355,p+X*side*.014+Y*cos(t+.017)*.351+Z*sin(t+.017)*.351,.0017,'37332c',n=4,mat='tyre')
  for side in [-1,1]:
   for x,r in [(.009,.352),(.016,.346)]:
    ring(p+X*(side*x),Y,Z,r,.0013,'36322d',52,4)
   ring(p+X*(side*.015),Y,Z,.31,.004,metal,48,6)
  tube(p-Y*.303,p-Y*.276,.0034,metal,n=7)
  tube(p-Y*.282,p-Y*.272,.004,'211f1e',n=7)
  ring(p,Y,Z,.306,.011,metal,48,6)
  tube(p-X*.067,p+X*.067,.018,metal)
  for side in [-1,1]:
   tube(p+X*side*.03,p+X*side*.036,.032,gun,.03,n=28)
   ring(p+X*.035*side,Y,Z,.031,.0035,'8e8060',22,4)
   tube(p+X*side*.037,p+X*side*.042,.021,metal,.015,n=21)
  for k in range(36 if i else 40):
   t=tau*k/(36 if i else 40);side=-1 if k%2 else 1
   a0=t+(.61 if k%4<2 else -.61)
   tube(p+X*.035*side+(Y*sin(a0)+Z*cos(a0))*.031,p+(Y*sin(t)+Z*cos(t))*.307,.00121,metal,n=4)
   tube(p+(Y*sin(t)+Z*cos(t))*.29,p+(Y*sin(t)+Z*cos(t))*.302,.003,gun,n=5)
  part('Fork',bar-Y*.269) if i else part()
  # Rolled mudguards with a pale painted rear tip.
  def mud(t,x=0,add=0):
   r=.373-.009*(x/.032)**2+add
   return p+P((x,r*sin(t),r*cos(t)))
  start,stop=(.018,2.412) if not i else (-.061,2.28)
  for j in range(2):
   x0,x1=(start,.42) if not j else (.42,stop)
   loft([[mud(mix(x0,x1,t),x,h) for x,h in [(-.032,-.002),(-.032,.001),(-.024,.002),(-.012,.002),(0,.003),(.012,.002),(.024,.002),(.032,.001),(.032,-.002)]] for t in span(26 if j else 9)],'dddcc9' if not j and not i else frame,True,mat='paint')
  for side in [-1,1]:
   line([mud(mix(start,stop,t),side*.03,.001) for t in span(23)],.0027,frame,5)
   line([mud(mix(.431,stop,t),side*.009,.0035) for t in span(22)],.0014,'963d2c',4)
   tube(p+X*side*.051,mud(.288,side*.03),.0046,gun,n=7)
   blob(mud(.288,.032*side),(.005,.008,.008),metal,8,4)
 for s in [-1,1]:
  part()
  line([bb+X*s*.038,a+X*s*.056,(s*.022,.81,.164)],.0115,frame)
  # Slotted forged dropout and folded double stand.
  tube(a+X*s*.041,a+X*s*.059,.034,frame,n=13)
  line([a+X*s*.067,(s*.078,.357,.664),(s*.086,.373,.922),(s*.064,.371,.971),(0,.37,.977)],.0074,frame)
  tube((s*.074,.356,.623),(s*.073,.411,.598),.006,gun,n=6)
  for j in range(4):ring(a+X*s*.077+P((0,.028+j*.009,.033)),X,Z,.011,.0024,metal,10,4)
  line([a+X*s*.059,(s*.099,.755,.774),(s*.094,.764,.796),(s*.087,.764,.388),(s*.023,.797,.161)],.008,frame)
  tube(a+X*s*.062,(s*.091,.764,.485),.007,frame)
  tube((s*.092,.764,.674),(s*.092,.764,.844),.007,frame)
  tube((s*.099,.756,.779),(s*.099,.739,.796),.014,gun)
  part('Fork',bar-Y*.269)
  line([f+X*s*.055,(s*.049,.38,-.537),(s*.045,.419,-.508),(s*.043,.475,-.485),(s*.042,.53,-.477),(s*.041,.714,-.461),(s*.044,.753,-.452),(s*.032,.767,-.45),(0,.773,-.45)],.013,frame)
  tube((s*.042,.668,-.466),(s*.042,.756,-.453),.016,metal,.019,n=14)
  tube((s*.041,.658,-.467),(s*.041,.669,-.465),.017,'c2a27f')
  line([(s*.057,.388,-.529),(s*.057,.475,-.485),(s*.054,.648,-.466)],.0017,'914434',5)
  # Sweep a continuous handlebar through bends rather than projecting separate segments.
  path=[(0,0,1.06,-.45),(1,.082,1.061,-.46),(2,.143,1.084,-.48),(3,.206,1.117,-.479),(4,.254,1.119,-.468),(5,.286,1.103,-.434),(6,.307,1.08,-.378)]
  stations=[]
  for t in span(32):
   x,y,z=section(path,t*6)
   dx,dy,dz=section(path,min(6,t*6+.02))
   lx,ly,lz=section(path,max(0,t*6-.02))
   u,v=axes((s*(dx-lx),dy-ly,dz-lz))
   stations.append([P((x*s,y,z))+(u*cos(tau*k/12)+v*sin(tau*k/12))*.013 for k in range(12)])
  loft(stations,metal)
  for k in range(9):ring((s*(.31+.0035*k),1.078,-.372+.014*k),(.966,0,-s*.254),Y,.021,.0017,'36312a',16,4)
  for k in [0,1]:
   ring((s*(.307+.033*k),1.078,-.38+.125*k),(.966,0,-s*.254),Y,.022,.003,gun if k==0 else rub,16,5)
  blob((s*.34,1.078,-.253),(.021,.021,.009),'202223')
  line([(s*.217,1.115,-.476),(s*.228,1.075,-.459),(s*.299,1.063,-.417)],.008,gun)
  # Stirrup shoes bear on the underside of a Westwood rim.
  line([(s*.051,.662,-.561),(s*.042,.647,-.58),(s*.032,.639,-.589),(s*.014,.638,-.59)],.004,metal)
  box((s*.015,.643,-.589),(.01,.011,.046),rub,.003)
  tube((s*.043,.631,-.466),(s*.051,.652,-.554),.004,gun)
  tube((s*.046,.647,-.555),(s*.058,.647,-.555),.007,metal,n=6)
  tube((s*.307,1.08,-.38),(s*.34,1.078,-.255),.023,black)
  line([(s*.292,1.061,-.421),(s*.296,1.026,-.285),(s*.299,1.029,-.273)],.0063,metal)
  blob((s*.299,1.029,-.273),(.008,.008,.009),gun)
 part()
 for j in range(7):tube((-.094,.764,.387+j*.075),(.094,.764,.387+j*.075),.006,frame)
 for x in [-.031,.031]:tube((x,.765,.385),(x,.765,.839),.006,frame)
 seatlug=P((0,.811,.169))
 phead=bar-Y*.231
 bottom=P((0,.735,-.465))
 tube(seatlug,seat,.013,metal)
 for p,q,r in [(bb,seatlug,.016),(seatlug,phead,.015),(bb,bottom,.017),(bottom,phead+Y*.017,.022)]:
  d=(q-p).normalized()
  tube(p,q,r,frame,n=18)
  for end,sign in [(p,1),(q,-1)]:
   tube(end,end+d*.038*sign,r+.005,frame,r+.002,n=16)
   for k in [.042,.049]:tube(end+d*k*sign,end+d*(k+.003)*sign,r+.001,'ae8042',n=14)
  for side in [-1,1]:tube(mix(p,q,.147)+X*r*side,mix(p,q,.861)+X*r*side,.0017,'ae452c',n=5)
 for p in [bb,seatlug,phead,bottom]:blob(p,(.022,.021,.023),frame,12,7)
 tube(bb-X*.039,bb+X*.039,.034,frame,n=18)
 for y,z in [(.744,-.463),(.851,-.448)]:
  tube((0,y,z),(0,y+.014,z),.024,metal,n=19)
  ring((0,y+.007,z),X,Z,.024,.0025,'6b5541',19,5)
 # Brass head shield, frame maker's transfers and burnished lug ends.
 for y,w,d,h in [(.791,.017,-.476,'a5743a'),(.791,.013,-.479,'702d20'),(.792,.009,-.481,'b59251')]:
  blob((0,y,d),(w,w*1.42,.0035),h)
 def enamel(label,p,q,r,h):
  along=(q-p).normalized()
  # With X+ viewed from the right, screen-right is -Z. Orient each
  # transfer independently, upright and legible from both sides.
  if along.z>0:along=along*-1
  normal=X.cross(along)
  for side in [-1,1]:
   centre=(p+q)*.5+X*(side*r)
   for i,c in enumerate(label):
    d=centre+along*((i-(len(label)-1)*.5)*h*1.004*side)
    for seq in letters[c].split():
     line([d+along*(side*h*.68*(int(a)/8-.5))+normal*(h*(.5-int(b)/6)) for a,b in zip(seq[::2],seq[1::2])],h*.072,'deb268',5)
 enamel('ATLAS',mix(bb,seatlug,.267),mix(bb,seatlug,.552),.0168,.021)
 enamel('ROADSTER',mix(bb,bottom,.236),mix(bb,bottom,.623),.0175,.016)
 for t in (.245,.565,.626,.906):
  p=mix(bb,seatlug,t)
  tube(p,p+(seatlug-bb)*.009,.0176,'a56b31',n=17)
 # Rivets follow the saddle, each fitted to the leather surface.
 sp=[(.073,.922,.026,.009),(.079,.925,.036,.018),(.164,.921,.05,.021),(.241,.924,.091,.034),(.29,.938,.104,.033),(.328,.948,.095,.031),(.341,.953,.061,.021),(.344,.953,.035,.016)]
 def saddle(z,t):
  y,w,d=section(sp,z)
  return P((w*cos(t),y+d*sin(t),z))
 loft([[saddle(mix(.073,.344,v),tau*j/28) for j in range(28)] for v in span(37)],'443630',mat='vinyl')
 for side in [-1,1]:
  line([saddle(mix(.076,.34,t),-.29 if side==1 else pi+.29) for t in span(30)],.0025,'201a17',5)
  for z in (.09,.244,.274,.306,.331):
   blob(saddle(z,.68 if side==1 else pi-.68),(.004,.004,.004),'ad8450',8,5)
 for s in [-1,1]:
  line([(.062*s+.025*cos(7*tau*t),.818+.091*t,.275+.023*sin(7*tau*t)) for t in span(99)],.0047,gun,6)
  for j in [0,1]:
   tube((s*.062,.813+.089*j,.275),(s*.062,.822+.089*j,.275),.029,gun,n=22)
   tube((s*.062,.804+.089*j,.275),(s*.062,.815+.089*j,.275),.01,metal,n=6)
 tube((0,.921,.216),(0,.803,.169),.014,metal)
 for s in [-1,1]:
  ring((.039*s,.89,.112),Y,Z,.026,.004,metal,22,5)
  tube((.031*s,.889,.087),(.022*s,.891,.177),.006,gun)
 tube((-.066,.815,.17),(.066,.815,.17),.011,gun)
 part('Fork',bar-Y*.269)
 tube(bar-Y*.194,bar,.014,metal,n=16)
 tube(bar-X*.042,bar+X*.042,.023,metal,n=16)
 tube(bar+Y*.017,bar+Y*.032,.009,gun,n=6)
 tube(bar-Y*.071,bar-Y*.046,.021,metal,n=14)
 blob(bar+X*.169+Y*.073-Z*.028,(.046,.032,.044),metal)
 tube(bar+X*.169+Y*.075-Z*.026,bar+X*.169+Y*.034-Z*.024,.033,gun)
 tube(bar+X*.171+Y*.047-Z*.016,bar+X*.122+Y*.046+Z*.016,.008,gun)
 part()
 # Half-inch pitch chain, toothed 48T wheel and 20T rear freewheel.
 # The chainwheel is part of the crank, the freewheel rotates with the rear hub.
 chainline=.078
 for hub,rad,teeth in [(bb,.097,48),(a,.0406,20)]:
  if hub==bb:part('CrankL',bb+X*.112)
  else:part('Wheel0',a)
  ctr=hub+X*chainline
  tube(ctr-X*.013,ctr+X*.012,.022,gun,n=14)
  ring(ctr,Y,Z,rad-.009,.007,gun,teeth,5)
  ring(ctr+X*.006,Y,Z,rad-.009,.002,metal,teeth,4)
  for k in range(teeth):
   d=Y*cos(k*tau/teeth)+Z*sin(k*tau/teeth)
   tube(ctr+d*(rad-.007),ctr+d*(rad+.002),.004,gun,.002,n=5)
  for k in range(8):
   d=Y*cos(k*tau/8)+Z*sin(k*tau/8)
   n=X.cross(d)
   c=ctr+d*(rad-.01)
   loft([[ctr+d*r+n*v+X*dx for v,dx in [(-w,-.003),(-w,.003),(w,.003),(w,-.003)]] for r,w in [(.019,.01),((rad+.007)*.5,.005),(rad-.01,.008)]],metal)
   tube(c+X*.004,c+X*.009,.0035,'998866',n=6)
 part()
 # Roller chain follows the external tangents, leaving the lower run uncovered.
 axis=(a-bb).normalized()
 normal=axis.cross(X)
 sin_t=(.097-.0406)/math.sqrt((a-bb).dot(a-bb))
 for sign in [-1,1]:
  d=axis*sin_t+normal*(sign*sqrt(1-sin_t*sin_t))
  p=bb+X*chainline+d*.097
  q=a+X*chainline+d*.0406
  run=[mix(p,q,t)-Y*((.006 if sign<0 else .0004)*sin(pi*t)) for t in span(44)]
  for k in range(44):
   tube(run[k],run[k+1],.0044,'37342c' if k%2 else gun,n=6)
   tube(run[k]-X*.005,run[k]+X*.005,.0034,'716558',n=6)
 for hub,r,sgn in [(bb,.097,-1),(a,.0406,1)]:
  line([hub+X*chainline+(normal*cos(t*pi)+axis*sgn*sin(t*pi))*r for t in span(25)],.0042,'393835',5)
 # Pressed upper guard with a rolled lip and gold lining.
 guard=[(-.114,.356),(-.084,.397),(-.056,.421),(-.025,.435),(.012,.438),(.449,.426),(.569,.419),(.62,.414)]
 for x in [.06,.091]:
  loft([[(x+u,y+v,z) for u,v in [(0,0),(0,-.031),(.003,-.031),(.003,0)]] for z,y in guard],frame)
  line([(x+.004,y-.006,z) for z,y in guard],.0016,'a67b42',5)
  line([(x+.003,y-.03,z) for z,y in guard],.002,gun)
 loft([[(u,y+v,z) for u,v in [(.06,0),(.094,0),(.094,.003),(.06,.003)]] for z,y in guard],frame)
 for z,y in [guard[0],guard[-1]]:
  # A folded return closes each cut edge of the guard, clear of the crank's sweep.
  box((.077,y-.013,z),(.034,.031,.0028),frame,.001)
  tube((.059,y-.028,z),(.095,y-.028,z),.0028,gun,n=9)
 for z,y in [(.087,.421),(.494,.408)]:
  tube((.094,y,z),(.097,y,z),.006,metal,n=6)
  tube((.061,y,z),(.045,.32+.037*(z+.059)/.565,z+.059),.005,gun)
 tube(bb-X*.133,bb+X*.133,.017,metal)
 part('Fork',bar-Y*.269)
 # Polished stirrup yoke, lever return spring and rod adjusters.
 line([(-.051,.66,-.558),(-.047,.719,-.557),(-.029,.754,-.549),(0,.761,-.548),(.029,.754,-.549),(.047,.719,-.557),(.051,.66,-.558)],.0048,metal)
 line([(0,.761,-.548),(0,.898,-.495),(0,1.033,-.493)],.004,metal)
 for j in range(2):
  tube((0,.854+.121*j,-.47),(0,.854+.121*j,-.51),.008,gun)
  tube((-.013,.854+.121*j,-.505),(.013,.854+.121*j,-.505),.006,metal,n=6)
 line([(.009*cos(tau*9*t),.886+.078*t,-.497+.009*sin(tau*9*t)) for t in span(86)],.0019,gun,4)
 part()
 tube((0,.753,.771),(0,.63,.834),.009,frame,n=8)
 tube((0,.63,.819),(0,.63,.854),.033,metal,n=18)
 tube((0,.63,.854),(0,.63,.864),.026,'941c12',n=18)
 blob((0,.63,.865),(.023,.023,.009),'c13a27',14,7,'lens')
 # Rear brake rod bell crank and pivot link along the down tube.
 line([(-.029,.85,-.451),(-.034,.751,-.433),(-.026,.372,-.026),(-.026,.366,.068),(-.027,.416,.235)],.0038,metal,6)
 tube((-.052,.417,.232),(.043,.417,.232),.005,gun)
 for s in [-1,1]:
  tube((s*.025,.413,.233),(s*.048,.432,.267),.006,metal)
  box((s*.028,.43,.27),(.023,.017,.039),rub,.004)
  tube((s*.041,.431,.268),(s*.037,.334,.225),.005,gun)
 for j,p in enumerate([a,f]):
  part('Wheel'+str(j),p)
  for s in [-1,1]:
   ring(p+X*s*.016,Y,Z,.317,.0019,'665d55',56,4)
   tube(p+X*s*.059,p+X*s*.086,.016,gun,n=6)
 for s in [-1,1]:
  part('Fork',bar-Y*.269)
  line([(s*.299,1.036,-.321),(s*.223,1.031,-.462),(s*.095,1.025,-.489),(0,1.031,-.493)],.0045,metal)
  part()
  # Saddle spring rails and lower support, carrier clamp and hinge bracket.
  line([(0,.817,.17),(.061*s,.815,.212),(.061*s,.815,.275)],.008,gun)
  line([(.062*s,.91,.274),(.044*s,.912,.196),(.022*s,.907,.131)],.007,gun)
  tube((s*.094,.797,.687),(s*.094,.769,.684),.006,metal)
  tube((s*.094,.808,.429),(s*.094,.768,.419),.006,metal)

  tube((s*.087,.773,.719),(s*.094,.808,.604),.005,metal)
  tube((s*.094,.808,.603),(s*.094,.817,.603),.009,gun,n=6)

 for s in [-1,1]:
  part('CrankR' if s<0 else 'CrankL',bb+X*.112*s)
  tube(bb+X*.112*s,bb+X*.112*s+Y*.136,.014,metal,.011)
  for u in [0,.136]:
   tube(bb+X*.103*s+Y*u,bb+X*.121*s+Y*u,.016,metal,n=15)
   tube(bb+X*.121*s+Y*u,bb+X*.125*s+Y*u,.009,gun,n=6)
  tube(bb+X*.112*s+Y*.136,bb+X*.203*s+Y*.136,.009,metal)
  part("PedalR" if s<0 else "PedalL",bb+X*.164*s+Y*.136)
  for off in [-.031,.031]:
   box(bb+X*.164*s+Y*.136+Z*off,(.111,.021,.024),rub,.008)
   box(bb+X*.164*s+Y*.136+Z*(off*1.39),(.074,.011,.004),'d89827')
  for dx in [.119,.208]:
   tube(bb+X*dx*s+Y*.136-Z*.044,bb+X*dx*s+Y*.136+Z*.044,.006,metal)
  part()
  line([(s*.094,.796,.689),(s*.094,.809,.601),(s*.094,.819,.503),(s*.094,.808,.429)],.007,metal)
 tube((-.094,.82,.493),(.094,.82,.493),.007,metal)
 part('Fork',bar-Y*.269)
 for s in [-1,1]:tube((s*.27,1.074,-.433),(s*.292,1.03,-.421),.007,metal)
 part()
 finish('bike')
