def bus():
 red='d3261c';cream='f9d584';trim='332e25';ochre='e4ad39';rim='cd9854';ruby='962119'
 rear=-3.13;entry=-4.19;lo=entry-.469;hi=entry+.469
 # Keep the aisle continuous and trim the deck around the axles and steps.
 box((0,.472,-.815),(.916,.349,8.013),black,.089)
 box((0,.836,-.815),(.927,.111,8.083),gun)
 for s in [-1,1]:
  for a,b in [(-4.855,lo if s>0 else rear-.542),(rear+.542,1.591),(2.675,3.225)]+([(hi,rear-.542)] if s>0 else []):
   box((s*.819,.836,(a+b)/2),(.721,.111,b-a),gun)
  # Inboard skirts rise from the deck to a rolled mudguard. The outer
  # wall is open at the bottom, leaving the original thin mud flap.
  for z,start in [(rear,.527),(2.133,.774)]:
   box((s*(start+.459)/2,.836,z),(start-.459,.111,1.084),gun)
   arc=[(z+.542*cos(pi*u),.481+.542*sin(pi*u)) for u in span(46)]
   loft([[(s*x,y+dy,q) for x,dy in [(start,0),(1.155,0),(1.155,.014),(1.138,.025),(start,.025)]] for q,y in arc],rub)
   for (za,ya),(zb,yb) in zip(arc,arc[1:]):
    quad((s*start,ya,za),(s*start,yb,zb),(s*start,.781,zb),(s*start,.781,za),dark)
   for end in [-1,1]:
    box((s*(start+1.134)*.5,.635,z+end*.535),(1.134-start,.316,.012),rub)
 for j in range(3):
  box((1.105-j*.224,.325+.194*j,entry),(.241,.126,.932),gun,.018)
  box((1.202-j*.224,.382+.194*j,entry),(.032,.035,.901),ochre)
 for s in [-1,1]:
  x=s*1.19
  for z in [rear,2.133]:
   # Straight shoulders around the openings, distinct from the circular tub.
   side=[(.546,.47),(.496,.659),(.433,.848),(.387,.94),(.326,.991),(.24,1.011),(.119,1.02)]
   lip=side+[(0,1.023)]+[(-dz,y) for dz,y in side[::-1]]
   for (a,h),(b,k) in zip(lip,lip[1:]):
    A,B=(s*1.228,h,z+a),(s*1.228,k,z+b)
    quad(A,B,(s*1.228,1.533,z+b),(s*1.228,1.533,z+a),red)
    quad(A,B,(s*1.117,k,z+b),(s*1.117,h,z+a),rub)
    # Fill the stepped return between the rolled skirt and round tub.
    def radius_at(q):
     return .481+sqrt(max(0,.542**2-q*q))
    quad((s*1.122,h,z+a),(s*1.122,k,z+b),(s*1.122,radius_at(b),z+b),(s*1.122,radius_at(a),z+a),rub)
   line([(s*1.229,h,z+a) for a,h in lip],.01,ruby)
   # Close the open back of the tub behind the tyre, keeping daylight below.
   inner=[(.542*cos(pi*u),.481+.542*sin(pi*u)) for u in span(30)]
   for (za,ya),(zb,yb) in zip(inner,inner[1:]):
    ax=.52 if z<0 else .768
    quad((s*ax,ya,z+za),(s*ax,yb,z+zb),
         (s*ax,.454,z+zb),(s*ax,.454,z+za),rub)

   box((s*.994,.351,z-.569),(.362,.334,.022),rub)

   tube((0,.481,z),(s*.964,.481,z),.087,gun)
   if z<0:wheel('WheelTwin'+str(s),(s*.702,.481,z),.481,.129)
   wheel('Wheel%d%s'%(int(z>0),'R' if s<0 else 'L'),(s*1.004,.481,z),.481,.132)
  for a,b in [(-4.753,lo if s>0 else rear-.546),(rear+.546,1.587),(2.679,3.123)]+([(hi,rear-.546)] if s>0 else []):
   # Jamb return is the narrow strip between the back step and wheel arch.
   box((x,1.002,(a+b)/2),(.076,1.064,b-a),red,.007)
   box((x,.48,(a+b)/2),(.084,.024,b-a),ruby)
  for a,b in ([(-4.721,3.091)] if s<0 else [(-4.721,lo),(hi,3.091)]):
   for y,h,c in [(1.439,.081,cream),(1.53,.104,cream),(2.423,.123,cream)]:
    box((x if y<2 else s*1.174,y,(a+b)/2),(.09,h,b-a),c)
   tube((s*1.221,1.765,a),(s*1.221,1.765,b),.012,gun)
   tube((s*1.221,1.669,a),(s*1.221,1.669,b),.012,gun)
  edges=[lo,hi,-2.937,-2.131,-1.217,-.31,.581,1.519,2.288,3.052]
  for a,b in zip(edges,edges[1:]):
   if a==lo and s>0:continue
   frame(lambda u,v:(x*1.012,1.515+.918*v,mix(a,b,u)),cream,(.057,.061),(.042,.051),False,.009,False)
   rectside(x,2.244,(a+b)/2,b-a-.079,.323,pane)
   if a<-.5 and abs(a-rear)>.561:
    tube((s*1.231,.476,a),(s*1.231,1.133,a),.005,trim)
    for i in [0,1,2]:blob((s*1.231,.56+i*.229,a+.022),(.007,.01,.01),gun,7,4)
   for dz in [a+.064,b-.064]:
    tube((x*1.033,1.513,dz),(x*1.033,2.345,dz),.011,gun)
   tube((x*1.032,2.108,a),(x*1.032,2.108,b),.014,metal)
   for j in range(6):
    if j==3:continue
    blob((s*1.231,1.116,a+(b-a)*(j+.5)/6),(.005,.006,.006),ruby,6,4)
   box((x,2.385,(a+b)/2),(.061,.087,b-a),ruby)
   if b<2.2:
    tube((s*1.162,2.346,a+.03),(s*1.162,2.346,b-.03),.031,'544434',n=9,mat='fabric')
    for dz in [a+.128,b-.128]:ring((s*1.162,2.346,dz),X,Y,.033,.005,leather,11,5)
   for j in range(2):box((x*1.029,2.361+j*.038,(a+b)/2),(.021,.012,b-a-.047),cream)
  for z in edges:box((x,1.957,z),(.088,1.011,.061),cream,.021)
  tube((s*.443,2.346,-4.64),(s*.443,2.346,2.114),.019,metal)
  for j in range(9):
   z=-3.371+j*.671
   tube((s*.443,2.333,z),(s*.443,2.169,z),.011,black)
   ring((s*.443,2.116,z),Y,Z,.058,.01,leather,12,5)
  for z in ([hi-.021,-2.884,-.598,1.502] if s>0 else [-4.434,-2.884,-.598,1.502]):
   tube((s*.442,.872,z),(s*.442,2.36,z),.018,metal)
  line([(s*1.194,2.218,3.018),(s*1.408,2.264,3.189),(s*1.408,1.993,3.171),(s*1.181,1.861,3.025)],.014,gun)
  box((s*1.412,2.083,3.179),(.135,.26,.058),black,.024)
  box((s*1.412,2.083,3.148),(.113,.229,.012),metal)
  depot=-2.283 if s>0 else -4.332
  rectside(s*1.239,.947,depot,.382,.259,'e8ad37')
  marking('ks',(s*1.242,.994,depot),.326,.061,'442519',2*s)
  marking('busno',(s*1.242,.896,depot),.254,.067,'442519',2*s)
  marking('busno',(s*1.234,1.211,2.784),.316,.106,cream,2*s)
  for a,b in ([(-4.731,3.124)] if s<0 else [(-4.731,lo),(hi,3.124)]):
   tube((s*1.239,1.498,a),(s*1.239,1.498,b),.012,ruby)
   tube((s*1.238,1.39,a),(s*1.238,1.39,b),.006,rim)
   tube((s*1.237,1.891,a),(s*1.237,1.891,b),.012,gun)
  for j in range(7):
   z=-4.412+j*.868
   if lo<z<hi and s>0:continue
   tube((s*1.239,.484,z),(s*1.239,1.239,z),.003,ruby) if min(abs(z-2.133),abs(z-rear))>.579 else None
  for z in ([-4.504] if s<0 else [])+[-2.445,.194,2.907]:
   box((s*1.239,.54,z),(.031,.047,.118),amber,.011)

  # Solid colour skirt with pressed luggage hatches and inset handles.
  for z0,z1 in ([(-4.646,-4.076)] if s<0 else [])+[(-2.512,-1.566),(-1.533,-.541),(.677,1.475)]:
   def sidepanel(y,z,w,h,col):
    return [(s*1.232,y+b,z+a) for a,_,b in rr(0,0,0,w/2,h/2,.028,3)]
   outline(sidepanel(.686,(z0+z1)/2,z1-z0,.359,red),.005,trim,4)
   box((s*1.235,.561,(z0+z1)/2),(.021,.06,.123),trim,.01)
   tube((s*1.254,.578,(z0+z1)/2-.051),(s*1.254,.578,(z0+z1)/2+.051),.01,metal)
  # Side filling recess, a black recessed lock and curved driver access door.
  tube((s*1.221,.874,-.812),(s*1.24,.874,-.812),.069,ruby,n=22)
  tube((s*1.23,.874,-.812),(s*1.244,.874,-.812),.055,rub,n=22)
  tube((s*1.248,.874,-.845),(s*1.248,.874,-.784),.009,gun)
  if s<0:
   line([(s*1.238,1.55,2.295),(s*1.238,1.105,2.295),(s*1.238,1.058,2.339),(s*1.238,1.058,3.07),(s*1.238,1.53,3.07)],.005,trim)
   box((s*1.244,1.282,2.392),(.031,.053,.126),black,.01)
   tube((s*1.265,1.297,2.349),(s*1.265,1.297,2.445),.012,gun)
  # Luggage cage sits above the central crown. Feet spread to bolted pads.
  for y in [2.87,2.979,3.087]:
   line([(s*.903,y,-4.24),(s*.903,y,-.227)],.014 if y==2.979 else .019,cream if y>3 else gun)
  for j in range(7):
   z=-4.24+j*.669
   box((s*.923,2.767,z),(.166,.033,.153),gun,.014)
   tube((s*.92,2.74,z),(s*.903,3.089,z),.019,gun)
   if s==1:tube((-.903,2.87,z),(.903,2.87,z),.02,metal)
  line([(s*.903,3.087,-.227),(s*.897,3.084,-.145),(s*.875,3.051,-.074),(s*.886,2.771,.061)],.018,cream)
  for x in [.142,.414,.673]:
   tube((s*x,2.894,-4.242),(s*x,2.894,-.235),.016,gun)
  for z in [-3.102,-1.416]:
   box((s*.885,2.963,z),(.048,.134,.093),gun,.008)
 # Open angle-iron rack on an ordinary service.
 for z in [-4.237,-.235]:
  for y in [2.978,3.087]:
   tube((-.903,y,z),(.903,y,z),.015,cream if y>3 else gun)
  for x in [-.584,0,.584]:
   tube((x,2.892,z),(x,3.084,z),.011,gun)
 for end in [-1,1]:
  z=3.241 if end>0 else -4.871
  stack([(0,.369,z,1.145,.175,.171),(0,.542,z,1.222,.192,.185),(0,1.406,z,1.231,.201,.19),(0,1.47,z,1.216,.189,.181)],red,10)
  stack([(0,1.397,z,1.24,.207,.201),(0,1.484,z,1.24,.207,.201)],cream,9)
  box((0,.449,z+.179*end),(2.403,.218,.177),'26282a',.02)
  box((0,.365,z+.269*end),(2.195,.017,.016),'373833')
  if end<0:stack([(0,1.44,z,1.223,.198,.186),(0,1.882,z,1.209,.193,.184)],cream,9)
  for s in [-1,1]:
   # Rolled front corner panel, raked glass and flat rear with a high light.
   rise=.997 if end>0 else .622
   base=2.49-rise
   rake=.176 if end>0 else .036
   def screen(u,v):
    return (s*(1.125-.041*v)*u,base+rise*v,z+end*(.202-rake*v-.04*u*u))
   if end<0:
    tube((s*1.214,1.49,-4.702),(s*1.214,1.98,-4.702),.027,cream)
   frame(screen,cream,(.094,.12),(.043,.065),True,.016,False)
   # The side pane shares both edge curves with the glass, preventing gaps.
   def quarter(u,v):
    xg,yg,zg=screen(1,v)
    return (mix(s*1.214,xg,u)+s*.042*sin(pi*u),mix(1.5+.951*v,yg,u),mix(z-end*.187,zg,u))
   if end>0:frame(quarter,cream,(.181,.123),(.114,.077),True,.013)
   else:patch(quarter,cream,12,12)
   tube(quarter(0,0),quarter(0,1),.032,cream)
   tube(quarter(1,0),quarter(1,1),.026,cream)
   if end>0:
    # Small recessed lamp pots and amber telltales under the main beams.
    x=s*.943
    panel(x,.873,3.446,.327,.37,.041,ruby,.038)
    tube((x,.891,3.441),(x,.891,3.46),.13,'342924',n=36)
    headlight(x,.891,3.425,.097)
    panel(x,.655,3.457,.19,.081,.018,'352926',.026)
    panel(x,.656,3.464,.146,.05,.008,'a15c21',.018,'lens')
    for j in range(-3,4):box((x+.019*j,.655,3.465),(.003,.045,.003),'d28c38')
    marking('busno' if s<0 else '12',(s*.918,1.228,3.449),.309 if s<0 else .14,.105,cream)
    # The paper boards sit inside the glass even on the outside corners.
    panel(s*.528,2.292,3.24,.912,.205,.024,'d64024' if s<0 else 'ffefc1',.024,'matte')
    marking('ks' if s<0 else 'line',(s*.528,2.292,3.246),.708,.111,'fffee8' if s<0 else '421817')
    box((s*.531,2.176,3.229),(.924,.015,.046),trim,.006)
    for dx in [-.36,.36]:
     tube((s*.535+dx,2.356,3.234),(s*.535+dx,2.48,3.214),.012,gun)
    # Top-hung wiper mechanism. One arm sweeps the driver's pane.
    if s<0:
     p=P((-.316,2.49,3.415))
     q=P((-.536,2.109,3.366))
     tube(p-Z*.15,p,.022,gun,n=12)
     tube(p,q,.008,rub)
     tube(p-X*.018,q-X*.018,.004,gun)
     tube(q-X*.018,q-Z*.018,.012,rub)
     line([(-.544-.273*t,2.106-.403*t,3.352+.054*t) for t in [-.71,0,.74]],.012,black)
    # Paper ticket placard propped against the passenger side of the glass.
    if s>0:
     box((.692,1.714,3.353),(.249,.251,.006),'f3ead0',rot=rot(-.176),mat='matte')
     for j in range(5):
      box((.69,1.736+.017*j,3.358-.003*j),(.173+.026*(j%2),.008,.004),trim,mat='matte')
     marking('12',(.692,1.67,3.374),.098,.084,'5f3024')
    # Face of the under-glass panel.
    box((s*.897,1.425,3.451),(.036,.039,.015),metal,.006)
   else:
    tube((s*1.028,1.099,-5.029),(s*1.028,1.099,-5.098),.041,'ba3820',n=18,mat='lens')
    tube((s*1.128,.561,-5.032),(s*1.128,1.314,-5.032),.008,cream)
  box((0,2.466,z),(2.202,.091,.223),cream,.042)
  box((0,1.463,z+.157*end),(2.302,.064,.109),cream,.025)
 # Broad rolled roof, drip mouldings and rear roof-rack ladder.
 stack([(0,2.423,-.815,1.231,4.229,.269),(0,2.478,-.815,1.238,4.224,.284),(0,2.591,-.815,1.204,4.201,.321),(0,2.698,-.815,1.09,4.15,.356),(0,2.773,-.815,.913,4.038,.471),(0,2.804,-.815,.554,3.892,.419),(0,2.805,-.815,.411,3.775,.31)],cream,13)
 outline(rr(0,2.442,-.815,1.244,4.237,.271,9),.015,metal)
 # Lightly standing sheet joints follow every window bay over the curved roof.
 for z in [lo,hi,-2.937,-2.13,-1.216,-.307,.575,1.519,2.287,2.887]:
  for side in [-1,1]:
   line([(x*side,y,z) for x,y in [(0,2.806),(.554,2.805),(.739,2.792),(.913,2.774),(1.023,2.739),(1.09,2.7),(1.161,2.642),(1.205,2.591),(1.233,2.515),(1.239,2.478),(1.237,2.41)]],.005,'a3845d',6)
 # Two shallow roof cowls ahead of the rack, positioned either side of the seam.
 for z in [.997,2.604]:
  box((0,2.812,z),(.669,.022,.374),trim,.009)
  stack([(0,2.817,z,.327,.182,.04),(0,2.851,z,.322,.18,.041),(0,2.873,z,.291,.151,.055)],cream,5)
  for x in [-.21,-.14,-.07,0,.07,.14,.21]:
   box((x,2.842,z-.18),(.039,.025,.014),black,.005)
 # Central ladder, asymmetric lamp boxes and depot markings based on bus TP172.
 for x in [-.173,.173]:
  line([(x,.394,-5.221),(x,2.437,-5.218),(x,2.681,-5.103),(x,2.84,-4.903),(x,2.878,-4.717),(x,2.878,-4.24)],.019,metal)
  for h in [.512,1.341,2.436]:tube((x,h,-5.219),(x,h,-4.981),.013,gun)
 for i in range(9):tube((-.173,.555+i*.234,-5.22),(.173,.555+i*.234,-5.22),.016,gun)
 for y,z in [(2.672,-5.112),(2.843,-4.898),(2.879,-4.669),(2.878,-4.415)]:
  tube((-.173,y,z),(.173,y,z),.016,gun)
 for s in [-1,1]:
  x=.732*s
  box((x,.777,-5.082),(.691,.449,.03),trim,.013)
  box((x,.777,-5.105),(.652,.393,.028),red,.014)
  box((x,.914,-5.122),(.532,.103,.039),gun,.011)
  for j in range(3):
   box((x+(j-1)*.168,.914,-5.149),(.146,.08,.026),[amber,'a4271b',scarlet][j],.009,mat='lens')
  if s==1:
   box((x,.717,-5.124),(.474,.202,.024),ochre,.011)
   marking('stop',(x,.718,-5.139),.405,.134,red,-1)
  else:registration('KLE 1984',x,.717,-5.149,.508,.146)
  for x0 in [.512,.934]:
   tube((s*x0,1.04,-5.048),(s*x0,1.04,-5.087),.03,'c73726',n=14)
 box((.66,2.158,-4.999),(.741,.188,.022),cream,.009)
 marking('route',(.66,2.158,-5.012),.643,.116,trim,-1)
 marking('busno',(-.763,1.186,-5.081),.371,.116,cream,-1)
 marking('ks',(.771,1.189,-5.081),.433,.075,cream,-1)
 # A small painted coastal scene between lamp boxes, based on the TP172 tail.
 def sign(x,y,w,h,z,c):box((x,y,z),(w,h,.003),c,mat='matte')
 sign(0,.956,.724,.769,-5.081,'efe0ad')
 for j in range(20):sign(0,1.027+j*.015,.69,.0152,-5.085,tint('489aaf',1.33-.017*j))
 for j in range(17):sign(0,.777+j*.0145,.69,.0146,-5.085,tint('2e7d96',.84+.075*(j%4)))
 for j in range(27):
  x=.012*j-.309
  h=.021+.039*sin(j*pi/27)+.004*sin(j)
  sign(x,1.004+h*.5,.014,h,-5.088,'304f47')
 for j in range(6):
  sign(-.088,1.066+.029*j,.043-j*.003,.03,-5.09,'d9cdb0' if j%2==0 else '88362b')
 sign(-.088,1.228,.067,.012,-5.092,trim)
 sign(-.088,1.25,.032,.038,-5.092,trim)
 sign(-.088,1.269,.049,.008,-5.094,trim)
 for j in range(18):
  sign(.29*sin(12*j),.784+.012*j,.06+.043*sin(2*j),.004,-5.09,'bae4e6')
 marking('kerala',(0,.666,-5.092),.283,.087,'224f59',-1)
 # Separate upper louvres over a broad, slightly inset four-bar radiator.
 panel(0,.86,3.45,1.42,.456,.043,ruby,.032)
 panel(0,.86,3.454,1.372,.408,.034,'211e1e',.017)
 for i in range(39):
  x=(i-19)*.034
  box((x,.86,3.457),(.006,.382,.004),'49413b')
 for x in [-.458,0,.458]:box((x,.86,3.461),(.019,.391,.012),gun)
 for j in range(4):
  y=.703+j*.102
  panel(0,y,3.482,1.362,.024,.009,red,.021)
  box((0,y+.011,3.476),(1.344,.004,.014),'e05a48')
 for s in [-1,1]:
  for j in range(4):
   y=1.157+j*.055
   panel(s*.304,y,3.448,.512,.019,.009,'431d18',.011)
   panel(s*.304,y+.011,3.457,.531,.011,.005,red,.016)
  line([(s*.67,1.392,3.456),(s*.694,1.094,3.458),(s*.654,.586,3.456)],.006,ruby)
  for x in [.42,1.014]:
   box((x*s,.471,3.516),(.064,.18,.036),'1b201e',.016)
   for y in [.415,.522]:tube((x*s,y,3.522),(x*s,y,3.545),.012,gun,n=6)
  line([(s*.019,1.491,3.449),(s*.019,2.456,3.272)],.008,trim)
 # Circular fleet emblem, retained from the secondary TP345 photograph.
 ring((0,.865,3.498),X,Y,.074,.01,metal,32,7)
 for j in [-1,0,1]:
  line([(-.057,.888+j*.028,3.499),(-.027,.866+j*.028,3.499),(.033,.866+j*.028,3.499),(.057,.845+j*.028,3.499)],.006,metal)
 panel(0,.385,3.552,.39,.291,.019,'201d19',.043)
 panel(0,.387,3.555,.371,.271,.013,'e3aa2c',.01)
 script('KLE',0,.45,3.561,.083,'342517',.713)
 script('1984',0,.327,3.561,.086,'342517',.671)
 for s in [-1,1]:tube((s*.149,.492,3.553),(s*.149,.492,3.568),.012,gun,n=7)
 # A yellow and cream service band continues right round the front corners.
 for end in [-1,1]:
  z=3.241 if end>0 else -4.871
  for y,c,r in [(1.498,ruby,.012),(1.39,rim,.006)]:
   outline(rr(0,y,z,1.243,.21,.19,11),r,c,6)
 rear_platform(entry,lo,hi,red,cream,ruby,ochre)
 # Waist gate. Keep the well, stanchions and lintel fixed in the body.
 part('BusDoor',(1.291,.379,hi-.026))
 for v in [entry-.403,entry+.403]:box((1.258,.891,v),(.041,1.033,.049),cream,.008)
 box((1.257,.858,entry),(.039,.963,.803),red,.011)
 box((1.257,1.392,entry),(.048,.043,.849),trim,.009)
 box((1.257,1.342,entry),(.042,.083,.813),cream)
 box((1.279,1.332,entry),(.005,.023,.803),ruby)
 box((1.279,1.305,entry),(.005,.013,.799),rim)
 box((1.261,.388,entry),(.048,.043,.846),ruby)
 for v in [entry-.403,entry+.403]:
  for h in [.413,.851,1.342]:
   tube((1.275,h,v),(1.285,h,v),.011,metal,n=8)
 for h in [.537,1.23]:
  box((1.285,h,hi-.099),(.021,.077,.149),gun,.005)
  tube((1.291,h-.053,hi-.026),(1.291,h+.053,hi-.026),.016,metal,n=12)
  for dz in [-.149,-.094]:tube((1.285,h,hi+dz),(1.302,h,hi+dz),.012,metal,n=8)
 latch(entry,lo,hi,ruby,red)
 part()

 for s in [-1,1]:
  for j in range(-2,5):
   z=-2.754+.815*j
   if s>0 and j in (-2,-1):continue
   x=.761*s
   cushion(x,1.324,z,.703,teal,.579)
   for dx in [-.24,.24]:
    off=z-rear
    y=.481+sqrt(.555**2-off**2) if abs(off)<.4 and abs(x+dx)>.527 else .877
    tube((x+dx,y,z),(x+dx,1.309,z),.029,gun)
   if j==2 or j==0 or (s<0 and j==3):
    occupant('Rider%s_%s'%(s,j),x,1.324,z,['673958','b98f4d','e1c5ab','419190','cf5544'][j+int(s>0)],(j+int(s>0))%4,False,.96)
 box((0,1.098,2.318),(1.923,.093,.549),gun,.035)
 cushion(-.642,1.359,2.346,.64,leather)
 # Hide the instrument box below the line of sight, leaving steering grip
 # coordinates unchanged. A curved cowling joins the sill to the binnacle.
 start={k:len(a[0]) for k,a in data.items()}
 dashboard(-.642,1.717,2.834,2.074)
 for k,(verts,faces,col,n) in data.items():
  if k[0]!='Body':continue
  for i in range(start.get(k,0),len(verts)):
   x,y,z=togame(verts[i])
   if z>2.82 and y>1.46:verts[i]=xyz((x,1.46+(y-1.46)*.62,z))
 stack([(0,1.352,3.122,1.151,.261,.102),(0,1.527,3.103,1.114,.258,.098),
        (0,1.606,3.067,1.082,.221,.072),(0,1.644,3.058,1.052,.215,.062)],'282a26',8,mat='vinyl')
 box((0,1.518,3.302),(2.146,.014,.048),black)
 for s in [-1,1]:
  for z in [2.212,2.464]:
   tube((s*.667,1.126,z),(s*.667,1.31,z),.046,gun)

 occupant('Driver',-.642,1.359,2.346,'c3a177',1,True)
 cushion(.747,1.351,2.163,.676,leather)
 occupant('Conductor',.747,1.351,2.163,'a98a5a',0)
 box((.749,1.607,2.391),(.322,.193,.101),leather,.029)
 for j in range(4):box((.643+j*.071,1.701,2.427),(.062,.101,.024),[cream,mint,'ef928a',cream][j])
 # Sooted, oxide painted steel wheels.
 for (key,mat),(verts,polys,colors,shades) in data.items():
  if key.startswith('Wheel') and mat=='alloy':
   for j,c in enumerate(colors):
    colors[j]='a7794c' if c=='595954' else '63452b'
 finish('bus')

def rear_platform(entry,lo,hi,red,cream,ruby,ochre):
 # Rear open well enclosed on three sides. Risers close the gaps below the
 # treads, with fluted faces, chipped nosings and embedded non-slip strips.
 for i in range(3):
  x=1.105-.224*i
  y=.325+.194*i
  for dx in [-.088,-.048,-.008,.032,.072]:
   box((x+dx,y+.066,entry),(.017,.008,.814),rub)
  for sign in [-1,1]:
   for dx in [-.082,.08]:
    tube((x+dx,y+.061,entry+sign*.429),(x+dx,y+.068,entry+sign*.429),.011,metal,n=8)
  edge=x-.129
  box((edge,y+.109,entry),(.026,.136,.903),rub)
  for k in range(-5,6):
   box((edge+.015,y+.106,entry+k*.076),(.005,.066,.016),gun)
 box((.503,.836,entry),(.083,.111,.937),gun)
 box((.531,.886,entry),(.026,.015,.912),ochre)
 # Recessed cheeks are separated from the moving wheels by the wheel tub.
 for v in [lo+.021,hi-.021]:
  box((.818,.639,v),(.714,.532,.032),ruby,.006)
  tube((1.132,.379,v),(1.132,2.398,v),.026,ochre)
  tube((.448,.891,v),(1.132,.616,v),.023,metal)
  tube((1.132,1.53,v),(1.204,1.53,v),.023,gun)
  tube((1.132,2.369,v),(1.203,2.369,v),.022,gun)
  for h in [.445,1.493,2.333]:tube((1.132,h,v),(1.132,h+.05,v),.029,metal,n=9)
 # Waist-level rail faces the rear wheel housing. The vertical stanchion
 # belongs to the aisle, and doubles as the handhold for the final step.
 box((.85,1.188,hi+.011),(.643,.533,.032),red,.012)
 tube((.442,1.48,hi-.021),(1.132,1.48,hi-.021),.022,metal)
 tube((.442,1.773,hi-.021),(1.132,1.773,hi-.021),.016,metal)
 for s in [-1,1]:
  v=entry+s*.453
  box((1.201,1.397,v),(.078,2.046,.051),gun,.015)
 box((1.185,2.398,entry),(.114,.103,.947),cream,.008)
 box((1.214,2.356,entry),(.067,.039,.868),rub)
 box((1.225,.331,entry),(.028,.083,.917),ruby)
 for z in [-.355,-.31,-.265,.265,.31,.355]:
  box((1.241,.333,entry+z),(.009,.048,.018),ochre)

def latch(entry,lo,hi,ruby,red):
 # External grip and interior pull. Leave clearance from the rolled
 # brightwork when the door is held flat against the coach.
 for hand,join in [(1.314,1.274),(1.187,1.242)]:
  tube((hand,1.056,entry-.324),(hand,1.303,entry-.324),.014,metal,n=12)
  for h in [1.056,1.303]:
   tube((join,h,entry-.324),(hand,h,entry-.324),.014,gun,n=10)
   blob((hand,h,entry-.324),(.014,.014,.014),metal,9,5)
   tube((join,h,entry-.324),((join+hand)*.5,h,entry-.324),.022,gun,n=10)
 box((1.28,1.012,entry-.329),(.012,.092,.139),ruby,.005)
 for dz in [-.371,-.287]:tube((1.282,1.011,entry+dz),(1.291,1.011,entry+dz),.009,metal,n=8)
 tube((1.275,1.007,entry-.318),(1.302,1.007,entry-.318),.018,gun)
 tube((1.302,1.007,entry-.318),(1.302,1.007,entry-.174),.016,gun)
 for k in range(3):
  v=entry-.238+k*.238
  outline([(1.278,.741+b,v+a) for a,_,b in rr(0,0,0,.097,.214,.017,3)],.004,ruby,4)
  tube((1.278,.913,v-.067),(1.278,.913,v+.067),.005,red,n=4)
