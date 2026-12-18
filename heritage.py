def classic():
 orange='e89c25';red='8d3020';cream='f7e0af';cab='174c44'
 # Ladder frame, cross-members, half-elliptic springs, gearbox and fuel tank
 underframe(.535,2.464,1.53,.447,.066,True)
 for j in range(7):
  z=-2.401+j*.811
  near=abs(z+1.53)<.49 or abs(z-2.464)<.49
  box((0,.187,z),(.826 if near else 1.809,.153,.101),gun,.016)
 box((0,.28,.01),(.831,.121,5.111),'392e27',.021)
 box((0,.323,1.359),(1.942,.282,1.234),cab,.062)
 for s in [-1,1]:
  box((s*.774,.069,-.307),(.405,.313,1.101),'373f3d',.079)
  for dz in [-.654,.004]:
   box((s*.778,.059,dz),(.426,.337,.066),gun,.031)
  if s<0:
   tube((s*.405,-.023,-1.88),(s*.519,-.096,-2.581),.037,gun)
   tube((s*.519,-.096,-2.581),(s*.519,-.096,-2.59),.032,rub)
  box((s*.812,-.176,-2.097),(.473,.421,.044),rub)
  box((s*.939,1.21,.72),(.114,1.616,.109),cab,.021)

  # Two bolted end brackets carry the vertical handhold just aft of the
  # aperture. Cab stripes are painted on the moving panel, never the body.
  for ht in [.705,1.604]:
   tube((s*.987,ht,.735),(s*1.008,ht,.735),.034,gun,n=12)
   tube((s*1.004,ht,.735),(s*1.067,ht,.746),.018,metal,n=12)
   blob((s*1.067,ht,.746),(.018,.018,.018),metal,10,7)
  tube((s*1.067,.705,.746),(s*1.067,1.604,.746),.018,metal,n=12)
  for z in [.898,1.668]:box((s*.864,-.012,z),(.187,.147,.086),gun,.016)
  for z in [-2.11,-.944]:tube((s*.406,.323,z),(s*.422,.037,z),.023,gun)
 # Painted tailboard and corner latches
 for x in [-.961,-.714,.714,.961]:
  box((x,.892,-2.578),(.055,1.012,.062),cab,.009)
  for y in [.492,.8,1.212]:tube((x,y,-2.61),(x,y,-2.63),.02,metal,n=6)
 for y in [.512,1.288]:box((0,y,-2.58),(1.977,.038,.028),cream)
 box((0,.851,-2.578),(1.392,.308,.057),red,.018)
 marking('rear',(0,.851,-2.609),1.246,.178,cream,-1)
 registration('KLE 2604',0,.277,-2.612)
 for x in [-.521,.521]:
  box((x,.281,-2.571),(.329,.183,.064),red,.009)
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
  for j in range(4):
   box((s*(.188+.233*j),.055,-2.545),(.12,.069,.004),cream if j%2 else red)
  tube((s*.891,.916,-2.587),(s*.89,1.231,-2.598),.011,gun)
  line([(s*.887,1.179,-2.605),(s*.942,1.217,-2.666),(s*.958,1.07,-2.662)],.015,gun)
  box((s*.816,-.326,-2.123),(.449,.027,.007),cream)
 box((0,.4,-.86),(.859,.148,3.428),red,.026)
 for s in [-1,1]:
  for a,b in [(-2.574,-2.079),(-.981,.854)]:
   box((s*.731,.4,(a+b)/2),(.605,.148,b-a),red,.023)
  box((s*.731,.489,-1.53),(.605,.047,1.099),red,.012)
 for s in [-1,1]:
  for z in [-1.53,2.464]:
   if z<0:mudguard(s*.872,-.043,z,.504,.191,red,-.27,pi+.27)
   tube((0,-.03,z),(s*.843,-.03,z),.091,black)
  for j in range(4):
   box((s*.998,.579+j*.201,-.959),(.07,.171,3.194),['965437','a65731','884129','a65935'][j],.012,mat='wood')
   if s<0:box((0,.579+j*.201,-2.53),(1.931,.171,.074),oak,.013,mat='wood')
  for j in range(6):
   z=-2.492+.615*j
   box((1.051*s,.853,z),(.071,1.086,.085),teal,.012)
   for k in [0,3]:tube((1.06*s,.58+k*.201,z),(1.099*s,.58+k*.201,z),.02,metal,n=6)
  for j in range(5):
   z=-2.184+j*.615
   for k in range(3):box((s*1.036,.683+.201*k,z),(.024,.027,.557),cream)
   for k in range(2):
    tube((s*1.051,.531,z-.238+k*.48),(s*1.051,1.292,z+.228-k*.48),.011,cream)
    tube((s*1.047,.535,z-.248+k*.49),(s*1.047,1.284,z+.217-k*.46),.006,red)
   box((s*1.051,.91,z),(.042,.176,.176),cab,.013,rot(pi/4))
   tube((s*1.072,.91,z),(s*1.087,.91,z),.051,'d4892e',n=12)
  tube((s*1.051,1.371,-2.55),(s*1.051,1.371,.619),.036,cream)
  box((s*.866,.283,-2.569),(.29,.155,.046),gun,.016)
  for z in [.832,1.179]:
   line([(s*.676,.393,z),(s*.836,.277,z),(s*.846,-.103,z),(s*.971,-.103,z)],.029,gun)
  # Offset treads leave space for the shin to rise past the top board.
   tube((s*.843,-.092,z),(s*.843,-.201,z),.017,gun)
   tube((s*.843,-.197,z),(s*1.134,-.156,z),.017,gun)
  box((s*1.,-.112,1.051),(.444,.063,.694),gun,.021)
  box((s*.9565,.112,1.051),(.256,.063,.694),gun,.021)
 # Laced, uneven canvas folded over the top of the rice load.
 def cover(u,v):
  a=2*u-1;k=2*v-1
  z=-.950+k*1.517
  turn=abs(a)**10;end=abs(k)**10
  fold=.028*sin(21*u+3*sin(9*v))+.019*cos(43*v-2*a)+.016*sin(39*u+19*v)
  draw=.041*cos(5*tau*v)+.006*sin(90*v)
  height=1.863-.137*a*a-.377*turn-.346*end+.163*turn*end+fold+(draw-.044)*(.34+turn)
  return P((a*(1.013+draw*turn),height,z))
 patch(cover,'675740',56,64,'fabric')
 for k in [0,1]:
  side=2*k-1
  patch(lambda u,v:mix(cover(k,u),P((side*.968,1.062+.033*sin(u*30),-2.471+3.04*u)),v),'62553e',48,5,'fabric')
  patch(lambda u,v:mix(cover(u,k),P(((u*2-1)*.958,1.043,cover(u,k).z)),v),'675740',42,5,'fabric')
  for j in range(6):
   z=-2.49+j*.615
   ring((side*1.102,.412,z),Y,Z,.035,.008,gun,10,4)
   tube((side*1.019,.412,z),(side*1.103,.412,z),.014,gun)
  for j in range(5):
   a=P((side*1.102,.421,-2.491+j*.615))
   mid=cover(k,(j+.5)/5)
   mid=P((side*1.101,1.39,mid.z))
   line([a,mid,a+Z*.611],.012,'c7a772')
 for i in range(6):
  v=i/5
  line([(-1.091,.422,-2.49+i*.615),(-1.111,1.409,-2.49+i*.615)]+[cover(t,v)+Y*.018 for t in span(34)]+[(1.111,1.409,-2.49+i*.615),(1.091,.422,-2.49+i*.615)],.014,'b8a078')

 # Ropes cross the tail rather than ending in midair at the rear fold.
 for side in [-1,1]:
  line([(side*.933,1.267,-2.649),(side*.652,1.486,-2.539)]+[cover(.5+side*(.307-.807*t),.2*t)+Y*.023 for t in span(29)]+[(side*-1.106,1.391,-1.848)],.012,'c7a772')
 box((0,1.148,.72),(1.948,1.599,.112),cab,.046)
 box((0,.406,1.439),(1.883,.11,1.41),orange,.044)
 stack([(0,.277,2.038,.888,.248,.161),(0,.427,2.035,.965,.277,.164),(0,1.138,2.034,.968,.292,.131),(0,1.174,2.034,.952,.301,.168)],orange,9)
 # Tall, domed snout with narrow mesh infill, flared outboard wings and
 # horizontal pressed louvres. Compare the survivor KLF 3132 and the film.
 stack([(0,.099,2.755,.406,.532,.147),(0,.287,2.764,.465,.545,.133),(0,.841,2.754,.471,.547,.119),(0,1.003,2.741,.437,.545,.111),(0,1.081,2.721,.347,.528,.131),(0,1.125,2.685,.197,.524,.098),(0,1.133,2.671,.063,.52,.06)],orange,12)
 def grille(u,v):
  return P((u*(.391-.046*v**6),.179+(.867+.048*(1-u*u))*v,3.352-.053*u*u-.024*v**3))
 for a,b,c,d,h in [(-1.14,1.14,-.041,1.031,orange),(-1.018,1.018,-.01,1.003,metal),(-.982,.982,.008,.991,'1d201d')]:
  area=[grille(mix(a,b,u),mix(c,d,v)) for u,v in boundary((.123,.086))]
  rings=[[p-Z*t for p in area] for t in [.183 if a<-1.1 else .035,0]]
  if a> -1.11:rings=[[p+Z*(.006 if a<-1 else .012) for p in loop] for loop in rings]
  loft(rings,h)
 for j in range(-30,31):
  u=j*.0317
  line([grille(u,.041+.06*abs(u)**16+(.917-.104*abs(u)**16)*t)+Z*.015 for t in span(4)],.0022,'524e41',4)
 for j in range(30):
  v=.054+j*.031
  line([grille(.936*(2*t-1),v)+Z*.017 for t in span(9)],.0021,'615d51',4)
 # Turned bright ring set forward of a fine dark radiator mesh.
 for x in [-.14,.14]:
  tube((x,.59,3.343),(x,.59,3.382),.014,gun)
 ring((0,.594,3.382),X,Y,.155,.012,metal,48,9)
 for i in range(3):tube((0,.594,3.388),(.155*sin(i*tau/3),.594+.155*cos(i*tau/3),3.388),.012,metal)
 line([(0,1.124,2.292),(0,1.139,2.744),(0,1.119,3.121),(0,1.103,3.252)],.009,metal)
 # Curved bumper ends tuck back beneath the wings.
 loft([[(x,.127+dy,3.357+dz-.173*(abs(x)/1.11)**8) for dy,dz in [(-.072,-.101),(-.079,.037),(-.063,.068),(-.047,.076),(.057,.076),(.075,.063),(.086,.031),(.086,-.11)]] for x in [1.11*(2*u-1) for u in span(50)]],orange)
 for y in [.074,.18]:
  line([(x,y,3.435-.173*(abs(x)/1.11)**8) for x in [1.11*(2*u-1) for u in span(40)]],.006,cream)
 # Black enamel registration on a folded plate. Short lamp stalks
 # on the wing carry freestanding bowls, as on the preserved KLF 3132.
 panel(0,.183,3.458,.321,.259,.024,'15191a',.05)
 welt(0,.183,3.461,.309,.246,.018,.003,metal)
 script('KLE',0,.238,3.466,.079,'f6ecd6',.705)
 script('2604',0,.128,3.466,.081,'f6ecd6',.609)
 for x in [-.138,.138]:
  for y in [.173,.297]:tube((x,y,3.454),(x,y,3.47),.007,metal,n=6)
 for i in range(4):
  y=.784+.069*i
  tube((-.384,y,3.308),(-.384,y,3.32),.007,gun,n=6)
  tube((.384,y,3.308),(.384,y,3.32),.007,gun,n=6)
 for s in [-1,1]:
  x=s*.948
  # Radius varies across the fender, with a rolled lip and returned liner.
  def fender(u,dx,q):
   t=-.294+3.624*u
   return P((s*(.758+dx),-.043+q*sin(t)+.23*max(0,cos(t))**4,2.464+q*cos(t)))
  loft([[fender(u,dx,q) for dx,q in [(-.326,.53),(-.311,.622),(-.247,.668),(-.132,.677),(.093,.667),(.211,.641),(.269,.594),(.296,.543),(.301,.507),(.284,.49),(.263,.508),(.218,.555),(.123,.569),(-.144,.58)]] for u in span(48)],orange)
  line([fender(u,.301,.513) for u in span(40)],.008,cream)
  # Freestanding light nacelles follow the upper curve rather than a flat wing face.
  x0=s*.772
  tube((x0,.327,2.79),(x0,.67,2.855),.031,'393f3a',.024,n=16)
  blob((x0,.455,2.816),(.083,.052,.097),orange,16,8)
  blob((x0,.682,2.863),(.124,.124,.114),'283332',24,13)
  headlight(x0,.682,2.946,.129)
  # Rolled steel and a steel seam crossing a yellow-painted wing.
  for side in [-1,1]:
   tube((x0+side*.122,.682,2.901),(x0+side*.137,.682,2.901),.016,metal,n=6)
  for y in [.507,.555,.603]:
   ring((x0,y,2.79+(y-.327)*.19),X,Z,.029,.004,gun,12,4)
  for h in [.592,.636]:
   line([(s*.476,h,2.377),(s*.48,h,2.923),(s*.463,h,3.142)],.004,'734421')
  for a in range(6):
   z0=-2.49+.615*a
   for y in [.568,.821,1.108]:
    tube((s*1.083,y,z0),(s*1.095,y,z0),.014,'ac915c',n=6)
  for z0 in [-.65,-.45]:
   tube((s*.961,.255,z0),(s*.972,.177,z0),.016,gun)
   blob((s*.971,.178,z0),(.027,.021,.027),'494339')
  tube((s*.968,.31,3.041),(s*.968,.31,3.115),.054,metal,.049,18)
  tube((s*.968,.31,3.108),(s*.968,.31,3.14),.041,amber,.039,16,'lens')
  for i in range(4):
   y=.745+.071*i
   z=2.365+.024*i
   box((s*(.464-.006*i),y,z+.283),(.02,.029,.573),dark,.009)
   tube((s*(.474-.006*i),y+.013,z),(s*(.474-.006*i),y+.012,z+.554),.016,tint(orange,1.111),.013,7)
  for z in [2.376,3.027]:
   tube((s*.464,.612,z),(s*.477,.742,z),.009,gun)
   box((s*.468,.709,z),(.029,.043,.049),metal,.012)
  for i in range(2):tube((s*(.561+i*.13),.123,3.389),(s*(.561+i*.13),.123,3.451),.018,metal,n=6)
  # Square marker fastened where the bonnet meets the wing.
  tube((s*.686,.543,2.545),(s*.686,.743,2.545),.011,gun)
  blob((s*.686,.741,2.545),(.027,.028,.051),amber,12,8,'lens')
  tube((x,.51,1.817),(x,1.914,1.817),.041,teal)
  tube((x,1.126,2.277),(x*.937,1.953,2.151),.064,orange)
  quad((x,1.126,2.277),(x*.937,1.953,2.151),(x,1.914,1.817),(x,1.135,1.817),pane)
  part('FrontL' if s>0 else 'FrontR',(x,.77,1.817))
  box((x,.787,1.296),(.091,.692,1.021),cab,.035)
  box((x*.933,.771,1.296),(.054,.544,.931),leather,.021)
  pull_bar(s*.799,1.003,1.418,s*.86,gun,.15,.016)
  frame(lambda u,v:(x,1.102+.745*v,.822+.974*u),cab,(.06,.071),(.039,.041),False,.012)
  marking('legacy',(s*1.002,.725,1.281),.606,.159,cream,2*s)
  for y in [.523,.592]:
   box((s*1.001,y,1.296),(.016,.018,1.001),cream)
  for y in [.62,.927]:box((s*1.006,y,1.761),(.054,.069,.102),metal,.008)
  box((s*1.001,.925,1.296),(.019,.081,1.022),cream)
  # Matching outer handle with exposed lock barrel.
  pull_bar(s*1.043,1.028,.981,s*.999,metal,.11,.014)
  tube((s*.993,.986,.936),(s*1.012,.986,.936),.011,black,n=12)
  tube((x,1.093,.833),(x,1.823,.833),.046,orange)
  tube((x,1.828,.829),(x,1.828,1.796),.026,teal)
  tube((x,1.104,.829),(x,1.104,1.817),.026,metal)
  part()
  line([(s*.957,1.677,2.135),(s*1.213,1.693,2.22),(s*1.213,1.503,2.22),(s*.954,1.327,2.092)],.014,metal)
  box((s*1.215,1.592,2.213),(.138,.249,.051),black,.022)
  box((s*1.215,1.592,2.186),(.116,.228,.008),metal)
  glass_wiper(.45*s-.172,1.223,2.342,1,.176)
 for s in [-1,1]:
  frame(lambda u,v:(s*(.946-.057*v)*u,1.123+.838*v,2.34-v*.145-.033*u*u),cab,(.143,.164),(.044,.105),True,.016,True)
  tube((.014*s,1.131,2.352),(.014*s,1.951,2.209),.016,cream)
  for j in range(2):
   y=1.028+j*.053
   line([(s*.56,y,2.331),(s*.881,y,2.32),(s*.961,y,2.221),(s*.968,y,1.851)],.01,cream)

 # Shallow drip rails, divided brow, recessed hinges and corner irons.
 for s in [-1,1]:
  for x0 in [.241,.505,.769]:
   tube((s*x0,1.902,2.49),(s*x0,1.902,2.533),.008,gun,n=6)
  for z in [2.35,3.044]:
   tube((s*.47,.701,z),(s*.488,.704,z),.016,'896042',n=6)
  for y in [.281,.438]:
   line([(s*.953,y,1.81),(s*.954,y,1.987),(s*.905,y,2.254)],.006,'b67721')
  line([(s*.766,1.168,2.318),(s*.892,1.163,2.298),(s*.963,1.167,2.19)],.009,gun)
 # Sheet-steel cab roof around a shallow double crown with pressed ribs.
 stack([(0,1.862,1.491,1.016,.876,.198),(0,1.917,1.47,1.021,.869,.195),(0,1.988,1.47,.972,.811,.198),(0,2.042,1.468,.877,.728,.213),(0,2.069,1.468,.756,.657,.211),(0,2.085,1.468,.638,.571,.224),(0,2.09,1.468,.591,.535,.173)],orange,9)
 outline(rr(0,1.877,1.49,1.023,.877,.203,8),.014,cab)
 for x in [-.49,-.247,0,.247,.49]:
  line([(x,2.078,.821),(x,2.09,.964),(x,2.09,1.959),(x,2.078,2.095)],.011,tint(orange,1.058))
 box((0,1.93,2.288),(2.057,.07,.472),teal,.031,rot(.101))
 panel(0,2.147,2.305,1.948,.386,.069,red,.156)
 welt(0,2.147,2.311,1.893,.335,.067,.012,cream)
 marking('truck',(0,2.131,2.313),1.347,.198,black)
 marking('truck',(-.009,2.142,2.316),1.347,.198,cream)
 # Curved wooden name board with traditional perforated lower edge.
 panel(0,1.903,2.528,.961,.09,.018,cab,.041)
 marking('lorry',(0,1.903,2.531),.877,.059,cream)
 for j in range(19):
  x=-.954+j*.106
  blob((x,1.862,2.497),(.054,.047,.014),red if j%2==0 else cab,10,6)
  blob((x,1.86,2.513),(.015,.014,.006),cream,7,4)
 for s in [-1,1]:
  tube((.742*s,2.291,2.183),(.742*s,2.006,1.594),.014,gun)
  box((.726*s,1.936,2.352),(.141,.033,.403),red,.012)
  for j in range(3):blob((s*(.782+j*.041),2.121+.045*j,2.325),(.02,.029,.01),amber)
  tube((s*.976,1.928,2.21),(s*.976,2.318,2.21),.019,metal)
 for j in range(5):
  x=-.704+.352*j
  blob((x,1.93,2.518),(.049,.028,.026),amber,10,6,'lens')
 # The cab entrance needs an inboard seat return for the climbing knee.
 cushion(-.056,.805,1.174,1.6,dark)
 box((-.064,.497,1.129),(1.528,.241,.467),gun,.035)
 box((0,.944,1.947),(1.704,.358,.224),orange,.042)
 for s in [-1,1]:
  for h in [1.523,1.845]:
   tube((s*.92,h,.73),(s*.925,h,.855),.017,cab)
  tube((s*.893,1.741,1.092),(s*.897,1.742,1.698),.009,metal)
  box((s*.667,.048,1.483),(.224,.113,.595),gun,.026)
  box((s*.772,.241,3.053),(.447,.138,.25),orange,.06)
 dashboard(-.493,1.142,1.654,1.732)
 occupant('Driver',-.493,.805,1.174,'9bccce',3,True,.987)
 tyres(.874,[2.464,-1.53],.447,.133)
 for s in [-1,1]:wheel('WheelInner'+str(s),(s*.592,-.043,-1.53),.447,.125)
 for (name,mat),(_,_,cols,_) in data.items():
  if name.startswith('Wheel') and mat=='alloy':
   for i,c in enumerate(cols):cols[i]='304737' if c=='595954' else '776246'
 finish('classic')
def privatebus():
 red='82333e';cream='e7d7b6';trim='47272a'
 # A full-width floor would intersect the tyres at y=.78 through .89.
 # Keep the aisle continuous and trim the deck around the axles and steps.
 box((0,.472,-.815),(.916,.349,8.013),black,.089)
 box((0,.836,-.815),(.927,.111,8.083),gun)
 for s in [-1,1]:
  for a,b in [(-4.855,-3.962),(-2.878,.582),(1.518,1.591),(2.675,3.225)]+([(.582,1.518)] if s<0 else []):
   box((s*.819,.836,(a+b)/2),(.721,.111,b-a),gun)
  # Inboard skirts rise from the deck to a rolled mudguard. The outer
  # wall is open at the bottom, leaving the original thin mud flap.
  for z,start in [(-3.42,.527),(2.133,.774)]:
   box((s*(start+.459)/2,.836,z),(start-.459,.111,1.084),gun)
   arc=[(z+.542*cos(pi*u),.481+.542*sin(pi*u)) for u in span(46)]
   loft([[(s*x,y+dy,q) for x,dy in [(start,0),(1.155,0),(1.155,.014),(1.138,.025),(start,.025)]] for q,y in arc],rub)
   for (za,ya),(zb,yb) in zip(arc,arc[1:]):
    quad((s*start,ya,za),(s*start,yb,zb),(s*start,.781,zb),(s*start,.781,za),dark)
   for end in [-1,1]:
    box((s*(start+1.134)*.5,.635,z+end*.535),(1.134-start,.316,.012),rub)
 for j in range(3):
  box((1.105-j*.224,.325+.194*j,1.05),(.241,.126,.956),gun,.027)
  box((1.202-j*.224,.382+.194*j,1.05),(.032,.035,.938),ochre)
 for s in [-1,1]:
  x=s*1.19
  for z in [-3.42,2.133]:
   arch_panel(1.222,s,z,.546,.476,1.533,.347,red)
   box((s*.994,.331,z-.578),(.321,.382,.021),rub)
   line([(s*1.233,.476+.554*sin(pi*t),z+.554*cos(pi*t)) for t in span(27)],.014,black)
   tube((0,.481,z),(s*.964,.481,z),.087,gun)
   if z<0:wheel('WheelTwin'+str(s),(s*.702,.481,z),.481,.129)
   wheel('Wheel%d%s'%(int(z>0),'R' if s<0 else 'L'),(s*.987,.481,z),.481,.153)
  for a,b in [(-4.753,-3.966),(-2.874,.581),(.581,1.519),(1.519,1.587),(2.679,3.123)]:
   if a==.581 and s>0:continue
   box((x,.945,(a+b)/2),(.076,1.176,b-a),red,.012)
  for a,b in ([(-4.721,3.091)] if s<0 else [(-4.721,.581),(1.519,3.091)]):
   for y,h,c in [(1.19,.05,metal),(1.351,.067,ochre),(1.513,.121,cream),(2.445,.208,cream)]:
    box((x,y,(a+b)/2),(.09,h,b-a),c)
   tube((x,1.794,a),(x,1.794,b),.015,metal)
   tube((x,1.656,a),(x,1.656,b),.015,metal)
  edges=[-4.682,-3.867,-3.052,-2.131,-1.217,-.31,.581,1.519,2.288,3.052]
  for a,b in zip(edges,edges[1:]):
   if a==.581 and s>0:continue
   frame(lambda u,v:(x*1.012,1.541+.842*v,mix(a,b,u)),trim,(.069,.088),(.056,.063),False,.014,True)
   rectside(x,2.002,(a+b)/2,b-a-.079,.275,pane)
   if a<-.5 and abs(a+3.42)>.561:
    tube((s*1.231,.376,a),(s*1.231,1.133,a),.005,trim)
    for i in [0,1,2]:blob((s*1.231,.56+i*.229,a+.022),(.007,.01,.01),gun,7,4)
   for dz in [a+.064,b-.064]:
    tube((x*1.033,1.535,dz),(x*1.033,2.345,dz),.011,gun)
   tube((x*1.032,2.108,a),(x*1.032,2.108,b),.014,metal)
   for j in range(6):
    if j==3:continue
    blob((s*1.231,1.116,a+(b-a)*(j+.5)/6),(.007,.008,.008),metal,6,4)
   box((x,2.236,(a+b)/2),(.061,.184,b-a),trim)
   for j in range(3):box((x*1.029,2.177+j*.059,(a+b)/2),(.021,.016,b-a-.047),cream)
  for z in edges:box((x,1.989,z),(.088,.94,.061),cream,.021)
  tube((s*.443,2.346,-4.64),(s*.443,2.346,2.114),.019,metal)
  for j in range(9):
   z=-4.341+j*.731
   tube((s*.443,2.333,z),(s*.443,2.169,z),.011,black)
   ring((s*.443,2.116,z),Y,Z,.058,.01,leather,12,5)
  for z in [-4.434,-2.884,-.598,1.502]:
   tube((s*.442,.872,z),(s*.442,2.36,z),.018,metal)
  line([(s*1.194,2.218,3.018),(s*1.408,2.264,3.189),(s*1.408,1.993,3.171),(s*1.181,1.861,3.025)],.014,gun)
  box((s*1.412,2.083,3.179),(.135,.26,.058),black,.024)
  box((s*1.412,2.083,3.148),(.113,.229,.012),metal)
  box((s*1.235,.821,-1.489),(.016,.381,1.962),trim)
  box((s*1.245,.821,-1.489),(.01,.352,1.937),red)
  marking('service',(s*1.254,.821,-1.489),1.737,.143,cream,2*s)
  for y in [.652,.986]:tube((s*1.255,y,-2.441),(s*1.255,y,-.541),.008,cream)
  for z in [-4.504,-2.804,.194,2.907]:
   box((s*1.239,.54,z),(.031,.047,.118),amber,.011)

  # Solid colour skirt with pressed luggage hatches and inset handles.
  for z0,z1 in [(-4.646,-4.076),(-2.812,-1.692),(-1.673,-.541)]:
   def sidepanel(y,z,w,h,col):
    return [(s*1.232,y+b,z+a) for a,_,b in rr(0,0,0,w/2,h/2,.028,3)]
   outline(sidepanel(.612,(z0+z1)/2,z1-z0,.411,red),.005,trim,4)
   box((s*1.235,.493,(z0+z1)/2),(.021,.06,.123),trim,.01)
   tube((s*1.254,.503,(z0+z1)/2-.051),(s*1.254,.503,(z0+z1)/2+.051),.01,metal)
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
  # Front eyebrow and paired teardrop roof clearance lights.
  blob((s*.891,2.545,3.328),(.094,.042,.099),metal,13,8)
  blob((s*.891,2.546,3.395),(.066,.031,.056),amber,14,8,'lens')
 # Rope-tied luggage left by passengers. Edges of the rack remain visible.
 for z in [-4.237,-.235]:
  for y in [2.978,3.087]:
   tube((-.903,y,z),(.903,y,z),.015,cream if y>3 else gun)
  for x in [-.584,0,.584]:
   tube((x,2.892,z),(x,3.084,z),.011,gun)
 for x,z,w,d,r,c in [(-.373,-2.834,.678,1.245,.205,'765439'),(.345,-2.953,.567,.818,.278,'574632'),(.309,-2.091,.514,.742,.193,'3e5140')]:
  box((x,2.916+r/2,z),(w,r,d),c,.054,mat='vinyl')
  outline(rr(x,2.916+.65*r,z,w*.502,d*.502,.054,5),.007,'b59367')
  for q in [-1,1]:
   u=z+q*d*.282
   line([(x-w*.5,2.934,u),(x-w*.504,2.883+r,u),(x-w*.419,2.921+r,u),(x+w*.419,2.921+r,u),(x+w*.504,2.883+r,u),(x+w*.5,2.934,u)],.012,'b69058',6)
  line([(x-.085,2.95+r*.45,z+d*.5),(x-.066,2.95+r*.45,z+d*.5+.042),(x+.066,2.95+r*.45,z+d*.5+.042),(x+.085,2.95+r*.45,z+d*.5)],.014,leather)
 for offset in [-.119,.119]:
  z=-2.947+offset
  line([(-.908,3.082,z),(-.704,3.134,z),(-.198,3.146,z+.051),(.089,3.204,z+.077),(.621,3.204,z+.162),(.903,3.082,z+.202)],.009,'bf9d68')
 # A rain-streaked roll of bedding, secured by jute.
 tube((-.731,3.078,-1.123),(.684,3.078,-1.123),.167,'726c52',.158,24,'fabric')
 for x in [-.529,.491]:ring((x,3.078,-1.123),Y,Z,.163,.009,'c3aa78',24,6)
 for r in [.051,.102,.142]:
  ring((-.734,3.078,-1.123),Y,Z,r,.006,'927753',20,5)
 for end in [-1,1]:
  z=3.241 if end>0 else -4.871
  stack([(0,.369,z,1.145,.175,.171),(0,.542,z,1.222,.192,.185),(0,1.417,z,1.231,.201,.19),(0,1.521,z,1.216,.189,.181)],red,10)
  stack([(0,1.348,z,1.24,.207,.201),(0,1.397,z,1.24,.207,.201)],'dcb058',9)
  box((0,.421,z+.179*end),(2.432,.129,.189),'252528',.039)
  box((0,.386,z+.274*end),(2.195,.024,.019),gun)
  for s in [-1,1]:
   frame(lambda u,v:(s*1.127*u*(1-.024*v),1.421+v*.969,z+end*(.196-.079*v-.035*u*u)),cream if end>0 else red,(.077,.11),(.026,.04),True,.019,False)
   tube((s*1.197,1.455,z-end*.18),(s*1.197,2.406,z-end*.18),.049,cream)
   tube((s*1.09,1.455,z+end*.162),(s*1.06,2.416,z+end*.08),.037,cream)
   frame(lambda u,v:(s*mix(1.193,1.095-.032*v,u)+s*.041*sin(pi*u),1.459+v*.93,z+end*mix(-.18,.161-v*.08,u)),cream,(.088,.094),(.094,.048),True,.01)
   if end>0:
    blob((s*.918,.759,3.407),(.151,.149,.052),red,24,12)
    headlight(s*.918,.759,3.421,.115)
    glass_wiper(.489*s-.138,1.485,3.457,1,.092)
    panel(s*.937,1.029,3.459,.145,.058,.017,'e19a33',.046)
   else:
    tube((s*1.028,1.099,-5.029),(s*1.028,1.099,-5.098),.041,'ba3820',n=18,mat='lens')
    tube((s*1.128,.561,-5.032),(s*1.128,1.314,-5.032),.008,cream)
  box((0,2.433,z),(2.332,.179,.316),red,.079)
  box((0,1.474,z+.157*end),(2.302,.086,.109),cream,.039)
 # Broad rolled roof, drip mouldings and rear roof-rack ladder.
 stack([(0,2.377,-.815,1.231,4.229,.269),(0,2.478,-.815,1.238,4.224,.284),(0,2.591,-.815,1.204,4.201,.321),(0,2.698,-.815,1.09,4.15,.356),(0,2.773,-.815,.913,4.038,.471),(0,2.804,-.815,.554,3.892,.419),(0,2.805,-.815,.411,3.775,.31)],red,13)
 outline(rr(0,2.389,-.815,1.244,4.237,.271,9),.015,metal)
 # Lightly standing sheet joints follow every window bay over the curved roof.
 for z in [-4.611,-3.866,-3.053,-2.13,-1.216,-.307,.575,1.519,2.287,2.887]:
  for side in [-1,1]:
   line([(x*side,y,z) for x,y in [(0,2.806),(.554,2.805),(.739,2.792),(.913,2.774),(1.023,2.739),(1.09,2.7),(1.161,2.642),(1.205,2.591),(1.233,2.515),(1.239,2.478),(1.237,2.41)]],.006,'6c2a28',6)
 # Two shallow roof cowls ahead of the rack, positioned either side of the seam.
 for z in [.997,2.604]:
  box((0,2.812,z),(.669,.022,.374),trim,.009)
  stack([(0,2.817,z,.327,.182,.04),(0,2.851,z,.322,.18,.041),(0,2.873,z,.291,.151,.055)],red,5)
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
  for x0 in [.492,.927]:
   tube((s*x0,1.105,-5.082),(s*x0,1.105,-5.104),.03,'c73726',n=14)
 box((.701,2.158,-5.043),(.741,.188,.022),cream,.009)
 marking('route',(.701,2.158,-5.058),.643,.116,trim,-1)
 box((-.649,1.171,-5.078),(.828,.152,.023),cream)
 marking('service',(-.649,1.171,-5.093),.767,.079,red,-1)
 panel(0,2.521,3.449,1.374,.251,.049,trim,.137)
 welt(0,2.521,3.459,1.347,.231,.046,.014,metal)
 marking('route',(-.132,2.52,3.463),.817,.157,cream)
 marking('12',(.491,2.52,3.463),.153,.132,'ffc256')
 panel(0,.959,3.456,1.268,.729,.029,cream,.055)
 panel(0,.882,3.463,1.179,.491,.021,black,.022)
 for j in range(7):box((0,.656+j*.075,3.486),(1.172,.027,.038),cream,.009)
 for x in [-.579,0,.579]:box((x,.881,3.497),(.022,.509,.035),cream,.006)
 marking('bus',(0,1.219,3.464),1.071,.097,trim)
 ring((0,.92,3.519),X,Y,.078,.016,metal)
 panel(0,.373,3.535,.321,.239,.008,'ebe4d6',.027)
 script('KLE',0,.428,3.543,.077,'29271f',.704)
 script('1984',0,.318,3.543,.079,'29271f',.617)
 for s in [-1,1]:
  for x in [.464,1.058]:
   tube((s*x,.441,3.497),(s*x,.441,3.535),.015,'827766',n=6)
  for z in [-4.642,-2.827,-.401,2.976]:
   box((s*1.242,2.474,z),(.023,.04,.108),amber,.006,mat='lens')
  for j in range(5):
   z=-4.691+j*.801
   for y in [1.543,2.405]:
    tube((s*1.225,y,z),(s*1.244,y,z),.01,gun,n=7)
  for x in [.611,1.014]:
   line([(s*x,.379,3.4),(s*x,.276,3.424),(s*x,.253,3.424)],.018,'392f29')
   ring((s*x,.219,3.424),X,Y,.036,.009,gun,16,6)
  for x in [.791,1.034]:
   tube((s*x,.553,3.401),(s*x,.559,3.436),.007,metal,n=6)
 # Brow shades the windscreen. The upper route board is legible from above.
 stack([(0,2.348,3.328,1.147,.191,.121),(0,2.383,3.319,1.162,.203,.121),(0,2.423,3.301,1.142,.183,.117)],cream,9)
 line([(-1.046,2.359,3.514),(0,2.36,3.53),(1.046,2.359,3.514)],.012,gun)
 for x in [-.557,.557]:
  tube((x,2.698,3.101),(x,2.953,3.107),.016,gun)
  tube((x,2.699,2.884),(x,2.899,3.13),.013,gun)
 panel(0,2.896,3.184,1.334,.262,.037,trim,.087)
 panel(0,2.896,3.189,1.269,.222,.026,cream,.017)
 marking('line',(0,2.891,3.192),1.05,.152,trim)
 for z in [.601,1.498]:
  tube((1.132,.379,z),(1.132,2.398,z),.026,ochre)
  tube((.489,.889,z),(1.132,.615,z),.024,metal)
 part('BusDoor',(1.301,.379,1.493))
 for z in [.625,1.475]:box((1.254,.879,z),(.056,1.036,.044),cream)
 for h in [.528,1.228]:tube((1.301,h-.053,1.493),(1.301,h+.053,1.493),.016,metal,n=12)
 box((1.254,.885,1.05),(.049,1.054,.848),red,.02)
 box((1.254,1.394,1.05),(.063,.042,.899),cream,.008)
 box((1.254,1.346,1.05),(.065,.067,.885),ochre)
 private_latch(trim)
 part()
 for s in [-1,1]:
  for j in range(-2,5):
   z=-2.754+.815*j
   if s>0 and j==4:continue
   x=.761*s
   cushion(x,1.324,z,.703,teal,.579)
   for dx in [-.24,.24]:
    off=z+3.42
    y=.481+sqrt(.555**2-off**2) if abs(off)<.4 and abs(x+dx)>.527 else .877
    tube((x+dx,y,z),(x+dx,1.309,z),.029,gun)
   if j==2 or j==0 or (s<0 and j==3):
    occupant('Rider%s_%s'%(s,j),x,1.324,z,['673958','b98f4d','e1c5ab','419190','cf5544'][j+int(s>0)],(j+int(s>0))%4,False,.96)
 box((0,1.098,2.318),(1.923,.093,.549),gun,.035)
 cushion(-.642,1.359,2.346,.64,leather)
 dashboard(-.642,1.717,2.834,2.074)
 occupant('Driver',-.642,1.359,2.346,'c3a177',1,True)
 cushion(.747,1.351,2.163,.676,leather)
 occupant('Conductor',.747,1.351,2.163,'a98a5a',0)
 box((.749,1.607,2.391),(.322,.193,.101),leather,.029)
 for j in range(4):box((.643+j*.071,1.701,2.427),(.062,.101,.024),[cream,mint,'ef928a',cream][j])
 # Narrow slatted intake at the rear. Rack baggage sits under cross ties.
 for s in [-1,1]:
  for j in range(5):
   y=1.056+j*.044
   box((s*1.235,y,-4.36),(.023,.024,.552),'422928',.006)
   box((s*1.241,y+.011,-4.36),(.022,.012,.548),'9b4543',.005)
  for z in [-4.24,-2.902,-1.564,-.227]:
   for d in [-.056,.056]:tube((s*.931,2.761,z+d),(s*.931,2.804,z+d),.011,metal,n=6)
 for (name,mat),(_,_,cols,_) in data.items():
  if name.startswith('Wheel') and mat=='alloy':
   for i,c in enumerate(cols):cols[i]='60302a' if c=='595954' else '917361'
 finish('privatebus')

def private_latch(trim):
 for y in [.528,1.228]:
  box((1.286,y,1.427),(.029,.077,.153),gun,.005)
  for v in [1.371,1.433]:tube((1.295,y,v),(1.306,y,v),.009,metal,n=10)
 for x in [1.318,1.19]:
  tube((x,1.011,.714),(x,1.251,.714),.015,metal,n=12)
  for y in [1.011,1.251]:tube((x,y,.714),(1.254,y,.714),.017,gun)
 for y in [.564,.593,.909]:
  tube((1.278,y,.674),(1.278,y,1.421),.008,trim,n=8)
 box((1.281,1.154,.767),(.019,.055,.184),trim,.009)
 tube((1.295,1.154,.762),(1.295,1.154,.873),.012,metal,n=10)
