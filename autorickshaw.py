def auto():
 # One curved front screen and a stitched canopy return around the engine bay.
 body='111518';yellow='f9be17';can='c79462';seam='95582f';red='cc3e11'
 # Narrowed rear chassis clears both half-shafts. Rolled entry sills.
 box((0,-.139,.122),(1.198,.102,1.174),body,.044)
 box((0,-.096,.108),(1.156,.057,1.176),red,.024)
 box((0,-.143,-.852),(.853,.099,.855),body,.033)
 box((0,-.085,-.859),(.836,.051,.822),red,.016)
 for i in range(13):tube((-.521+i*.087,-.066,-.367),(-.521+i*.087,-.066,.656),.004,'701b12',n=4)
 # Front shield curves around the sides of the driver's footwell.
 def shield(u,v):
  a=(u*2-1)*pi*.5
  w,depth,cut=section([(0,.419,.882,.62),(.12,.526,.981,.602),(.298,.594,1.109,.6),(.606,.613,1.161,.6),(.792,.607,1.162,.616),(1,.577,1.112,.633)],v)
  x=w*sgnpow(sin(a),.827)
  z=cut+(depth-cut)*max(0,cos(a))**.677
  y=-.195+v*.816
  # Centre tunnel relieves the nose around the turning front mudguard.
  z=min(z,1.163-.424*max(0,1-(x/.216)**6)**2*max(0,1-((y+.154)/.318)**4)**2)
  return P((x,y,z))
 patch(lambda u,v:shield(u,.823*v),body,48,18)
 patch(lambda u,v:shield(u,.823+.177*v),yellow,48,6)
 line([shield(t,.823) for t in span(42)],.007,'c69024')
 def screen(u,v):
  x=2*u-1
  return P((x*mix(.57,.526,v),.598+.619*v+.015*(1-x*x),mix(1.114,.928,v)-x*x*mix(.265,.156,v)-.032*x**8))
 frame(screen,yellow,(.098,.14),(.043,.053),True,.013)
 # The Type 24 screen has two fixed glazing bars flanking its wiper.
 for u in [.225,.775]:
  line([screen(u,.054+.892*t)+Z*.004 for t in span(18)],.013,black)
  for v in [.077,.924]:tube(screen(u,v),screen(u,v)+Z*.019,.007,gun,n=8)
 # Pressed steel nose with a crown and air slots, tapering to the lamp.
 stack([(0,y,z,w,d,.023) for y,z,w,d in [(.123,1.145,.105,.064),(.218,1.153,.098,.055),(.384,1.155,.103,.044),(.403,1.151,.095,.04),(.413,1.141,.067,.027)]],body,7)
 for i in range(5):
  y=.235+.013*i
  box((0,y,1.209),(.133,.009,.01),'080909',.004)
  tube((-.066,y+.005,1.215),(.066,y+.005,1.215),.0017,gun,n=5)
 for x in [-.122,.122]:
  line([(x,.124,1.153),(.94*x,.311,1.161),(.88*x,.391,1.162)],.005,'292d30')
 for s in [-1,1]:
  k=int(s>0)
  patch(lambda u,v:mix(screen(k,v),P((s*(.581-.044*v),.598+.62*v,.631-.062*v)),u),yellow,8,12)
  patch(lambda u,v:mix(shield(mix(.5,k,u),1),screen(mix(.5,k,u),0),v),yellow,24,5)
  line([shield(k,v) for v in span(22)]+[(.581*s,.619,.631),(.54*s,1.213,.567)],.012,'422f26')
  p=shield(.5+.263*s,.742)
  angle=.76*s
  R=rot(angle,'Y')
  box(p,(.142,.073,.062),metal,.018,R)
  for q,col in [(1,'d67123'),(-1,'e3decc')]:
   box(p+R@P((q*.033*s,0,.033)),(.065,.062,.033),col,.013,R,'lens')
  for t in range(10):
   a=.011*t-.049
   tube(p+R@P((a,-.022,.05)),p+R@P((a,.022,.05)),.001,white,n=4)
  box((s*.269,.142,.116),(.029,.243,.352),red,.012)
  line([(s*.283,.238,-.034),(s*.282,.255,.008),(s*.282,.255,.245),(s*.282,.237,.291)],.009,'ed6132')
  if s<0:period_mirror(s,.551,.764,.76,.066)
  # Recessed wheel wells and a flared rain lip follow the tyre arc.
  sidearc=[(-1.27,-.177),(-1.199,-.18)]
  sidearc+=[(-.849-.319*cos(t),-.238+.327*sin(t)) for t in [.18+u*(pi-.36) for u in span(38)]]
  sidearc+=[(-.503,-.18),(-.491,-.173),(-.489,-.138)]
  # A stepped inner tub clears the cushion with a narrow raised outer lip.
  # The wheel, not a solid block through the seat, sets the minimum height.
  loft([[(s*x,y,z) for x,y in [(.417,h),(.675,h),(.686,h+.012),(.692,h+.037),(.685,.186),(.681,.295),(.668,.327),(.628,.329),(.615,.318),(.603,.121),(.594,.105),(.421,.105)]] for z,h in sidearc],body)
  for dx,dy,col,r in [(.694,.014,body,.017),(.712,.019,gun,.004),(.693,.055,body,.009)]:
   line([(s*dx,h+dy,z) for z,h in sidearc],r,col)
  # Separate flared rear wings and raised pressed-steel side steps.
  loft([[(s*x,h+dy,z) for x,dy in [(.679,.016),(.712,.011),(.732,.026),(.732,.051),(.713,.082),(.687,.104),(.678,.104)]] for z,h in sidearc],body)
  line([(s*.727,h+.056,z) for z,h in sidearc],.004,'333739')
  box((s*.53,.054,-.592),(.16,.096,.172),body,.024)
  patch(lambda u,v:(s*.45,-.155+.263*u,-1.15+.604*v),body,2,2,'matte')
  box((s*.651,.372,-.937),(.079,.121,.681),yellow,.021)
  # Round the upper return over the wheel tub. The front hem is fastened
  # into this rail on both sides, with no fabric floating over the doorway.
  loft([[(s*x,y,z) for x,y in [(.61,.319),(.691,.319),(.691,h-.008),(.681,h),(.628,h),(.612,h-.013)]] for z,h in [(-.814,.428),(-.685,.429),(-.618,.427),(-.59,.413),(-.568,.393),(-.557,.364),(-.555,.345)]],yellow)

  box((s*.425,.013,-.886),(.045,.166,.751),body,.014)
  for k0 in range(4):
   y=.166+k0*.031
   box((s*.691,y,-1.061),(.016,.021,.268),'070b0e',.007)
   box((s*.697,y+.009,-1.061),(.016,.011,.27),'35383b',.005)
  # Oval step and a slim partition. The driver has a full opening.
  line([(s*.671,-.142,-.48),(s*.662,-.176,-.412),(s*.628,-.18,-.275),(s*.602,-.18,-.02),(s*.594,-.178,.505),(s*.58,-.14,.603)],.019,body)
  line([(s*.626,-.091,-.464),(s*.602,-.103,-.29),(s*.591,-.103,.547),(s*.569,-.083,.628)],.009,metal)
  box((s*.544,-.066,.065),(.072,.018,.934),rub,.008)
  # The Type 24 passenger opening clears the near roof brace. The
  # opposite wall retains its windbreak, diagonal stay and hand loop.
  pillar=.047 if s>0 else -.034
  box((s*.575,.062,pillar),(.058,.367,.104),body,.019)
  for y in [-.095,-.065,-.035,-.005]:
   tube((s*.604,y,pillar-.042),(s*.604,y,pillar+.042),.004,'343737')
  tube((s*.568,-.139,pillar),(s*.568,1.242,pillar),.014,red)
  tube((s*.568,-.159,pillar),(s*.568,.309,pillar),.026,body)
  tube((s*.56,.291,pillar),(s*.56,.291,.149),.023,body)
  tube((s*.571,1.159,-.926),(s*.571,1.159,.526),.012,red)
  if s<0:tube((s*.572,.658,-.756),(s*.571,1.157,-.111),.011,red)
  else:tube((s*.572,.658,-.756),(s*.571,1.157,-1.102),.011,red)
  tube((s*.573,.36,-.756),(s*.573,1.245,-.756),.012,red)
  if s<0:
   for y in [.292,.628]:
    tube((s*.571,y,-.757),(s*.573,y,-.035),.014,red)
  else:
   line([(s*.636,.336,-.675),(s*.636,.44,-.696),(s*.635,.444,-.768)],.014,body)
  def side(u,v,s=s):
   ripple=.008*sin(4*u+v*2)+.005*sin(20*u+v*5)
   width=(.523-.077*v) if s>0 else (.598-.054*v)
   return P((s*(.688-.043*v+.021*sin(pi*v)+ripple-.036*(1-u)**6),.408+.788*v+.043*u*v,-1.213+.077*v+u*width))
  patch(side,can,20,16,'fabric')
  line([side(1,t) for t in span(13)],.008,seam)
  line([side(t,.037) for t in span(14)],.006,seam)
  for j in range(6):blob(side((j+.39)/6,.049)+X*s*.006,(.009,.012,.012),gun,8,5)
  # Front fork, exposed coils, trailing link and grab loops.
  part("Fork",(0,-.238,1.091))
  tube((s*.099,-.229,1.082),(s*.102,.301,.965),.019,gun)
  tube((s*.093,-.226,1.092),(s*.105,-.132,1.228),.023,'815536')
  line([(s*(.108+.031*cos(26*pi*t)),-.166+t*.201,1.203+.031*sin(26*pi*t)-.064*t) for t in span(92)],.006,metal,5)
  tube((s*.064,-.239,1.091),(s*.131,-.239,1.091),.029,metal,n=6)
  tube((s*.109,-.206,1.222),(s*.109,.121,1.11),.014,gun)
  part()
  for z in [-.297,.399]:
   if s>0 and z<0:continue
   tube((s*.444,1.224,z),(s*.444,1.294,z),.012,red)

   line([(s*.444,1.24,z),(s*.444,1.066,z-.026),(s*.444,1.044,z),(s*.444,1.066,z+.021),(s*.444,1.24,z)],.009,'d7a471')
 # Wrap the canvas and rear window around the two back corners.
 def rear(u,v):
  a=2*u-1
  return P((a*(.65-.044*v),.408+v*.782,-1.269+.069*v+.063*a**8+.006*sin(13*u+3*v)))
 for s in [-1,1]:
  k=int(s>0)
  patch(lambda u,v:mix(rear(k,v),side(0,v,s),u),can,4,22,'fabric')
  line([mix(rear(k,v),side(0,v,s),.49) for v in span(24)],.008,seam)
 frame(rear,can,(.123,.19),(.206,.295),True,.013,False,'fabric')
 # Engine access cover with recessed cooling slots and two hinges.
 stack([(0,-.176,-1.234,.651,.078,.071),(0,.087,-1.223,.687,.076,.067),(0,.34,-1.212,.68,.076,.066)],body,9)
 box((0,.37,-1.207),(1.34,.132,.152),yellow,.046)
 panel(0,.055,-1.294,.924,.432,.054,'252628',.024)
 panel(0,.055,-1.3,.897,.411,.046,body,.024)
 welt(0,.055,-1.302,.902,.421,.048,.005,gun)
 for q in [-1,1]:
  tube((q*.31-.057,.27,-1.304),(q*.31+.057,.27,-1.304),.012,gun)
  for k0 in range(6):
   y=-.097+.04*k0
   panel(q*.219,y,-1.316,.373,.022,.01,'060606',.022)
   box((q*.219,y+.011,-1.316),(.371,.012,.019),'343538',.005)
  for y in [-.099,.189]:
   tube((q*.426,y,-1.299),(q*.426,y,-1.313),.009,metal,n=6)
  box((q*.584,.173,-1.286),(.142,.197,.052),body,.024)
 tube((.241,-.174,-1.139),(.321,-.215,-1.367),.029,gun)
 tube((.319,-.215,-1.367),(.323,-.216,-1.371),.022,black)
 for s in [-1,1]:
  oval_lamp(s*.604,.174,-1.286,.051,.066)
  box((s*.55,-.252,-1.248),(.242,.209,.027),rub)
  tube((0,-.238,-.849),(s*.562,-.238,-.849),.048,black)
  tube((s*.379,-.238,-.849),(s*.281,-.085,-.466),.036,black)
 registration('KLE 2223',0,.233,-1.311,.357,.106)
 # Covered curved roof with draped edges and transverse seams.
 def roof(u,v):
  a=2*u-1
  y=1.378-.061*a*a-.131*a**8-.022*sin(3*pi*v)**2-.106*v**12*(1-a**4)-.168*(1-v)**16*(1-a**4)+.005*sin(19*u+2*v)
  return P((a*(.67-.092*v**5),y,-1.242+2.209*v+(.103-.297*v)*a**6+.034*(1-v)**12))
 patch(roof,can,36,40,'fabric')
 for k in [0,1]:
  patch(lambda u,v:mix(roof(k,u),P((roof(k,u).x,1.135+.013*cos(u*8),roof(k,u).z)),v),can,36,3,'fabric')
  line([(roof(k,t).x,1.135+.013*cos(t*8),roof(k,t).z) for t in span(32)],.009,seam)
  patch(lambda u,v:mix(roof(u,k),screen(u,1) if k else rear(u,1),v),can,36,5,'fabric')
 for v in [.012,.334,.666,.989]:line([roof(t,v)+Y*.002 for t in span(33)],.006,'a67049')
 for k in [0,1]:
  line([roof(t,k)+Z*(.008*(2*k-1)) for t in span(32)],.011,seam)
  line([roof(t,k)+Z*(.018*(2*k-1)) for t in span(32)],.005,'eac88f')
 for q in [.333,.667]:
  line([roof(.067+.866*t,q)-Y*.021 for t in span(28)],.01,red)
 for q in [-.297,.399]:
  line([(.444*k,1.304-.015*k*k,q) for k in [2*t-1 for t in span(16)]],.011,red)
 # Twin rounded scuttle ribs, solitary top-suspended wiper, front crest.
 for k in [0,1]:
  line([screen(t,k)+Z*.006 for t in span(32)],.009,body)
 tube(screen(.554,.976),screen(.554,.976)+Z*.047,.024,metal)
 line([screen(.554,.976)+Z*.046,screen(.361,.413)+Z*.04],.008,gun)
 line([screen(.267+.188*t,.106+.599*t)+Z*.028 for t in span(15)],.011,rub)
 box((0,.368,1.204),(.05,.05,.012),metal,.005,rot(.785,'Z'))
 box((0,.368,1.211),(.039,.039,.008),'295e81',.003,rot(.785,'Z'))
 script('B',0,.368,1.217,.025,white)
 panel(.193,.437,1.153,.078,.029,.005,body,.024)
 script('310',.193,.437,1.155,.023,white)

 plate('KLE 2223',.546,1.157,.347)
 # Sculpted mudguard and front lamp turn with the handlebar.
 part('Fork',(0,-.238,1.091))
 loft([[((.134*sin(a)),-.238+q*sin(t),1.091+q*cos(t)) for a,q in [(pi*j/18-pi/2,.294+.05*sin(pi*j/18)) for j in range(19)]] for t in [.196+2.651*v for v in span(36)]],body,True,False,False)
 for k in [-1,1]:
  line([(k*.134,-.237+.294*sin(t),1.091+.294*cos(t)) for t in [.196+2.651*v for v in span(36)]],.006,'252929')
 box((0,-.123,.796),(.222,.141,.023),rub)
 blob((0,.157,1.235),(.103,.099,.113),body,24,16)
 headlight(0,.153,1.292,.081)
 tube((0,.081,1.191),(0,.018,1.079),.044,gun)
 part()
 box((0,.023,-.719),(.837,.195,.471),red,.049)
 cushion(0,.22,-.668,1.174,'d8a163',.51)
 for t in [-1,1]:
  tube((.129*t,.54,.622),(.152*t,.54,.622),.029,metal)
  line([(.159*t,.54,.64),(.184*t,.537,.681),(.276*t,.533,.693)],.006,metal)
  line([(.158*t,.54,.634),(.094*t,.501,.721),(.054*t,.423,.745),(0,.213,.773)],.006,black)
  tube((t*.116,-.095,.709),(t*.116,-.018,.746),.012,gun)
  box((t*.116,-.026,.742),(.091,.022,.067),rub,.008)
 box((0,.482,.719),(.187,.161,.128),body,.038)
 dial(0,.488,.646,.051,-1.01)
 box((0,.035,.229),(.668,.218,.462),'9e2419',.032)
 cushion(0,.215,.27,.547,'c8894a',.39)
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
 occupant('Driver',0,.215,.27,'bc9057',0,True,.938)
 def painted_wheel(label,x,z,half):
  p=P((x,-.238,z))
  part(label,p)
  def lathe(seq,h,mat):
   loft([[p+X*(w*half)+(Y*sin(i*tau/52)+Z*cos(i*tau/52))*.252*r for i in range(52)] for w,r in seq],h,True,False,True,mat)
  tyre=[(-.774,.554),(-1,.704),(-.972,.825),(-.882,.893),(-.667,.962),(-.588,.982),(-.546,.965),(-.519,.979),(-.261,.999),(-.224,.979),(-.164,1)]
  lathe(tyre+[(-a,b) for a,b in tyre[::-1]],'211f23','tyre')
  rim=[(-.971,.599),(-.973,.57),(-.849,.539),(-.794,.486),(-.737,.415),(-.791,.36),(-.909,.304),(-.934,.261),(-.952,.164)]
  lathe(rim+[(-a,b) for a,b in rim[::-1]],'1c1e20','paint')
  tube(p-X*half*.994,p+X*half*.994,.046,'2b2a27',n=24)
  for s in [-1,1]:
   if x*s<0:continue
   ring(p+X*s*half*.932,Y,Z,.152,.006,'313132',44,6)
   ring(p+X*s*half*.981,Y,Z,.17,.002,'383435',44,4)
   ring(p+X*s*half*.996,Y,Z,.194,.002,'353336',44,4)
   for i in range(5):
    a=tau*i/5
    off=Y*sin(a)+Z*cos(a)
    tube(p+X*s*half*.743+off*.113,p+X*s*half*.774+off*.113,.014,'20171c',n=9)
    q=p+off*.067
    tube(q+X*s*half*.863,q+X*s*half*1.05,.011,gun,n=6)
    tube(q+X*s*half*1.047,q+X*s*half*1.083,.007,metal,n=10)
   tube(p+X*s*half*.984,p+X*s*half*1.139,.033,'252629',.026,n=14)
   tube(p+X*s*half*1.129,p+X*s*half*1.219,.019,gun,n=6)
  part()
 painted_wheel('Wheel0',0,1.091,.064)
 for s in [-1,1]:painted_wheel('Wheel0'+('L' if s>0 else 'R'),.553*s,-.849,.072)

 finish('auto')
