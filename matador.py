# Indian Tempo minibus. Dimensions in local metres. Side entry is a separate
# pivot, with a wide step for boarding between the two wheel tubs.
def matador():
 part()
 mustard='ecaa19';top='f1b428';edge='b47a19';seal='232523';steel='757675';bronze='49392b';seat='583f32'
 # The wraparound windscreen starts on the high rounded scuttle and
 # sweeps back into the same header as the two quarter lights.
 def face(u,v):
  k=2*u-1
  return (k*(.844-.05*v),.795+.677*v+.028*v*(1-k*k),2.178-.153*v-.069*k**4)
 # Curved stamped side skin and clipped wheel returns.
 box((0,-.045,0),(1.172,.136,4.254),gun,.026)
 for k in [-1,1]:
  z=1.289*k
  box((0,-.156,z),(1.539,.069,.157),seal,.026)
  for s in [-1,1]:
   # Rolled edge of the wheel opening with a shallow flare. Match the
   # skirt plane exactly and enclose the wheel on the inside.
   def lip(t,r,x):return (s*x,-.148+r*sin(pi*t),z+r*cos(pi*t))
   loft([[lip(t,r,x) for r,x in [(.39,.664),(.39,.903),(.395,.908),(.407,.905),(.414,.894)]] for t in span(35)],mustard,True,False,False)
   outer=[lip(t,.414,.894) for t in span(35)]
   for a,b in zip(outer,outer[1:]):
    sill=.274 if k>0 else .686
    quad(a,b,(s*.894,sill,b[2]),(s*.894,sill,a[2]),mustard)
   for t in span(27):
    if t==0:continue
    a,b=lip(t-1/27,.393,.65),lip(t,.393,.65)
    quad(a,b,(s*.65,-.153,b[2]),(s*.65,-.153,a[2]),rub)
   for a in [1,-1]:
    box((s*.881,-.174,z+a*.404),(.037,.052,.024),mustard,.009)
   box((s*.746,-.248,z-.426),(.227,.214,.024),rub,.011)
   box((s*.707,.234,z),(.304,.075,.518),bronze,.033)
   spring(s*.503,-.196,z,.862)
   tube((s*.536,-.173,z-.13),(s*.418,.161,z+.135),.024,seal)
 for s in [-1,1]:
  for a,b in [(-2.045,-1.703),(-.875,-.169),(.793,.875),(1.703,1.927)]+([(-.169,.793)] if s<0 else []):
   box((s*.868,(.037 if a>0 else .243),(a+b)/2),(.052,(.474 if a>0 else .886),b-a),mustard,.004)
   box((s*.862,-.19,(a+b)/2),(.081,.043,b-a),edge,.013)
   box((s*.664,-.016,(a+b)/2),(.459,.078,b-a),bronze,.014)
  # Pressed steel header above the window openings and belt below.
  for a,b in [(-2.03,-.174),(1.783,1.914)]+([(-.174,.801)] if s<0 else []):
   for y,z0 in [(.707,.894),(1.406,.834)]:
    tube((s*z0,y,a),(s*z0,y,b),.0052,'ebb53e',n=6)
  # Raised pressed belt and the front door's return over the front arch.
  for z in [-1.289,1.289]:
   for end in [-1,1]:
    box((s*.878,-.166,z+end*.401),(.042,.076,.031),mustard,.007)
  for za,zb in [(-2.029,-.183),(1.784,1.915)]:
   for dy,c in [(.292,'da9818'),(.305,'efb633')]:
    tube((s*.896,dy,za),(s*.896,dy,zb),.004,c,n=6)
  # Opening lights with exposed rubber, middle sliding pane and catches.
  for a,b in [(-2.04,-1.114),(-1.114,-.164)]+([(-.164,.798)] if s<0 else []):
   frame(lambda u,v:(s*(.893-.072*v*v),.626+.849*v,mix(a,b,u)),mustard,(.097,.132),(.068,.159),True,.017)
   m=(a+b)/2
   line([(s*(.889-.072*(.159+.68*v)**2),.760+.572*v,m) for v in span(7)],.013,seal)
   line([(s*(.902-.072*(.159+.68*v)**2),.760+.572*v,m+.021) for v in span(7)],.005,steel)
   box((s*.89,.823,m-.04),(.025,.039,.096),gun,.008)
  for a,b in [(-2.033,-.176),(1.783,1.914)]+([(-.175,.8)] if s<0 else []):
   for y in [.556,.613]:
    tube((s*.894,y,a),(s*.894,y,b),.009,tint(mustard,1.137))
   box((s*.898,.584,(a+b)/2),(.009,.022,b-a),'b28326')
   for z in [a+.031,b-.031]:tube((s*.87,.584,z),(s*.906,.584,z),.006,steel,n=8)
  # B pillar and pressed wheel tub remain fixed as the cab door opens.
  for v in [.809,1.782]:
   box((s*.868,.481,v),(.047,.414,.026),mustard,.005)
  box((s*.867,.281,1.296),(.051,.018,.981),edge,.004)
  # Rub strips on the tub. The heel passes above these on entry.
  for x in [.81,.847,.877]:
   box((s*x,.292,1.434),(.015,.008,.481),seal,.003)
  cab_door(s,mustard,seat,bronze,seal,steel)
  part()
  for h in [.36,.628]:
   box((s*.904,h,1.786),(.025,.075,.047),mustard,.009)
   tube((s*.921,h-.031,1.784),(s*.921,h+.031,1.784),.008,gun)
  for z in [-1.742,1.816]:
   box((s*.896,.497,z),(.024,.074,.044),seal,.006)
   box((s*.908,.497,z),(.017,.061,.036),amber,.006,mat='lens')
  for y in [.399,.435]:
   tube((s*.894,y,-1.98),(s*.894,y,-.188),.004,'d39119',n=5)
  # Small steel fuel flap on the right side and a slatted cooling vent.
  if s<0:
   outline([(s*.896,.103+b,-.505+a) for a,_,b in rr(0,0,0,.105,.085,.024)],.005,edge)
   box((s*.901,.121,-.566),(.016,.018,.033),gun,.005)
  for z in [-1.894,-1.834,-1.774,-1.714]:
   box((s*.897,.163,z),(.009,.15,.018),bronze,.004)
   box((s*.903,.161,z-.011),(.014,.165,.015),mustard,.005)
  box((s*.84,1.454,.03),(.079,.045,3.96),mustard,.02)
  # Triangular quarter lights blend into the radiused ends of the screen.
  def quarter(u,v):
   b=face(1 if s>0 else 0,v)
   return (mix(s*(.893-.072*v*v),b[0],u)+s*.016*sin(pi*u),mix(.626+.849*v,b[1],u),mix(1.783,b[2],u))
  frame(quarter,mustard,(.107,.116),(.133,.113),True,.014)
  # Continuous metal beneath triangular corner glass.
  patch(lambda u,v:(quarter(u,0)[0],mix(.558,quarter(u,0)[1],v),quarter(u,0)[2]),mustard,13,4)
  line([(s*.835,.754,2.11)]+[quarter(1,v) for v in span(8)],.016,mustard)
  line([(s*.897,.681,1.763),(s*1.016,.718,1.825),(s*1.021,.936,1.844)],.009,gun)
  box((s*1.021,.974,1.847),(.129,.204,.051),seal,.033)
  box((s*1.021,.974,1.818),(.106,.175,.012),metal,.008)
 # Side door shares anchors with the boarding IK profile.
 box((.817,-.088,.315),(.382,.086,.965),seal,.024)
 for i in range(5):box((.738+i*.051,-.045,.32),(.019,.008,.911),steel)
 box((.761,-.001,.312),(.239,.045,.968),bronze)
 part('FrontL',(.872,.312,.793))
 box((.872,.233,.312),(.05,.876,.95),mustard,.025)
 box((.829,.326,.318),(.039,.588,.935),seat,.028)
 frame(lambda u,v:(.893-.072*v*v,.626+.843*v,-.162+.953*u),mustard,(.093,.123),(.068,.159),True,.017)
 pull_bar(.933,.493,.025,.895,metal,.117,.013)
 pull_bar(.773,.453,.451,.829,gun,.145,.016)
 for z in [-.155,.784]:
  line([(.9,-.177,z),(.9,.638,z),(.827,1.46,z)],.006,bronze)
 for y in [.556,.613]:tube((.894,y,-.152),(.894,y,.778),.009,tint(mustard,1.137))
 for y,z0 in [(.707,.894),(1.406,.834)]:
  tube((z0,y,-.152),(z0,y,.778),.0052,'ebb53e',n=6)
 line([(.902-.072*(.159+.68*v)**2,.759+.573*v,.305) for v in span(7)],.011,seal)
 box((.89,.823,.269),(.025,.039,.096),gun,.008)
 for y in [.158,.558]:box((.899,y,.787),(.021,.09,.035),gun,.008)
 part()
 # Broad crowned face, single-piece swept glass. Letter badges stand proud.
 stack([(0,-.186,2.016,.863,.149,.121),(0,-.094,2.015,.899,.193,.143),(0,.002,2.024,.908,.189,.137),(0,.369,2.024,.903,.184,.14),(0,.54,2.004,.891,.201,.164),(0,.66,1.996,.882,.201,.165),(0,.742,1.987,.865,.203,.161),(0,.798,1.965,.854,.212,.143)],mustard,14)
 frame(face,mustard,(.087,.169),(.041,.087),True,.02)
 for s in [-1,1]:
  # Two offset blades park together on the lower windscreen seal.
  x=.149+s*.467
  line([(x,.752,2.187),(x-.051,.821,2.198),(x-.219,.866,2.181)],.009,seal)
  line([(x-.445,.853,2.176),(x-.216,.865,2.179),(x+.003,.876,2.17)],.011,rub)
  line([(x-.379,.86,2.185),(x-.262,.88,2.19),(x-.178,.882,2.189),(x-.051,.877,2.178)],.005,seal)
  tube((x,.752,2.147),(x,.752,2.207),.017,gun)
  box((s*.882,.597,2.024),(.068,.083,.104),edge,.012)
  box((s*.899,.597,2.033),(.049,.069,.099),'d9831d',.011,mat='lens')
  # Riveted badge flanges extend far enough to meet the rounded stamped panel.
  xp=-.598 if s<0 else .616
  panel(xp,.438,2.219,.415 if s<0 else .216,.087,.009,seal,.041)
  marking('van' if s<0 else 'series',(xp,.438,2.222),.386 if s<0 else .187,.064,'f8f8ed')
 panel(0,.501,2.212,.306,.182,.017,edge,.024)
 panel(0,.501,2.218,.294,.171,.014,mustard,.015)
 panel(0,.17,2.229,1.65,.326,.014,seal,.068)
 welt(0,.17,2.23,1.649,.324,.014,.006,steel)
 for j in range(-15,16):
  box((j*.031,.167,2.233),(.006,.307,.009),'484843')
 for j in range(10):
  box((0,.029+j*.031,2.235),(.996,.006,.011),'565955')
 for x in [-.799,-.493,-.251,.251,.493,.799]:
  for y in [.02,.32]:tube((x,y,2.227),(x,y,2.245),.008,metal,n=7)
 for s in [-1,1]:
  box((s*.284,.171,2.246),(.347,.01,.011),steel)
  tube((s*.154,.17,2.237),(s*.154,.17,2.25),.009,metal,n=7)
 ring((0,.17,2.258),X,Y,.114,.007,metal,44,6)
 for s in [-1,1]:tube((s*.114,.17,2.232),(s*.114,.17,2.258),.007,steel,n=7)
 tube((-.084,.203,2.257),(.084,.203,2.257),.006,metal)
 tube((0,.204,2.257),(0,.088,2.257),.006,metal)
 for a in [-1,1]:
  line([(a*.081,.172,2.26),(a*.05,.194,2.26),(a*.018,.194,2.26),(a*.016,.14,2.26)],.004,steel)

 for s in [-1,1]:
  x=s*.653
  panel(x,.167,2.246,.316,.272,.041,'282926',.023)
  panel(x,.164,2.254,.273,.204,.039,steel,.023)
  panel(x,.164,2.258,.251,.181,.037,'bcb8a7',.013,'lens')
  blob((x,.164,2.258),(.089,.055,.004),'d0cbb9',16,7,'lens')
  welt(x,.164,2.261,.263,.19,.039,.007,metal)
  for j in range(-6,7):
   box((x+j*.018,.165,2.262),(.002,.161,.002),'b1af9f')
  for y in [.115,.145,.195,.215]:box((x,y,2.262),(.224,.003,.003),'ceceba')
  box((s*.891,.213,2.116),(.041,.172,.083),seal,.006)
  for y in [.167,.271]:tube((s*.89,y,2.132),(s*.913,y,2.132),.008,gun,n=7)
 # Three banks of pressed valance vents and folded rubber bumper corners.
 for x,w in [(-.249,.182),(0,.242),(.249,.182)]:
  for y in [-.013,-.037,-.061]:
   panel(x,y,2.213,w,.014,.006,'593913',.022)
   tube((x-w*.49,y+.009,2.214),(x+w*.49,y+.009,2.214),.004,'ebb839',n=5)
 box((0,-.159,2.213),(1.832,.162,.147),seal,.024)
 for s in [-1,1]:
  box((s*.871,-.161,2.149),(.106,.169,.289),rub,.026)
  for i in [0,1,2]:tube((s*(.795+.044*i),-.226,2.288),(s*(.795+.044*i),-.096,2.288),.008,'3b3833',n=6)
  tube((s*.499,-.147,2.281),(s*.499,-.147,2.291),.009,gun,n=7)
 panel(0,-.155,2.301,.521,.146,.011,'a86618',.022)
 panel(0,-.155,2.305,.508,.137,.007,'dfaa38',.009)
 script('KLE 7052',0,-.154,2.31,.098,'261e1a',.455)
 # High roof with rain rails, ribs, rounded corners and a continuous header.
 stack([(0,1.437,-.013,.873,2.135,.236),(0,1.478,-.017,.87,2.135,.247),(0,1.512,-.019,.845,2.116,.251),(0,1.552,-.022,.746,2.067,.253),(0,1.576,-.024,.653,1.975,.237),(0,1.595,-.024,.516,1.807,.2)],top,12)
 outline(rr(0,1.467,-.013,.878,2.145,.236,9),.012,edge)
 for j in range(-3,4):
  x=j*.173
  box((x,1.59,-.113),(.045,.016,3.414),top,.006)
 # Two glazed rear leaves, hinge straps, inboard release and inset tail lamps.
 stack([(0,-.163,-2.104,.868,.129,.111),(0,.53,-2.108,.899,.117,.107),(0,.718,-2.101,.889,.117,.115)],mustard,9)
 box((0,-.17,-2.203),(1.843,.121,.145),seal,.031)
 for s in [-1,1]:
  frame(lambda u,v:(s*u*(.842-.054*v),.634+.837*v,-2.229+.087*u**5+.103*v),mustard,(.113,.135),(.076,.164),True,.016)
  patch(lambda u,v:(s*mix(.893-.072*v*v,.842-.054*v,u)+.018*s*sin(pi*u),.626+.849*v,mix(-2.04,-2.142+.103*v,u)),mustard,10,12)
  line([(s*.718,-.092,-2.235),(s*.718,.667,-2.235),(s*.799,.72,-2.166),(s*.749,1.433,-2.071)],.005,edge)
  line([(s*.014,-.085,-2.235),(s*.708,-.085,-2.235)],.006,edge)
  for y in [.027,.068,.472,.511]:
   box((s*.369,y,-2.23),(.674,.007,.009),'d19a1f')
  for y in [.237,.503]:tube((s*.774,y,-2.19),(s*.774,y,-2.248),.008,metal,n=7)
  for y in [.122,.578]:
   box((s*.715,y,-2.235),(.091,.037,.03),mustard,.008)
   tube((s*.721,y-.031,-2.259),(s*.721,y+.031,-2.259),.011,gun,n=9)
   for q in [-.031,.031]:tube((s*.715+q,y,-2.238),(s*.715+q,y,-2.255),.006,metal,n=7)
  box((s*.775,.357,-2.194),(.119,.289,.088),seal,.019)
  for k,h in enumerate(['9e2827','bd2a1e','e19034']):box((s*.775,.272+.085*k,-2.241),(.086,.078,.019),h,.009,mat='lens')
 line([(0,-.071,-2.237),(0,.697,-2.237),(0,1.417,-2.139)],.008,bronze)
 box((-.383,.376,-2.244),(.438,.128,.026),'c48821',.008)
 box((-.383,.376,-2.258),(.423,.118,.007),'dfaa38',.004)
 start={k:len(a[0]) for k,a in data.items()}
 script('KLE 7052',.383,.376,2.265,.082,'261e1a',.38)
 for k,a in data.items():
  v=a[0]
  for i in range(start.get(k,0),len(v)):
   p=togame(v[i]);v[i]=xyz((-p[0],p[1],-p[2]))
 for s in [-1,1]:tube((-.383+.205*s,.376,-2.254),(-.383+.205*s,.376,-2.268),.006,metal,n=7)
 box((.132,.453,-2.238),(.149,.048,.037),seal,.009)
 tube((.078,.459,-2.264),(.188,.459,-2.264),.012,metal)
 tube((.148,.392,-2.229),(.148,.392,-2.254),.016,metal,n=14)
 box((-.384,.48,-2.251),(.224,.044,.063),seal,.011)
 box((-.384,.457,-2.256),(.185,.014,.045),white,.005,mat='lens')
 tube((-.504,-.198,-2.069),(-.504,-.265,-2.264),.027,gun,n=16)
 tube((-.504,-.254,-2.239),(-.504,-.269,-2.267),.021,rub,n=16)

 # Frame, front benches, separate side-entry passenger seat and passengers.
 for x in [-.439,.439]:
  for z,y in [(1.263,.393),(.172,.339),(-.615,.36),(-1.438,.381)]:
   cushion(x,y,z,.648,seat,.501,True)
   for off in [-.196,.196]:tube((x+off,.018,z),(x+off,y,z),.021,gun)
   if z in [.172,-.615]:
    tube((x-.231,y+.549,z-.18),(x+.231,y+.549,z-.18),.013,steel)
    for j in [-1,1]:tube((x+j*.231,y+.549,z-.18),(x+j*.231,y+.402,z-.18),.011,steel)
 dashboard(-.439,.728,1.759,1.626)
 occupant('Driver',-.439,.393,1.263,'a88f6d',1,True,.949)
 occupant('Postman',-.439,.36,-.615,'e8dab6',2,False,.932)
 occupant('Teacher',.439,.381,-1.438,'84402d',3,False,.922)
 box((0,1.336,1.903),(.217,.074,.038),seal,.015)
 tube((0,1.351,1.902),(0,1.447,1.944),.012,gun)
 for s in [-1,1]:
  box((s*.413,1.384,1.927),(.494,.114,.023),'514531',.011,rot(.143),mat='vinyl')
  tube((s*.684,1.415,1.921),(s*.154,1.415,1.921),.007,gun)
  for z in [1.622,-1.148]:box((s*.683,1.423,z),(.101,.019,.194),white,.009,mat='lens')
 for j in range(13):
  blob((.017*sin(j*.62),1.312-j*.012,1.901),(.009,.009,.009),'eee8cf' if j%2 else 'af4d27',8,5)
 tyres(.746,[1.289,-1.289],.342,.104)
 for (node,kind),(verts,faces,col,shade) in data.items():
  if not node.startswith('Wheel') or kind!='alloy':continue
  for j,c in enumerate(col):col[j]='777364' if c=='595954' else '585651'

 finish('matador')

def cab_door(s,c,seat,bronze,seal,steel):
 # The F307 has a shallow lower door above the front wheel, a split
 # pane and a second, deeper passenger door midway along the nearside.
 part("CabL" if s>0 else "FrontR",(s*.921,.313,1.783))
 box((s*.894,.477,1.294),(.032,.351,.947),c,.008)
 box((s*.869,.487,1.294),(.025,.337,.912),seat,.014,mat="vinyl")
 frame(lambda u,v:(s*(.897-.072*v*v),.626+.818*v,mix(.819,1.773,u)),c,(.097,.132),(.068,.159),True,.017)
 for a,h,col in [(.895,1.297,seal),(.908,1.318,steel)]:
  line([(s*(a-.072*(.159+.68*v)**2),.755+.554*v,h) for v in span(7)],.011 if col==seal else .005,col)
 box((s*.89,.813,1.257),(.025,.039,.096),gun,.008)
 for h,x in [(.559,.911),(.612,.911),(.707,.896),(1.399,.839)]:
  tube((s*x,h,.832),(s*x,h,1.763),.007,tint(c,1.137))
 for y,col in [(.311,'da9818'),(.327,'efb633')]:
  tube((s*.911,y,.832),(s*.911,y,1.766),.004,col,n=6)
 for v in [.821,1.772]:
  line([(s*.912,.307,v),(s*.912,.636,v)]+[(s*(.9-.072*x*x),.64+.8*x,v) for x in span(8)],.005,bronze)
 box((s*.914,.517,.983),(.018,.051,.195),seal,.01)
 pull_bar(s*.954,.517,.983,s*.918,metal,.125,.013)
 tube((s*.906,.459,.913),(s*.931,.459,.913),.018,metal,n=14)
 tube((s*.932,.452,.913),(s*.932,.466,.913),.0027,rub,n=4)
 pull_bar(s*.789,.526,1.387,s*.862,gun,.151,.014)
 for i in range(7):
  box((s*.853,.391,1.008+i*.094),(.009,.12,.017),tint(seat,1.28),.004,mat="vinyl")
