# Chetak 150, built in metres around the floor pan. Steering and rolling
# parts have separate pivots so the front tyre can spin inside a turning fork.
def scooter():
 enamel='1996be'; cyan='39b4da'; deep='166788'
 steel='999e99'; darksteel='474b49'; vinyl='282426'; seam='beaf93'; gray='878781'
 def hose(path,r,col,n=7,mat=None):
  ps=list(map(P,path));rings=[]
  for i,p in enumerate(ps):
   tangent=(ps[min(len(ps)-1,i+1)]-ps[max(i-1,0)]).normalized()
   if i==0:u,v=axes(tangent)
   else:v=tangent.cross(u).normalized();u=v.cross(tangent).normalized()
   rings.append([p+(u*cos(tau*k/n)+v*sin(tau*k/n))*r for k in range(n)])
  loft(rings,col,True,True,True,mat)
 # Tyre bead, split steel rim, stepped drum, split-rim fasteners and tread.
 def running(p,spare=False):
  p=P(p); ax=-1.*Z if spare else X; H=X if spare else Z
  def spin(rows,c,mat,n=52):
   loft([[p+ax*w+(Y*cos(t)+H*sin(t))*r for t in [tau*k/n for k in range(n)]] for w,r in rows],c,True,False,True,mat)
  profile=[(.027,.124),(.035,.137),(.043,.156),(.045,.17),(.041,.189),(.035,.199),(.026,.207),(.016,.212),(0,.214)]
  spin([(-w,r) for w,r in profile[:-1]]+profile[::-1], '242424','tyre')
  for s in (-1,1):
   spin([(s*w,r) for w,r in [(.031,.137),(.034,.138),(.034,.13),(.03,.127),(.024,.126),(.011,.109),(.009,.093),(.012,.08),(.012,.062),(.005,.044),(.004,.026)]],steel,'alloy')
   for w,r in [(.043,.16),(.045,.176),(.04,.189)]:
    ring(p+ax*(s*w),Y,H,r,.00115,'19191b',48,5)
   for j in range(5):
    a=j*tau/5
    for d,r in [(0,.08),(.55,.109)]:
     q=p+(Y*cos(a+d)+H*sin(a+d))*r+ax*s*.011
     tube(q,q+ax*(.01*s),.008,darksteel,n=6,mat='alloy')
     tube(q+ax*(.009*s),q+ax*(.012*s),.005,metal,n=6)
   if not spare:
    tube(p+ax*s*.008,p+ax*s*.052,.07,gray,.061,32,'alloy')
    tube(p+ax*s*.052,p+ax*s*.058,.045,steel,.039,28,'alloy')
    tube(p+ax*s*.058,p+ax*s*.064,.016,darksteel,.015,6,'alloy')
    ring(p+ax*s*.053,Y,Z,.054,.002,gun,30,5)
  # Narrow staggered zig-zag grooves interrupt the rubber rather than
  # bolting thick tread blocks onto a small wheel.
  for s in [-1,1]:
   for i in range(40):
    def tread(w,r,off):
     a=tau*(i+off+.26*s)/40
     return p+ax*(s*w)+(Y*cos(a)+H*sin(a))*r
    hose([tread(.003,.214,.0),tread(.016,.212,.28),tread(.025,.208,.11),tread(.037,.196,.46)],.00165,'111416',4,'tyre')
   ring(p+ax*(s*.011),Y,H,.2128,.0014,'19191b',64,4)
 for s,name in [(1,'FrontWheel'),(-1,'RearWheel')]:
  q=P((0,.214,.617*s))
  part(name,q);running(q)
 part()
 # Return spring and mounting ears of the folding centre stand. The
 # separate stand is animated by the gameplay script.
 for side in [-1,1]:
  box((side*.118,.197,.009),(.015,.032,.061),gun,.006)
  tube((side*.121,.192,.009),(side*.141,.192,.009),.009,steel,n=6)
 # Earliest Chetaks carry the engine and kickstart on the rider's right.
 box((-.112,.253,-.445),(.081,.137,.28),darksteel,.045,mat='alloy')
 for j in range(7):box((-.124,.251,-.43+.013*j),(.114,.114,.008),gray,.003,mat='alloy')
 tube((-.173,.265,-.544),(-.094,.265,-.544),.096,steel,.084,32,'alloy')
 tube((-.182,.265,-.544),(-.173,.265,-.544),.077,darksteel,n=30,mat='alloy')
 for i in range(19):
  a=tau*i/19
  tube((-.184,.265+.033*cos(a),-.544+.033*sin(a)),(-.184,.265+.074*cos(a+.24),-.544+.074*sin(a+.24)),.004,steel,n=5,mat='alloy')
 tube((-.105,.205,-.318),(-.172,.205,-.318),.018,gun)
 hose([(-.167,.205,-.318),(-.19,.196,-.283),(-.19,.215,-.217),(-.19,.246,-.155)],.012,gray,10,'alloy')
 tube((-.19,.246,-.155),(-.252,.246,-.155),.013,black)
 for i in range(6):ring((-.198-.009*i,.246,-.155),Y,Z,.013,.0019,gun,10,4)
 # Exhaust and undercarriage
 box((.106,.179,-.41),(.068,.083,.243),'353533',.038,mat='alloy')
 line([(.098,.181,-.495),(.108,.158,-.556),(.108,.149,-.587)],.018,'494642')
 for i in [-1,1]:tube((.088,.189,-.445+.092*i),(.094,.237,-.447+.092*i),.011,gun)
 hose([(-.083,.19,-.35),(-.06,.134,-.31),(.046,.134,-.293),(.099,.154,-.368)],.021,'594f42',10,'alloy')
 hose([(.109,.153,-.564),(.103,.154,-.623),(.089,.147,-.713),(.089,.135,-.752)],.017,'484744',12,'alloy')
 tube((.089,.135,-.752),(.089,.134,-.755),.013,rub,n=12)
 # Monocoque under the saddle, with separate skirts around rear tyre
 # Follow the reverse curve of the stamped frame from the floor into
 # the underside of the saddle. The rear skirt ends either side of the
 # tyre, never spanning the swept volume of the wheel.
 waist=[(.192,-.324,-.018,.076),(.223,-.342,-.002,.082),(.259,-.362,-.029,.091),(.295,-.373,-.082,.093),(.354,-.38,-.124,.104),(.419,-.365,-.141,.112),(.445,-.383,-.137,.112),(.46,-.784,-.134,.115),(.524,-.78,-.113,.125),(.59,-.746,-.065,.134),(.639,-.707,-.021,.14),(.661,-.685,-.027,.126),(.676,-.679,-.047,.112)]
 loft([rr(0,y,(a+b)/2,w,(b-a)/2,min(.079,w-.002),8) for y,a,b,w in waist],enamel)
 for s in [-1,1]:
  patch(lambda u,v:(s*(.091+.023*v),.242+.272*v,-.239-.559*u),deep,6,4)
  hose([(s*.094,.244,-.302),(s*.094,.244,-.661),(s*.094,.244,-.798)],.006,black)
  hose([(s*.074,.301,-.094),(s*.078,.36,-.142),(s*.084,.42,-.162),(s*.082,.53,-.131),(s*.078,.592,-.092),(s*.074,.631,-.057)],.003,cyan)
 tube((0,.515,-.149),(0,.515,-.099),.018,metal,n=16)
 hose([(0,.515,-.102),(0,.482,-.093),(0,.467,-.072),(0,.489,-.067)],.005,gun)
 # Engine and toolbox cowls taper to the tail. Section rows from rear
 # toward the step-through. Dark beading underlines the removable panels.
 cowl=[(-.837,.281,.005,.096),(-.814,.327,.058,.151),(-.716,.394,.132,.213),(-.589,.425,.166,.246),(-.451,.431,.174,.254),(-.351,.425,.168,.249),(-.263,.409,.156,.226),(-.20,.378,.123,.183),(-.172,.341,.076,.142),(-.159,.311,.008,.093)]
 for s in [-1,1]:
  def flank(z,a):
   y,h,width=section(cowl,z)
   return P((s*(.085+((width-.085) if cos(a)>0 else .024)*sgnpow(cos(a),.81)),y+h*sgnpow(sin(a),.78 if sin(a)>0 else .327),z))
  loft([[flank(mix(-.837,-.159,t),tau*k/40) for k in range(40)] for t in span(48)],enamel)
  hose([flank(mix(-.836,-.159,t),1.14) for t in span(44)]+[flank(-.159,a) for a in [.61,.24,-.15,-.51,-1.03]],.0072,'1b2223')
  hose([flank(mix(-.81,-.176,t),-1.405) for t in span(32)],.005,black)
  # Stamped return and rolled lower flange. The toolbox side has a
  # pressed surround instead of the removable engine cover's chrome trim.
  hose([flank(mix(-.811,-.166,u),-.93)+X*s*.002 for u in span(34)],.005,deep)
  if s<0:
   for a,off,r,col in [(.11,0,.0058,metal),(.11,.005,.0018,gun)]:
    hose([flank(mix(-.755,-.222,t),a)+X*s*off for t in span(30)],r,col)
   for j in range(5):
    b=-.03-.061*j
    z1=-.642-.008*j;z2=-.412-.008*j
    hose([flank(mix(z1,z2,t),b)+X*s*.001 for t in span(14)],.0052,'102329',7,'matte')
    hose([flank(mix(z1,z2,t),b+.023)+X*s*.003 for t in span(14)],.0035,cyan,6)
  else:
   hose([flank(-.466+.135*sgnpow(cos(a),.26),.573+.287*sgnpow(sin(a),.3))+X*.0003 for a in [i*tau/52 for i in range(53)]],.00185,'192e34')
   p=flank(-.454,.775)
   tube(p,p+X*.012,.012,metal,n=15)
   box(p+X*.013,(.003,.003,.015),rub)
   for j in range(4):
    z0=-.621+.006*j;z1=-.356-.006*j
    hose([flank(mix(z0,z1,t),-.037-.051*j)+X*.001 for t in span(17)],.005,enamel,7)
    hose([flank(mix(z0,z1,t),-.043-.051*j)+X*.003 for t in span(17)],.002,deep,6)
   ridge=[(-.265,-.37),(-.248,-.22),(-.24,-.093),(-.238,.0),(-.251,.081),(-.276,.115),(-.324,.136),(-.473,.14),(-.599,.133),(-.712,.091),(-.733,.083)]
   hose([flank(z,a)+X*.0008 for z,a in ridge],.005,enamel,8)
  # Fasteners in the cowl spring clips.
  for z in (-.73,-.227):
   pt=flank(z,1.14)
   tube(pt,pt+X*s*.009,.006,metal,n=6)
  tube((.072*s,.26,-.202),(.204*s,.26,-.202),.014,gun)
  tube((.18*s,.26,-.202),(.247*s,.26,-.202),.016,black)
 # Dual black sprung saddle pads and contrast piping.
 def seat(rows):
  def point(z,t):
   y,w,h=section(rows,z)
   return P((w*sgnpow(cos(t),.76),y+h*sgnpow(sin(t),.59),z))
  path=list(map(lambda u:mix(rows[0][0],rows[-1][0],u),span(32)))
  loft([[point(z,tau*i/32) for i in range(32)] for z in path],vinyl,mat='vinyl')
  for a in [.21,pi-.21]:hose([point(z,a) for z in path],.0023,seam)
  for z in path[5:-4:3]:
   hose([point(z,mix(.38,pi-.38,t)) for t in span(12)],.0013,'3c3838',5,'vinyl')
 for i,z in enumerate([-.56,-.204]):
  box((0,.674,z),(.181,.034,.209),black,.015)
  for s in [-1,1]:
   tube((s*.07,.66,z-.084),(s*.07,.71,z-.084),.02,gun)
   for j in range(3):ring((s*.07,.675+j*.01,z-.084),X,Z,.021,.003,metal,11,5)
 seat([(-.74,.735,.003,.004),(-.716,.731,.112,.038),(-.669,.73,.147,.054),(-.465,.729,.148,.055),(-.405,.727,.118,.049),(-.378,.723,.004,.001)])
 seat([(-.372,.738,.003,.001),(-.354,.733,.125,.044),(-.32,.73,.16,.059),(-.226,.726,.158,.054),(-.153,.724,.133,.048),(-.073,.723,.085,.048),(-.033,.725,.068,.04),(-.017,.722,.003,.002)])
 for s in [-1,1]:
  hose([(s*.132,.592,-.485),(s*.178,.684,-.594),(s*.183,.718,-.699),(s*.162,.721,-.755),(s*.059,.721,-.788),(0,.721,-.788)],.009,metal,10)
  tube((s*.115,.468,-.678),(s*.103,.621,-.894),.009,metal)
  tube((s*.059,.623,-.686),(s*.079,.744,-.891),.008,metal)
 # Saddle strap and front carrier loop, sprung seat latch and petrol cap.
 for s in (-1,1):
  hose([(s*.092,.667,-.36),(s*.104,.724,-.37),(s*.091,.79,-.367),(s*.074,.804,-.364),(0,.804,-.364)],.007,black,10)
  tube((s*.086,.686,-.372),(s*.122,.686,-.372),.011,metal,n=11)
 tube((0,.676,-.37),(0,.69,-.37),.038,gun,n=22)
 tube((0,.689,-.37),(0,.694,-.37),.031,metal,n=22)
 # Orange stalk indicators
 for s in [-1,1]:
  p=P((s*.225,.512,-.681))
  tube((s*.129,.514,-.617),p,.012,metal)
  tube((s*.153,.514,-.633),(s*.17,.513,-.645),.021,black,n=18)
  tube(p,p-Z*.028,.031,black,.035,22)
  tube(p-Z*.028,p-Z*.048,.034,'d67513',.032,22,'lens')
  blob(p-Z*.048,(.032,.032,.01),'e47d14',18,7,'lens')
  ring(p-Z*.027,X,Y,.034,.0025,metal,28)
 # Spare carrier bolts to the chrome pillion rail.
 tube((0,.731,-.856),(0,.731,-.895),.094,gun,n=26)
 for side in (-1,1):
  hose([(.107*side,.62,-.877),(.076*side,.674,-.868),(.061*side,.729,-.867)],.008,gun)
 for s in [-1,1]:
  hose([(s*.083,.719,-.779),(s*.088,.732,-.816),(s*.073,.74,-.894)],.007,metal,9)
 # Lower carrier feet bolted either side of the tail. The support rails
 # connect to the tyre cradle and follow the sloping top of the skirt.
 for s in (-1,1):
  hose([(s*.108,.47,-.718),(s*.112,.536,-.791),(s*.107,.624,-.871),(s*.089,.731,-.884)],.008,metal,9)
  hose([(s*.089,.729,-.884),(s*.079,.74,-.894),(s*.068,.731,-.88)],.01,gun)
  hose([(s*.062,.598,-.703),(s*.061,.642,-.772),(s*.067,.665,-.825),(s*.071,.731,-.86)],.007,gun)
 # Rear spare, carrier, plate and stop lamp
 running((0,.73,-.902),True)
 tube((0,.731,-.848),(0,.731,-.937),.044,gun,n=24)
 tube((0,.731,-.937),(0,.731,-.944),.026,metal,n=22)
 for j in range(3):
  a=j*tau/3
  hose([(0,.731,-.932),(.076*sin(a),.731+.076*cos(a),-.925),(.076*sin(a),.731+.076*cos(a),-.879)],.008,gun)
 stack([(0,.268,-.855,.08,.014,.012),(0,.384,-.835,.085,.028,.022),(0,.466,-.767,.105,.074,.035),(0,.541,-.729,.09,.065,.039),(0,.612,-.682,.049,.04,.033)],enamel,7)
 box((0,.354,-.854),(.159,.243,.026),deep,.009)
 box((0,.218,-.85),(.136,.116,.011),rub,.006)
 oval_lamp(0,.45,-.869,.075,.042,'ab1513',False)
 registration('KRE 1627',0,.332,-.869,.217,.076)
 box((0,.391,-.867),(.098,.033,.039),metal,.013)

 # The leg shield is a continuous die pressing with the footboard. In
 # profile it sweeps back to the rider and curls over below the headset.
 shell=[(0,.234,-.305,.113,0.),(.09,.21,-.233,.193,0.),(.16,.206,-.146,.2,0.),(.41,.206,.262,.202,0.),(.47,.217,.306,.21,-.002),(.54,.279,.336,.231,.005),(.61,.383,.377,.242,.029),(.674,.489,.437,.248,.054),(.763,.661,.488,.252,.065),(.855,.82,.468,.25,.062),(.9,.875,.456,.247,.063),(.96,.915,.45,.179,.048),(1.,.941,.444,.015,.004)]
 def shield(t,v):
  y,z,w,curve=section(shell,t)
  return P((v*w,y,z-v*v*curve))
 profiles=[0,.033,.061,.09,.115,.14,.16,.21,.31,.36,.4]+[mix(.41,1.,u) for u in span(34)]
 loft([[shield(t,mix(-1,1,u)) for u in span(24)] for t in profiles],enamel,True,False,False)
 for s in [-1,1]:
  hose([shield(t,s) for t in profiles],.0072,metal,9)
  hose([shield(t,s*.975)-Y*.002 for t in profiles],.004,'2a484f',7)
  for j in range(3):
   x=.086+j*.045
   z=-.239+j*.021
   box((s*x,.218,(.31+z)*.5),(.022,.016,.31-z),steel,.006,mat='alloy')
   box((s*x,.228,(.31+z)*.5),(.014,.012,.30-z),black,.004,mat='tyre')
   for q in [z+.015,.29]:tube((x*s,.233,q),(x*s,.235,q),.004,metal,n=8)
  # Parking stand stop
  box((s*.168,.199,.049),(.034,.016,.041),rub,.006)
 # Stiffening tunnel carries cables from the engine into the headset
 loft([[(x,y-w*(abs(x)/.069)**2,z) for x in [-.069,-.055,-.035,0,.035,.055,.069]] for z,y,w in [(-.167,.351,.058),(-.119,.341,.063),(-.083,.306,.061),(-.048,.28,.066),(.02,.273,.067),(.24,.273,.067),(.312,.281,.073),(.356,.324,.08),(.397,.391,.066),(.452,.461,.029)]],deep,True,False,False)
 for j in range(5):
  x=j*.014-.028
  hose([(x,.285-.016*abs(j-2)*.47,-.066),(x,.275-.016*abs(j-2)*.47,.02),(x,.275-.016*abs(j-2)*.47,.24),(x,.285-.016*abs(j-2)*.47,.314)],.0056,rub)
 tube((-.043,.21,.257),(-.093,.246,.24),.007,metal)
 box((-.099,.248,.247),(.055,.015,.038),gun,.006)
 # Bring the lower spine into the underside of the horn casting.
 patch(lambda u,v:(.101*(u-.5),.374+.112*v,.39+.072*v-.019*(2*u-1)**2),enamel,11,8)
 for s in [-1,1]:
  patch(lambda u,v:(s*.05,.374+.112*v,(.354+.05*v)+u*(.018+.022*v)),deep,3,6)
 # Continuous centre pressing closes the channel behind the horn.
 stack([(0,.214,.262,.039,.047,.022),(0,.334,.364,.042,.045,.025),(0,.435,.404,.051,.06,.028),(0,.486,.447,.045,.048,.024)],enamel)
 # Curved legshield horn casting and neck
 stack([(0,y,z,w,d,r) for y,z,w,d,r in [(.474,.43,.059,.065,.051),(.52,.469,.068,.076,.054),(.572,.486,.06,.071,.052),(.639,.48,.052,.06,.045),(.816,.456,.041,.051,.038),(.897,.452,.044,.053,.036),(.943,.455,.044,.046,.042)]],enamel,9)
 # Round horn has slots carried in the grille and three screw heads
 tube((0,.604,.519),(0,.604,.548),.049,rub,n=32)
 tube((0,.604,.548),(0,.604,.556),.046,metal,n=32)
 ring((0,.604,.556),X,Y,.041,.003,steel,32,6)
 for j in range(-4,5):
  y=.604+.0075*j
  hw=sqrt(.034**2-(.0075*j)**2)
  tube((-hw,y,.557),(hw,y,.557),.0026,rub,n=6)
 for a in [0,tau/3,2*tau/3]:blob((.041*sin(a),.604+.041*cos(a),.56),(.003,.003,.003),metal,6,4)
 tube((0,.837,.491),(0,.837,.514),.031,metal,n=6)
 tube((0,.837,.515),(0,.837,.516),.027,'163a56',n=6)
 script('B',0,.837,.517,.028,white,.68)
 # Record every letter on the actual curved metal surface. Independent
 # flat letter planes would disappear at the shield return.
 def on_panel(x,y,depth):
  t0=.65;t1=.92
  for _ in range(10):
   t=(t0+t1)/2
   if section(shell,t)[0]<y:t0=t
   else:t1=t
  yy,z,w,cv=section(shell,t)
  return (x,y,z-cv*(x/w)**2+depth)
 for i,letter in enumerate('CHETAK'):
  for series in letters[letter].split():
   for r,c,d in [(.0028,'141a21',.0024),(.00185,'e4dcc2',.0046)]:
    pts=[]
    for a,b in zip(series[::2],series[1::2]):
     y=.785+.0045*i+.023*(1.-int(b)/6)
     x=.078+.021*i+.014*(int(a)/8)+.007*(1.-int(b)/6)
     pts.append(on_panel(x,y,d))
    line(pts,r,c,7)
 hose([on_panel(x,.779+(x-.079)*.216,.003) for x in [.07+.01*i for i in range(15)]],.0018,metal)
 # Hinged toolbox with lock, behind the shield.
 stack([(0,.442,.35,.101,.034,.03),(0,.466,.349,.153,.071,.048),(0,.511,.353,.178,.091,.063),(0,.693,.36,.169,.091,.059),(0,.757,.369,.159,.085,.061),(0,.782,.386,.147,.068,.049),(0,.793,.39,.137,.046,.045)],enamel,8)
 # Flush curved glovebox lid with black rubber piping around the return.
 stack([(0,.462,.281,.119,.011,.009),(0,.489,.279,.152,.028,.026),(0,.528,.281,.16,.036,.034),(0,.706,.285,.153,.035,.033),(0,.745,.29,.143,.026,.022),(0,.761,.292,.119,.015,.013)],deep,7)
 stack([(0,.471,.273,.111,.018,.014),(0,.496,.264,.146,.027,.024),(0,.527,.264,.153,.033,.032),(0,.702,.268,.146,.033,.032),(0,.739,.280,.136,.028,.025),(0,.755,.289,.119,.017,.016)],enamel,7)
 tube((0,.724,.25),(0,.724,.229),.015,metal,n=15)
 box((0,.724,.229),(.003,.016,.004),rub)
 for x in [-.087,.087]:tube((x-.021,.488,.242),(x+.021,.488,.242),.006,metal)
 # Front registration on the legshield. Plate digits sized separately
 # from the much larger car plates used elsewhere in the game.
 panel(0,.705,.551,.234,.055,.007,'181b1d',.013)
 welt(0,.705,.552,.226,.048,.005,.0015,metal)
 script('KRE 1627',0,.705,.554,.03,white,.61)
 for s in [-1,1]:
  tube((s*.077,.705,.478),(s*.077,.705,.54),.005,gun)
  tube((s*.107,.705,.551),(s*.107,.705,.555),.003,metal,n=6)
 for s in [-1,1]:
  hose([(s*.059,.262,-.849),(s*.071,.267,-.822),(s*.086,.286,-.804),(s*.102,.325,-.782)],.011,deep)
  tube((s*.066,.254,-.854),(s*.066,.254,-.875),.005,metal,n=6)
  hose([(s*.205,.211,-.142),(s*.203,.204,.217),(s*.209,.221,.311),(s*.225,.26,.327)],.0055,metal,10)
 # Single-sided trailing link, brake line and ribbed shock boot.
 part('Fork',(0,.957,.455))
 tube((0,.924,.455),(0,.966,.455),.045,black,n=22)
 tube((0,.946,.455),(0,.953,.455),.046,metal,n=22)
 # The brake and spring are on the same side as the kick starter.
 hose([(0,.491,.478),(-.047,.443,.492),(-.072,.377,.517),(-.081,.23,.527)],.023,steel,14,'alloy')
 upper=P((-.078,.406,.594))
 lower=P((-.084,.233,.639))
 tube(upper,lower,.015,metal,n=16)
 tube(upper,mix(upper,lower,.2),.025,gun,n=16)
 tube(lower,mix(lower,upper,.24),.021,gray,n=16,mat='alloy')
 axis=(upper-lower).normalized()
 hose([mix(upper,lower,.185+.659*u)+(.024*cos(tau*10*u))*X+(.024*sin(tau*10*u))*axis.cross(X) for u in span(102)],.0043,metal,7)
 # Polished arm, link pivots and clamp plate.
 arm_a=P((-.087,.232,.527));arm_b=P((-.087,.214,.617))
 tube(arm_a,arm_b,.021,steel,.027,20,'alloy')
 for q in [arm_a,arm_b]:
  tube(q+X*.019,q-X*.012,.026,metal,n=23)
  tube(q-X*.012,q-X*.016,.018,gray,n=20,mat='alloy')
  tube(q-X*.016,q-X*.021,.011,metal,n=6)
 hose([(-.081,.214,.617),(-.083,.224,.634),(-.085,.24,.637)],.013,metal,12)
 hose([(-.071,.36,.538),(-.086,.312,.553),(-.119,.299,.651),(-.121,.297,.722),(-.113,.302,.762),(-.093,.261,.743),(-.08,.24,.674),(-.069,.213,.664)],.004,black)
 tube((-.068,.233,.637),(-.069,.207,.67),.007,metal)
 tube((-.054,.214,.617),(-.076,.214,.617),.017,gun,n=11)
 # Deep, rolled front mudguard. Lower edge hugs the wheel without creating
 # a solid object across the gap between wheel and fork.
 apron=[(.387,.229,.231,.01),(.400,.222,.321,.047),(.458,.239,.419,.091),(.537,.292,.479,.106),(.633,.336,.493,.109),(.736,.337,.468,.105),(.808,.328,.43,.095),(.857,.323,.391,.073),(.885,.319,.35,.043),(.891,.319,.323,.005)]
 def guard(z,t):
  a,b,w=section(apron,z)
  return P((w*sgnpow(sin(t),.814),a+(b-a)*sgnpow(cos(t),.69),z))
 patch(lambda u,v:guard(mix(.387,.891,v),pi*(.5-u)),enamel,30,48)
 for s in [-1,1]:
  hose([guard(mix(.388,.89,u),s*1.571) for u in span(42)],.0046,deep)
  hose([guard(mix(.421,.87,u),s*1.221) for u in span(42)],.0037,metal)
  hose([guard(mix(.453,.766,u),s*.65) for u in span(18)],.0027,cyan)
 box((0,.185,.388),(.127,.111,.007),rub,.004,rot(.053))
 # Curved upper edge chrome crest
 hose([(.0,.49,.65),(.0,.497,.677),(0,.489,.704),(0,.461,.753),(0,.44,.791)],.007,metal)
 # Alloy head casting, with matching cut-outs for switch blocks.
 loft([[(w*cos(t),y+h*sin(t),z) for t in [tau*i/34 for i in range(34)]] for z,w,h,y in [(.328,.034,.02,1.008),(.348,.065,.055,1.013),(.406,.088,.069,1.019),(.443,.095,.085,1.018),(.489,.09,.089,1.024),(.523,.087,.087,1.03)]],enamel)
 headlight(0,1.032,.502,.077)
 tube((0,1.032,.521),(0,1.032,.534),.087,metal,.085,38)
 ring((0,1.032,.527),X,Y,.086,.002,gun,38,6)
 # Cream-faced speedometer, needle and odometer on top of the nacelle
 tube((0,1.059,.393),(0,1.085,.393),.047,rub,n=26)
 tube((0,1.085,.393),(0,1.087,.393),.041,'ddcfab',n=30,mat='lens')
 ring((0,1.087,.393),X,Z,.043,.003,metal,28,7)
 for j in range(21):
  a=mix(-2.11,2.11,j/20)
  tube((.036*sin(a),1.088,.393+.036*cos(a)),(.03*sin(a),1.088,.393+.03*cos(a)),.001,black,n=4)
 tube((0,1.09,.393),(-.024,1.09,.383),.0016,scarlet,n=6)
 tube((0,1.088,.393),(0,1.09,.393),.005,gun,n=12)
 box((0,1.089,.407),(.024,.002,.007),black)
 for i in range(5):box((-.009+.004*i,1.09,.407),(.002,.001,.003),white)
 for s in [-1,1]:
  loft([[(s*x,y+h*sin(t),z+w*cos(t)) for t in [tau*i/24 for i in range(24)]] for x,y,z,h,w in [(.052,1.016,.437,.047,.056),(.117,1.,.426,.036,.043),(.152,.995,.412,.03,.038),(.192,.993,.396,.028,.032),(.203,.993,.393,.023,.024)]],enamel)
  tube((s*.188,.993,.396),(s*.215,.993,.392),.024,black,n=16)
  tube((s*.207,.993,.394),(s*.212,.993,.393),.026,metal,n=16)
  tube((s*.212,.993,.393),(s*.33,.993,.374),.018,rub,.017,18,mat='tyre')
  tube((s*.323,.993,.375),(s*.332,.993,.373),.02,metal,.017,14)
  for j in range(12):
   ring((s*(.216+.009*j),.993,.392-.00139*j),Y,Z,.018,.0015,black,13,4)
  box((s*.186,1.005,.368),(.032,.023,.023),black,.005)
  box((s*.186,1.006,.356),(.019,.009,.009),scarlet,.003)
  p=P((s*.17,1.001,.475))
  tube((s*.116,1.,.435),p,.014,metal,n=16)
  tube(p-Z*.018,p+Z*.02,.03,black,.037,22)
  tube(p+Z*.02,p+Z*.035,.036,'db7520',.034,22,'lens')
  ring(p+Z*.02,X,Y,.036,.0025,metal,28)
  blob(p+Z*.036,(.034,.034,.011),'ed8a13',20,8,'lens')
  hose([(s*.179,.995,.419),(s*.187,.989,.443),(s*.212,.98,.455),(s*.271,.975,.446),(s*.313,.974,.439)],.006,metal,8)
  blob((s*.313,.974,.439),(.009,.009,.009),metal,8,6)
  for j in range(-3,4):
   w=sqrt(.031**2-(.008*j)**2)
   tube(p+Z*.041-X*w+Y*(.008*j),p+Z*.041+X*w+Y*(.008*j),.0015,'f6a333',n=5,mat='lens')
  tube((s*.14,1.008,.429),(s*.14,1.046,.429),.011,gun,n=9)
  hose([(s*.14,1.041,.429),(s*.143,1.091,.431),(s*.155,1.106,.428),(s*.272,1.165,.414),(s*.316,1.184,.411)],.005,metal,9)
  blob((s*.319,1.186,.411),(.055,.055,.018),metal,24,12)
  tube((s*.319,1.186,.41),(s*.319,1.186,.395),.052,black,.053,30)
  tube((s*.319,1.186,.395),(s*.319,1.186,.393),.048,'b3c5d1',n=30,mat='alloy')
  ring((s*.319,1.186,.394),X,Y,.052,.002,metal,30,6)
 part()
 finish('scooter')
