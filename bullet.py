# Enfield India Bullet 350. Generated with the coachwork workshop helpers.
# Dimensions are in metres, facing forward along local +Z.
def bullet():
 paint='11171a'; edge='252b2e'; brass='d7aa50'; gasket='151518'
 nickel='b4b3ac'; iron='4a4948'; rim='d3d1cc'; tread='272624'
 front=P((0,.326,.685));rear=P((0,.330,-.685));stem=P((0,.866,.417))
 def bolt(p,r=.009,side=1):
  tube(p,p+X*(.009*side),r,metal,n=6)
  tube(p-X*(.002*side),p+X*(.002*side),r*1.31,gun,n=10)
 def curve(nodes,r,c,n=7,step=3,mat=None):
  # Swept circular tube, parallel-transported binormals for tight bends.
  ps=[P(x) for x in nodes]
  if step>1:
   points=[]
   for i,(a,b) in enumerate(zip(ps,ps[1:])):
    m=(b-ps[max(i-1,0)])*.5;d=(ps[min(i+2,len(ps)-1)]-a)*.5
    for k in range(step):
     t=k/step
     points.append(mix(a,b,t*t*(3.-2.*t))+(m*(1.-t)-d*t)*(t*(1.-t)))
   ps=points+[ps[-1]]
  rows=[];u=None
  for i,p in enumerate(ps):
   axis=(ps[min(i+1,len(ps)-1)]-ps[max(i-1,0)]).normalized()
   if u is None:u=axes(axis)[0]
   v=axis.cross(u).normalized();u=v.cross(axis)
   rows.append([p+(u*cos(tau*j/n)+v*sin(tau*j/n))*r for j in range(n)])
  loft(rows,c,True,mat=mat)
 def lettering(text,p,out,h,color,aspect=.61,tilt=.0):
  chars=dict(letters,F='060080 0363',B='0600608182630384856606',D='06005081855606',G='800006868343',L='000686')
  for i,c in enumerate(text):
   for seq in chars.get(c,'').split():
    pts=[]
    for a,b in zip(seq[::2],seq[1::2]):
     along=(i-(len(text)-1)*.5)*h*aspect*1.38+h*aspect*(int(a)/8-.5)
     pts.append(p+out*along+Y*(h*(.5-int(b)/6)+along*tilt))
    curve(pts,h*.069,color,5,1)
 for f,p in enumerate((rear,front)):
  part('FrontWheel' if f else 'RearWheel',p)
  r=p.y;w=.041 if f else .046
  def revolved(seq,col,mat,n=56):
   loft([[p+X*x+(Y*cos(tau*i/n)+Z*sin(tau*i/n))*rad for x,rad in seq] for i in range(n+1)],col,True,False,True,mat)
  revolved([(x*w,.249+y*(r-.249)) for x,y in [(0,0),(.64,0),(.84,.16),(.96,.33),(1,.53),(.91,.73),(.68,.89),(.43,.96),(.2,.99),(0,1),(-.2,.99),(-.43,.96),(-.68,.89),(-.91,.73),(-1,.53),(-.96,.33),(-.84,.16),(-.64,0)]],rub,'tyre')
  revolved([(x,y) for x,y in [(-.032,.256),(-.03,.244),(-.014,.242),(-.01,.233),(.01,.233),(.014,.242),(.03,.244),(.032,.256)]],rim,'alloy')
  for s in (-1,1):
   ring(p+X*s*.029,Y,Z,.254,.0034,metal,52,5)
   for x,rrr,col in [(.83,.263,tread),(.96,.279,'37342f'),(.95,.302,tread),(.21,r-.0009,'100f0f')]:
    ring(p+X*x*w*s,Y,Z,rrr,.0015,col,56,4)
   for k in range(52):
    angle=tau*(k+.27*s)/52
    def treadpt(b,u):
     return p+X*(s*w*u)+(Y*cos(angle+b)+Z*sin(angle+b))*(r-.022*u*u+.001)
    curve([treadpt(0,.25),treadpt(.022,.56),treadpt(.015,.81)],.0024,'100f0f',4,1,'tyre')
   tube(p,p+X*s*.041,.081,gun,n=36)
   tube(p+X*s*.041,p+X*s*.056,.074,nickel,.066,32,'alloy')
   tube(p+X*s*.055,p+X*s*.067,.034,gun,.022,16)
   ring(p+X*s*.04,Y,Z,.082,.0038,metal,32,5)
   ring(p+X*s*.056,Y,Z,.059,.003,gun,28,5)
   bolt(p+X*s*.068,.014,s)
  for k in range(40):
   t=tau*k/40;s=(-1)**k;b=t+(.535 if (k%4<2) else -.535)
   d=Y*cos(t)+Z*sin(t)
   a=p+X*s*.039+(Y*cos(b)+Z*sin(b))*.079
   z=p+X*s*.006+d*.238
   tube(a,z,.00182,metal,n=5);tube(mix(a,z,.90),z,.0034,gun,n=6)
  tube(p+Y*.232,p+Y*.201,.004,gun)
  tube(p+Y*.201,p+Y*.193,.005,rub)
  if f:part('Fork',stem)
  else:part()
  # The two reference bikes have polished wings with a rolled-steel
  # edge. Keep the little rubber extension on a separate rear bracket.
  start,stop,wid=(.496,3.007,.074) if f else (1.115,3.487,.083)
  def guard(t,u,dr=0):
   return p+X*(wid*u)+(Y*sin(t)+Z*cos(t))*(.377-.041*u*u+dr)
  fractions=[-1.,-.945,-.81,-.65,-.45,-.25,0.,.25,.45,.65,.81,.945,1.]
  loft([[guard(mix(start,stop,t),u) for u in fractions]+[guard(mix(start,stop,t),u,-.005) for u in fractions[::-1]] for t in span(48)],'b1b0ab',mat='alloy')
  for s in [-1,1]:
   for u,dr,thick,col in [(1,0,.0038,metal),(.939,.001,.0017,'77776f'),(.901,.001,.0011,'ded9cc')]:
    curve([guard(mix(start,stop,t),u*s,dr) for t in span(42)],thick,col,5,1)
   for t in ([.72,2.736] if f else [1.53,2.29]):
    curve([p+X*s*(.092 if f else .086)+(Y*.054 if f else P((0,0,0))),guard(t,s*.98)],.0059,metal)
    tube(guard(t,s*.98),guard(t,s*.98)+X*s*.006,.011,gun,n=12)
    bolt(guard(t,s*.98),.008,s)
   if not f:
    tube(p+X*s*.08,p+X*s*.106,.016,metal,n=16)
   bolt(p+X*s*.103,.011,s)
  if f:
   # Old longitudinal front registration blade on the mudguard.
   loft([[(x,.688,.592), (x,.748,.591), (x,.766,.622), (x,.761,.723),(x,.74,.797),(x,.704,.846),(x,.663,.846)] for x in [-.003,.003]],paint,False)
   for s in [-1,1]:
    lettering('KLE 3427',P((s*.004,.725,.704)),Z*(-s),.026,white,.662,.06*s)
    bolt(P((.003*s,.702,.627)),.004,s)
   # Rolled rubber mudflap follows the arched trailing edge.
   for sign in [-1,1]:
    v=guard(stop-.014,.62*sign)
    tube(v-Z*.005,v+Z*.01,.005,metal,n=8)
   def flap(v,u,d):
    p=guard(stop-.019,u,.001)
    return P((p.x*(1.-.13*v),p.y-.085*v,mix(p.z,.303+.026*u*u,v)+.005*d))
   loft([[flap(v,u,d) for d in [0,1] for u in (fractions if d==0 else fractions[::-1])] for v in [0,.1,.91,1]],rub,mat='tyre')
   # The lever and brake stay are fixed to the fork, clear of the rotating drum.
   curve([(.072,.278,.741),(.081,.321,.722),(.088,.358,.709)],.0062,iron,8)
   tube((.058,.278,.741),(.087,.278,.741),.012,metal,n=8)
   curve([(.079,.354,.716),(.086,.353,.672),(.094,.413,.643)],.008,gun)
   bolt(P((.084,.362,.706)),.008,1)
  else:
   # Registration carrier straddles the rear wing and supports the lamp.
   for side_sign in [-1,1]:
    point=guard(2.635,.68*side_sign)
    curve([point,point+Y*.027,(.063*side_sign,.558,-1.004),(.063*side_sign,.491,-1.016)],.009,metal)
    bolt(point,.008,side_sign)
 # Cradle, steering head, swingarm, rear stays and adjustable suspension.
 part()
 tube((0,.758,.470),(0,.929,.386),.037,paint,n=22)
 tube((0,.865,.417),(0,.703,-.214),.026,paint,n=18)
 curve([(0,.818,.44),(0,.724,.365),(0,.355,.261),(0,.205,.179),(0,.173,.091),(0,.176,-.158),(0,.239,-.243),(0,.397,-.251),(0,.704,-.213)],.022,paint,14)
 tube((-.1,.354,-.247),(.10,.354,-.247),.033,paint,n=14)
 for s in [-1,1]:
  curve([(0,.693,-.17),(s*.09,.681,-.303),(s*.10,.675,-.543),(s*.102,.704,-.714),(s*.096,.663,-.828),(.067*s,.636,-.889)],.014,paint,10)
  # Seat base joins the frame cross-members and wing bracket.
  curve([(.075*s,.667,-.229),(.105*s,.683,-.332),(.122*s,.699,-.463),(.125*s,.73,-.559),(.122*s,.738,-.751),(.083*s,.756,-.812)],.014,paint,11)
  for z in [-.313,-.492,-.64,-.792]:
   tube((s*.082,.67,z),(s*.092,.744,z),.016,gun,n=13)
  tube((s*.029,.691,-.791),(s*.09,.735,-.791),.014,paint,n=12)
  # Welded rear hoop under the grab rail and its mounting bolt.
  curve([(.096*s,.68,-.741),(.13*s,.741,-.804),(.121*s,.779,-.857),(0,.793,-.882)],.012,metal,11)
  bolt(P((s*.126,.739,-.784)),.01,s)
  curve([(.063*s,.676,-.243),(.097*s,.666,-.341),(.097*s,.665,-.42),(.104*s,.674,-.53)],.013,paint)
  tube((s*.09,.67,-.51),(s*.074,.315,-.239),.014,paint)
  curve([(s*.08,.354,-.244),(s*.105,.323,-.452),(s*.105,.329,-.698)],.018,paint,10)
  u=P((s*.109,.348,-.65));v=P((s*.104,.674,-.53))
  for e in [u,v]:
   tube(e-X*.012,e+X*.012,.022,paint,n=13)
   bolt(e+X*s*.013,.011,s)
  tube(u,v,.012,metal,n=12)
  for aa,bb,rad,col in [(.06,.19,.022,gun),(.145,.207,.028,metal),(.2,.63,.018,gun),(.53,.94,.030,metal),(.495,.54,.031,gun),(.537,.569,.031,metal)]:
   tube(mix(u,v,aa),mix(u,v,bb),rad,col,n=18)
  d=(v-u).normalized().cross(X)
  curve([mix(u,v,.19+.367*t)+(X*cos(10*tau*t)+d*sin(10*tau*t))*.023 for t in span(93)],.0042,metal,6,1)
  # Passenger rests and rider rests.
  tube((s*.052,.283,-.02),(s*.253,.273,-.020),.013,iron,n=10,mat='alloy')
  tube((s*.156,.273,-.020),(s*.251,.273,-.020),.021,rub,n=15,mat='tyre')
  for j in range(10):
   ring((s*(.161+j*.0095),.273,-.020),Y,Z,.021,.0016,'393634',12,4)
  tube((s*.064,.322,-.432),(s*.17,.31,-.432),.011,metal)
  tube((s*.103,.316,-.432),(s*.17,.31,-.432),.018,rub,n=10)
 # Smooth rolled cushion with edge piping and a pillion strap.
 seat=[(-.85,.848,.036,.071),(-.834,.874,.105,.129),(-.788,.887,.141,.151),(-.663,.888,.148,.153),(-.579,.892,.149,.155),(-.526,.883,.148,.154),(-.445,.826,.143,.130),(-.38,.804,.14,.119),(-.321,.794,.136,.112),(-.247,.800,.122,.11),(-.141,.807,.098,.111),(-.075,.817,.084,.108),(-.057,.821,.051,.084),(-.051,.822,.015,.054)]
 def pad(t,b,ext=0):
  z=mix(seat[0][0],seat[-1][0],t);y,a,h=section(seat,z)
  return P(((a+ext)*sgnpow(cos(b),.54),y-h*.5+(h*.5+ext)*sgnpow(sin(b),.61),z))
 loft([[pad(t,tau*j/28) for j in range(28)] for t in span(42)],'292727',mat='vinyl')
 for s in [-1,1]:
  for b,th,col in [(.762,.0025,'948875'),(.68,.002,'161414'),(-.62,.0035,'171515')]:
   curve([pad(t,b if s==1 else pi-b,.0009) for t in span(37)],th,col,6,1)
  curve([(s*.095,.699,-.546),(s*.167,.748,-.641),(s*.177,.801,-.808),(s*.132,.818,-.884),(0,.82,-.892)],.010,metal,9)
  for z in [-.72,-.555,-.48,-.378,-.239,-.14]:
   bolt(pad((z+.85)/.799,-.47 if s==1 else pi+.47,.001),.0045,s)
 loft([[pad(t,tau*j/28,.005) for j in range(28)] for t in [.432,.439,.466,.474]],'171516',mat='vinyl')
 # Double-stitched vinyl edge, grab strap and floor of the seat pan.
 for s in [-1,1]:
  for j in range(19):
   t=.046+j*.049
   curve([pad(t,-.29 if s==1 else pi+.29,.001),pad(t+.024,-.29 if s==1 else pi+.29,.001)],.00089,'51483e',4,1)
  curve([(s*.127,.717,-.47),(s*.148,.718,-.480),(s*.158,.731,-.502),(s*.158,.727,-.551),(s*.118,.7,-.555)],.007,metal,8)
 # Separate pressed fuel tank. Paired gold lines follow the stamped surface.
 tank=[(-.099,.77,.021,.019),(-.078,.768,.064,.049),(-.036,.778,.097,.077),(.038,.797,.132,.107),(.155,.816,.159,.127),(.207,.818,.159,.131),(.26,.818,.148,.127),(.302,.815,.125,.114),(.32,.811,.108,.099),(.338,.811,.076,.065),(.351,.81,.021,.025)]
 def skin(z,a,s,ext=0):
  y,w,h=section(tank,z)
  return P((s*(w+ext)*sgnpow(cos(a),.82),y+(h+ext)*sgnpow(sin(a),.88),z))
 loft([[skin(mix(-.099,.351,t),tau*k/44,1) for k in range(44)] for t in span(45)],paint)
 for s in [-1,1]:
  for w,h,th,col in [(.199,.98,.0026,brass),(.193,.926,.0011,'e4c465')]:
   curve([skin(.13+w*cos(b),h*sin(b)+.077,s,.0012) for b in [tau*j/80 for j in range(81)]],th,col,5,1)
  # Ribbed rubber knee protector and stamped Enfield flash.
  def knee(rad,b):
   return skin(.012+.063*rad*cos(b),-.068+.418*rad*sin(b),s,.005+.004*(1.-rad*rad))
  loft([[knee(k*.99+.01,tau*j/27) for j in range(27)] for k in span(4)],'2a2826',mat='tyre')
  for i in range(-6,7):
   dx=i/7;dy=sqrt(1-dx*dx)*.929
   curve([knee(sqrt(dx*dx+t*t),atan2(t,dx))+X*s*.001 for t in [-dy,-dy*.5,0,dy*.5,dy]],.0022,'161513',5,1)
  def flash(u,v):
   return skin(.197+u*.100,.033+v*.19*(1.-.31*u*u)+u*.039,s,.004)
  patch(lambda u,v:flash(2*u-1,2*v-1),'3a2e21',20,5)
  for v in [-1,1]:
   curve([flash(2*t-1,v) for t in span(24)],.0027,brass,6,1)
  for i,c in enumerate('ENFIELD'):
   z=.197+(3-i)*.025*s
   p=skin(z,.033+.039*(z-.197)/.10,s,.0085)
   out=(skin(z-.001*s,.077,s)-skin(z+.001*s,.077,s)).normalized()
   lettering(c,p,out,.031,'f6d479',.602,-.046*s)
 for y,rad,h,col in [(.938,.044,.013,black),(.947,.042,.011,metal),(.958,.038,.004,gun),(.961,.035,.006,metal)]:
  tube((0,y,.215),(0,y+h,.215),rad,col,n=28)
 box((0,.968,.215),(.018,.002,.004),black)

 # Folded bottom seam meets the frame at the tank mounts.
 for s in (-1,1):
  curve([skin(z,-1.27,s,.0005) for z in [mix(-.083,.337,t) for t in span(36)]],.0044,paint,8,1)
  tube((0,.729,-.042),(.098*s,.733,-.042),.012,gun,n=13)
  bolt(P((.098*s,.733,-.042)),.008,s)
  curve([(.088*s,.677,-.21),(.074*s,.697,-.098),(.033*s,.715,.053),(.032*s,.705,.19),(.03*s,.726,.296),(.019*s,.798,.409)],.014,paint,10)
  curve([(.052*s,.675,.173),(.059*s,.704,.199),(.041*s,.732,.292)],.006,gun)
 # The primary case of the Madras engine is asymmetric. Its lower
 # support plate bolts through the cradle rather than hovering over it.
 box((.058,.207,-.045),(.095,.037,.179),iron,.011,mat='alloy')
 tube((.057,.222,-.112),(.12,.222,-.112),.013,gun,n=9)
 # Air-cooled iron barrel, separate light-alloy head and pushrod tubes.
 def barrel(y,b=0):
  return P((0,y,.088+(y-.371)*.107+b))
 tube(barrel(.336),barrel(.631),.068,iron,n=22,mat='alloy')
 for j in range(15):
  y=.424+j*.0143;h=(.096 if j<9 else .109)
  if j in [0,14]:h-=.007
  color=('373b38' if j<9 else '747772')
  a=barrel(y)
  stack([(0,y+dy,a.z,h*.94*q,h*q,.052) for dy,q in [(0,.93),(.0025,1),(.005,1),(.0068,.943)]],color,4,'alloy')
  if j in [2,6,7,13]:
   tube(a-X*h*.91,a+X*h*.91,.005,gun,n=8)
 for b in [-.05,.036]:
  p=barrel(.39,b)-X*.079;q=barrel(.568,b)-X*.095
  tube(p,q,.011,metal,n=11)
  for t in [0,.89]:
   tube(mix(p,q,t),mix(p,q,t+.103),.014,gun,n=11)
  p=barrel(.641,b)
  box(p,(.193,.052,.085),nickel,.018,mat='alloy')
  for s in [-1,1]:
   tube(p+X*s*.069,p+X*s*.069+Y*.028,.009,gun,n=6)
 # Two distinct engine covers, clutch case on the left, timing on right.
 e=P((0,.326,.079))
 tube(e-X*.094,e+X*.094,.123,'938f87',n=38,mat='alloy')
 box((0,.305,-.113),(.209,.165,.241),iron,.036,mat='alloy')
 for s in [-1,1]:
  for z,y,r in [( .082,.323,.115),(-.129,.320,.096)]:
   if s>0:r*=.83
   q=P((.077*s,y,z));k=.046 if s>0 else .046
   loft([[q+X*s*k*a+(Y*sin(t)+Z*cos(t))*r*b for t in [tau*j/32 for j in range(32)]] for a,b in [(0,1),(.46,1),(.61,.955),(.77,.923),(.975,.78),(1,.38)]],nickel,mat='alloy')
   ring(q+X*s*k*.981,Y,Z,r*.69,.003,gun,30,5)
   for j in range(8):
    a=j*tau/8
    bolt(q+X*s*k*.70+(Y*sin(a)+Z*cos(a))*.89*r,.0055,s)
   tube(q+X*s*k,q+X*s*(k+.006),.022,metal,n=18)
   bolt(q+X*s*(k+.006),.012,s)
  if s>0:
   # Long oval primary-chain inspection face with machined rim.
   loft([[(x,.319+r*sgnpow(sin(a),.91),-.024+2.09*r*sgnpow(cos(a),.85)) for a in [tau*j/44 for j in range(44)]] for x,r in [(.097,.094),(.105,.101),(.113,.096),(.131,.088),(.140,.075),(.148,.059)]],nickel,mat='alloy')
   curve([(.116,.319+.095*sgnpow(sin(a),.91),-.024+.199*sgnpow(cos(a),.85)) for a in [tau*j/40 for j in range(41)]],.003,gun,5,1)
   bolt(P((.149,.323,-.029)),.013)
   box((.107,.318,-.02),(.049,.167,.232),nickel,.021,mat='alloy')
   for h in [.26,.36]:
    tube((.134,h,-.101),(.134,h,.051),.004,metal,n=6)
  else:
   blob((-.112,.387,.065),(.039,.069,.091),nickel,20,10,'alloy')
   tube((-.099,.382,.079),(-.151,.382,.079),.037,metal,n=22)
   ring((-.152,.382,.079),Y,Z,.031,.002,gun,24,5)
   tube((-.123,.32,-.146),(-.159,.32,-.146),.019,gun,n=12)
   # Rounded external gearbox cover, shaft and inspection plugs.
   stack([(-.125,y,-.131,w,d,r) for y,w,d,r in [(.265,.019,.041,.014),(.292,.026,.068,.02),(.381,.026,.075,.021),(.409,.018,.064,.014),(.414,.01,.044,.01)]],nickel,7,'alloy')
   for y,z,r in [(.392,-.15,.009),(.33,-.102,.008),(.301,-.171,.007),(.391,.079,.008)]:
    bolt(P((-.152,y,z)),r,-1)
   curve([(-.153,.348,-.187),(-.151,.354,-.16),(-.152,.354,-.097)],.002,gun)
   # The exposed tappet cover and gearbox lever pivots have a satin
   # casting, distinct from the polished primary cover and silencer.
   blob((-.138,.381,.086),(.021,.05,.058),'9c9c92',20,11,'alloy')
   bolt(P((-.155,.389,.102)),.005,-1)
   bolt(P((-.155,.389,.068)),.005,-1)
   # Old right-foot gearchange lever. Kickstart folds inboard above it.
   curve([(-.155,.320,-.146),(-.173,.283,-.128),(-.174,.265,.074),(-.195,.265,.092)],.009,metal)
   tube((-.169,.265,.093),(-.230,.265,.093),.015,rub,n=12)
   curve([(-.12,.353,-.168),(-.157,.357,-.163),(-.167,.469,-.163),(-.172,.529,-.198),(-.167,.567,-.213)],.0113,metal)
   tube((-.165,.567,-.215),(-.161,.562,-.293),.016,rub,n=10)
 curve([(.10,.288,-.156),(.155,.253,-.063),(.16,.242,.084),(.192,.272,.115)],.01,metal)
 box((.192,.277,.115),(.051,.012,.041),gun,.004)
 # Cast distributor, plug lead and short, bent retaining straps behind
 # the cylinder. These fill the previous daylight gap over the gearbox.
 d=P((-.073,.471,-.051))
 tube(d+X*.035,d-X*.058,.047,'777976',n=26,mat='alloy')
 tube(d-X*.058,d-X*.063,.045,nickel,.04,26,'alloy')
 ring(d-X*.063,Y,Z,.034,.003,gun,26,6)
 bolt(d-X*.064,.009,-1)
 curve([d-X*.025,(-.102,.521,-.043),(-.076,.539,-.051),(-.071,.574,-.017),(-.091,.63,.068)],.006,black,7)
 for z in (-.076,-.025):
  tube((-.06,.387,z),(-.061,.472,z),.016,iron,n=12,mat='alloy')
 # Inner carburettor and fuel union piped to the tank seam.
 curve([(-.103,.47,-.075),(-.097,.53,-.098),(-.067,.578,-.074),(-.062,.64,-.071),(-.067,.71,-.039)],.005,black,7)
 curve([(.067,.46,-.066),(.065,.594,-.056),(.043,.643,-.085),(.063,.715,-.012)],.004,gun)
 # Rocker oil feed, tappet cover, gearbox inspection plug, neutral finder.
 for dz in [-.035,.043]:
  curve([(-.119,.448,.086),(-.122,.515,.087),(-.122,.55,.094+dz),(-.099,.61,.12+dz)],.0042,metal,7)
  bolt(P((-.104,.61,.12+dz)),.007,-1)
 curve([(-.125,.39,.104),(-.125,.423,.102),(-.119,.448,.086)],.0043,metal,7)
 tube((-.132,.441,.087),(-.109,.441,.087),.011,gun,n=9)
 box((-.109,.469,.092),(.02,.059,.084),nickel,.007,mat='alloy')
 bolt(P((-.117,.469,.092)),.007,-1)
 bolt(P((-.149,.344,-.1)),.008,-1)
 curve([(-.135,.344,-.10),(-.154,.342,-.086),(-.156,.38,-.058),(-.173,.39,-.05)],.0075,metal,7)
 tube((-.163,.39,-.05),(-.18,.39,-.05),.013,gun,n=12)
 for y in [.451,.482]:
  for z in [.063,.121]:bolt(P((-.12,y,z)),.0034,-1)
 # Frame-to-engine link, small ignition coil and fuel-cock union.
 for s in [-1,1]:
  curve([(.056*s,.716,.218),(.06*s,.688,.17),(.06*s,.654,.16)],.011,gun)
 tube((.0,.655,-.04),(.0,.697,-.086),.034,black,n=16)
 for z in (-.015,.156):
  box((0,.664,z),(.048,.022,.025),gun,.007)
 # Strapped battery cover, plug connection, sheathed throttle cable
 # and the triangular upper hanger bolted onto the steering down tube.
 for s in [-1,1]:
  tube((s*.078,.641,-.165),(s*.078,.672,-.209),.012,black)
  curve([(s*.088,.564,-.192),(s*.091,.644,-.202),(s*.062,.667,-.199),(s*.041,.701,-.222)],.008,edge)
  for u in [0,1]:
   u0=P((s*.039,.693+u*.02,.179+u*.049))
   bolt(u0,.008,s)
   tube(u0,u0-X*.028*s,.015,gun,n=8)
  loft([[(s*x,y,z) for z,y in [(.169,.669),(.16,.695),(.219,.726),(.254,.729),(.242,.709),(.181,.666)]] for x in [.024,.037]],edge,False)
 # The small chrome horn and its slotted face sit on the front downtube.
 curve([(0,.63,.336),(.042,.619,.352),(.069,.592,.343)],.013,gun)
 q=P((.042,.619,.352))
 tube(q-Z*.026,q+Z*.023,.051,metal,.046,24)
 tube(q+Z*.023,q+Z*.026,.041,iron,n=23,mat='alloy')
 for j in range(-3,4):
  w=sqrt(.04**2-(j*.011)**2)
  tube(q+Y*(.011*j)+Z*.027-X*w,q+Y*(.011*j)+Z*.027+X*w,.0025,metal,n=5)
 # Exposed carburettor, float bowl and air duct.
 tube((0,.564,.11),(0,.557,-.126),.026,gun,n=15)
 tube((0,.562,.005),(0,.557,-.054),.037,metal,n=16)
 tube((0,.493,-.023),(0,.618,-.023),.031,metal,n=14)
 tube((0,.493,-.023),(0,.516,-.023),.039,gun,n=16)
 tube((0,.557,-.063),(0,.556,-.137),.031,rub,n=10)
 for j in range(4):
  ring((0,.557,-.071-j*.011),X,Y,.031,.003,black,14,4)
 curve([(.013,.618,-.023),(.026,.699,-.032),(.046,.708,.181),(.026,.767,.372)],.004,rub)
 curve([(.042,.519,-.027),(.047,.632,.034),(.068,.682,-.009)],.005,'925822')
 tube((.068,.656,-.009),(.068,.716,-.009),.009,gun,n=8)
 curve([(.074,.614,.154),(.119,.66,.181),(.096,.71,.212),(0,.73,.292)],.0065,rub)
 # Long swept silencer and barrel nut on the rider's right.
 p=P((-.066,.570,.194))
 tube(p-Z*.041,p+Z*.032,.035,gun,n=19)
 for j in range(5):
  tube(p+Z*(.006*j),p+Z*(.006*j+.003),.044,metal,n=18)
 curve([p,(-.088,.566,.241),(-.123,.533,.28),(-.15,.484,.292),(-.165,.42,.289),(-.173,.339,.258),(-.173,.263,.208),(-.161,.217,.172),(-.165,.187,.091),(-.166,.179,-.012),(-.166,.179,-.12)],.022,metal,17,7)
 muff=[(-.994,.216,.021),(-.965,.216,.023),(-.913,.213,.024),(-.88,.212,.036),(-.848,.211,.041),(-.488,.194,.041),(-.462,.193,.036),(-.445,.192,.023),(-.287,.181,.022),(-.118,.179,.023),(-.094,.179,.023)]
 loft([[(-.166+rad*cos(t),y+rad*sin(t),z) for t in [tau*j/24 for j in range(24)]] for z,y,rad in muff],metal)
 tube((-.166,.216,-.995),(-.166,.216,-.998),.020,gasket,n=17)
 for z,y,r in [(-.963,.216,.023),(-.878,.212,.037),(-.478,.194,.041),(-.127,.179,.023)]:
  ring((-.166,y,z),X,Y,r,.0027,gun,19,5)
 # Exhaust hanger and clamp behind the rear footrest.
 tube((-.127,.315,-.43),(-.163,.201,-.506),.011,gun,n=9)
 bolt(P((-.136,.29,-.446)),.008,-1)
 ring((-.166,.195,-.506),X,Y,.041,.004,metal,25,6)
 # Pressed and welded frame rails behind the two-up saddle.
 for s in [-1,1]:
  curve([(.126*s,.314,-.429),(.135*s,.374,-.524),(.135*s,.569,-.825),(.112*s,.61,-.851),(.088*s,.62,-.859)],.0084,paint)
  curve([(.074*s,.645,-.519),(.091*s,.59,-.466),(.073*s,.356,-.238)],.014,paint)
  curve([(.077*s,.703,-.436),(.094*s,.696,-.384),(.067*s,.712,-.244),(.042*s,.741,-.168)],.012,paint)
 for s in (-1,1):
  tube((.083*s,.617,-.853),(.118*s,.614,-.85),.013,gun,n=9)
  bolt(P((.116*s,.614,-.85)),.008,s)
 # Sari guard on the passenger's left, clear of the swinging arm.
 def sari(a,b):return P((.151-.039*b,.368+.193*a+.225*b,-.446-.49*a+.05*b))
 curve([sari(0,0),sari(.96,0),sari(1,.05),sari(.94,.32),sari(.735,.79),sari(.438,1),sari(.352,.95),sari(.194,.556),sari(.067,.145),sari(0,0)],.005,metal,7,3)
 for i in range(7):
  u=.135+i*.106
  v=[.33,.67,.936,.978,.88,.813,.676][i]
  curve([sari(u,0),sari(u,.19),sari(u-.038,.46 if v>.52 else v*.76),sari(u,v)],.0034,metal,6)
 curve([sari(.195,.555),sari(.558,.552),sari(.855,.534)],.004,metal)
 curve([sari(.439,1),(.096,.678,-.586)],.006,gun)
 curve([sari(.958,.064),(.076,.569,-.926),(.06,.573,-.941)],.006,gun)
 # Chromed heat guard bridge and clamp beside the rear fender.
 for s in (-1,1):
  curve([(.098*s,.668,-.652),(.096*s,.661,-.789),(.076*s,.615,-.858),(.049*s,.53,-.98)],.009,metal,9)
  bolt(P((.084*s,.611,-.86)),.009,s)
 # Triangular tool cabinets, battery box and drive chaincase.
 for s in [-1,1]:
  outline2=[(-.201,.611),(-.212,.642),(-.241,.652),(-.435,.604),(-.466,.593),(-.475,.567),(-.464,.546),(-.327,.429),(-.297,.418),(-.269,.423),(-.226,.472)]
  def panelpoint(pt,u,x):
   return P((x*s,.552+(pt[1]-.552)*u,-.344+(pt[0]+.344)*u))
  for x0,x1,scale,col in [(.05,.115,1.02,edge),(.115,.132,.974,paint)]:
   loft([[panelpoint(p,scale*q,x) for p in outline2] for x,q in [(x0,1),(x1-.004,1),(x1,.939)]],col,True)
  curve([panelpoint(p,.95,.131) for p in outline2+[outline2[0]]],.0024,edge,5,2)
  # Period wing badge and the toolbox lock in the top corner.
  loft([[(s*x,y,z) for z,y in [(-.428,.565),(-.254,.565),(-.269,.534),(-.379,.534)]] for x in [.13,.136]],'eab856',False,mat='paint')
  lettering('BULLET',P((.139*s,.549,-.339)),Z*(-s),.021,'161006',.622)
  lettering('350',P((.134*s,.519,-.337)),Z*(-s),.017,brass)
  tube((s*.13,.608,-.25),(s*.139,.608,-.25),.016,metal,n=18)
  box((s*.14,.608,-.25),(.003,.015,.003),black)
  # The battery has a chromed cover on the primary-drive side only.
  cap=metal if s>0 else edge
  box((.076*s,.540,-.144),(.093,.185,.135),cap,.015,rot(-.146))
  for y in [.45,.62]:
   box((.077*s,y,-.144+(y-.54)*(-.15)),(.093,.01,.133),gun,.004,rot(-.146))
  for j in range(5):
   box((.123*s,.552+j*.008,-.15),(.005,.002,.073),gun,.0008,rot(-.146))
  tube((s*.123,.594,-.187),(s*.123,.588,-.117),.002,metal)
  curve([(.08*s,.633,-.172),(.069*s,.652,-.185),(.064*s,.677,-.224)],.005,black)
 for d in [-1,1]:
  tube((-.070,.33+.089*d,-.685),(-.074,.324+.069*d,-.166),.008,black)
 curve([(-.07,.33+.089*cos(pi*u),-.685-.089*sin(pi*u)) for u in span(20)],.008,black,8,1)
 curve([(-.081,.425,-.72),(-.081,.435,-.677),(-.078,.43,-.445),(-.072,.402,-.237)],.012,paint,7)
 # Oil-stained pressed return on the long chain enclosure.
 loft([[(-.076+dx,.404+y,z) for dx,y in [(-.014,.004),(-.014,.021),(-.012,.028),(.013,.028),(.015,.019),(.015,.003)]] for z in [-.638,-.502,-.289]],paint)
 # The external final-drive sprocket, oily chain rollers and adjuster
 # flats sit to the right of the spokes, inside the frame.
 part('RearWheel',rear)
 tube((-.063,.33,-.685),(-.046,.33,-.685),.077,iron,n=32,mat='alloy')
 ring((-.063,.33,-.685),Y,Z,.077,.005,gun,36,5)
 for j in range(10):
  t=tau*j/10
  bolt(P((-.063,.33+.051*sin(t),-.685+.051*cos(t))),.006,-1)
 part()
 for j in range(28):
  z=-.684+.016*j
  tube((-.076,.241+.027*(z+.684),z),(-.079,.241+.027*(z+.684),z),.0047,'8c7762',n=7,mat='alloy')
 # Painted rear lamp housing, registration and indicators.
 box((0,.545,-1.021),(.159,.128,.047),paint,.025,rot(-.282))
 box((0,.567,-1.047),(.117,.075,.027),gasket,.012,rot(-.282))
 box((0,.570,-1.061),(.109,.066,.024),'ab2319',.012,rot(-.282),'lens')
 for i in range(-2,3):
  box((0,.572+.009*i,-1.073-.0027*i),(.096,.003,.003),'d34126',.001,mat='lens')
 # Rear number plate and two short folded steel brackets.
 for s in [-1,1]:
  curve([(s*.048,.502,-1.012),(s*.048,.484,-1.051),(s*.048,.426,-1.058),(s*.048,.419,-1.023)],.008,edge)
  tube((s*.086,.477,-1.065),(s*.086,.477,-1.072),.005,metal,n=6)
 box((0,.446,-1.063),(.211,.102,.009),gasket,.004)
 for h,st in [(.47,'KLE'),(.426,'3427')]:
  lettering(st,P((0,h,-1.069)),X*(-1),.035,white,.68)
 def flashlamp(s,y,z,x,f):
  a=P((s*x,y,z))
  tube(P((0,y,z)),a,.009,metal,n=10)
  tube(a-Z*f*.036,a+Z*f*.016,.023,paint,.036,16)
  tube(a+Z*f*.014,a+Z*f*.018,.036,metal,n=18)
  tube(a+Z*f*.018,a+Z*f*.031,.032,'cd6617',.031,20,'lens')
  blob(a+Z*f*.03,(.029,.029,.009),'e79021',16,7,'lens')
 for s in [-1,1]:flashlamp(s,.56,-1.013,.169,-1)
 part('Fork',stem)
 for s in [-1,1]:
  a=front+X*s*.092;b=P((.09*s,.959,.375))
  tube(a,b,.022,metal,n=16)
  for aa,bb,r,r2,col in [(.014,.32,.029,.025,'8c8b84'),(.309,.343,.03,.03,metal),(.348,.366,.026,.026,black),(.51,.539,.033,.033,metal),(.535,.93,.033,.041,paint),(.894,.935,.046,.045,edge)]:
   tube(mix(a,b,aa),mix(a,b,bb),r,col,r2,16,'alloy' if aa<.32 else None)
  tube(a-X*.019,a+X*.018,.032,metal,n=18)
  bolt(a+X*s*.018,.015,s)
  for z in [(.82,.442),(.911,.397)]:
   tube((0,*z),(.104*s,*z),.023,paint,n=12)
  flashlamp(s,.827,.455,.174,1)
 # Cable loops between the upper yoke and headlight.
 for s in (-1,1):
  curve([(.223*s,1.05,.353),(.22*s,1.011,.389),(.156*s,.987,.416),(.139*s,.957,.445),(.127*s,.86,.446),(.088*s,.81,.475)],.004,black)
  curve([(.098*s,.817,.44),(.117*s,.789,.491),(.139*s,.749,.471),(.145*s,.71,.448),(.129*s,.666,.46),(.104*s,.64,.501)],.005,black)
 # Casquette with pilot lights either side of main lamp and speedometer in the crown.
 loft([[(w*cos(a),y+h*sin(a),z) for a in [tau*j/32 for j in range(32)]] for z,y,w,h in [(.316,.935,.062,.055),(.332,.942,.095,.076),(.393,.944,.122,.098),(.446,.941,.125,.104),(.488,.942,.111,.103),(.529,.942,.104,.101)]],paint)
 headlight(0,.943,.528,.097)
 tube((0,.943,.532),(0,.943,.566),.108,metal,.102,48)
 ring((0,.943,.546),X,Y,.105,.0025,gun,48,6)
 # Stainless rain visor wrapping the top of the nacelle.
 def brim(t,d):
  a=mix(.23,pi-.23,t)
  return P(((.108+.002*d)*cos(a),.943+(.108+.002*d)*sin(a),.554+d*(.021+.053*sin(a)**2)))
 patch(brim,metal,33,5)
 curve([brim(t,1.) for t in span(36)],.0018,metal,7,1)
 for s in [-1,1]:
  tube((s*.099,.978,.409),(s*.107,.997,.523),.028,paint,.025,17)
  tube((s*.107,.997,.522),(s*.107,.997,.535),.025,metal,.024,18)
  blob((s*.107,.997,.535),(.021,.021,.009),lamp,14,7,'lens')
  bolt(P((.109*s,.927,.472)),.011,s)
  # Handlebar sweep, levers, ball ends, grips and switch housings.
  curve([(0,1.014,.351),(.086*s,1.014,.351),(.137*s,1.046,.341),(.209*s,1.065,.321),(.327*s,1.055,.275),(.389*s,1.05,.252)],.012,metal,12)
  a=P((s*.272,1.06,.297));b=P((s*.388,1.05,.253))
  tube(a,b,.020,black,n=16,mat='tyre')
  u,v=axes(b-a)
  for j in range(13):
   ring(mix(a,b,j/12.),u,v,.02,.0019,'35312c',12,4)
  tube(b,b+X*s*.005,.017,gun,n=13)
  box((s*.251,1.061,.307),(.042,.05,.061),black,.009,rot(s*.34,'Y'))
  box((s*.251,1.072,.278),(.021,.015,.009),'903c2b',.003)
  curve([(.226*s,1.056,.315),(.235*s,1.035,.373),(.291*s,1.025,.372),(.384*s,1.016,.323)],.007,metal)
  blob((s*.384,1.016,.323),(.011,.011,.011),metal,8,6)
  curve([(.217*s,1.057,.326),(.226*s,1.121,.342),(.315*s,1.23,.341),(.345*s,1.244,.343)],.006,metal)
  a=P((.355*s,1.248,.342));b=P((.335*s,1.248,.291))
  tube(a,b,.029,metal,.063,26)
  tube(b,b-Z*.008,.063,gun,.061,26)
  tube(b-Z*.008,b-Z*.01,.056,'879eac',n=25,mat='alloy')
  curve([(.243*s,1.043,.337),(.141*s,.963,.379),(.118*s,.867,.417),(.046*s,.799,.421),(.032*s,.696,.377)],.0045,rub)
 curve([(.056,.871,.425),(.119,.799,.459),(.119,.582,.554),(.113,.364,.648),(.062,.302,.727)],.004,rub)
 # Small dial under glass behind the top yoke.
 dialbase=P((0,1.031,.424))
 tube(dialbase,dialbase+Y*.017,.047,metal,.045,32)
 tube(dialbase+Y*.017,dialbase+Y*.018,.041,'252521',n=32)
 for j in range(25):
  a=pi*(.74-j*.061);v=X*sin(a)+Z*cos(a)
  tube(dialbase+Y*.019+v*.036,dialbase+Y*.019+v*(.029 if j%4==0 else .032),.001,white,n=4)
 tube(dialbase+Y*.019,dialbase+Y*.019-X*.023-Z*.018,.0016,'cd4927',n=6)
 for s in [-1,1]:
  box((s*.046,1.012,.352),(.039,.041,.052),metal,.007)
  for z in [.338,.366]:tube((s*.046,1.031,z),(s*.046,1.037,z),.006,gun,n=6)
 for s in [-1,1]:
  p=P((.074*s,1.005,.414))
  tube(p,p+Y*.025,.022,metal,n=20)
  tube(p+Y*.025,p+Y*.027,.018,'d0c4a9' if s==1 else gasket,n=20)
  if s==1:
   tube(p+Y*.028,p+Y*.028-Z*.012-X*.005,.002,'4f3024',n=5)
  else:box(p+Y*.028,(.019,.003,.004),gun)
 part()
 finish('bullet')
