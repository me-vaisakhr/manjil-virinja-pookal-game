def saloon(taxi):
 # Stations are measured from the centre of the coachwork. Wheelbase per
 # FIA 5840 and A-5283. Rear door returns track the top of the wheel opening.
 paint='151d21' if taxi else '92b3c2'
 trim='956244' if taxi else '643229'
 roof='e6ab27' if taxi else paint
 if taxi:
  f,b,L,w,r,gap=1.304,1.16,2.064,.811,.338,.385
  sill,front,rear,pillar=.56,.835,-1.031,-.115
  ftop,rtop=.536,-.832
  hf,hr=.972,.942
 else:
  f,b,L,w,r,gap=1.315,1.025,1.875,.721,.311,.355
  sill,front,rear,pillar=.546,.812,-.946,-.092
  ftop,rtop=.531,-.773
  hf,hr=.993,.986
 number='KLE 1842' if taxi else 'KLE 2985'
 deck=rear-(.202 if taxi else .179)
 base=-.148 if taxi else -.19
 box((0,base+.05,.031),(w*1.39,.099,2*L-.424),rub,.033)
 box((0,base+.071,.119),(w*1.92,.107,f+b-gap*2),paint,.028)
 underframe(w-.188,f,b,r,base+.038)
 tube((.385,-.142,-.71),(.402,-.136,-L-.026),.023,gun)
 tube((.402,-.136,-L-.026),(.402,-.136,-L-.031),.019,black)
 def rib(z,y):
  v=(y-base)/(sill-base)
  swell=(.064*math.exp(-((z+b)/.414)**2)*min(1,max(0,1.5-v)) if taxi else .009*math.exp(-((z+b)/.468)**2))
  return w-.009+swell-.047*(2*v-1)**4+.016*sin(pi*v)
 def window_height(t):
  if taxi:return mix(hr,hf,t)+.056*(1-(2*t-1)**2)
  return mix(hr,hf,t)+.023*sin(pi*t)
 def roof_edge(t):return w-(.158 if taxi else .123)+.041*sin(pi*t)
 def roof_z(t):return mix(rtop,ftop,t)
 def roof_crown(t):return window_height(t)+(.114 if taxi else .065)+.016*sin(pi*t)
 def roof_pt(t,a):
  # a = signed transverse parameter. Domed rather than a flat extrusion.
  a0=a*pi*.5
  return P((roof_edge(t)*sin(a0),mix(window_height(t),roof_crown(t),max(0,cos(a0))**(.92 if taxi else .76)),roof_z(t)+(.112*t-.116*(1-t))*cos(a0)**2))
 patch(lambda u,v:roof_pt(v,2*u-1),roof,40,42)
 for s in [-1,1]:
  def gate(z,t):return mix(front if z==1 else rear,ftop if z==1 else rtop,t)+(-.061 if z<0 and taxi else 0)*sin(pi*t)
  def side(u,v):
   z=mix(gate(-1,v),gate(1,v),u)
   return P((s*(mix(rib(z,sill),roof_edge(u),v)+.011*sin(pi*v)),mix(sill,window_height(u),v),z))
  for fr in [True,False]:
   # The front of the rear door sits on the B post. The two doors have
   # separate pivots and share the same closed shell including its return.
   def limit(t):
    if fr:return front+.044*sin(pi*t)
    curve=section([(0,-b+gap+.052),(.294,-b+gap+.003),(.432,-b+gap-.021),(.579,-b+gap*.794),(.741,rear+.096),(.879,rear+.035),(.946,rear+.009),(1,rear)],t)[0]
    return curve
   def endpt(t):return mix(pillar-.032,pillar,t)
   hinge=front if fr else pillar
   part(('Front' if fr else 'Rear')+('R' if s<0 else 'L'),(s*(w-.029),.277,hinge))
   def door(u,v):
    z=mix(endpt(v) if fr else limit(v),limit(v) if fr else endpt(v),u)
    y=mix(base+.045,sill,v)
    return P((s*(rib(z,y)+.008*sin(pi*u)),y,z))
   patch(door,paint,16,20)
   patch(lambda u,v:door(u,v)-X*s*.062,trim,8,16,'vinyl')
   for j in [0,1]:
    patch(lambda u,v:door(j,u)-X*s*.062*v,paint,20,1)
    patch(lambda u,v:door(u,j)-X*s*.062*v,paint,16,1)
    line([door(j,v) for v in span(23)],.0048,'111414')
   line([door(u,0) for u in span(20)],.0045,'131516')
   if not fr:
    line([door(0,v)+X*s*(.004+.015*max(0,1-abs(v-.81)*5)) for v in span(27)],.0047,black)
   p=door(.803,.823)-X*s*.069
   box(p,(.018,.039,.104),gun,.009)
   line([p-X*s*.009-Z*.042,p-X*s*.023-Y*.004+Z*.014,p-X*s*.027+Z*.038],.006,metal)
   if not taxi:line([door(u,(.420-base-.045)/(sill-base-.045))+X*.004*s for u in span(14)],.009,metal)
   for v in [.45,.525,.595]:
    line([door(u,v)-X*s*.063 for u in span(12)],.0037,tint(trim,.76))
   box(door(.535,.499)-X*s*.09,(.078,.049,.261),trim,.022,mat='vinyl')
   # Interior pull is distinct from the release lever and window crank.
   # The most forward crank position must not pass through the new strap.
   depth=(.305 if not taxi else .311) if fr else (.275 if taxi else .253)
   pull_bar(s*(w-.115),.376 if taxi else .371,hinge-depth,s*(w-.053),tint(trim,.675))
   p=door(.855,.619)-X*s*.069
   tube(p,p-X*s*.026+Y*.059-Z*.046,.009,metal)
   blob(p-X*s*.031+Y*.059-Z*.046,(.014,.018,.018),rub)
   p=door(.164,.902)
   blob(p,(.019,.024,.027),metal)
   line([p,p+X*s*.026+Z*.032,p+X*s*.031+Z*.115,p+X*s*.018+Z*.159,p+Z*.165],.012,metal)
   tube(p-Y*.051,p-Y*.051+X*s*.012,.009,gun)
   def glass_side(u,v):
    cut=(pillar-gate(-1,v))/(gate(1,v)-gate(-1,v))
    # Wider painted C-post and a rounded quarter-light on the taxi.
    q=(.119 if taxi else .048) if not fr else 0
    return side(mix(cut if fr else 0,1 if fr else cut,u*(1-q)+q),v)
   if not fr:patch(lambda u,v:mix(side(0,v),glass_side(0,v),u),paint,3,15)
   frame(glass_side,paint,(.102,.136) if taxi else (.061,.096),(.054 if fr else .072,.08),True,.009,True)
   line([glass_side(u,.02) for u in span(16)],.008,metal)
   line([glass_side(0 if fr else 1,v) for v in span(8)],.005,black)
   if fr or taxi:
    line([glass_side(mix(.694 if fr else .312,.899 if fr else .248,t),.084+.831*t) for t in span(14)],.009,metal)
   if fr and s<0:
    if taxi:period_mirror(s,w-.051,sill-.025,front-.158,.061)
    else:
     p=door(.825,.961)
     q=p+P((s*.137,.065,-.038))
     blob(p,(.017,.018,.059),metal)
     line([p,p+X*s*.044,q-X*s*.024-Y*.018],.009,metal)
     box(q,(.132,.082,.036),metal,.017,rot(.231,'Y'))
     box(q-Z*.017+X*s*.004,(.116,.067,.01),gun,.005,rot(.231,'Y'))
   # Thin frame around the vent glass, paired pivots and opening tab.
   if fr or taxi:
    def division(t):
     return glass_side(mix(.694 if fr else .312,.899 if fr else .248,t),.084+.831*t)
    for t in [.04,.955]:
     q=division(t)
     tube(q-Y*.011,q+Y*.011,.012,metal)
    q=division(.275)
    tube(q-X*s*.009,q-X*s*.023,.011,metal)
    tube(q-X*s*.023,q-X*s*.024+Z*(.053 if fr else -.052),.008,gun)
   # Sash weatherstrip sits just behind the exterior chrome lip.
   line([glass_side(u,.039)-X*s*.002 for u in span(13)],.005,rub)
   p=glass_side(.21,.013)-X*s*.021
   tube(p-Y*.014,p+Y*.026,.005,gun)
   blob(p+Y*.026,(.008,.011,.008),black,9,6)
   # The escutcheon and ends travel with the existing handle contact.
   p=door(.164,.902)
   blob(p+X*s*.005,(.012,.022,.028),gun,16,6)
   blob(p+Z*.154,(.015,.019,.023),metal,16,6)
   tube(p-Y*.051+X*s*.011,p-Y*.051+X*s*.014,.005,rub,n=9)
   part()
   # Narrow sliver bridging the door returns to the wheel housings.
   def surround(u,v):
    z=mix(limit(v),f-gap if fr else -b+gap,v*0+u)
    y=mix(base+.045,sill,v)
    return (s*(rib(z,y)-.002),y,z)
   if fr:
    patch(surround,paint,6,20)
    if not taxi:line([P(surround(t,(.420-base-.045)/(sill-base-.045)))+X*s*.012 for t in span(7)],.009,metal)
   else:
    # Above the rear arch only. Keep wheel aperture open down to the sill.
    patch(lambda u,v:surround(u,.62+.38*v),paint,8,12)
    patch(lambda u,v:surround(u,.036+.584*v),paint,8,10)
  # A fixed pillar carries the rear hinges, independent of both sash frames.
  # The thin internal return avoids the upholstery and the lowered windows.
  p0=P((s*(.682 if taxi else .586),.50,pillar-.005))
  p1=P((s*(.63 if taxi else .546),window_height((pillar-rtop)/(ftop-rtop))-.008,pillar))
  p2=P((s*(w-.102),base+.066,pillar-.029))
  line([p2,p0,p1],.021,tint(trim,.71),10)
  line([p2+X*s*.018,p0+X*s*.018,p1+X*s*.018],.007,black)
  tube(p1,p1+X*s*.046,.017,paint,n=8)
  zlo=-b+gap+.042;zhi=f-gap
  box((s*(w-.088),base+.037,(zlo+zhi)/2),(.102,.076,zhi-zlo),paint,.026)
  tube((s*(w-.034),base+.039,zlo),(s*(w-.034),base+.039,zhi),.009,metal)
  # Folded drip channel and a thin black gutter seam under the brightwork.
  line([roof_pt(t,s) for t in span(34)],.014,roof)
  line([roof_pt(t,s)+X*s*.008-Y*.009 for t in span(34)],.006,rub)
  line([roof_pt(t,s)+X*s*.012+Y*.002 for t in span(34)],.005,metal)
  patch(lambda u,v:mix(side(0,v),P((s*(mix(w-.134,roof_edge(0),v)),mix(sill,hr,v),mix(deck,rtop,v)-.024*sin(pi*v))),u)+X*s*.017*sin(pi*u),paint,12,18)
  patch(lambda u,v:mix(side(1,v),P((s*mix(w-.094,roof_edge(1),v),mix(sill,hf,v),mix(front+.026,ftop,v)+.024*sin(pi*v))),u),paint,8,18)
  for z in [front,rear]:
   box((s*(w-.123),sill-.084,z+(.047 if z>0 else -.053)),(.139,.165,.121),paint,.042)
  for corner in [0,1]:
   line([side(corner,t) for t in span(14)],.022,paint)
   line([side(.023 if not corner else .977,t) for t in span(14)],.009,paint)
  if taxi:line([side(.021,t) for t in span(18)],.006,gun)
  else:
   # Small stamped ventilation slots on the painted C pillar.
   for j in range(8):
    v=.215+.062*j
    p=side(0,v)
    q=P((s*mix(w-.134,roof_edge(0),v),mix(sill,hr,v),mix(deck,rtop,v)-.024*sin(pi*v)))
    line([mix(p,q,t)+X*s*(.017*sin(pi*t)+.002) for t in [.239,.37,.5,.63,.76]],.0038,'31434c',5)
  patch(lambda u,v:(s*mix(w-.194,w-.06,u),mix(sill-.124,sill-.004,v),mix(front,front+.119,u)),paint,4,3)
  patch(lambda u,v:(s*mix(w-.112,w-.014,u),mix(sill-.217,sill-.021,v),mix(rear,deck-.046,u)),paint,4,3)
 for end in [1,-1]:
  nose=end==1
  axle=f if nose else b
  start=front if nose else -deck
  def wind(u,t):
   a=u*2-1
   lower=P((a*(w-(.094 if nose else .134)),sill+.033*(1-a*a),end*(start+(.026 if nose else 0)+.103*(1-a*a))))
   # Match the full width of the haunch with a gently curved laminated screen.
   topedge=roof_pt(1 if nose else 0,math.asin(max(-1,min(1,a)))*2/pi)
   return mix(lower,topedge,t)+Z*end*(.024*sin(pi*t))
  # Keep the windscreen curvature continuous. A radial fan creates an
  # X-shaped reflection down the middle of a shallow curved screen.
  corner=(.087,.211) if taxi else (.045,.102)
  inset=(.059 if nose else (.139 if taxi else .061),.093 if nose else (.145 if taxi else .105))
  frame(wind,paint,corner,inset,False,.011,True)
  def glass_grid(u,v):
   tx,ty=corner
   q=max(0.,1.-min(v,1-v)/ty)
   pad=tx*(1-sqrt(max(0,1-q*q)))
   return wind(inset[0]+(1-2*inset[0])*mix(pad,1-pad,u),inset[1]+(1-2*inset[1])*v)
  patch(glass_grid,pane,26,24,'glass')
  if nose:
   # Wipers at their parked stops, with separate linkage and blade.
   for j in [.153,.556]:
    a=wind(j,.057);b0=wind(j+.144,.146)
    tube(a-Z*.019,a+Z*.018,.014,metal)
    tube(a+Z*.019,b0+Z*.027,.006,gun)
    def blade(t):return wind(j+.006+.283*t,.136+.021*t)
    for t in [.244,.76]:
     tube(b0+Z*.027,blade(t)+Z*.016,.004,metal)
    line([blade(t)+Z*.011 for t in span(8)],.006,rub)
    line([blade(t)+Z*.016 for t in span(8)],.0035,gun)
   tube((0,.991,ftop+.033),(0,.912,ftop-.052),.009,gun)
   box((0,.915,ftop-.068),(.207,.071,.034),black,.017)
   box((0,.915,ftop-.086),(.184,.054,.005),metal)
   for s in [-1,1]:
    # Fold the Premier visor flat beneath the headliner for boarding clearance.
    vy,vz,angle=(.972,ftop-.058,-1.164) if taxi else (1.012,ftop-.034,-1.552)
    box((s*.325,vy,vz),(.337,.116,.018),'a2957e',.009,rot(angle),mat='vinyl')
    tube((s*.452,vy,vz+.025),(s*.452,1.022 if taxi else 1.032,vz+.028),.006,metal)
  # Crown and sides sweep back continuously into the cowling or rear parcel shelf.
  def lid(u,t):
   a=u*2-1
   crown=.026*(1-a*a)
   h=sill+.036-((.086 if taxi else .123) if nose else (.139 if taxi else .062))*t**(2.35 if nose else 1.93)
   # Pressed radius across both leading and trailing edges.
   h-=(.023 if nose else .044)*t**22
   q=(w-.138)-(.125 if nose else (.16 if taxi else .075))*t**3
   # Match the bottom of the windscreen instead of projecting the
   # rectangular underside of the bonnet through the dashboard.
   edge=wind(u,0)
   deckpt=P((a*q,h+crown-.045*a**4+(.009*math.exp(-(a/.054)**2)*sin(pi*t) if not taxi else 0),end*(start-.089+(L-start+.099)*t-.077*a*a*t*t)))
   blend=max(0,1-t/.366)**2
   q0=mix(deckpt,edge,blend)
   # Hold the first part of the deck at the firewall. This keeps the
   # curve monotone even at the middle of the windscreen.
   return P((q0.x,q0.y,deckpt.z+(edge.z-end*(start-.089))*(1-t)**3))
  patch(lid,paint,32,26)
  if not taxi:line([lid(u,.028)+Y*.002 for u in span(30)],.003,'263133')
  def endface(u,t):
   p=lid(u,1)
   a=2*u-1
   return mix(p,P((p.x,.027,end*(L-.091-.027*a*a))),t)+Z*end*((.038 if nose else .076)*sin(pi*t)+(.014 if nose else .02)*(1-t)*(1-(1-t)**14))
  patch(endface,paint,36,22)
  if not nose:
   # Trapezoid of the narrow boot closes above the bumper, with a
   # near-horizontal bottom reveal seen on the rear three-quarter views.
   def boot_latch(u):
    return (lid(u,1).y-.144)/(lid(u,1).y-.027)
   for i in [0,1]:
    line([endface(i,t*boot_latch(i))-Z*.004 for t in span(17)],.004,rub)
   line([endface(u,boot_latch(u))-Z*.004 for u in span(23)],.004,rub)
  patch(lambda u,v:mix(wind(u,0),P((wind(u,0).x,sill-.085,wind(u,0).z)),v),paint,28,2)
  if taxi:
   # Two exposed cast hinges on the boot and two on the bonnet.
   for s in [-1,1]:
    u=.5+s*(.376 if nose else .338)
    lo=.158 if nose else .254
    pt=lid(u,lo)+Y*.008
    tube(pt-X*.021,pt+X*.021,.011,metal,n=12)
    for a,bb in [(-.051,0),(.002,.116)]:
     loft([[lid(u,lo+mix(a,bb,t))+P((.013*(1-t*.626)*cos(k*tau/12),.004+.009*sin(k*tau/12),0)) for k in range(12)] for t in span(5)],metal)
  if nose and taxi:
   # Pierced bonnet ornament and die-cast spear taper into the bonnet ridge.
   line([lid(.5,t)+Y*.002 for t in span(29) if t<.938],.006,metal)
   loft([[lid(.5,t)+P((rx*cos(j*tau/16),h+rh*sin(j*tau/16),0)) for j in range(16)] for t,h,rx,rh in [(.634,0,.006,.005),(.726,.009,.013,.011),(.83,.022,.022,.017),(.866,.03,.013,.013),(.907,.043,.004,.004)]],metal,True)
  for s in [-1,1]:
   # Pressed wheel opening, quite flat across the top on an Ambassador.
   cy=r-.49
   def lip(t):
    theta=t*pi
    return (axle-gap*sgnpow(cos(theta),.661 if taxi else .895),cy+(gap-.006)*sin(theta)**(.74 if taxi else .986))
   stations=[(axle-gap,base+.034)]+[lip(t) for t in span(44)]+[(axle+gap,base+.049)]
   stations+=[(mix(axle+gap,L-.042,t),base+.049+.075*t**3) for t in span(21) if t>0]
   def wing(z):
    t=(z-axle+gap)/(L-axle+gap)
    # Deep, rounded taxi front wings. The Premier has a sharper shoulder.
    if nose:
     c=sill+.011-.037*t+(.043 if taxi else .014)*sin(pi*t)-.033*t**6
    else:c=sill+.002-(.141 if taxi else .01)*t**1.56
    fade=max(0,(t-.587)/.413)
    q=w-(.121 if taxi else .071)*fade**2.6
    if not nose and taxi:q+=.041*math.exp(-((z-axle)/.416)**2)
    return q,c
   shapes=[]
   for z,y in stations:
    width,c=wing(z)
    if taxi:profile=[(-.178,y+.015),(-.032,y),(-.009,y+.012),(.002,y+.041),(.008,mix(y,c,.38)),(.004,mix(y,c,.6)),(-.005,c-.12),(-.019,c-.076),(-.051,c-.029),(-.115,c),(-.178,c-.016),(-.248,c-.056),(-.298,c-.186)]
    else:profile=[(-.182,y+.009),(-.016,y),(.003,y+.014),(.003,y+.034),(-.002,y+.047),(.001,mix(y,c,.49)),(.008,c-.116),(.003,c-.062),(-.015,c-.019),(-.052,c),(-.132,c-.002),(-.228,c-.048),(-.251,c-.154)]
    shapes.append([(s*(width+dx),h,end*z) for dx,h in profile])
   loft(shapes,paint)
   # Follow the whole shaped wheel opening with a closed *inboard* liner.
   # The older rectangular cover left a gap across the car above each tyre.
   arch=stations[1:46]
   loft([[(s*(w-.239),height,end*z) for height in (cy-.012,y+.017)] for z,y in arch],rub,False,False,False,mat='matte')
   loft([[(s*(w-.242),y+.014,end*z),(s*(w-.032),y+.012,end*z)] for z,y in arch],rub,True,False,False,mat='matte')
   loft([[(s*(w-.141),y+dy,end*z) for dy in [-.021,.017]] for z,y in arch],rub,True,False,False,mat='matte')
   # Rolled wheel lip and lower return, following the aperture exactly.
   line([a[2] for a in shapes[:46]],.009,paint,7)
   line([P(a[2])+P((s*.005,-.005,0)) for a in shapes[1:46]],.003,'3b3732',5)
   if not taxi:
    line([(s*(wing(z)[0]+.011),.42,end*z) for z,y in stations if z<L-.064],.008,metal)
    if not nose and s>0:
     # Pressed left rear filler flap and release tab behind the arch.
     def flap(y,z):return P((wing(z)[0]+.009,y,-z))
     outline([flap(y,z) for y,_,z in rr(.279,0,1.566,.089,.099,.014)],.0032,'263136')
     blob(flap(.314,1.63),(.005,.009,.019),metal)
   else:
    # The Ambassador has a high-set fuel neck just above the rear wing.
    if not nose and s>0:
     p=lid(.973,.353)
     tube(p-Y*.037,p+Y*.043,.044,gun,n=22)
     tube(p+Y*.041,p+Y*.055,.048,metal,n=22)
     ring(p+Y*.054,X,Z,.041,.003,rub,24,5)

   box((s*(w-.188),.117,end*(L-.148)),(.216,.347,.174),paint,.06)
   # Haunch returns cover the valley between wing and central pressing.
   def return_strip(u,v):
    p=lid(1 if s>0 else 0,u)
    q,c=wing(min(L-.042,p.z*end))
    return mix(p,P((s*(q-(.115 if taxi else .052)),c,p.z)),v)-Y*(.002+.008*sin(pi*v))
   patch(return_strip,paint,36,5)
   # Project the parting line to the higher of the two pressed surfaces.
   def split_edge(t):
    p=lid(1 if s>0 else 0,t)
    q,c=wing(min(L-.042,p.z*end))
    a=abs(p.x)-q
    pr=profile[7:]
    y=max([p.y]+[mix(y0,y1,(a-x0)/(x1-x0))+c-pr[2][1] for (x0,y0),(x1,y1) in zip(pr,pr[1:]) if x0>=a>=x1])
    return P((p.x,y+.001,p.z))
   line([split_edge(t) for t in span(43)],.0036,'202526')
   if not nose:
    # Rear wing sweeps around the corner and meets the boot shut line.
    k=1 if s>0 else 0
    def cornercap(u,v):
     p=endface(k,v)
     q=P((s*(wing(L-.042)[0]-.052),mix(wing(L-.042)[1]-.038,.036,v),-L+.042))
     return mix(p,q,u)-Z*.037*sin(pi*u)+Y*.021*sin(pi*u)*(1-v)
    patch(cornercap,paint,12,18)
    patch(lambda u,v:mix(cornercap(u,0),P((mix(lid(k,.9).x,s*(wing(L-.125)[0]-.052),u),mix(lid(k,.9).y,wing(L-.125)[1],u),-L+.125)),v),paint,12,4)
   if nose:
    # Broad shoulder blends the lamp recess and the apron into the wing.
    def face_return(u,v):
     k=1 if s>0 else 0
     p=endface(k,v)
     q=P((s*(wing(L-.042)[0]-.046),mix(wing(L-.042)[1]-.022,.034,v),L-.042))
     return mix(p,q,u)+Z*(.026*sin(pi*u))+Y*.018*sin(pi*u)*(1-v)
    patch(face_return,paint,12,18)
    x=s*(.617 if taxi else .561);h=.416 if taxi else .399;sz=.109 if taxi else .097
    # Recessed edge belongs to the pressed wing, with a narrow bright bezel.
    # Headlamp cup fades into the wing instead of ending in a flat disc.
    loft([[(x+sz*q*cos(i*tau/44),h+sz*q*sin(i*tau/44),L+d) for i in range(44)] for q,d in [(.81,-.318),(1.108,-.259),(1.241,-.181),(1.225,-.122),(1.173,-.081),(1.118,-.031)]],paint)
    headlight(x,h,L-.059,sz)
    # Separate seals, diecast trims, two fixing screws and a fluted lens.
    iw,ih,ir,iy=(.153,.133,.021,.221) if taxi else (.147,.092,.039,.22)
    panel(x,iy,L-.013,iw+.015,ih+.012,ir+.006,black,.072)
    panel(x,iy,L-.009,iw,ih,ir,metal,.011)
    panel(x,iy,L-.003,iw-.021,ih-.021,ir-.007,'d8cfba',.011,'lens')
    welt(x,iy,L-.004,iw-.013,ih-.013,ir-.005,.004,metal)
    if not taxi:
     panel(x+s*.031,iy,L+.0001,.047,.055,.019,'b94f12',.004,'lens')
    for j in range(-5,6):
     dh=ih/2-.017-.012*(abs(j)/5)**4
     tube((x+j*.0095,iy-dh,L),(x+j*.0095,iy+dh,L),.0017,'ae4811' if not taxi and s*j>=1 else 'eee8d8',n=5)
    for j in [-1,1]:
     blob((x+j*(iw*.5-.014),iy,L),(.004,.004,.003),gun,7,5)
    if not taxi:
     blob((s*(w+.004),.371,1.546),(.012,.018,.029),metal)
     blob((s*(w+.013),.371,1.546),(.009,.013,.022),'d05a11',mat='lens')
   else:
    x=s*(.643 if taxi else .606);h=.306 if taxi else .396
    # Drawn bezels with separate amber, clear and ruby prismatic lenses.
    wd,ht=(.055,.113) if taxi else (.048,.141)
    def lensedge(a,b,k):
     return (x+(wd+a)*sgnpow(cos(k),.93), h+(ht+a)*sgnpow(sin(k),.79),-L+b)
    for spec,col in [([(-.012,.205),(.004,.15),(.022,.094),(.026,.059),(.021,.019),(.014,.003)],paint),([(.018,.015),(.016,-.003),(.011,-.011),(.0,-.012)],metal)]:
     loft([[lensedge(i,j,k*tau/32) for k in range(32)] for i,j in spec],col,True)
    def glass(u,v):
     a=2*u-1
     return P((x+wd*a*max(0,1-abs(v)**2.46)**.465,h+v*ht,-L-.012-.014*(1-v*v)*(1-a*a)))
    levels=[-1,-.169,.243,1] if taxi else [-1,.054,.181,1]
    for j,col in enumerate(['a91713','d0c2a6','ec7619']):
     patch(lambda u,v:glass(u,mix(levels[j],levels[j+1],v)),col,12,10,'lens')
    for t in levels[1:3]:line([glass(u,t)-Z*.001 for u in span(13)],.0035,metal)
    for t in [-.756,-.628,-.5,-.372,.44,.55,.66]:
     line([glass(u,t)-Z*.001 for u in span(10)],.0016,'c33a26' if t<0 else 'fe9b36',5)
    for t in [-.437,.461]:blob(glass(.5,t)-Z*.002,(.004,.004,.003),gun,7,4)
    if not taxi:
     panel(x,h+.014,-L-.021,.068,.069,.012,'b22625',.009,'lens')
     welt(x,h+.014,-L-.031,.066,.067,.011,.003,'771209')
     for i in range(-3,4):
      tube((x-.025,h+.014+i*.007,-L-.031),(x+.025,h+.014+i*.007,-L-.031),.002,'de4434',n=5)
     blob((x,.197,-L+.006),(.047,.047,.026),metal)
     blob((x,.197,-L-.012),(.036,.036,.011),'e1d9bf',mat='lens')
  # One-piece chrome bumper with teardrop ends and rubber overriders.
  box((0,.004,end*(L-.185)),(w*1.69,.162,.167),paint,.06)
  if not nose:
   def back_apron(u,v):
    a=2*u-1
    return P(((w-.035-.089*v)*a,mix(.071,base+.054+.075*a**4,v),-L+.042+.113*a**4+.101*v*v))
   patch(back_apron,paint,28,8)
   patch(lambda u,v:back_apron(u,1)+Z*v*.228,paint,24,2)
   for i in [0,1]:patch(lambda u,v:back_apron(i,u)+Z*v*.156,paint,7,2)
  rings=[]
  for t in span(68):
   a=pi*t; x=(w+.005)*cos(a)
   z=end*(L-.202+.258*max(0,sin(a))**.54)
   rings.append([(x+.022*cos(a)*sgnpow(sin(j*tau/18),.7),.069+(.045 if taxi else .051)*sgnpow(cos(j*tau/18),.65),z+end*.035*sgnpow(sin(j*tau/18),.57)*max(.19,sin(a)**.5)) for j in range(18)])
  loft(rings,metal)
  for s in [-1,1]:
   # End returns folded back to the body, much more visible from above.
   box((s*(w-.047),.069,end*(L-.202)),(.103,.068,.023),gun,.011)
   blob((s*(w+.024),.069,end*(L-.181)),(.005,.007,.007),metal,8,5)
  for i in [-1,1]:
   x=i*(.466 if taxi else .376)
   box((x,.072,end*(L+.033)),(.083 if taxi else .063,.177 if taxi else .154,.091),metal,.031)
   box((x,.072,end*(L+.067)),(.074 if taxi else .046,.169 if taxi else .142,.058),rub,.019)
   for j in [-1,0,1]:
    box((x+.01*j,.069,end*(L+.096)),(.004,.094,.003),'2b2b2c')
   # Mounting irons tucked behind bumper and two domed coach bolts.
   box((x,.048,end*(L-.053)),(.067,.058,.183),gun,.014)
   blob((x*.61,.069,end*(L+.084)),(.008,.008,.006),metal,9,5)
  if nose:
   # Recessed lower apron sweeps up under the rolled ends of the bumper.
   def apron(u,v):
    a=u*2-1
    return P((a*(w-.033-.061*v),mix(.074,base+.047+.085*a**4,v),L-.017-.119*a**4-.073*v**2))
   patch(apron,paint,28,8)
   patch(lambda u,v:apron(u,1)-Z*v*.196,paint,24,2)
   for i in [0,1]:patch(lambda u,v:apron(i,u)-Z*v*.141,paint,7,2)
   for s in [-1,1]:
    if taxi:
     # Corner indicators follow the valance instead of being buried by it.
     def flasher(u,v):
      x=.489+.156*u
      return P((s*x,-.008-.046*v,L-.004-.011*v-.021*u))
     for j in [0,1]:
      patch(lambda u,v:flasher(u,j)-Z*.047*v,black,6,2,'matte')
      patch(lambda u,v:flasher(j,u)-Z*.047*v,black,4,2,'matte')
     patch(flasher,black,8,5,'matte')
     patch(lambda u,v:flasher(.038+.924*u,.099+.802*v)+Z*.0015,'b7460c',8,5,'lens')
     for j in range(1,14):
      t=j/14
      tube(flasher(t,.116)+Z*.002,flasher(t,.872)+Z*.002,.0018,'c15717',n=5)
    else:
     for i in range(3):
      line([apron(.5+s*(.19+.181*t),.36+i*.106)+Z*.002 for t in span(12)],.005,gun)
   # Front bracket and bolt heads. Keep the plate mechanically attached.
   box((0,-.018,L+.014),(.271,.091,.143),black,.012)
   plate(number,-.038,L+.096)
   for s in [-1,1]:blob((s*.213,-.036,L+.099),(.005,.005,.004),metal,8,4)
  else:
   # Two-line regional number, boot key and cast number-plate light.
   h=.256 if taxi else .329
   box((0,h,-L-.044),(.249,.198,.028),metal,.012)
   box((0,h,-L-.055),(.238,.187,.016),'121414',.008)
   start0={k:len(a[0]) for k,a in data.items()}
   for j,txt in enumerate(number.split()):
    script(txt,0,h+.042-j*.084,L+.066,.065,'f5efda',.623)
   for k,a in data.items():
    v=a[0]
    for i in range(start0.get(k,0),len(v)):
     p=togame(v[i]);v[i]=xyz((-p[0],p[1],-p[2]))
   # The rear plate sits on a steel bracket. Lid latch and lock underneath.
   box((0,h,-L-.016),(.211,.145,.054),rub,.012)
   for s in [-1,1]:
    for yy in [-.077,.077]:blob((s*.109,h+yy,-L-.064),(.005,.005,.004),metal,8,4)
   yh=.129 if taxi else .205
   tube((0,yh,-L+.051),(0,yh,-L-.035),.017,metal,n=16)
   tube((0,yh,-L-.032),(0,yh,-L-.036),.009,rub,n=14)
   blob((0,yh+.013,-L-.027),(.048,.009,.011),metal)
   if taxi:
    blob((0,.362,-L-.041),(.137,.023,.048),metal,24,10)
    tube((0,.389,-L-.018),(0,.389,-L-.047),.014,metal,n=16)
    tube((0,.389,-L-.047),(0,.389,-L-.048),.007,black)
   else:
    for s in [-1,1]:
     loft([[(s*i,.373+r0*cos(k*tau/16),-L-.035-r1*sin(k*tau/16)+.018*(i/.355)**2) for k in range(16)] for i,r0,r1 in [(.127,.033,.046),(.161,.031,.042),(.302,.016,.026),(.346,.008,.01)]],metal)
     line([(s*.135,.373,-L-.081),(s*.306,.373,-L-.049)],.004,gun)
   if taxi:
    marking('mark',(.26,.25,-L-.038),.167,.036,metal,-1)
   else:
    # Block-letter two-part boot imprint, per the cream rear view.
    for s,brand in [(1,'PREMIER'),(-1,'PADMINI')]:
     box((s*.285,.255,-L-.003),(.189,.033,.065),gun,.006)
     for j,c in enumerate(brand):
      for spec in ('06006081826303' if c=='P' else letters[c]).split():
       line([(s*.285-.025*(j-3)-.016*(int(a)/8-.5),.255+.021*(.5-int(q)/6),-L-.037) for a,q in zip(spec[::2],spec[1::2])],.0017,'e3dfc5',5)
 z=L+.019
 # Separate grille stampings rather than the same radiator in different sizes.
 if taxi:
  # Rounded shoulders, five bright horizontal rails, nine narrower ribs.
  def g(u,v):
   a=2*u-1
   return P((a*(.482-.031*(2*v-1)**8),.149+.013*a**8+v*(.269-.05*a*a-.018*a**8),z-.031*a*a))
  patch(g,'100f0f',36,14,'matte')
  for v in [0,1]:line([g(u,v) for u in span(38)],.011,metal)
  for j in range(1,38):
   x=j/19-1
   y=.151+.012*x**8
   tube((x*.46,y,z-.032*x*x),(x*.46,.415-.046*x*x-.017*x**8,z-.032*x*x),.002,'4b4238',n=5)
  for j in range(-4,5):
   x=j*.113
   a=x/.481
   tube((x,.152+.013*a**8,z+.006-.031*a*a),(x,.415-.037*a*a-.017*a**8,z+.006-.031*a*a),.0045,metal,n=6)
  for j in range(1,6):
   y=.148+.044*j
   half=.478 if j<5 else .44
   line([(x,y,z+.011-.031*(x/.481)**2) for x in [half*(2*t-1) for t in span(28)]],.0058,metal)
  for u in [0,1]:line([g(u,t) for t in span(16)],.01,metal)
 else:
  panel(0,.287,z,.88,.262,.069,'131719',.052)
  welt(0,.287,z+.004,.88,.261,.067,.009,metal)
  for i in range(-5,6):
   half=.437-.024*(i/5)**6
   tube((-half,.287+i*.022,z+.009),(half,.287+i*.022,z+.009),.0041,metal,n=6)
  for i in range(-10,11):
   half=.127-.019*(i/10)**12
   tube((i*.0417,.287-half,z+.005),(i*.0417,.287+half,z+.005),.0039,metal,n=5)
 if taxi:
  panel(0,.281,z+.028,.112,.056,.012,metal,.021)
  panel(0,.281,z+.03,.097,.042,.008,'152023',.004)
  for i in [-1,1]:panel(i*.019,.281,z+.034,.012,.031,.002,metal,.004)
  panel(0,.281,z+.034,.039,.009,.003,metal,.004)
  # Raised HM model script and dark recess below the curved hood lip.
  panel(0,.467,L+.023,.215,.034,.009,'10171b',.03)
  marking('mark',(0,.469,L+.025),.195,.028,'d3ccbb',1)
  line([(x,.444-.043*(x/.417)**2,L+.015-.032*(x/.417)**2) for x in [.42*(2*u-1) for u in span(36)]],.005,rub)
 else:
  panel(0,.289,z+.018,.084,.091,.018,metal,.017)
  panel(0,.289,z+.021,.064,.073,.012,'941c13',.008)
  line([(-.014,.264,z+.026),(-.014,.313,z+.026),(.011,.313,z+.026),(.016,.305,z+.026),(.012,.293,z+.026),(-.014,.293,z+.026)],.0045,'d2b97d')
 if taxi:
  box((0,1.134,.264),(.401,.043,.153),black,.019)
  stack([(0,1.141,.264,.196,.078,.032),(0,1.238,.264,.162,.059,.026),(0,1.249,.264,.151,.049,.027)],'ffe19b')
  marking('taxi',(0,1.194,.345),.246,.062,'202114')
  for s in [-1,1]:
   tube((s*.169,1.097,.264),(s*.169,1.146,.264),.012,black)
   blob((s*.174,1.147,.264),(.009,.006,.009),gun,8,5)
  # Articulated taximeter bracket above the centre of the dashboard.
  box((.139,.598,.739),(.058,.067,.035),gun,.006)
  box((.139,.658,.739),(.167,.085,.074),rub,.014)
  box((.139,.659,.701),(.141,.057,.005),metal,.002)
  for i in range(4):
   x=.098+.027*i
   box((x,.659,.696),(.023,.032,.008),black,.002)
   box((x,.659,.691),(.012,.017,.001),'e6dfa6')
   box((x,.659,.690),(.008,.013,.001),rub)
  tube((.221,.66,.739),(.245,.66,.739),.007,metal)
  tube((.243,.66,.739),(.243,.728,.73),.004,metal)
  box((.266,.714,.73),(.045,.028,.005),'9b2418')
 for z in [-.552,.212]:cushion(0,.219,z,1.316 if taxi else 1.2,trim,.432,True)
 box((0,.198,.823),(1.36 if taxi else 1.219,.553,.091),dark,.034)
 box((0,.365,-.947),(1.302 if taxi else 1.183,.339,.16),trim,.041)
 box((0,.474,-1.068),(1.248 if taxi else 1.202,.036,.551),trim,.015)
 # Closed underside of the parcel shelf and boot bulkhead, seen through the rear glass.
 box((0,.358,-1.201),(1.091 if taxi else .959,.218,.397),rub,.033)
 for s in [-1,1]:
  for j in range(6):
   x=s*(.359+.011*j)
   tube((x,.493,-1.129),(x,.493,-.967),.003,tint(trim,.466),n=5)
 dashboard(-.337,.525,.666,1.342 if taxi else 1.205)
 occupant('Driver',-.337,.219,.212,'e5ceb0' if taxi else '669094',1 if taxi else 0,True,.844)
 if not taxi:occupant('Rider',.307,.219,-.552,'883847',2,False,.856)
 # Both cars retain the game's axle locations and dressed tyre radii.
 # The warm white sidewall follows the bulge of the tyre, so no flat
 # floating discs can be seen when looking down the length of the car.
 tw=.086 if taxi else .082
 tyres(w-.124,[-b,f],r,tw,'classic')
 for i,z in enumerate([-b,f]):
  for s in [-1,1]:
   p=P((s*(w-.124),r-.49,z))
   part('Wheel%d%s'%(i,'R' if s<0 else 'L'),p)
   def sidewall(rad,offset,angle):
    return p+X*s*tw*offset+(Y*cos(angle)+Z*sin(angle))*r*rad
   band=[(.63,.975),(.652,1.002),(.715,1.034),(.74,1.036),(.782,1.007)]
   if not taxi:band=band[1:]
   loft([[sidewall(rad,offset,tau*j/64) for j in range(64)] for rad,offset in band],'e5dcc1' if taxi else 'ded5bd',True,False,True,'tyre')
   c=p+X*s*(tw*1.397)
   ring(c,Y,Z,.033,.0025,gun,24,5)
   tube(c,c+X*s*.003,.024,'273635',n=18)
   if taxi:
    for dy in [-1,1]:
     tube(c+P((s*.004,-.01,.009*dy)),c+P((s*.004,.01,.009*dy)),.0024,metal,n=5)
    tube(c+P((s*.004,0,-.009)),c+P((s*.004,0,.009)),.0025,metal,n=5)
   else:
    tube(c+X*s*.003,c+X*s*.005,.018,'831e1b',n=16)
    line([c+P((s*.006,dy,dz)) for dy,dz in [(-.011,-.006),(.01,-.006),(.009,.004),(.001,.006),(-.002,-.006)]],.002,'ccb776',5)
   v=sidewall(.522,.713,.31)
   tube(v,v+X*s*.026,.005,rub,n=8)
   tube(v+X*s*.021,v+X*s*.028,.006,gun,n=8)
   part()
   if i==0:
    # Rear mudflap on a stamped clamp, clear of the tyre's travel.
    x=p.x;zf=z-gap-.026
    box((x,-.197,zf),(.197,.237,.013),rub,.006,rot(.062))
    box((x,-.115,zf-.008),(.196,.024,.009),gun,.004)
    for dx in [-.071,0,.071]:
     tube((x+dx,-.115,zf-.012),(x+dx,-.115,zf-.018),.006,metal,n=6)
    if taxi:
     for dx in [-.055,-.016,.003,.059]:
      tube((x+dx,-.286,zf-.014),(x+dx,-.226,zf-.014),.005,'b9b4a3',n=5)
     tube((x+.003,-.253,zf-.014),(x+.059,-.253,zf-.014),.005,'b9b4a3',n=5)
     line([(x-.055,-.226,zf-.014),(x-.036,-.265,zf-.014),(x-.016,-.226,zf-.014)],.005,'b9b4a3',5)
    for j in range(2):
     tube((x-.079,-.294-j*.009,zf-.014),(x+.079,-.294-j*.009,zf-.014),.0019,gun,n=5)
 finish('taxi' if taxi else 'saloon')
