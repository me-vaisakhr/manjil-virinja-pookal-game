# Pink-and-black village auto. This is an interpretation of the submitted
# photograph, not a claim for a maker, model, year, or original factory colour.
# Run inside coachwork.py after the shared primitives and occupant functions.
def pinkauto():
 part()
 body='17171e'; pink='ec99bd'; red='783d4e'; can='51303b'
 roll='d4b99e'; seam='49332f'; piping='e9dcca'; inset='432631'
 maroon='824350'
 # Same seat, passenger handhold, footboard and hubs as the hire-auto rig.
 box((0,-.139,.122),(1.198,.102,1.174),body,.044)
 box((0,-.096,.108),(1.156,.057,1.176),'845845',.024,mat='wood')
 box((0,-.143,-.852),(.853,.099,.855),body,.033)
 box((0,-.085,-.859),(.836,.051,.822),red,.016)
 for i in range(12):
  x=-.495+i*.09
  box((x,-.063,.138),(.086,.011,1.004),['936953','835845','a2755c','ad7e63'][i%4],.003,mat='wood')
  for z in [-.316,.582]:tube((x,-.059,z),(x,-.056,z),.004,gun,n=7)
 # A tall shield. The front curves into an overturned edge along each
 # entrance. Below the headlamp, an arch allows steering travel.
 def shield(u,v):
  a=(u*2-1)*pi*.5
  w,depth,cut=section([(0,.456,.944,.619),(.14,.509,1.047,.611),(.449,.583,1.129,.605),(.76,.609,1.155,.602),(1,.588,1.124,.621)],v)
  x=w*sgnpow(sin(a),.828)
  z=cut+(depth-cut)*max(0,cos(a))**.606
  y=-.194+v*.834
  z=min(z,1.171-.425*max(0,1-(x/.222)**6)**2*max(0,1-((y+.167)/.318)**4)**2)
  return P((x,y,z))
 patch(lambda u,v:shield(u,.738*v),body,64,24)

 line([shield(t,.738) for t in span(64)],.005,'382b31')
 # Upright screen with exposed rubber glazing surround. The brow extends
 # past the glass and has folded sides like a pressed sheet-metal visor.
 def screen(u,v):
  x=2*u-1
  return P((x*mix(.574,.546,v),.64+.586*v+.009*(1-x*x),mix(1.121,1.017,v)-x*x*mix(.217,.157,v)-.041*x**8))
 # Join the lower shell to the glass frame and both wraparound
 # corners in one continuous strip. Index 8 and 56 are the hard bends.
 def cowl(u):
  if u<.125:return mix(P((-.588,.64,.621)),screen(0,0),u*8.)
  if u>.875:return mix(screen(1,0),P((.588,.64,.621)),(u-.875)*8.)
  return screen((u-.125)/.75,0)
 patch(lambda u,v:mix(shield(u,.738),cowl(u),v),pink,64,6)
 frame(screen,pink,(.102,.129),(.076,.081),True,.022)
 for s in [-1,1]:
  k=int(s>0)
  patch(lambda u,v:mix(screen(k,v),P((s*(.588-.042*v),.64+.586*v,.621-.066*v)),u),pink,9,16)

  line([shield(k,v*.738) for v in span(19)]+[cowl(k),(.546*s,1.226,.555)],.013,red)
  # Rounded rectangular polished mirrors at the top of the windscreen.
  a=P((s*.562,1.07,.773))
  b=P((s*.732,1.183,.85))
  line([a,a+X*s*.081,b-Y*.048,b],.012,gun,9)
  tube(a-X*s*.021,a+X*s*.028,.024,metal,n=14)
  box(b,(.146,.177,.052),metal,.024,rot(s*-.24,'Y'),mat='alloy')
  box(b+Z*.023,(.131,.162,.031),'dedfd6',.015,rot(s*-.24,'Y'))
  box(b-Z*.022,(.129,.161,.026),rub,.012,rot(s*-.24,'Y'))
  box(b-Z*.033,(.114,.147,.014),'8d999f',.006,rot(s*-.24,'Y'),mat='alloy')
  # Black rolled fender and side apron. Its lower edge arches separately
  # over each rear wheel. A thin cream rail returns up the front corner.
  arc=[(-1.262,-.149),(-1.189,-.162)]
  arc += [(-.849-.313*cos(t),-.238+.324*sin(t)) for t in [.207+u*(pi-.414) for u in span(41)]]
  arc += [(-.502,-.157),(-.489,-.129)]
  def apron(z):
   return section([(-1.262,.579),(-.918,.579),(-.805,.567),(-.724,.532),(-.649,.457),(-.615,.345),(-.577,.138),(-.531,-.041),(-.489,-.093)],z)[0]
  def hx(z):return .64+.018*sin((z+1.267)*pi/.782)
  loft([[(s*x,y,z) for x,y in [(.425,h),(.672,h),(.701,h+.012),(.716,h+.028),(.711,h+.05),(.66,h+.088),(.641,h+.097),(.615,h+.096),(.601,h+.029),(.577,h+.022),(.429,h+.022)]] for z,h in arc],body)
  for dx,dy,c,r in [(.709,.025,'15171c',.01),(.716,.034,'33313a',.006)]:
   line([(s*dx,h+dy,z) for z,h in arc],r,c)
  ap=[(z, min(apron(z),h+.049),apron(z)) for z,h in arc]
  loft([[(s*hx(z),lo,z),(s*hx(z),hi,z),(s*(hx(z)-.027),hi,z),(s*(hx(z)-.027),lo,z)] for z,lo,hi in ap],red)
  line([(s*hx(z),hi,z) for z,lo,hi in ap],.017,piping)
  line([(s*(hx(z)+.015),hi-.018,z) for z,lo,hi in ap],.005,inset)
  # In the photograph only the wedge above the cream coachline is pink.
  tip=[z for z,lo,hi in ap if hi>.359]
  loft([[(s*(hx(z)+dx),y,z) for dx,y in [(-.011,.359),(.005,.359),(.005,apron(z)),(-.011,apron(z))]] for z in tip],'d47e9e')
  line([(s*(hx(z)+.008),.359,z) for z in tip],.008,piping)
  for q in range(4):
   zz=-.749-.146*q
   tube((s*(hx(zz)-.015),.337,zz),(s*(hx(zz)+.012),.337,zz),.009,metal,n=8)
  for y in [.199,.234,.269]:
   box((s*.654,y,-1.1),(.017,.024,.198),inset,.007)
   box((s*.659,y+.01,-1.1),(.019,.012,.193),maroon,.005)
  box((s*.425,.013,-.886),(.045,.166,.751),red,.014)
  line([(s*.645,-.116,-.508),(s*.622,-.155,-.443),(s*.602,-.168,-.162),(s*.597,-.168,.498),(s*.581,-.141,.602)],.019,body)
  box((s*.605,-.092,.069),(.049,.032,1.051),gun,.011)
  for i in range(15):
   z=-.412+i*.063
   tube((s*.598,-.074,z),(s*.62,-.074,z+.011),.0036,'36332f',n=5)
  for z in [-.406,-.114,.322,.531]:blob((s*.626,-.092,z),(.006,.007,.007),metal,7,5)
  # Slatted divider behind the driver. Flutes in the lower kick plate
  # and thin glazed bars sit forward of the passenger grip.
  post=.047 if s>0 else -.034
  tube((s*.568,-.139,post),(s*.568,1.242,post),.014,red,n=12)
  tube((s*.568,-.159,post),(s*.568,.309,post),.026,body)
  tube((s*.56,.291,post),(s*.56,.291,.149),.023,body)
  tube((s*.59,1.189,-1.152),(s*.561,1.189,.643),.015,red)
  z0=post+.039; z1=.344
  box((s*.6,.166,(z0+z1)/2),(.034,.536,z1-z0),red,.016)
  for y in [-.05,.071,.19,.309,.43]:
   tube((s*.624,y,z0),(s*.624,y,z1),.006,inset)
   tube((s*.624,y+.007,z0),(s*.624,y+.007,z1),.005,maroon)
  for u in span(3):
   z=mix(z0,z1,u)
   tube((s*.601,.43,z),(s*.601,1.188,z),.011 if 0<u<1 else .015,red)
   for y in [.442,.783]:tube((s*.601,y-.018,z),(s*.601,y+.018,z),.016,maroon,n=8)
  for y in [.43,.783,1.177]:
   tube((s*.601,y,z0),(s*.601,y,z1),.013,red)
   tube((s*.601,y,z0),(s*.568,y,post),.011,red)
   for z in [z0,z1]:
    tube((s*.607,y,z),(s*.621,y,z),.006,gun,n=8)
  # Window in the rear quarter, upright seam, exposed fasteners.
  def side(u,v,s=s):
   z=-1.233+.063*v+u*((.499 if s>0 else .623)-.049*v)
   ripple=.005*sin(3*u+v*2)+.003*sin(11*u+v*6)
   return P((s*(hx(z)-.048*v+.016*sin(pi*v)+ripple-.011*(1-u)**6),apron(z)-.022+v*(1.22-apron(z)),z))
  frame(side,can,(.112,.121),(.052,.066),False,.01,False,'fabric')
  line([side(1,t) for t in span(13)],.013,piping)
  line([side(t,.037) for t in span(14)],.006,seam)
  for j in range(5):blob(side((j+.39)/5,.045)+X*s*.006,(.009,.012,.012),gun,8,5)
  # Gutter at the lower edge and a rolled rain lip over the tyre.
  tube((s*.616,.084,-1.204),(s*.616,.084,-.618),.011,red)
  for z in [-.634,-.802,-.968,-1.136]:
   tube((s*.593,.091,z),(s*.601,.214,z),.009,red,n=7)
  if s<0:
   for y in [.29,.567]:tube((s*.568,y,post),(s*.568,y,-.821),.014,red)
   tube((s*.571,.36,-.791),(s*.571,1.218,-.791),.012,red)

  # Front fork, exposed coils, trailing link and grab loops.
  part("Fork",(0,-.238,1.091))
  tube((s*.099,-.229,1.082),(s*.102,.301,.965),.019,gun)
  tube((s*.093,-.226,1.092),(s*.105,-.132,1.228),.023,'815536')
  # Enclosed fork on this vehicle, with a sliding rod, dust boot and collar.
  tube((s*.107,-.168,1.209),(s*.107,-.041,1.163),.021,gun,.019,12)
  tube((s*.107,-.109,1.188),(s*.107,.029,1.138),.033,body,.029,14)
  for j in range(5):
   y=-.12+.013*j
   tube((s*.107,y,1.149-.35*y),(s*.107,y+.007,1.146-.35*y),.035,'29252a',n=14)
  tube((s*.064,-.239,1.091),(s*.131,-.239,1.091),.029,metal,n=6)
  tube((s*.109,-.206,1.222),(s*.109,.121,1.11),.014,gun)
  part()
  for z in [-.297,.399]:
   if s>0 and z<0:continue
   tube((s*.444,1.224,z),(s*.444,1.262,z),.012,red)

   line([(s*.444,1.24,z),(s*.444,1.066,z-.026),(s*.444,1.044,z),(s*.444,1.066,z+.021),(s*.444,1.24,z)],.009,'d7a471')
 # On each side, folded sheet steel fills the opening below the
 # passenger bench without entering the wheel envelope.
 for s in [-1,1]:
  box((s*.464,.039,-.568),(.137,.12,.15),red,.014)
  box((s*.432,.013,-.87),(.021,.182,.758),inset,.009)
 # The covered rear doubles as engine access. Hinges and the slotted
 # door stay below the back seat frame.
 def rear(u,v):
  a=2*u-1
  return P((a*(.633-.063*v),.554+v*.644,-1.269+.062*v+.048*a**8+.003*sin(18*u+3*v)))
 for s in [-1,1]:
  k=int(s>0)
  patch(lambda u,v:mix(rear(k,v),side(0,v,s),u),can,4,22,'fabric')
  line([mix(rear(k,v),side(0,v,s),.49) for v in span(24)],.008,seam)
 frame(rear,can,(.121,.16),(.199,.264),True,.013,False,'fabric')
 stack([(0,-.166,-1.226,.621,.077,.071),(0,.087,-1.222,.643,.081,.066),(0,.546,-1.217,.63,.071,.071)],red,8)
 box((0,.548,-1.227),(1.26,.061,.11),red,.019)
 panel(0,.08,-1.3,.936,.437,.054,inset,.024)
 panel(0,.08,-1.31,.899,.405,.041,red,.024)
 welt(0,.08,-1.32,.908,.417,.048,.006,maroon)
 for q in [-1,1]:
  tube((q*.31-.052,.294,-1.309),(q*.31+.052,.294,-1.309),.013,gun)
  for k0 in range(6):
   y=-.079+.047*k0
   panel(q*.219,y,-1.329,.373,.022,.01,'160f13',.022)
   box((q*.219,y+.011,-1.329),(.371,.012,.019),maroon,.005)
  for y in [-.088,.19]:
   tube((q*.426,y,-1.29),(q*.426,y,-1.339),.009,metal,n=6)
  box((q*.555,.197,-1.283),(.135,.181,.052),body,.024)
  oval_lamp(q*.555,.196,-1.302,.046,.061)
  box((q*.551,-.233,-1.249),(.216,.183,.024),rub,.01)
  tube((0,-.238,-.849),(q*.562,-.238,-.849),.048,black)
  tube((q*.379,-.238,-.849),(q*.281,-.085,-.466),.036,black)
  tube((q*.557,-.119,-1.25),(q*.557,-.119,-1.352),.021,gun)
 tube((.241,-.174,-1.14),(.321,-.215,-1.368),.024,gun)
 tube((.32,-.215,-1.368),(.325,-.218,-1.374),.016,black)
 line([(-.62,-.117,-1.275),(-.6,-.117,-1.351),(.6,-.117,-1.351),(.62,-.117,-1.275)],.025,body)
 registration('KLE 1749',0,.407,-1.304,.394,.112)
 box((0,.485,-1.316),(.146,.036,.049),gun,.014)
 # Flat crown with three cloth seams stretched over curved bows.
 def roof(u,v):
  x=2*u-1
  y=1.317-.047*x*x-.061*x**10-.013*sin(pi*v*3)**2+.004*sin(11*u+4*v)-.02*v**6
  return P((x*(.671-.073*v**6),y,-1.234+2.307*v+(.072-.271*v)*x**8))
 patch(roof,can,40,44,'fabric')
 for k in [0,1]:
  patch(lambda u,v:mix(roof(k,u),P((roof(k,u).x,1.146+.006*cos(u*9),roof(k,u).z)),v),can,36,3,'fabric')
  line([(roof(k,t).x,1.142+.006*cos(t*9),roof(k,t).z) for t in span(36)],.008,seam)
  patch(lambda u,v:mix(roof(u,k),screen(u,1) if k else rear(u,1),v),can,36,5,'fabric')
 for v in [.012,.334,.666,.989]:
  line([roof(t,v)+Y*.002 for t in span(38)],.005,seam)
  line([roof(t,v)+Y*.001+Z*.009 for t in span(38)],.003,'9a7662')
 for v in [.331,.666]:
  line([roof(.067+.866*t,v)-Y*.021 for t in span(30)],.012,red)
 for q in [-.297,.399]:
  line([(.444*k,1.278-.015*k*k,q) for k in [2*t-1 for t in span(16)]],.011,red)
 # Rolled-up rain curtains, stitched hem, spiral cut ends, leather ties.
 for s in [-1,1]:
  def rollc(t):return P((s*(.677-.035*t**6),1.172+.017*t+.006*sin(13*t),-1.132+1.816*t))
  def cloth(t,a):
   r=.062+.002*cos(5*a+5*t)-.008*sum(math.exp(-((t-q)/.018)**2) for q in [.09,.502,.938])
   return rollc(t)+X*(s*cos(a)*r)+Y*(sin(a)*r)
  loft([[cloth(t,tau*j/26) for j in range(26)] for t in span(70)],roll,True,mat='fabric')
  line([cloth(t,-.487+.043*sin(t*10)) for t in span(60)],.004,'a68864',5)
  for end in [0,1]:
   line([rollc(end)+X*(s*cos(t*6*pi)*.061*(1-.77*t))+Y*(sin(t*6*pi)*.061*(1-.77*t))+Z*((end-.5)*.01) for t in span(59)],.004,'896d56',6)
  for q in [.09,.502,.938]:
   tube(rollc(q-.009),rollc(q+.009),.0613,seam,n=20,mat='vinyl')
   box(rollc(q)+X*s*.061,(.009,.035,.031),gun,.003)
   tube(rollc(q)+X*s*.064,rollc(q)+X*s*.069,.006,metal,n=7)
   p=rollc(q)
   top=[roof(.5+.5*s*(1-.29*t),(p.z+1.21)/2.26) for t in span(7)]
   line([p+Y*.06]+[P((a.x,a.y+.004,p.z)) for a in top],.008,seam)
   stud=P((top[-1].x,top[-1].y,p.z))
   tube(stud-Y*.011,stud+Y*.012,.014,gun,n=10)
 # Single wiper and top visor seen in the reference. The village plate
 # is fictional. The mirror and visor details are left exposed.
 line([screen(t,1)+Z*.006 for t in span(32)],.007,red)
 tube(screen(.526,.976),screen(.526,.976)+Z*.049,.018,metal)
 line([screen(.526,.976)+Z*.046,screen(.425,.413)+Z*.039],.006,gun)
 line([screen(.392+.077*t,.113+.598*t)+Z*.024 for t in span(15)],.008,rub)
 stack([(0,1.205,1.014,.512,.148,.054),(0,1.228,1.023,.535,.149,.066),(0,1.256,1.021,.524,.145,.073)],body,8)
 panel(0,1.244,1.181,.986,.096,.024,body,.036)
 welt(0,1.244,1.182,.949,.087,.022,.003,'323036')
 exists='P' in letters
 if not exists:letters['P']='06006081826303'
 script('PRIVATE  VEHICLE',0,1.244,1.185,.046,'eae7de',.65)
 if not exists:del letters['P']
 # Cream split-line plate and a folded inspection slip behind the screen.
 def paper(u,v):
  return screen(.651+.185*u,.179+.567*v-.015*u)-Z*(.022+.008*sin(pi*u)*sin(pi*v))
 patch(paper,'e5dfce',9,13,'matte')
 for i in range(12):
  h=.71-.049*i
  patch(lambda u,v:paper(.091+(.79 if i%3 else .543)*u,h+.012*v)+Z*.002,'797570',4,1,'matte')
 outline([paper(.5+.125*cos(a*tau),.852+.069*sin(a*tau)) for a in span(20)],.0018,'736973')
 panel(0,.525,1.144,.265,.109,.014,body,.048)
 panel(0,.525,1.161,.292,.124,.009,white,.022)
 script('KLE',0,.551,1.165,.04,'201519',.856)
 script('1749',0,.499,1.165,.047,'201519',.83)
 for s in [-1,1]:
  tube((s*.13,.529,1.159),(s*.13,.529,1.168),.005,gun,n=6)
 # The fixed nose carries a single recessed round lamp. The independent
 # front fork swings its separate mudguard and cable guides below.
 blob((0,.264,1.117),(.127,.12,.094),body,26,15)
 headlight(0,.268,1.176,.096)
 tube((0,.119,1.129),(0,.119,1.161),.045,'29272b',.035,24)
 tube((0,.119,1.16),(0,.119,1.169),.03,rub,n=22)
 part('Fork',(0,-.238,1.091))
 def mud(v,j):
  a=pi*(j-.5)
  q=.268+.047*cos(a)+.0025*sin(v*pi)
  t=.852+1.886*v
  return P(((.152-.029*v)*sin(a),-.238+q*sin(t),1.091+q*cos(t)+.096*(1-v)**3))
 loft([[mud(v,j) for j in span(20)] for v in span(38)],body,True,False,False)
 for k in [0,1]:
  line([mud(t,k) for t in span(38)],.006,'312e37')
  line([mud(k,t) for t in span(20)],.006,'312e37')
 line([mud(t,.5)+Y*.002 for t in span(38)],.003,'28232b')
 for x in [-.115,.115]:
  line([(x,-.224,1.092),(x,-.085,1.209),(x,-.039,1.265)],.007,gun)
 box((0,-.153,.81),(.222,.156,.021),rub)
 part()
 box((0,.023,-.719),(.837,.195,.471),red,.049)
 cushion(0,.22,-.668,1.174,'482b32',.51,True)
 for t in [-1,1]:
  tube((.129*t,.54,.622),(.152*t,.54,.622),.029,metal)
  line([(.159*t,.54,.64),(.184*t,.537,.681),(.276*t,.533,.693)],.006,metal)
  line([(.158*t,.54,.634),(.094*t,.501,.721),(.054*t,.423,.745),(0,.213,.773)],.006,black)
  tube((t*.116,-.095,.709),(t*.116,-.018,.746),.012,gun)
  box((t*.116,-.026,.742),(.091,.022,.067),rub,.008)
 box((0,.482,.719),(.187,.161,.128),body,.038)
 dial(0,.488,.646,.051,-1.01)
 box((0,.035,.229),(.668,.218,.462),'91505a',.032)
 for k in [-1,1]:
  box((k*.333,.028,.257),(.023,.149,.34),'ba6a75',.01)
  for j in range(7):
   z=.116+.047*j
   box((k*.348,.024,z),(.014,.099,.014),'934e55',.006)
  for z in [.105,.41]:tube((k*.345,.084,z),(k*.352,.084,z),.005,gun,n=7)
 cushion(0,.215,.27,.547,'593737',.39)
 tube((0,-.169,.931),(0,.543,.622),.032,gun)
 tube((-.311,.54,.622),(.311,.54,.622),.015,metal)
 for s in [-1,1]:tube((.138*s,.54,.622),(.303*s,.54,.622),.023,black)
 tube((.322,.053,.703),(.322,.542,.699),.014,gun)
 box((.333,.563,.703),(.201,.148,.123),gun,.021)
 box((.333,.58,.638),(.147,.067,.012),'f4ecd1')
 for j in range(4):box((.286+j*.032,.578,.63),(.021,.046,.007),black)
 for k0 in range(4):
  y=.569+(.011 if k0%2 else 0)
  box((.286+k0*.032,y,.625),(.016,.003,.004),white)
 tube((.427,.531,.702),(.469,.531,.702),.012,metal)
 tube((.466,.531,.702),(.466,.704,.702),.011,metal)
 box((.466,.714,.702),(.022,.091,.139),'9f3823',.008)
 occupant('Driver',0,.215,.27,'ae9376',0,True,.938)
 # The photographed vehicle has older, painted pressed-steel hubs rather
 # than bright dish covers. Sidewall height stays constant at all three.
 def painted_wheel(label,x,z,half):
  p=P((x,-.238,z))
  part(label,p)
  def lathe(seq,h,mat):
   loft([[p+X*(w*half)+(Y*sin(i*tau/52)+Z*cos(i*tau/52))*.252*r for i in range(52)] for w,r in seq],h,True,False,True,mat)
  tyre=[(-.774,.554),(-1,.704),(-.972,.825),(-.882,.893),(-.667,.962),(-.588,.982),(-.546,.965),(-.519,.979),(-.261,.999),(-.224,.979),(-.164,1)]
  lathe(tyre+[(-a,b) for a,b in tyre[::-1]],'211f23','tyre')
  rim=[(-.971,.599),(-.973,.57),(-.849,.539),(-.794,.486),(-.737,.415),(-.791,.36),(-.909,.304),(-.934,.261),(-.952,.164)]
  lathe(rim+[(-a,b) for a,b in rim[::-1]],'964345','paint')
  tube(p-X*half*.994,p+X*half*.994,.046,'6a3133',n=24)
  for s in [-1,1]:
   if x*s<0:continue
   ring(p+X*s*half*.932,Y,Z,.152,.006,'a05551',44,6)
   ring(p+X*s*half*.981,Y,Z,.17,.002,'383435',44,4)
   ring(p+X*s*half*.996,Y,Z,.194,.002,'353336',44,4)
   for i in range(5):
    a=tau*i/5
    off=Y*sin(a)+Z*cos(a)
    tube(p+X*s*half*.743+off*.113,p+X*s*half*.774+off*.113,.014,'20171c',n=9)
    q=p+off*.067
    tube(q+X*s*half*.863,q+X*s*half*1.05,.011,gun,n=6)
    tube(q+X*s*half*1.047,q+X*s*half*1.083,.007,metal,n=10)
   tube(p+X*s*half*.984,p+X*s*half*1.139,.033,'693c34',.026,n=14)
   tube(p+X*s*half*1.129,p+X*s*half*1.219,.019,gun,n=6)
  part()
 painted_wheel('Wheel0',0,1.091,.061)
 for s in [-1,1]:painted_wheel('Wheel0'+('L' if s>0 else 'R'),.553*s,-.849,.072)
 # Keep the same ground plane and boarding dimensions as the yellow
 # auto. Only the tyre vertices get isotropic scaling in the YZ plane.
 for (node,material),(verts,polys,col,smooths) in data.items():
  verts[:]=[(x*.897,y*(.925 if node.startswith('Wheel') else .956),z*.925) for x,y,z in verts]
 for node,p in pivots.items():pivots[node]=P((p.x*.897,(p.y+.49)*.925-.49,p.z*.956))
 finish('pinkauto')
