def jeep():
 # Short CJ tub. Matching wheel suspension and engine mount in transport.gd.
 blue='315e73';rim='2b4850';canvas='968466';edge='67583f'
 # The tub floor is pinched over the axle to keep both tyres clear.
 box((0,.009,-.043),(1.417,.096,1.096),blue,.029)
 box((0,.009,-1.064),(.694,.096,.989),blue,.019)
 box((0,.009,-1.504),(1.414,.096,.107),blue,.019)
 underframe(.612,1.016,1.016,.356,-.074,True)
 for z in [-1.451,-.384,.472,1.47]:
  box((0,-.074,z),(1.229,.109,.085),gun,.008)
 box((0,.293,-1.554),(1.45,.561,.081),blue,.032)
 box((0,.301,-1.591),(.939,.461,.041),rim,.019)
 for j in range(4):box((0,.188+j*.085,-1.616),(.845,.038,.018),blue,.009)
 # Pressed CJ-3B face. The lamp ears overhang the narrower radiator apron.
 stack([(0,y,1.521,w,.046,.033) for y,w in [(-.035,.35),(.036,.372),(.078,.401),(.106,.458),(.12,.493),(.154,.505),(.209,.514),(.26,.562),(.305,.583),(.439,.584),(.477,.574),(.52,.549),(.546,.508),(.552,.48)]],blue,8)
 # The rolled apertures turn into shadow at the radiator core. Keep a metal web
 # between each opening, a painted lower flange and a lip under the hood.
 for j1 in range(7):
  x=(j1-3)*.088
  def slot(w,d):
   return [(a,b,d) for a,_,b in rr(x,0,.251,w,.162+w,w,6)]
  loft([slot(.043,1.565),slot(.041,1.573),slot(.036,1.577),slot(.033,1.575)],blue,True,False)
  loft([slot(.033,1.575),slot(.028,1.57)],'18303b',True,False)
  panel(x,.251,1.569,.059,.383,.029,'080f11',.007)
  for i in range(15):
   tube((x-.027,.088+.023*i,1.570),(x+.027,.088+.023*i,1.570),.001,'293436',n=4)
  for dx in [-.014,0,.014]:
   tube((x+dx,.069,1.571),(x+dx,.432,1.571),.0013,'202728',n=4)
 panel(0,.481,1.572,.278,.043,.007,rim)
 script('MAHINDRA',0,.481,1.576,.031,metal,.76)
 for s in [-1,1]:
  x=.715*s
  tube((s*.459,.397,1.508),(s*.459,.397,1.568),.12,rim,.113,36)
  headlight(s*.459,.397,1.544,.099)
  for rad,d,col in [(.048,1.552,metal),(.039,1.574,'e1a753')]:
   tube((s*.452,.172,d),(s*.452,.172,d+.029),rad,col,n=18)
  # Two bent guard hoops stand proud of each lens and bolt to the lamp ear.
  for ox,oy,rad,dia,distance in [(.459,.397,.113,.006,1.622),(.452,.172,.054,.004,1.612)]:
   ring((s*ox,oy,distance-.017),X,Y,rad,dia,black,40,6)
   for k in [-1,1]:
    a=s*ox+k*rad*.46
    line([(a,oy+rad*t,distance+q) for t,q in [(-.994,-.049),(-.89,-.017),(-.77,0),(.77,0),(.89,-.017),(.994,-.049)]],dia,black)
    for v in [-1,1]:
     b=oy+rad*.99*v
     tube((a,b,1.556),(a,b,distance-.04),dia*1.94,black,n=8)
     tube((a,b,distance-.041),(a,b,distance-.036),dia*1.3,gun,n=6)
  tube((s*.617,.186,-1.588),(s*.617,.186,-1.61),.064,rub,n=28)
  ring((s*.617,.186,-1.61),X,Y,.051,.006,metal,28,6)
  blob((s*.617,.186,-1.617),(.047,.047,.022),'b71511',24,12,'lens')
  for k in [-1,1]:tube((s*.617+k*.055,.186,-1.607),(s*.617+k*.055,.186,-1.62),.005,gun,n=6)
  tube((s*.617,.372,-1.588),(s*.617,.372,-1.61),.037,metal,n=22)
  tube((s*.617,.372,-1.61),(s*.617,.372,-1.619),.032,'91251a',n=22,mat='lens')
  # Tailgate chain, hinge and an outward pointing corner lashing.
  box((s*.357,.087,-1.619),(.136,.044,.017),blue,.008)
  tube((s*.291,.075,-1.635),(s*.419,.075,-1.635),.015,gun)
  line([(s*.732,.451,-1.431),(s*.766,.451,-1.48),(s*.766,.451,-1.591),(s*.703,.451,-1.64),(s*.565,.451,-1.64),(s*.553,.451,-1.591)],.011,gun)
  for k in range(8):
   a=k/7
   ring((s*(.463+.079*a),.477-.104*sin(pi*a),-1.623),X if k%2 else Z,Y,.014,.003,gun,10,4)
  # Rear tub with a real cutout around the tyre. Inner wheel box under bench.
  box((s*.509,.35,-1.022),(.41,.105,1.068),blue,.017)
  box((s*.347,.173,-1.022),(.038,.45,1.049),rim,.012)
  box((s*.514,.147,-.515),(.346,.297,.04),rim,.012)
  # Dark liner follows the real aperture above the tread.
  patch(lambda u,v:(s*(.357+.335*u),.329*sin(v*pi),-1.016-.436*cos(v*pi)),'272625',4,34,'matte')
  line0=[(-1.549,.027),(-1.442,.013)]
  line0.extend([(-1.016-.431*cos(t*pi),.007+.344*sin(t*pi)) for t in span(36)])
  line0+=[(-.471,.005),(-.314,.004)]
  loft([[(s*(.716+a),v,z) for a,v in [(-.039,y),(.007,y),(.015,y+.019),(.005,y+.036),(.006,.524),(-.001,.556),(-.032,.563),(-.056,.537)]] for z,y in line0],blue)
  line([(s*.729,y+.019,z) for z,y in line0],.008,blue)
  box((s*.625,.124,-1.472),(.198,.259,.045),rub)
  box((s*.637,-.082,-1.484),(.211,.229,.014),rub)
  box((x,.079,.048),(.061,.158,.796),blue,.026)
  box((x,.301,.499),(.069,.589,.189),blue,.029)
  box((s*.478,.273,1.041),(.064,.516,.956),blue,.013)
  # Flat steel wings with a folded outer lip and diagonal return to the footboard.
  loft([[(s*(.60+dx),y+dy,z) for dx,dy in [(-.144,0),(.132,0),(.157,-.008),(.167,-.017),(.167,-.061),(.149,-.064),(.137,-.028),(-.145,-.024)]] for z,y in [(.351,-.029),(.514,.22),(.573,.306),(.61,.335),(.645,.343),(.748,.345),(1.419,.345),(1.472,.343),(1.495,.339),(1.518,.329),(1.534,.311),(1.54,.289)]],blue)
  line([(s*.759,y,z) for z,y in [(.369,-.038),(.532,.205),(.595,.298),(.631,.324),(.678,.334),(1.418,.334),(1.47,.332),(1.49,.328),(1.508,.318),(1.521,.304)]],.007,'3e6d82')
  for z in [.669,1.431]:
   tube((s*.72,.339,z),(s*.72,.35,z),.009,gun,n=6)
  # Tapered steel cowl to meet bonnet shoulders.
  loft([[(s*a,y,z) for a,y in [(.457,.302),(w,.34),(w,.571),(w-.021,.604),(.457,.61)]] for z,w in [(.428,.71),(.559,.712),(.598,.681),(.649,.541)]],blue)
  box((s*.687,.038,.512),(.078,.396,.024),rub,.008,rot(.53))
  box((s*.722,-.042,.045),(.226,.048,.686),gun,.008)
  for i in range(9):
   tube((s*.69,-.017,-.244+i*.069),(s*.822,-.017,-.244+i*.069),.004,metal,n=5)
  for z in [-.198,.284]:
   tube((s*.49,-.084,z),(s*.815,-.066,z),.021,black)
  # Door openings bordered by exposed hinges and catches.
  part('FrontR' if s<0 else 'FrontL',(x,.301,.417))
  # Narrow steel half door with a rising forward edge.
  door=[(-.307,.453),(-.246,.418),(-.182,.388),(-.096,.374),(.174,.374),(.216,.383),(.25,.407),(.346,.535),(.374,.551),(.405,.551)]
  loft([[(x+s*d,y,z) for d,y in [(-.03,.133),(.023,.133),(.024,h-.015),(.014,h),(-.022,h),(-.03,h-.012)]] for z,h in door],blue)
  line([(x+s*.012,h,z) for z,h in door],.009,rim)
  box((.684*s,.261,.049),(.027,.199,.651),canvas,.012,mat='fabric')
  pull_bar(s*.635,.312,.068,s*.676,leather,.15,.012)
  tube((s*.735,.334,-.218),(s*.76,.334,-.218),.023,gun)
  tube((s*.762,.334,-.225),(s*.762,.334,-.106),.013,metal)
  blob((s*.762,.334,-.109),(.016,.016,.022),metal,12,7)
  part()
  for y in [.212,.37]:
   box((s*.749,y,.408),(.021,.052,.111),rim,.009)
   tube((s*.762,y-.041,.411),(s*.762,y+.041,.411),.012,metal)
   for dz in [-.041,.041]:
    tube((s*.755,y,.408+dz),(s*.764,y,.408+dz),.007,metal,n=6)
  if s<0:
   tube((s*.714,.344,-.535),(s*.752,.344,-.535),.068,rim,n=32)
   tube((s*.746,.344,-.535),(s*.77,.344,-.535),.057,gun,n=32)
   box((s*.775,.344,-.535),(.017,.022,.11),metal,.007)
  tube((x,.545,-.343),(x*.939,1.258,-.317),.021,rim)
  tube((x,.538,-1.49),(x*.939,1.254,-1.464),.022,rim)
  # Folded canvas curtain, stitched clear inset, tension line and fasteners.
  def tarpaulin(u,t):
   z=mix(-1.552+.037*t,-.281-.038*t,u)
   wave=.009*sin(10*pi*u+2*t)+.006*sin(27*u+4*t)+.003*sin(62*u-8*t)
   return P((s*(.733-.021*t-.019*t*t+wave*(1-.8*t)),.526+.775*t+.009*sin(9*u),z))
  frame(tarpaulin,canvas,(.095,.164),(.162,.313),True,.008,False,'fabric')
  for k in [0,1]:
   line([tarpaulin(k,t) for t in span(16)],.009,edge)
   line([tarpaulin(t,k) for t in span(33)],.009,edge)
  outline([tarpaulin(.142+.716*u,.287+.426*t)+X*(s*.006) for u,t in boundary((.11,.171))],.003,'c1ab89',5)
  for u in [.036,.967]:
   line([tarpaulin(u,v)+X*(s*.007) for v in span(25)],.003,'b6a483',5)
  for i in range(6):
   p=tarpaulin((i+.44)/6,.017)
   box(p+X*s*.012-Y*.022,(.017,.085,.029),edge,.007)
   blob(p+X*s*.025-Y*.04,(.007,.011,.011),metal,8,5)
  line([(s*.746,.296,-.473),(s*.787,.295,-.465),(s*.787,.295,-.332),(s*.747,.294,-.322)],.01,metal)
  # Flat windshield folded steel support and mirror stalk.
  tube((x,.529,.571),(.681*s,1.279,.447),.029,blue)
  tube((.702*s,.667,.57),(.835*s,.967,.49),.009,metal)
  blob((.84*s,.986,.486),(.063,.064,.017),gun,21,11)
  tube((.84*s,.986,.476),(.84*s,.986,.465),.057,metal,n=27)
  tube((s*.684,.664,.541),(s*.747,.664,.541),.034,rim)
  tube((s*.741,.664,.541),(s*.756,.664,.541),.013,metal,n=6)
  for z in [.755,1.367]:
   box((s*.521,.355,z),(.041,.017,.059),rim,.007)
   tube((s*.519,.344,z),(s*.535,.523,z),.01,metal)
   tube((s*.533,.491,z-.023),(s*.533,.491,z+.023),.008,metal)
   blob((s*.52,.408,z),(.021,.048,.018),rub)
  line([(s*.52,.475,.639),(s*.519,.475,1.452)],.006,rim)
  for i in range(5):
   box((s*.51,.411,.861+.036*i),(.012,.081,.014),rim,.005)
   box((s*.515,.411,.857+.036*i),(.012,.081,.008),blue,.003)
 # Instrument cowl, standing windscreen and canvas top.
 box((0,.293,.538),(1.419,.653,.124),blue,.046)
 frame(lambda u,v:(mix(-1,1,u)*(.714-.028*v),.575+v*.704,.591-.127*v),blue,(.076,.155),(.068,.185),True,.014)
 line([(-.69,.656,.583),(0,.656,.583),(.69,.656,.583)],.011,rim)
 line([(-.686,1.253,.481),(.686,1.253,.481)],.014,blue)
 for x in [-.502,.051]:
  p=P((x,1.214,.498))
  box(p,(.119,.052,.066),gun,.017)
  line([p,p+P((.102,-.281,.051))],.009,metal)
  tube(p+P((.08,-.105,.029)),p+P((.145,-.455,.086)),.009,rub)
 def canopy(u,v):
  a=2*u-1
  rounded=.046*abs(a)**8
  return (a*(.729-.018*(2*v-1)**12),1.298+.09*(1-a*a)-.026*sin(2*pi*v)**2+.005*sin(27*u+v)-.012*abs(a)**10,mix(-1.576+rounded,.512-rounded,v))
 patch(canopy,canvas,32,30,'fabric')
 for s in [0,1]:
  patch(lambda u,v:(P(canopy(s,u))-Y*v*(.071+.012*sin(17*u)) +X*(s*2-1)*.011*sin(pi*v)),canvas,44,4,'fabric')
  patch(lambda u,v:P(canopy(u,s))-Y*v*(.074+.008*sin(9*u)),canvas,32,5,'fabric')
  line([P(canopy(s,t))-Y*(.071+.012*sin(17*t)) for t in span(42)],.005,edge)
  # Return from the crowned cloth down to the flat windshield or rear hoop.
  patch(lambda u,v:mix(P(canopy(u,s))-Y*(.074+.008*sin(9*u)),P(((2*u-1)*(.676 if s else .702),1.245,.459 if s else -1.535)),v),canvas,32,3,'fabric')
  line([P(canopy(t,s))-Y*(.074+.008*sin(9*t)) for t in span(32)],.005,edge)
  line([P(canopy(s,t))-Y*(.054+.012*sin(17*t))+X*(s*2-1)*.009 for t in span(42)],.003,'b3a184')
 for v in [.011,.579,.992]:
  line([P(canopy(t,v))-Y*.019 for t in span(34)],.02,rim)
  line([P(canopy(t,v))+Y*.002 for t in span(34)],.006,edge)
  line([P(canopy(t,v-.009))+Y*.003 for t in span(34)],.003,'bca685')
 for side in [-1,1]:
  k=int(side>0)
  for u in [.081,.469,.947]:
   p=P(canopy(k,u))
   box(p+P((side*.008,-.037,0)),(.018,.073,.023),edge,.006)
   tube(p-Y*.042,p+X*side*.021-Y*.042,.009,metal)

 def curtain(u,v):
  return P(((2*u-1)*(.733-.033*v),.523+.769*v,-1.549+.014*v+.016*sin(u*17)*sin(v*pi)))
 frame(curtain,canvas,(.083,.123),(.136,.20),True,.009,False,'fabric')
 outline([curtain(.119+.762*u,.181+.638*t)-Z*.006 for u,t in boundary((.091,.13))],.003,'c1ab89')
 for side in [-1,1]:
  k=int(side>0)
  patch(lambda u,v:mix(curtain(k,v),P((side*abs(tarpaulin(0,v).x),tarpaulin(0,v).y,tarpaulin(0,v).z)),u),canvas,3,20,'fabric')
  for u in [.039,.075]:
   line([curtain(abs(k-u),v)-Z*.003 for v in span(20)],.005,edge)
 # Hood pivots on the firewall. Preserve the full open engine bay.
 part('Bonnet',(0,.602,.585))
 # The formed upper skin rolls over a short vertical skirt at each edge.
 profile=[(-1,-.095),(-1,-.05),(-.996,-.024),(-.973,.006),(-.943,.019),(-.891,.022),(-.611,.026),(0,.029),(.611,.026),(.891,.022),(.943,.019),(.973,.006),(.996,-.024),(1,-.05),(1,-.095)]
 skin=profile+[(x*.979,y-.012 if y>=-.05 else y) for x,y in reversed(profile)]
 shape=[(.597,.615,.553),(.618,.615,.552),(.725,.613,.543),(1.447,.606,.528),(1.54,.605,.524),(1.559,.601,.515),(1.567,.594,.496)]
 loft([[(q*x,y+h,z) for x,h in skin] for z,y,q in shape],blue)
 box((0,.56,1.553),(.985,.103,.03),blue,.014)
 for s in [-1,1]:
  box((s*.353,.64,.665),(.043,.018,.128),rim,.006)
  tube((s*.313,.645,.619),(s*.393,.645,.619),.013,gun)
  for p in [.667,.705]:
   tube((s*.353,.639,p),(s*.353,.653,p),.006,metal,n=6)
  box((s*.337,.644,1.328),(.079,.027,.121),rim,.008)
  box((s*.337,.665,1.328),(.064,.032,.101),black,.008)
  line([(s*q,y-.091,z) for z,y,q in shape],.007,rim)
  for z,w in [(.755,.544),(1.367,.531)]:
   tube((s*(w-.012),.53,z),(s*(w+.011),.53,z),.017,gun)
   tube((s*(w+.011),.523,z-.022),(s*(w+.011),.523,z+.022),.007,metal)
 part()
 box((0,-.071,1.635),(1.641,.129,.124),gun,.012)
 box((0,-.008,-1.618),(1.488,.103,.138),gun,.012)
 plate('KLK 512',-.069,1.706,.391)
 registration('KLK 512',0,-.002,-1.705,.394,.106)
 for side in [-1,1]:
  for x in [.42,.532]:
   tube((side*x,-.071,1.687),(side*x,-.071,1.716),.019,metal,n=6)
  # Projecting frame horns and forged front shackles
  x=side*.367
  box((x,-.061,1.519),(.089,.096,.236),rim,.007)
  box((x,-.065,1.699),(.074,.116,.022),black,.007)
  tube((x,-.057,1.705),(x,-.057,1.754),.021,gun,n=14)
  tube((x-.048,-.058,1.735),(x+.048,-.058,1.735),.011,metal,n=10)
  line([(x+.036*cos(pi*j/12),-.115-.036*sin(pi*j/12),1.738) for j in range(13)],.009,gun,8)
  for v in [-1,1]:tube((x+.036*v,-.116,1.738),(x+.036*v,-.057,1.735),.009,gun,n=8)
  cushion(.331*side,.282,.052,.529,'695842',.443)
  box((.331*side,.123,.052),(.445,.136,.33),rub,.031)
 cushion(0,.413,-1.09,.946,'695842',.411)
 dashboard(-.331,.54,.422,1.352)
 # Twin transfer-case levers; glove box clasp and instrument panel screws.
 for i in [0,1]:
  x=.096+.057*i
  tube((x,.067,.297),(x,.298,.19+i*.045),.009,gun)
  blob((x,.302,.191+i*.045),(.021,.025,.021),black)
 panel(.462,.476,.45,.365,.176,.018,rim,.019)
 welt(.462,.476,.439,.348,.158,.012,.004,gun)
 tube((.462,.532,.449),(.462,.532,.428),.012,metal)
 for x in [-.621,-.388,.196,.632]:
  tube((x,.552,.469),(x,.552,.457),.006,metal,n=6)
 # Rear carrier, spare wheel with knobbly cross tread, strapped fuel can.
 tube((.189,.456,-1.564),(.189,.456,-1.776),.125,gun)
 # Lathed spare has the road wheel's flat tread shoulders and steel dish.
 loft([[(.189+r*cos(tau*k/64),.456+r*sin(tau*k/64),z) for k in range(64)] for r,z in [(.183,-1.648),(.245,-1.62),(.293,-1.624),(.338,-1.648),(.351,-1.665),(.351,-1.773),(.338,-1.788),(.298,-1.807),(.249,-1.815),(.218,-1.809),(.178,-1.783)]],'262326',True,False,True,'tyre')
 for r in [.221,.253,.269]:ring((.189,.456,-1.814),X,Y,r,.003,'363535',40,5)
 for k in range(5):
  a=k*tau/5+.63
  p=P((.189+.154*cos(a),.456+.154*sin(a),-1.769))
  tube(p,p-Z*.009,.018,black,n=12)
 for k in range(30):
  a=k*tau/30
  box((.189+.354*cos(a),.456+.354*sin(a),-1.717),(.026,.042,.159),'272527',rot=rot(a,'Z'))
 tube((.189,.456,-1.678),(.189,.456,-1.769),.201,'acb6ac',n=44)
 ring((.189,.456,-1.77),X,Y,.191,.009,metal,40,6)
 tube((.189,.456,-1.672),(.189,.456,-1.81),.063,black)
 for k in range(5):
  a=k*tau/5
  p=P((.189+.109*cos(a),.456+.109*sin(a),-1.769))
  tube(p,p-Z*.027,.014,black,n=6)
 box((-.403,.433,-1.719),(.302,.441,.147),'50533c',.045)
 line([(-.492,.646,-1.711),(-.467,.697,-1.711),(-.315,.697,-1.711),(-.303,.644,-1.711)],.021,'525739')
 for j in [-1,1]:tube((-.403-.128*j,.262,-1.792),(-.403+.128*j,.56,-1.792),.011,'72734c')
 box((-.403,.435,-1.804),(.036,.446,.009),leather)
 box((-.403,.425,-1.813),(.055,.056,.013),gun,.005)
 box((-.403,.425,-1.821),(.035,.033,.009),leather)
 tube((-.506,.64,-1.718),(-.523,.665,-1.718),.039,'454a33',n=22)
 tube((-.523,.665,-1.718),(-.529,.674,-1.718),.044,gun,n=22)
 box((-.403,.194,-1.704),(.327,.041,.223),gun,.01)
 # Pressed steel wheels, with a stepped recess, five lug nuts and raised
 # free-wheel front hubs. The entire assembly shares its suspension node.
 for i,z in enumerate([1.016,-1.016]):
  for s in [-1,1]:
   p=P((s*.629,-.115,z))
   part('Wheel%d%s'%(i,'R' if s<0 else 'L'),p)
   axis=X*s
   def turned(profile,h,material):
    loft([[p+axis*dx+(Y*cos(tau*k/56)+Z*sin(tau*k/56))*radius for k in range(56)] for dx,radius in profile],h,True,False,True,material)
   turned([(-.076,.185),(-.095,.213),(-.099,.252),(-.092,.298),(-.079,.335),(-.062,.347),(.062,.347),(.079,.335),(.092,.298),(.099,.252),(.095,.213),(.076,.185),(-.076,.185)],'262426','tyre')
   for k in range(34):
    for v in [-1,1]:
     t=(k+.29*v)*tau/34
     box(p+X*.043*v+(Z*cos(t)-Y*sin(t))*.346,(.091,.042,.022),'262326',rot=rot(t),mat='tyre')
   for radius in [.222,.231,.274,.282]:ring(p+axis*.097,Y,Z,radius,.0026,'363436',44,5)
   turned([(-.068,.009),(-.068,.181),(-.084,.197),(.094,.202),(.101,.194),(.096,.182),(.079,.172),(.055,.157),(.051,.145),(.057,.131),(.079,.111),(.086,.102),(.086,.009)],'acb6ac','paint')
   ring(p+axis*.099,Y,Z,.192,.005,'ccd2c5',48,7)
   for n in range(5):
    t=tau*n/5
    q=p+(Y*cos(t)+Z*sin(t))*.083
    tube(q+axis*.085,q+axis*.102,.015,black,n=6)
    tube(q+axis*.102,q+axis*.107,.008,gun,n=7)
    q=p+(Y*cos(t+.63)+Z*sin(t+.63))*.143
    tube(q+axis*.047,q+axis*.062,.016,'141919',n=14)
   tube(p+axis*.076,p+axis*.105,.063,black,.057,30)
   tube(p+axis*.105,p+axis*(.141 if i==0 else .117),.046,gun,.043,28)
   if i==0:
    tube(p+axis*.14,p+axis*.147,.034,black,n=24)
    box(p+axis*.148,(.011,.049,.015),metal,.003)
 part()
 finish('jeep')
