# Two bonneted lorries interpreted from front and three-quarter photographs.
# The running gear, seat and door latch positions share the Tata 1210 rig.
# Unseen details (rear body, axle placement, cargo and text) are inferred.
def lorry(goods=False):
 part()
 orange='ffdc25' if goods else 'ff9d08'
 red='b72b1b' if goods else 'ac1929'
 cream='efdbac'
 cab='b3291b' if goods else 'f8950c'
 darkwood='573625'
 teak='54271d' if goods else '213d62'
 indian='a62d27'
 paprika='be4331'
 brass='bca278'
 rim='c23a21' if goods else '503b2c'
 blue='216c87'
 leaf='298466'
 soot='272328'
 raisin='641320'
 bronze='673517'
 gold='eaaa2b'
 # Neatly swaged cargo eye and short doubled return.
 def bound(p,d,a):
  tube(p-d*.015,p+d*.046,.021,'624528',.020,n=9,mat='fabric')
  for j in range(4):
   c=p+d*(j*.014)
   tube(c,c+d*.009,.022,a,n=9,mat='fabric')
 def ribbon(pts,width,col):
  # Swept brush strokes keep the side edges at consistent height.
  for a,b in zip(pts,pts[1:]):
   a,b=P(a),P(b)
   d=Y*(width*.5)
   quad(a-d,b-d,b+d,a+d,col)
 def tulip(x,y,z,r,face=1):
  # Wheel-like rosettes with five teardrops, ochre centres and leaf pairs.
  side=abs(face)==2
  f=Z if not side else X*(1 if face>0 else -1)
  a=X if not side else Z*(1 if face>0 else -1)
  p=P((x,y,z))
  for j in range(5):
   t=tau*j/5
   w=(a*cos(t)+Y*sin(t))
   d=(Y*cos(t)-a*sin(t))
   petal=[p+w*(r*(.55+.437*cos(tau*u)))+d*(r*.239*sin(tau*u)) for u in span(12)]
   surface([p+w*(r*.55)]+petal,[(0,i+1,i+2) for i in range(12)],cream if j%2 else 'eb9b65',False)
  tube(p-f*.001,p+f*.004,r*.262,blue,n=12)
  tube(p+f*.003,p+f*.006,r*.139,cream,n=9)
 # Ladder frame, cross-members, half-elliptic springs, gearbox and fuel tank
 # Inner rear tyre begins at X=.467, unlike the single front wheel.
 # Keep springs and longitudinal rails inboard of the dual tyres.
 underframe(.551,2.464,1.53,.447,.101,True)
 for j in range(7):
  z=-2.401+j*.811
  cross=.829 if abs(z+1.53)<.56 else (1.337 if abs(z-2.464)<.56 else 1.809)
  box((0,.187,z),(cross,.153,.101),gun,.016)
 box((0,.28,.01),(.812,.121,5.111),'392e27',.021)
 for s in [-1,1]:
  box((s*.392,.192,-.592),(.113,.205,3.969),'282624',.012) 
  box((s*.392,.343,-.873),(.102,.202,3.395),'4a332a',.012,mat='wood')
  # Brackets under the wheel guards are outside the sweep of the tyre.
  for k in [-1,1]:
   z=-1.53+k*.534
   tube((s*.389,.316,z),(s*.992,.286,z),.021,gun)
   tube((s*.875,.29,z),(s*.875,.079,z-k*.066),.014,gun)
  # Engine, sump and bellhousing behind the radiator.
  box((s*.245,.262,2.617),(.153,.388,.895),'3e4644',.032)
 box((0,.141,2.609),(.49,.276,.661),'353535',.085)
 box((0,.323,1.373),(1.942,.282,1.261),cab,.062)
 box((0,.323,2.079),(1.291,.282,.25),cab,.042)
 for s in [-1,1]:
  box((s*.774,.069,-.307),(.405,.313,1.101),'373f3d',.079)
  for dz in [-.654,.004]:
   box((s*.778,.059,dz),(.426,.337,.066),gun,.031)
  if s<0:
   tube((s*.405,-.023,-1.88),(s*.519,-.096,-2.581),.037,gun)
   tube((s*.519,-.096,-2.581),(s*.519,-.096,-2.59),.032,rub)
  box((s*.812,-.176,-2.097),(.473,.421,.044),rub)
  box((s*.939,1.164,.72),(.114,1.524,.109),cab,.021)

  # Two bolted end brackets carry the vertical handhold just aft of the
  # aperture. Cab stripes are painted on the moving panel, never the body.
  for ht in [.705,1.604]:
   tube((s*.987,ht,.735),(s*1.008,ht,.735),.034,gun,n=12)
   tube((s*1.004,ht,.735),(s*1.067,ht,.746),.018,metal,n=12)
   blob((s*1.067,ht,.746),(.018,.018,.018),metal,10,7)
  tube((s*1.067,.705,.746),(s*1.067,1.604,.746),.018,metal,n=12)
  for z in [.898,1.668]:box((s*.864,-.012,z),(.187,.147,.086),gun,.016)

 # Painted tailboard and corner latches
 for x in [-.961,-.714,.714,.961]:
  box((x,.892,-2.578),(.055,1.012,.062),cab,.009)
  for y in [.492,.8,1.212]:tube((x,y,-2.61),(x,y,-2.63),.02,metal,n=6)
 for y in [.512,1.288]:box((0,y,-2.58),(1.977,.038,.028),cream)
 box((0,.851,-2.578),(1.392,.308,.057),red,.018)
 marking('rear',(0,.851,-2.609),1.246,.178,cream,-1)
 registration('KLE 2604' if goods else 'KLD 7143',0,.277,-2.612)
 for x in [-.521,.521]:
  box((x,.281,-2.571),(.329,.183,.064),red,.009)
  for u in [-.116,.116]:
   box((x+u,.366,-2.535),(.032,.145,.049),teak,.011)
  marking('stop',(x,.281,-2.608),.279,.103,cream,-1)

 # Tailgate hardware, dirty flaps, round brake lights and transverse safety bar.
 box((0,.055,-2.489),(1.971,.098,.109),cab,.012)
 for s in [-1,1]:
  tube((s*.561,.058,-2.49),(s*.561,.321,-2.391),.035,gun)
  for x in [.21,.53,.85]:
   box((s*x,.433,-2.608),(.13,.164,.017),gun,.009)
   tube(((x-.09)*s,.437,-2.636),((x+.09)*s,.437,-2.636),.024,gun)
   for y in [.387,.484]:tube((s*x,y,-2.609),(s*x,y,-2.631),.012,metal,n=6)
  for j in range(2):
   x=s*(.793+.137*j)
   tube((x,.276,-2.581),(x,.276,-2.624),.063,black,n=20)
   tube((x,.276,-2.623),(x,.276,-2.639),.049,amber if j else scarlet,n=20,mat='lens')
  # Roped bed hinge plate, round reflex reflector with steel bezel.
  tube((s*.846,.717,-2.572),(s*.846,.717,-2.594),.058,metal,n=22)
  tube((s*.846,.717,-2.591),(s*.846,.717,-2.604),.048,'ba281c',n=22,mat='lens')
  for j in range(4):
   box((s*(.188+.233*j),.055,-2.545),(.12,.069,.004),cream if j%2 else red)
  tube((s*.891,.916,-2.587),(s*.89,1.231,-2.598),.011,gun)
  line([(s*.887,1.179,-2.605),(s*.942,1.217,-2.666),(s*.958,1.07,-2.662)],.015,gun)
  box((s*.816,-.326,-2.123),(.449,.027,.007),cream)
  # Mudflaps hang from steel straps underneath the bed.
  for dx in [.656,.952]:box((s*dx,.163,-2.105),(.043,.36,.024),gun,.004)
 # Thin wear board over the wheels and a thicker sill ahead and aft.
 box((0,.464,-.86),(2.068,.03,3.428),teak,.01)
 for a,b in [(-2.574,-1.913),(-1.147,.854)]:
  box((0,.39,(a+b)*.5),(2.068,.139,b-a),teak,.019)
 for s in [-1,1]:
  for z in [-1.53,2.464]:
   if z<0:
    # Concentric wheelhouse with a folded metal lip above the duals.
    def arch(t,rad,x):
     a=t*(pi+.259)-.1295
     return P((s*x,-.043+rad*sin(a),z+rad*cos(a)))
    loft([[arch(t,r,x) for x,r in [(.449,.475),(.449,.486),(1.052,.486),(1.052,.475)]] for t in span(37)],soot)
    line([arch(t,.484,1.053) for t in span(37)],.008,red if goods else '365783',6)
   tube((0,-.03,z),(s*.843,-.03,z),.091,black)
  # Plank bed with square wooden stakes, riveted iron collars and cleats.
  for j in range(6):
   h=.538+j*.129
   col=(['973623','9d4329','a4482e','903623','9c432b','873624'] if goods else ['2d4672','324e7a','304569','2e3e63','33497e','344c79'])[j]
   box((s*.998,h,-.884),(.066,.125,3.332),col,.008,mat='wood')
   if s<0:box((0,h,-2.53),(1.94,.125,.074),col,.01,mat='wood')
  if s<0:
   # A cap on the tailboard carries the pale stripe and the hinges.
   box((0,1.275,-2.542),(1.965,.075,.079),teak,.008)
  for j in range(7):
   z=-2.491+.531*j
   box((1.047*s,.856,z),(.079,.849,.096),teak,.009)
   box((1.057*s,.493,z),(.073,.211,.113),soot,.006)
   tube((s*1.051,.432,z),(s*1.112,.432,z),.016,gun)
   ring((s*1.11,.408,z),Y,Z,.032,.007,gun,10,4)
   for k in [0,2,5]:
    tube((1.062*s,.538+k*.129,z),(1.098*s,.538+k*.129,z),.015,gun,n=6)
   if j%2==0:box((s*1.095,.552,z),(.007,.056,.074),cream)
  box((s*1.014,1.229,-.889),(.097,.079,3.37),darkwood if goods else teak,.012)
  box((s*1.044,1.264,-.889),(.068,.018,3.373),soot,.006)
  line([(s*1.039,.471,-2.506),(s*1.039,.471,.73)],.012,cream)
  box((s*.866,.283,-2.569),(.29,.155,.046),gun,.016)
  for z in [.832,1.179]:
   line([(s*.676,.393,z),(s*.836,.277,z),(s*.846,-.103,z),(s*.971,-.103,z)],.029,gun)
  # Offset treads leave space for the shin to rise past the top board.
   tube((s*.843,-.092,z),(s*.843,-.201,z),.017,gun)
   tube((s*.843,-.197,z),(s*1.134,-.156,z),.017,gun)
  box((s*1.,-.112,1.051),(.444,.063,.694),gun,.021)
  box((s*.9565,.112,1.051),(.256,.063,.694),gun,.021)
  # Rounded outer rolled edge and stamped ribbing under the shoe.
  for x,y,w in [(1.,-.112,.444),(.9565,.112,.256)]:
   for k in range(7):
    box((s*x,y+.031, .782+.089*k),(w-.041,.005,.013),'8c8e83',.002,mat='alloy')
   box((s*(x+w*.5-.005),y,1.052),(.016,.018,.639),rim,.004)
  # Hinged filler neck on the outer side of the diesel tank.
  if s>0:
   tube((.927,.143,-.474),(.997,.226,-.474),.052,gun)
   tube((.992,.22,-.474),(1.011,.244,-.474),.067,'45443b',n=18)
   box((1.014,.246,-.474),(.021,.02,.086),metal,.005)
  # Angled mudflap stay, anchor strip and dull bolt heads.
  box((s*.813,.016,-2.124),(.442,.049,.021),gun,.006)
  for x in [.642,.813,.982]:
   tube((s*x,.017,-2.129),(s*x,.017,-2.14),.011,metal,n=6)
 if goods:
  # Hand-sewn grain sacks. Alternating neck direction, irregular compression
  # and staggered rows keep each layer separate. Seams sit on the shell.
  rng=random.Random(4197)
  burlap=['b1a083','cab799','ad9a7f','b6a68a','bdab8b','c3b79e','b8a481','d0bb98']
  shells=[]
  def sack(x,h,z,rx,ry,rz,spin,tilt,orient):
   yrot=rot(spin,'Y')
   zrot=rot(tilt,'Z')
   c=P((x,h,z))
   col=rng.choice(burlap)
   phase=rng.uniform(-pi,pi)
   def at(u,v):
    k=2*u-1
    q=max(.001,1-abs(k)**3.5)**.305
    q*=1-.281*math.exp(-((k*orient-.917)/.079)**2)
    q*=1+.019*sin(6*v+k*9+phase)+.014*cos(9*v-k*21+phase)
    return c+yrot@(zrot@P((k*rx,ry*q*sgnpow(sin(v),.73)+.025*k*k,rz*q*sgnpow(cos(v),.81))))
   rows=[[at(u,tau*j/14) for j in range(14)] for u in span(16)]
   shells.append(rows)
   loft(rows,col,True,mat='fabric')
   # One faded woven selvedge per bag, with a low-pigment companion thread.
   for u,delta,shade in [(.224,.024,.86),(.265,.011,.73)]:
    loft([[at(k,tau*j/14)+(at(k,tau*j/14)-P((x,h,z))).normalized()*.004 for j in range(14)] for k in (u,u+delta)],tint(col,shade),True,False,True,'fabric')
   for edge in [0,pi]:
    line([at(u,edge) for u in span(8)],.0036,tint(col,.80),4)
   for edge in [-.101,.101]:
    q=at(.968 if orient>0 else .032,pi*.5+edge)
    line([q,at(.998 if orient>0 else .002,pi*.5+edge)],.007,tint(col,.772),4)
   tip=at(.999 if orient==1 else .001,0)
   tube(tip,tip+X*.025*orient+Y*.014,.024,tint(col,.89),.046,7,mat='fabric')
  for k in range(4):
   n=6
   for j in range(n):
    for side in [-1,1]:
     x=side*(.487-.003*k)+rng.uniform(-.024,.025)
     z=-2.179+.495*j+.067*(k%2)+rng.uniform(-.034,.034)
     h=1.212+.275*k+rng.uniform(-.044,.038)-.052*(2*j/(n-1)-1)**2
     sack(x,h,z,.512-.009*k,.158+rng.random()*.019,.277,rng.uniform(-.156,.156),-side*rng.uniform(.018,.197),side*(-1)**(k+j))
  # Lower courses continue behind the planks. The vertical headboard
  # holds the bags away from the back of the cab.
  box((0,.795,-.918),(1.923,.64,3.081),'7d643f',.059,mat='fabric')
  box((0,1.237,.655),(1.94,1.534,.062),darkwood,.024,mat='wood')
  # Slice the actual sacks on each lashing plane. A taut rope follows
  # the upper convex hull from one cleat to the other. Include the coaming
  # so it also touches the top of the stake as it turns toward the load.
  def taut(z0,bias):
   def dz(y):return z0+bias*(y-.408)
   xy=[]
   for rows in shells:
    def hit(a,b):
     d1=a.z-dz(a.y); d2=b.z-dz(b.y)
     if (d1<0)==(d2<0):return
     p=mix(a,b,d1/(d1-d2))
     xy.append((p.x+(.013 if p.x>0 else -.013),p.y+.011))
    for i,row in enumerate(rows):
     for j,p in enumerate(row):
      hit(p,row[j-1])
      if i:hit(p,rows[i-1][j])
   for s in (-1,1):xy.extend([(1.111*s,.408),(1.101*s,1.282)])
   hull=[]
   for x,y in sorted(set(xy)):
    while len(hull)>=2:
     a,b=hull[-2],hull[-1]
     if (b[0]-a[0])*(y-a[1])<(b[1]-a[1])*(x-a[0]):break
     hull.pop()
    hull.append((x,y))
   return [P((x,y,dz(y))) for x,y in hull]
  stay={}
  for j,bias in [(0,.189),(1,.019),(2,-.049),(4,.058),(5,-.096),(6,-.19)]:
   pts=taut(-2.491+.531*j,bias)
   if j==0:
    for s in (-1,1):
     p=min(pts,key=lambda p:abs(s*.625-p.x)+abs(p.y-2.162))
     stay[s]=p
     bound(p-X*.034,X,'cbac7c')
   line(pts,.015,'7b5936',7)
   line([p+Z*.011 for p in pts],.005,'bd9a6e',5)
   for a,b in [(pts[0],pts[1]),(pts[-1],pts[-2])]:
    bound(a+Y*.036,(b-a).normalized(),'b69a6e')
  # Staggered diagonal ties and crossed tail stays are knotted into the
  # top ropes and rear latch plates, with no unanchored ends.
  for side in [-1,1]:
   for z,sign in [(-2.491,1),(-1.429,-1),(.164,-1),(.695,-1)]:
    line([(side*1.109,.413,z),(side*1.099,1.274,z+sign*.532),
          (side*1.055,1.21,z+sign*.532)],.0095,'af8a60')
   line([(side*.934,.51,-2.648),(side*.714,1.306,-2.613),
         (side*.334,1.604,-2.526),(side*-.487,2.065,-2.486),
         stay[-side]],.013,'977150')
 else:
  # Laced, uneven canvas folded over the top of the rice load.
  def cover(u,v):
   a=2*u-1;k=2*v-1
   z=-.863+k*1.604
   turn=abs(a)**10;end=abs(k)**10
   fold=.028*sin(21*u+3*sin(9*v))+.019*cos(43*v-2*a)+.016*sin(39*u+19*v)
   draw=.041*cos(5*tau*v)+.006*sin(90*v)
   height=2.059-.137*a*a-.438*turn-.462*end+.163*turn*end+fold+(draw-.044)*(.34+turn)
   return P((a*(1.013+draw*turn),height,z))
  patch(cover,'665444',56,64,'fabric')
  for k in [0,1]:
   side=2*k-1
   patch(lambda u,v:mix(cover(k,u),P((side*.968,1.062+.033*sin(u*30),-2.471+3.22*u)),v),'62553e',48,5,'fabric')
   patch(lambda u,v:mix(cover(u,k),P(((u*2-1)*.958,1.043,cover(u,k).z)),v),'665444',42,5,'fabric')
   for j in range(6):
    z=-2.491+j*.531
    a=P((side*1.112,.411,z))
    mid=P((side*1.095,1.275,z+.265))
    line([a,mid,a+Z*.531],.011,'c7a772')
    line([mid,mid-X*(side*.045),mid-X*(side*.062)-Y*.037],.009,'856545')
    tube(mid-X*side*.064,mid,.014,gun,n=8)
    bound(a+Y*.037,Y,'ae8f64')
  for i in range(7):
   v=i/6
   left,right=cover(.006,v),cover(.994,v)
   line([(-1.109,.422,-2.49+i*.531),(-1.103,1.267,-2.49+i*.531),(min(-1.049,left.x-.021),max(1.277,left.y+.028),left.z)]+[cover(.006+.988*t,v)+Y*.01 for t in span(34)]+[(max(1.049,right.x+.021),max(1.277,right.y+.028),right.z),(1.103,1.267,-2.49+i*.531),(1.109,.422,-2.49+i*.531)],.013,'b8a078')
 
  # Ropes cross the tail rather than ending in midair at the rear fold.
  for side in [-1,1]:
   line([(side*.953,1.217,-2.661),(side*.652,1.486,-2.539)]+[cover(.5+side*(.307-.807*t),.20*t)+Y*.023 for t in span(29)]+[(side*-1.096,1.271,-1.96),(side*-1.106,.419,-1.96)],.012,'c7a772')
 box((0,1.148,.72),(1.948,1.599,.112),cab,.046)
 box((0,.406,1.439),(1.883,.11,1.41),orange,.044)
 stack([(0,.456,2.038,.888,.248,.161),(0,.496,2.035,.965,.277,.164),(0,1.138,2.034,.968,.292,.131),(0,1.174,2.034,.952,.301,.168)],orange,9)
 # Section curves over the near-upright radiator, returning into the scuttle.
 # The bonnet is a folded skin with a centre seam and four punched vents.
 def bonnet(z,a):
  w,base,h=section([(2.23,.586,.758,1.182),(2.428,.568,.766,1.177),(2.931,.509,.752,1.146),(3.237,.472,.733,1.117),(3.277,.451,.72,1.097)],z)
  h+=.088 if goods else .112
  base+=.036
  # A tighter radius at the shoulders on the rice carrier folds into
  # the nearly square shell. KRS has a more pronounced peaked centre.
  return P((w*sgnpow(sin(a),.613 if goods else .653),base+(h-base)*sgnpow(cos(a),.363 if goods else .485)+(.004 if goods else .026)*math.exp(-abs(a)*4.7),z))
 loft([[bonnet(z,pi*(u-.5)) for u in span(48)] for z in [2.23+1.047*t for t in span(25)]],orange,True,False,False)
 for s in [-1,1]:
  def bonnetline(t):return bonnet(2.23+1.047*t,s*pi*.5)
  line([bonnetline(t) for t in span(27)],.008,bronze)
  patch(lambda u,v:mix(bonnetline(u),P((s*(.443+.079*(1-u)),.173,2.23+1.047*u)),v),orange,24,6)
  for i in range(4):
   vals=[]
   for j in range(10):
    z=2.371+.707*j/9
    vals.append(bonnet(z,s*(1.521-.077*i))+X*s*.005)
   line(vals,.014,bronze,6)
   line([p+Y*.008+X*s*.006 for p in vals],.014,tint(orange,1.098),8)
  for z in [2.387,3.117]:
   p=bonnet(z,s*pi*.5)
   q=p+X*s*.018
   tube(q-Y*.126,q+Y*.029,.008,gun,n=9)
   box(q-Y*.098,(.022,.033,.056),bronze,.009)
   box(q+Y*.029,(.019,.019,.057),metal,.008)
   tube(q+Y*.011-Z*.011,q+Y*.031-Z*.017,.011,metal)
  # Access panel in the body behind each wing.
  panel(s*.739,.842,2.333,.217,.277,.027,tint(orange,.967),.031)
  welt(s*.739,.842,2.335,.207,.265,.027,.005,tint(orange,1.08))
 line([bonnet(2.228+1.046*t,0.)+Y*.005 for t in span(24)],.009,tint(orange,1.096))
 # Rolled arch around a separate, slightly convex fine radiator mesh.
 def grille(u,v):
  arch=(.006 if goods else .025)*(1-u*u)
  w=(.379+.012*v-.009*abs(2*v-1)**2) if goods else (.379+.015*v-.017*abs(2*v-1)**2)
  return P((u*w,.147+((.872 if goods else .89)+arch)*v,3.357-.018*u*u-.013*v**3))
 def surround(x0,y0,d,w,h,corner):
  return [grille((u-.5)*w+x0,y0+v*h)+Z*d for u,v in boundary(corner)]
 wells=[surround(0,y,z,w,h,corner) for y,z,w,h,corner in [
  (-.05,-.195,2.397,1.238,(.158,.144)),(-.049,-.096,2.405,1.23,(.158,.142)),
  (-.047,-.056,2.362,1.216,(.145,.136)),(-.047,-.027,2.331,1.194,(.145,.136)),
  (-.044,-.007,2.291,1.168,(.143,.129)),(-.039,.003,2.241,1.145,(.141,.124)),
  (-.028,.014,2.067,1.05,(.139,.116)),(-.012,.012,2.023,1.032,(.139,.116)),
  (-.006,.005,1.99,1.012,(.139,.115)),(-.004,-.019,1.965,1.004,(.139,.115))]]
 loft(wells,orange,True,False,True)
 outline(wells[1],.007,bronze)
 # Continuous raised shell bead at the top and along the vertical return.
 outline(wells[3],.0045,tint(orange,1.087))
 outline(wells[-3],.006,tint(orange,1.22))
 # Black core, followed by two offset runs of woven wire. Flush ends
 # are clipped to the quarter-ellipse in each of the four corners.
 face=[surround(0,.5-.499*a,-.02,a*1.976,.998*a,(.139,.115)) for a in [1,.84,.67,.48,.28,.13,.001]]
 loft(face,'402425' if not goods else '936421',True,False,True,'matte')
 def edge(t):
  return 1.-sqrt(max(0,1-max(0,t)**2))
 wire='aa8973' if not goods else 'e1ab38'
 for j in range(-37,38):
  u=j*.02605
  lim=.118*edge((abs(u)-.709)/.277)+.002
  line([grille(u,lim+(1-2*lim)*v)-Z*.006 for v in span(8)],.00235,wire,4)
 for j in range(87):
  v=.007+j*.01144
  lim=.983-.286*edge((abs(2*v-1)-.768)/.228)
  line([grille(lim*(2*u-1),v)-Z*.004 for u in span(8)],.00195,'a2826e' if not goods else 'e4b737',4)
 # Punched black cast lettering and a round truck-era T on the mesh.
 # A crossbar and split stem replace the previous three-point star.
 if not goods:
  for x in [-.159,.159]:
   tube((x,.907,3.328),(x,.907,3.375),.013,soot)
 def letter(x,c):
  pts=([(0,1),(1,1),(.856,.73),(.652,.73),(.652,0),(.35,0),(.35,.73),(.077,.73)] if c=='T' else [(.0,0),(.299,1),(.701,1),(1,0),(.703,0),(.647,.21),(.353,.21),(.294,0)])
  def plateface(ps):
   # Each convex slab carries its own depth and dark bevel.
   loft([[(x+(u-.5)*.103,.846+v*.113,z) for u,v in ps] for z in [3.354,3.378]],'1c1514',False)
  if c=='T':
   plateface([pts[i] for i in [0,1,2,7]])
   plateface([pts[i] for i in [3,4,5,6]])
  else:
   plateface([(0,0),(.30,1),(.557,1),(.302,0)])
   plateface([(1,0),(.702,1),(.446,1),(.701,0)])
   plateface([(.208,.173),(.793,.173),(.79,.397),(.211,.397)])
 if not goods:
  for i,c in enumerate('TATA'):letter((i-1.5)*.112,c)
 else:
  for s in [-1,1]:
   tube((s*.218,.58,3.329),(s*.218,.58,3.388),.048,bronze,n=23)
   tube((s*.218,.58,3.385),(s*.218,.58,3.404),.033,'861814',.029,19,'lens')
 sy=.627 if not goods else .61
 for a in [.16*pi,.84*pi,1.5*pi]:
  x=.13*cos(a);y=sy+.13*sin(a)
  tube((x,y,3.328),(x,y,3.386),.007,gun)
 if goods:
  panel(0,sy,3.368,.272,.271,.133,'1a3f50',.024)
  tube((0,sy+.119,3.336),(0,sy+.119,3.37),.045,'8e2b1c',n=14)
 ring((0,sy,3.387),X,Y,.139,.013,metal,48,8)
 tube((-.105,sy+.079,3.385),(.105,sy+.079,3.385),.009,metal,n=10)
 for s in [-1,1]:
  line([(s*.122,sy+.045,3.387),(s*.049,sy+.041,3.387),(s*.018,sy+.036,3.387),(s*.018,sy-.13,3.387)],.011,metal,11)
  tube((s*.119,sy+.04,3.387),(s*.026,sy+.028,3.387),.005,metal)
 # Heavy pressed bumper with body-colour returned ends and wide reflectors.
 # The two edges of the pressed channel turn around together. This
 # avoids a cut-off square end cap beyond the fender.
 def bumper(u):
  a=math.copysign(max(0.,abs(u)-.847)/.153,u)*1.492
  x=u*1.103 if abs(u)<.847 else math.copysign(.934+.111*abs(sin(a)),u)
  return [(x+sin(a)*dz,.132+dy,3.362+cos(a)*dz-.021*u*u-.111*(1-cos(a))) for dy,dz in [(-.09,-.087),(-.092,.04),(-.082,.069),(-.054,.084),(.044,.087),(.078,.066),(.098,.029),(.103,-.09)]]
 loft([bumper(2*u-1) for u in span(82)],orange)
 for s in [-1,1]:
  box((s*.745,.139,3.442),(.209,.049,.011),'dfd9ca',.005,rot(s*.031,'Y'),mat='lens')
  for i in [-1,1]:
   tube((s*.745+.095*i,.14,3.44),(s*.745+.095*i,.14,3.451),.005,metal,n=6)
  for x in [.409,.558,.875]:
   z=3.449-.021*(x/1.103)**2
   tube((s*x,.13,z-.025),(s*x,.13,z+.007),.012,metal,n=6)
 if not goods:
  # Two lines on the distinctive arched KLD 7143 plate.
  panel(0,.163,3.463,.527,.194,.025,orange,.033)
  panel(0,.233,3.464,.371,.155,.046,orange,.034)
  border=[(.251,.076),(.255,.237),(.182,.244),(.145,.298),(-.145,.298),(-.182,.244),(-.255,.237),(-.251,.076)]
  outline([(x,y,3.468) for x,y in border],.004,bronze)
  for key,h in [('reg1',.235),('reg2',.132)]:marking(key,(0,h,3.471),.233 if key=='reg1' else .262,.078,'21191a')
  for x in [-.216,.216]:tube((x,.172,3.457),(x,.172,3.476),.012,brass,n=6)
 else:
  panel(0,.221,3.468,.347,.274,.023,'573122',.092)
  welt(0,.221,3.473,.322,.252,.015,.006,gold)
  script('KLE',0,.276,3.481,.071,gold,.816)
  script('2604',0,.163,3.481,.078,gold,.621)
  panel(0,.057,3.473,.36,.094,.012,'ebe5bc')
  # Painted STOP on the bottom plaque. Use the same stencil as the tail.
  marking('stop',(0,.06,3.478),.227,.062,'941d18')
 # Enamel bullet pods with a yellow retaining ring, relief flutes in
 # the reflector glass, a dark centre and a small white bulb.
 def plamp(x,y,z):
  p=P((x,y,z)); r=.111
  tube(p-Z*.079,p+Z*.016,.123,orange,.119,n=36)
  ring(p+Z*.016,X,Y,.111,.009,tint(orange,.767),44,7)
  tube(p+Z*.014,p+Z*.027,.111,rub,.109,n=32)
  ring(p+Z*.029,X,Y,.103,.005,metal,44,6)
  for i in range(32):
   a,b=[tau*t/32 for t in (i,i+1)]
   def f(t,r,d):return p+X*(cos(t)*r)+Y*(sin(t)*r)+Z*d
   col=['53514f','88827b','b7ac9c','6e6d67'][i%4]
   if sin(a)>.09:col=tint(col,.75)
   quad(f(a,.018,.032),f(b,.018,.032),f(b,.099,.027),f(a,.099,.027),col,'lens')
  blob(p+Z*.034,(.017,.017,.011),'c8c1b5',14,7,'lens')
  for i in range(-7,8):
   x0=i*.0129;h=sqrt(.096**2-x0*x0)
   line([p+X*x0+Y*(h*t)+Z*(.033+.008*(1-t*t)) for t in [-1.,-.33,.33,1.]],.0015,'b3b6b1',5)
  for i in (-1,1):
   line([p+X*(.083*i)+Y*.028+Z*.045,p+X*(.062*i)+Y*.06+Z*.043],.005,'e0d8c9',6)
  ring(p+Z*.038,X,Y,.097,.0025,'b1aaa0',36,5)
 for s in [-1,1]:
  x=s*.948
  # Each flared mudguard rolls down from the radiator and over the arch,
  # returning behind the tyre, with a narrow steel lip at the outside edge.
  def wing(u,a):
   # station Z, crown, outside return, half-width
   z,top,edgeY,w=section([(0,1.845,.147,-.204,1.011),(.11,1.899,.353,.068,1.048),(.23,2.092,.538,.364,1.071),(.435,2.434,.671,.48,1.077),(.606,2.746,.659,.421,1.075),(.741,2.972,.6,.173,1.065),(.856,3.146,.502,.184,1.046),(.948,3.264,.413,.185,1.023),(1.,3.292,.172,.143,.985)],u)
   return P((s*(.396+(w-.396)*sin(a*pi/2)),mix(edgeY,top,max(0,cos(a*pi/2))**.49),z))
  patch(lambda u,v:wing(v,u),orange,20,41)
  line([wing(t,1.) for t in span(43)],.013,tint(orange,.84),8)
  patch(lambda u,v:wing(u,1.)-s*X*.048*v-Y*.009*v,orange,42,3)
  for u in [.272,.515,.728]:
   tube(wing(u,.067)-Y*.055,wing(u,.837)-Y*.033,.022,bronze)
  # Light is carried on a narrow stem above the wing, not embedded
  # in the sheetmetal. The panel seam curls down under the mount.
  lx=s*(.827 if goods else .859)
  ly=.651 if goods else .698
  lz=3.125 if goods else 3.107
  p=P((lx,ly,lz))
  blob(p-Z*.083,(.121,.119,.091),orange,24,14)
  plamp(lx,ly,lz)
  tube((lx,.365,lz-.013),(lx,ly-.083,lz-.013),.021,gun)
  for h,c in [(ly-.169,bronze),(ly-.144,gun),(ly-.132,metal)]:tube((lx,h-.008,lz-.013),(lx,h+.009,lz-.013),.039,c)
  line([wing(.12+.861*t,.508)+Y*.004 for t in span(31)],.0045,tint(orange,.812))
  # Raised marker mast and small amber running light on the apron.
  p=wing(.527,.704)
  tube(p-Y*.016,p+Y*.025,.031,bronze,n=10)
  blob(p+Y*.026,(.035,.022,.051),'da5f14',14,8,'lens')
  if goods:
   p=wing(.85,.771)
   tube(p-Y*.048,p+Y*.014,.029,bronze)
   tube(p,p+Y*.392,.009,metal,.005,n=8)
   blob(p+Y*.388,(.019,.019,.019),metal,9,6)
  tube((x,.51,1.817),(x,1.914,1.817),.041,cab)
  tube((x*.993,1.091,2.253),(x*.937,1.927,2.161),.046,orange)
  tube((x*.995,1.098,2.273),(x*.938,1.895,2.166),.024,orange)
  quad((x,1.126,2.277),(x*.937,1.953,2.151),(x,1.914,1.817),(x,1.135,1.817),pane)
  part('FrontL' if s>0 else 'FrontR',(x,.77,1.817))
  box((x,.787,1.296),(.091,.692,1.021),cab,.035)
  box((x*.933,.794,1.296),(.054,.591,.931),leather,.021)
  pull_bar(s*.799,1.003,1.418,s*.86,gun,.15,.016)
  frame(lambda u,v:(x,1.102+.745*v,.822+.974*u),cab,(.06,.071),(.039,.041),False,.012)
  # A hand-painted panel follows the door and leaves room for the roundel.
  if goods:
   marking('legacy',(s*1.003,.735,1.32),.411,.113,'f6d994',2*s)
  else:
   marking('krs',(s*1.003,.732,1.251),.574,.098,'7e1720',2*s)
   for ht in [.631,.828]:
    line([(s*1.003,ht,.938),(s*1.003,ht,1.739)],.0045,red)
  for y in [.523,.592]:
   box((s*1.001,y,1.296),(.016,.018,1.001),cream)
  for y in [.62,.927]:box((s*1.006,y,1.761),(.054,.069,.102),metal,.008)
  box((s*1.001,.925,1.296),(.019,.081,1.022),cream)
  # Matching outer handle with exposed lock barrel.
  pull_bar(s*1.043,1.028,.981,s*.999,metal,.11,.014)
  tube((s*.993,.986,.936),(s*1.012,.986,.936),.011,black,n=12)
  tube((x,1.093,.833),(x,1.823,.833),.046,cab)
  tube((x,1.828,.829),(x,1.828,1.796),.026,cab)
  if goods:
   for z in [1.638,1.01]:tulip(1.004*s,.731,z,.07,2*s)
   for h in [.653,.846]:
    line([(1.008*s,h,.965),(1.008*s,h,1.623)],.006,gold)
   # Slender inner cove painted on the upper door. Rounded top
   # corners echo the arch above the passenger entrance.
   for k in [1,-1]:
    z=1.309+k*.47
    def turn(t):return (s*.986,1.66+.157*sin(t),z-k*.146*(1-cos(t)))
    n=[(s*.986,1.113,z)]+[turn(pi*.5*u) for u in span(9)]+[(s*.986,1.817,1.309)]
    line(n,.012,cream)
    line([P(p)-Y*.012+X*(s*.004) for p in n],.005,leaf)
    for y in [1.287,1.447,1.607]:tulip(.995*s,y,z,.034,2*s)
  else:
   tube((1.007*s,.73,1.644),(1.011*s,.73,1.644),.079,red,n=26)
   marking('round',(1.015*s,.73,1.644),.123,.063,cream,2*s)
  tube((x,1.104,.829),(x,1.104,1.817),.026,metal)
  part()
  for u,v,w in [(1.677,1.693,2.188),(1.327,1.503,2.233)]:
   xx=(.949-(u-1.091)*.068)
   tube((s*(xx-.015),u,w),(s*(xx+.055),u,w),.027,gun)
   tube((s*(xx+.048),u,w),(s*1.213,v,2.22),.012,metal)
  tube((s*1.213,1.693,2.22),(s*1.213,1.503,2.22),.014,metal)
  box((s*1.215,1.592,2.213),(.101,.266,.051),black,.022,rot(s*-.173))
  box((s*1.215,1.592,2.186),(.092,.244,.012),metal,.004,rot(s*-.173))
  # A single top-pivot wiper on the driver side and a lower
  # passenger blade on the goods vehicle.
  if s<0:
   line([(-.733,1.832,2.237),(-.619,1.546,2.299),(-.539,1.386,2.343)],.009,gun)
   line([(-.67,1.702,2.283),(-.447,1.243,2.369)],.009,rub)
   tube((-.733,1.832,2.168),(-.733,1.832,2.253),.018,gun,n=10)
  elif goods:
   # Narrow permit card tucked into the lower passenger window.
   box((.675,1.399,2.254),(.207,.12,.009),'d8e1dc',.004,rot(-.137))
   for n in range(3):
    box((.67,1.428-.025*n,2.259+.0035*n),(.131-.01*n,.008,.003),blue)
 for s in [-1,1]:
  # A raised scuttle closes the gap under the glass and follows the
  # split front's inverted V. The rice carrier has a shorter aperture.
  def glassfront(u,v):
   return P((s*(.944-.047*v)*u,1.137+.794*v-.027*u*u,2.34-v*.145-.033*u*u))
  frame(glassfront,orange,(.098,.128),(.049,.216 if goods else .185),True,.013,False)
  # Chrome weatherstrip held in the rubber gasket on the KRS cab.
  if not goods:
   outline([glassfront(.049+.902*u,.185+.63*v)+Z*.011 for u,v in boundary((.098,.128))],.0033,metal)
  # Header and cowl edges meet the triangular quarter pane.
  line([glassfront(1,t) for t in span(6)],.044,orange,12)
  patch(lambda u,v:mix(glassfront(1,v),P((s*(.947-.047*v),1.12+.808*v,2.184-.101*v)),u),orange,3,7)
  tube((.014*s,1.135,2.352),(.014*s,1.926,2.209),.017,orange)
  if goods:
   y=1.028
   line([(s*.56,y,2.331),(s*.839,y,2.329),(s*.905,y,2.311),(s*.959,y,2.258),(s*.972,y,2.19),(s*.971,y,1.851)],.008,cream)
  # Lower post turns into the cowl without a hard circular cutoff.
  tube((s*.944,1.143,2.285),(s*.92,1.015,2.218),.044,orange,.023,n=14)

 # Sheet-steel cab roof around a shallow double crown with pressed ribs.
 stack([(0,1.862,1.491,1.016,.876,.198),(0,1.917,1.47,1.021,.869,.195),(0,1.988,1.47,.972,.811,.198),(0,2.042,1.468,.877,.728,.213),(0,2.069,1.468,.756,.657,.211),(0,2.085,1.468,.638,.571,.224),(0,2.09,1.468,.591,.535,.173)],orange,9)
 outline(rr(0,1.877,1.49,1.023,.877,.203,8),.014,cab)
 for x in [-.49,-.247,0,.247,.49]:
  line([(x,2.078,.821),(x,2.09,.964),(x,2.09,1.959),(x,2.078,2.095)],.011,tint(orange,1.058))
 # Hand-lettered valance. The text follows the rising middle crown,
 # painted on a curved board rather than printed on the windshield.
 def sign(key,x,y,z,w,h,col,arch):
  spans=markings[key]
  x0=min(a for a,b,v in spans);dx=max(b for a,b,v in spans)-x0
  y0=min(v for a,b,v in spans);dy=max(v for a,b,v in spans)-y0+1
  for a,b,v in spans:
   u=x+((a-x0)/dx-.5)*w;t=x+((b-x0)/dx-.5)*w
   # Prevent the horizontal strokes from cutting across the arc.
   n=1+int((t-u)/.083)
   for j in range(n):
    x1=mix(u,t,j/n);x2=mix(u,t,(j+1)/n)
    p=P((x1,y+(.5-(v-y0+1)/dy)*h+arch(x1),z))
    q=P((x2,p.y+arch(x2)-arch(x1),z))
    d=Y*(h/dy*1.009)
    quad(p,q,q+d,p+d,col)
 def board(w,lo,hi,z,d,c):
  loft([[(x,lo(x),z-d),(x,lo(x),z),(x,hi(x),z),(x,hi(x),z-d)] for x in [w*(2*t-1) for t in span(62)]],c)
 if not goods:
  # Curved red headboard. The galloping horse is a small, hand-built
  # silhouette interpreted from the roundel in the supplied photograph.
  def arch(x):return .065*(1-(x/.876)**2)
  board(.893,lambda x:1.973,lambda x:2.283+arch(x)-.057*(x/.893)**24,2.301,.113,red)
  line([(x,2.287+arch(x)-.057*(x/.893)**24,2.292) for x in [.893*(2*t-1) for t in span(58)]],.012,raisin)
  sign('krs',.151,2.112,2.305,1.248,.192,raisin,arch)
  sign('krs',.146,2.119,2.308,1.248,.192,'ffe0c5',arch)
  sign('krs',.151,2.119,2.309,1.248,.192,'ffe0c5',arch)
  line([(x,1.994+.025*(1-(x/.887)**2),2.305) for x in [.877*(2*t-1) for t in span(28)]],.005,'d17c4b')
  for s in [-1,1]:
   for h in (2.222,2.028):
    tube((s*.862,h,2.3),(s*.862,h,2.312),.009,'c07847',n=6)
  p=P((-.678,2.155,2.312))
  tube(p-Z*.016,p,.146,'ad362b',n=48)
  ring(p+Z*.007,X,Y,.144,.005,gold,48,6)
  marking('round',(-.678,2.091,2.315),.181,.053,cream)
  def horse(x,y):return p+X*(x*.112)+Y*(y*.086+.023)+Z*.006
  blob(horse(0,.186),(.062,.022,.005),cream,12,6)
  for path,r in [([(.284,.25),(.556,.62),(.792,.47)],.014),([(.51,.63),(.514,.83)],.005),([(.568,.234),(.826,.148),(.958,.354)],.007),([(.31,.163),(.518,-.112),(.824,.007)],.008),([(-.31,.216),(-.643,-.095),(-.874,-.075)],.009),([(-.228,.216),(-.34,-.146),(-.546,-.231)],.009),([(-.475,.219),(-.711,.473),(-.97,.399)],.008)]:
   line([horse(x,y) for x,y in path],r,cream)
  for side in [-1,1]:
   tube((side*.868,2.179,2.217),(side*.902,1.948,2.163),.021,metal)
   tube((side*.712,2.229,2.226),(side*.712,2.024,1.59),.011,gun)
 else:
  def arch(x):return .168*(1.-(x/1.123)**2)
  board(1.11,lambda x:1.938,lambda x:2.125+arch(x),2.544,.594,'992617')
  box((0,2.37,1.512),(2.085,.043,1.752),red,.021,mat='wood')
  box((0,2.354,1.498),(1.903,.008,1.693),darkwood,.003)
  box((0,2.157,.688),(2.083,.475,.065),red,.018,mat='wood')
  for j in range(5):
   x=(j-2)*.372
   box((x,2.396,1.494),(.027,.022,1.617),darkwood,.009)
  board(1.117,lambda x:2.083+arch(x),lambda x:2.454+arch(x),2.555,.133,'4d2014')
  board(1.089,lambda x:2.101+arch(x),lambda x:2.431+arch(x),2.562,.027,'711a16')
  board(1.119,lambda x:1.841+arch(x)+.021*sin(x*13*pi),lambda x:2.078+arch(x),2.591,.055,'c66d52')
  for side in [-1,1]:
   # Fillets close the space between the domed crown and the side boards.
   box((side*1.078,2.115,2.452),(.076,.388,.205),red,.013)
   for dz in [2.372,2.507]:
    for y in [2.024,2.263]:tube((side*1.112,y,dz),(side*1.131,y,dz),.013,brass,n=6)
  for j in range(2):
   line([(x,1.874+arch(x)+.019*sin(x*13*pi)+.018*j,2.596) for x in [1.114*(2*t-1) for t in span(142)]],.007,[cream,'479783'][j],6)
  for h,col,d in [(2.443,gold,.009),(2.115,'b56627',.007),(2.066,leaf,.013),(2.048,gold,.009),(2.016,cream,.009)]:
   line([(x,h+arch(x),2.596 if h<2.11 else 2.568) for x in [1.114*(2*t-1) for t in span(66)]],d,col)
  sign('goods',.014,2.249,2.566,2.01,.271,'281712',arch)
  sign('goods',0,2.263,2.569,2.01,.267,gold,arch)
  for j in range(13):
   x=-1.011+j*.168
   for k,c in enumerate([leaf,blue,cream]):
    line([(x+.087*u,1.953+arch(x+.087*u)+.046*u*u-.019*k,2.598) for u in [2*t-1 for t in span(8)]],.012,c,6)
   tulip(x,1.981+arch(x),2.608,.039)
  for s in [-1,1]:
   # Painted freight carrier extension and narrow timber guard above
   # the door. Below the roofline every fitting follows the door pivot.
   box((s*1.024,2.153,1.499),(.138,.537,1.69),red,.044,mat='wood')
   for z in [.702,1.593,2.342]:
    box((s*1.08,2.135,z),(.065,.583,.062),soot,.011)
   for y in [1.919,2.394]:
    line([(s*1.09,y,.688),(s*1.09,y,2.302)],.014,gold)
   for z in [.88,1.156,1.434,1.821,2.111]:
    tulip(s*1.097,2.159,z,.09,2*s)
   for k in [-1,1]:
    for z0,z1 in [(.747,1.53),(1.647,2.289)]:
     line([(s*1.101,2.154+k*(.139+.029*cos(4*pi*t)),mix(z0,z1,t)) for t in span(28)],.009,'3d9988',6)
     for t in [.12,.37,.63,.886]:
      z=mix(z0,z1,t)
      c=P((s*1.104,2.154+k*.14,z))
      a=c+Z*.062+Y*(k*.061)
      b=c+Z*.026+Y*(k*.051)
      d=c+Z*.047+Y*(k*.017)
      quad(c,b,a,d,cream)
   box((s*.991,1.92,2.061),(.139,.305,.481),red,.045)
   box((s*1.024,2.181,2.382),(.156,.462,.184),red,.028)
   tube((s*1.056,2.393,2.348),(s*1.056,2.397,2.471),.016,gold)
   line([(s*.993,1.138,1.841),(s*.993,1.593,1.841),(s*1.005,1.863,1.946),(s*1.038,1.919,2.302)],.052,red,10)
   # Flowers sit directly over the pressed return.
   box((s*1.018,1.521,1.878),(.061,.649,.128),red,.021)
   for y in [1.302,1.45,1.598,1.746]:tulip(s*1.052,y,1.871,.045,2*s)
   line([(s*1.035,1.158,.74),(s*1.038,1.632,.756),(s*1.056,1.961,.688)],.03,red,8)
 # The cab entrance needs an inboard seat return for the climbing knee.
 cushion(-.056,.805,1.174,1.6,dark)
 box((-.064,.497,1.129),(1.528,.241,.467),gun,.035)
 box((0,.944,1.947),(1.704,.358,.224),orange,.042)
 for s in [-1,1]:
  for h in [1.523,1.845]:
   tube((s*.92,h,.73),(s*.925,h,.855),.017,cab)
  # Folding grab rail fastened into the roof.
  line([(s*.887,1.886,1.112),(s*.893,1.796,1.112),(s*.893,1.772,1.135),(s*.897,1.772,1.673),(s*.897,1.795,1.698),(s*.887,1.886,1.698)],.011,metal,9)
  box((s*.667,.048,1.483),(.224,.113,.595),gun,.026)
  box((s*.741,.241,3.071),(.47,.142,.247),orange,.06)
 dashboard(-.493,1.142,1.654,1.732)
 occupant('Driver',-.493,.805,1.174,'9bccce',3,True,.987)
 tyres(.874,[2.464,-1.53],.447,.133)
 for s in [-1,1]:wheel('WheelInner'+str(s),(s*.592,-.043,-1.53),.447,.125)
 # Heavy rims, grease-hub screw caps and valve stems turn with each
 # wheel. Inside rear rims keep the existing dual-wheel clearance.
 for i,z in enumerate((2.464,-1.53)):
  for s in (-1,1):
   label='Wheel%d%s'%(i,'R' if s<0 else 'L')
   p=P((s*.874,-.043,z))
   part(label,p)
   a=p+X*(s*.133)
   # Concentric return and smaller recessed cap fasteners.
   ring(a-X*s*.023,Y,Z,.143,.005,'812c20' if goods else '352e28',36,6)
   tube(a+X*s*.048,a+X*s*.060,.048,rim,.041,24)
   for j in range(6):
    c=a+(Y*cos(j*tau/6)+Z*sin(j*tau/6))*.046
    tube(c+X*s*.049,c+X*s*.061,.0065,gun,n=6)
   c=a+Y*.22
   tube(c-X*s*.029,c+X*s*.002+Z*.013,.006,'241d18',n=7)
   tube(c+Z*.013,c+X*s*.009+Z*.016,.0065,brass,n=7)
   for j in range(40):
    t=j*tau/40
    # Small stepped grooves break the tyre's otherwise uniform edge.
    for k in [-1,1]:
     v=t+k*.011
     centre=p+X*k*.069+(Y*sin(v)+Z*cos(v))*.442
     box(centre,(.049,.014,.007),'2a2624',rot=rot(-v),mat='tyre')
 part()
 # Painted heavy-vehicle wheels with dark recesses.
 for (label,kind),(verts,faces,cols,smooth) in data.items():
  if label.startswith('Wheel') and kind in ['alloy','paint']:
   cols[:]=[rim if c=='595954' else ('72311d' if c=='3a3730' and goods else c) for c in cols]
 finish('goods' if goods else 'lorry')
