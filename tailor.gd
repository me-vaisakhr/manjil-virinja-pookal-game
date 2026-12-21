extends RefCounted
# Flat patterns are cut on the body profile. The shirt and sleeves share
# cloth colours and stripe spacing. The elbow and palm pivots are common to
# every outfit, so reaching for a handle uses the same contact frame.

static func build(g,m,p):
 var cut=Cut.new()
 cut.dress(g,m,p)
 if p.wrist==1:
  var clock=g.get("village_clock") if g is Object else null
  var time=g.get("mins") if g is Object else null
  if clock!=null:
   if time!=null:clock.sync(time)
   clock.bind_face(m.watch_hour,m.watch_minute,Vector3.RIGHT,"wrist")
  else:
   preload("res://village_clock.gd").set_pair(m.watch_hour,m.watch_minute,Vector3.RIGHT,940. if time==null else time)

static func animate(m,time:float,motion:float):
 if not m.has("bodice"):return
 var t=time*m.cadence+m.stitch_phase
 var breathing=m.nuance.breath if m.has("nuance") else t
 var swell=(sin(breathing)+.17*sin(breathing*2.-.57))*(1.-.46*motion)
 var chest=m.bodice
 # Chest rises a few millimetres above the fixed waistband on an inhale.
 chest.scale=Vector3(1.+swell*.004,1.+swell*.006,1.+swell*.014)
 chest.position.y=-.914*swell*.006
 var wind:Vector3=m.get("breeze",Vector3.ZERO)
 var strength=clampf(wind.length(),0.,1.)
 var gait=m.get("phase",t/TAU)*TAU
 var seated=clampf(m.get("lap_mix",0.),0.,1.)
 if m.has("floating_cloth"):
  # Blend curves have zero weight above the shoulder seam. Bias the
  # material away from the wearer, even in a headwind or while sitting.
  for i in m.floating_cloth.size():
   var panel=m.floating_cloth[i]
   var beat=.93*t-.86*i
   var crosswind=wind.x*(.8+.18*sin(beat))
   var drag=maxf(0.,wind.z)*(.74+.21*cos(beat))
   var step=motion*(.38+.21*sin(2.*gait-.74-.38*i))
   var freedom=1.-seated
   var side=clampf(crosswind+.19*motion*sin(gait-.72),-1.,1.)
   var ripple=clampf((strength+.25*motion)*sin(beat*2.3),-1.,1.)
   # Normalised targets share a unit budget. Opposite directions have
   # separate poses so the interpolation never needs negative weights.
   panel.set_blend_shape_value(0,maxf(0.,side)*.32*freedom)
   panel.set_blend_shape_value(1,clampf(drag+step+.14*absf(wind.x),0.,1.)*.44*freedom)
   panel.set_blend_shape_value(2,maxf(0.,ripple)*.24*freedom)
   panel.set_blend_shape_value(3,seated)
   panel.set_blend_shape_value(4,maxf(0.,-side)*.32*freedom)
   panel.set_blend_shape_value(5,maxf(0.,-ripple)*.24*freedom)
 if m.has("towel_ends"):
  # Both halves share one seam. A heel strike lifts each free end with
  # a short delay, and leaning lets the downhill half hang clear.
  var step=m.get("phase",t/TAU)*TAU
  var lean=clampf(-m.body.rotation.x,-.18,.18)
  var side=.005*sin(t*2.6)+motion*.023*sin(step-.59)
  for i in 2:
   var tail=m.towel_ends[i]
   var sign0=1. if i==0 else -1.
   var bounce=motion*(.034+.024*cos(2.*step-.91-.54*i))
   var air=sin(t*1.65+i*.67)*.009
   var lift=maxf(0.,-sign0*wind.z)*(.21+.06*sin(2.*t+i))+.045*absf(wind.x)
   tail.rotation.x=sign0*(air+bounce+maxf(0.,sign0*lean)*.29+lift*(1.-seated*.84))
   tail.rotation.z=side+wind.x*(.156+.036*sin(2.*t+i))*(1.-seated*.84)

class Cut:
 const X=Vector3.RIGHT
 const U=Vector3.UP
 const F=Vector3.FORWARD
 const GOLD=Color("dea644")
 const LIGHT=Color("ffe6a3")
 var b
 var p
 var shape=[]
 var shirt:Color
 var trim:Color
 var skin:Color
 var shoulder:float
 var thickness:float
 var scale_waist:float
 var cuff_color:Color

 func tint(col:Color,gain:float):
  return Color(minf(col.r*gain,1.),minf(col.g*gain,1.),minf(col.b*gain,1.))

 func dress(g,m,style):
  p=style
  # Home attire is reserved for adult male profiles. Also guard callers
  # outside the studio which might supply an inconsistent outfit.
  if p.top==8 and (p.female or p.age<18 or p.get("child",false)):
   p=style.duplicate()
   p.top=7
  b=g.b
  b.anatomical=true
  shoulder=p.width
  shirt=p.shirt
  skin=p.skin
  trim=p.trim
  scale_waist=[1.,.92,1.05,1.11,.97][p.build]*(.96 if p.female else 1.)
  thickness=[1.,.86,1.11,1.16,1.08][p.build]*(.92 if p.female else 1.)
  if p.get("child",false):thickness*=.943
  cuff_color=shirt.lerp(Color("fff2d4"),.18)
  m.cadence=2.05+.16*(p.build%3)+.28*(1.-clampf((p.age-18.)/60.,0.,1.))
  m.stitch_phase=7.*shirt.g+p.age*.312
  var belt=.202*scale_waist
  var middle=[.184,.164,.197,.224,.175][p.build]*(.91 if p.female else 1.)
  var chest=shoulder*[1.015,.928,1.106,1.094,1.085][p.build]
  var belly=[.155,.132,.166,.196,.144][p.build]
  var front=[.154,.132,.168,.179,.170][p.build]+(.009 if p.female else 0.)
  if p.get("child",false):
   chest*=.971
   front*=.96
  var back=front*.88
  # Rows describe height, half width, front reach and back reach. A short
  # reverse taper just above the waist lets the cloth gather at the tuck.
  shape=[
   [.859,belt*.93,.148*scale_waist,.138*scale_waist],
   [.906,belt*.98,.162*scale_waist,.150*scale_waist],
   [.928,belt,.177*scale_waist,.161*scale_waist],
   [.941,belt*.98,.173*scale_waist,.157*scale_waist],
   [.966,middle*1.035,belly*1.035,back*1.05],
   [1.008,middle,belly,back],
   [1.068,middle*.83+chest*.17,lerpf(belly,front,.22),back*.95],
   [1.121,lerpf(middle,chest,.5),lerpf(belly,front,.45),back],
   [1.186,chest*.974,front,back*1.042],
   [1.243,chest,front*1.03,back*1.09],
   [1.284,chest*1.05,front,back*1.08],
   [1.316,chest*1.038,front*.933,back*1.04],
   [1.344,chest*.94,front*.794,back*.893],
   [1.365,chest*.686,front*.642,back*.692],
   [1.383,.079,.075,.077]]
  if p.top==8:
   # A single smooth envelope from the abdomen to the trapezius.
   # No shirt opening, sleeves or creased tuck on this surface.
   for i in 5:
    var t=smoothstep(.859,.99,shape[i][0])
    shape[i][1]=lerpf(belt*.88,middle,t)
    shape[i][2]=lerpf(.148*scale_waist,belly,t)
    shape[i][3]=lerpf(.133*scale_waist,back,t)
   # A full abdomen and an athletic chest distribute their volume at
   # different heights. Keep the common shoulder sockets for hand IK.
   var definition=[.75,.64,.85,.34,1.][p.build]
   for i in range(4,12):
    var y=shape[i][0]
    shape[i][1]*=1.-.086*definition*exp(-pow((y-1.092)*10.,2.))
    shape[i][2]+=.017*(1.-definition*.87)*exp(-pow((y-1.014)*12.,2.))
    shape[i][2]-=.007*definition*exp(-pow((y-1.119)*18.,2.))
   # Insert softer transitions over the rib cage and shoulder girdle.
   var anatomy=[]
   for k in range(shape.size()-1):
    anatomy.append(shape[k])
    var mean=[]
    for c in 4:mean.append((shape[k][c]+shape[k+1][c])*.5)
    anatomy.append(mean)
   anatomy.append(shape.back())
   shape=anatomy
   loft(shape,skin,0,56,true)
   # The shallow umbilical dimple catches the light along its lower lip.
   var hollow=Vector3(0.,1.012,-profile(1.012).y-.001)
   b.egg(hollow,Vector3(.007,.009,.0025),tint(skin,.76),12,8)
   b.egg(hollow+U*.002+F*.0018,Vector3(.005,.0045,.002),tint(skin,.59),10,6)
  else:
   if p.top==6:
    shape[2]=[.928,.206*scale_waist,.187*scale_waist,.176*scale_waist]
    shape[3]=[.941,.201*scale_waist,.18*scale_waist,.17*scale_waist]
   if p.top==7:
    shape[2][1]=belt*1.045
    shape[3][1]=belt*1.022
   loft(shape,shirt,p.pattern,36,true)
  # A soft taper from trapezius into the neck, darker below the chin.
  var neck=.074*(1.+(thickness-1.)*.53)
  loft([[1.349,.112,.089,.097],[1.38,neck*1.145,.078,.081],
   [1.418,neck,neck*.92,neck],[1.48,neck*.98,neck*.86,neck]],tint(skin,.91),0,20)
  if p.top!=8:neckline()
  if p.chain:necklace()
  if p.sari:drape()
  elif p.top==6:
   var w=scale_waist
   # Smooth the band into the side-slit skirt of the kameez. The
   # lower row is tucked inside the flaring piece at the hip.
   loft([[.879,.196*w,.175*w,.166*w],[.904,.214*w,.198*w,.196*w],[.92,.219*w,.205*w,.202*w],[.935,.211*w,.191*w,.181*w]],tint(shirt,.985),0,36,true)
   loft([[.918,.221*w,.208*w,.206*w],[.923,.221*w,.207*w,.202*w]],trim,0,36,true)
   if p.get("dupatta",false):scarf()
  elif p.top==8:
   # Rolled cloth closes over the waist instead of leaving a hollow rim.
   var w=scale_waist
   loft([[.875,.196*w,.168*w,.154*w],[.903,.201*w,.193*w,.193*w],
    [.918,.204*w,.196*w,.195*w],[.927,.2*w,.19*w,.187*w],
    [.938,.188*w,.167*w,.161*w],[.936,.158*w,.111*w,.114*w]],p.cloth,0,42,true)
  else:
   loft([[.862,belt*.96,.167*scale_waist,.157*scale_waist],
    [.91,belt*1.016,.184*scale_waist,.176*scale_waist],[.918,belt,.183*scale_waist,.174*scale_waist]],p.cloth,0,30)
  m.bodice=b.flush(m.body)
  m.bodice.name="Bodice"
  if p.sari:
   free_end(m,0)
  elif p.top==6 and p.get("dupatta",false):
   free_end(m,-1)
   free_end(m,1)
  if p.towel:towel(m)
  for j in [-1,1]:
   arms(m,j)

 # Smoothly surfaced rings with seams where the yarn colour changes.
 # The angular parametrisation keeps front stripes straight at the placket.
 func loft(rows,dye:Color,pattern:int,n:int,torso=false):
  var points=[]
  var step=TAU/n
  var angles=[]
  for k in n:
   angles.append(k*step)
   if pattern in [1,2] and k%2==0:
    angles.append((k+(.16 if pattern==1 else .39))*step)
  n=angles.size()
  for row in rows:
   var ring=PackedVector3Array()
   for angle in angles:
    var co=cos(angle)
    var radius=row[2] if co>0. else row[3]
    var v=co
    if torso:v=signf(co)*pow(absf(co),.776)
    if torso and p.top==8:
     # Soften the abdomen, collarbone and sternum through the surface.
     var x=absf(sin(angle))
     var y=row[0]
     if co>0.:
      radius+=.019*exp(-pow((x-.47)*3.3,2.)-pow((y-1.215)*13.,2.))
      radius-=.009*exp(-pow(7.*x,2.)-pow((y-1.242)*9.,2.))
      radius+=.009*exp(-pow((y-1.315-.029*x)*64.,2.))
      radius-=.006*exp(-pow((y-1.163)*48.,2.)-pow((x-.43)*2.8,2.))
     else:radius-=.007*exp(-pow(10.*x,2.))
    elif pattern or torso:
     v*=1.+.011*sin(9.*angle+row[0]*2.4)+.007*sin(13.*angle-row[0]*8.5)
    ring.append(Vector3(sin(angle)*row[1],row[0],-v*radius))
   points.append(ring)
  var below=PackedVector3Array()
  var accent=dye.lerp(Color("faf1db"),.35) if dye.get_luminance()<.55 else dye.lerp(Color("433632"),.29)
  for i in rows.size():
   var ring=points[i]
   var normals=PackedVector3Array()
   var next=points[mini(i+1,rows.size()-1)]
   var prev=points[maxi(i-1,0)]
   for k in n:
    var h=(k+1)%n
    var normal=(next[k]-prev[k]).cross(ring[h]-ring[k-1])
    normals.append(normal.normalized() if normal.length_squared()>0. else U)
   if i>0:
    for k in n:
     var h=(k+1)%n
     var col=dye
     if pattern==1 and k%3==0:col=accent
     elif pattern==2:
      if k%3==0:col=dye.lerp(accent,.52)
      if i%3==2:col=col.lerp(accent,.48)
     elif pattern==3 and i%2:col=dye.lerp(accent,.6)
     if torso and p.top==8:
      var gate=cos(angles[k])
      var y=(rows[i][0]+rows[i-1][0])*.5
      var x=absf(sin(angles[k]))
      var crease=exp(-pow((y-1.163)*65.,2.))*exp(-pow((x-.47)*2.7,2.))
      var hollow=exp(-pow((y-1.31)*47.,2.))*exp(-pow((x-.47)*3.,2.))
      var ribs=exp(-pow((y-1.09)*12.,2.))*exp(-pow((x-.77)*6.,2.))
      var shade=(.106*crease+.105*hollow+.076*ribs)*maxf(0.,gate)
      col=tint(col,1.-shade-.08*pow(x,7.)-.025*smoothstep(1.31,1.38,y))
     elif torso:
      var armpit=pow(absf(sin(angles[k])),6.)*smoothstep(.98,1.22,rows[i][0])
      col=tint(col,(.9 if i<3 else 1.)-.11*armpit)
     var idx=b.normals.size()
     b.face(prev[k],ring[k],ring[h],prev[h],col)
     b.normals[idx]=below[k]
     b.normals[idx+1]=normals[k]
     b.normals[idx+2]=normals[h]
     b.normals[idx+3]=below[h]
     if pattern==4 and i%2==0 and (k+i/2)%3==0 and (not torso or i<12):
      var a=(prev[k]+ring[k]+ring[h]+prev[h])*.25
      var normal=(normals[k]+normals[h]).normalized()
      var across=normal.cross(U).normalized()*.003
      var up=across.cross(normal)
      a+=normal*.0018
      b.face(a-across,a-up,a+across,a+up,accent)
   below=normals

 func profile(y):
  for i in range(1,shape.size()):
   var r=shape[i]
   if y<=r[0]:
    var s=shape[i-1]
    var a=clampf((y-s[0])/(r[0]-s[0]),0.,1.)
    return Vector3(lerpf(s[1],r[1],a),lerpf(s[2],r[2],a),lerpf(s[3],r[3],a))
  return Vector3(.081,.079,.08)

 func cloth(x,y,extra=.004,sign0=1.):
  var row=profile(y)
  var f=clampf(x/row.x,-.999,.999)
  var wave=asin(f)
  if sign0<0:wave=PI-wave
  var r=(row.y if sign0>0 else row.z)*pow(1.-f*f,.388)
  r*=1.+.011*sin(9.*wave+y*2.4)+.007*sin(13.*wave-y*8.5)
  return Vector3(x,y,-sign0*(extra+r))

 # A strip follows the torso in both axes instead of floating in front
 # of it. Each row holds height, left cut edge, right cut edge.
 func panel(rows,dye,extra,n=4,sign0=1.):
  var last=[]
  for cut in rows:
   var row=[]
   for k in n+1:
    var x=lerpf(cut[1],cut[2],float(k)/n)
    row.append(cloth(x,cut[0],extra,sign0))
    if k>0 and last:
     if sign0>0:b.face(last[k-1],row[k-1],row[k],last[k],dye)
     else:b.face(last[k-1],last[k],row[k],row[k-1],dye)
   last=row

 func neckline():
  var c=shirt
  var edge=tint(c,.79)
  var vest=p.top in [2,4,6,7]
  var round0= p.top in [3,5]
  var low=1.263 if p.top==2 else (1.296 if p.top==4 else (1.346 if round0 else 1.236))
  if p.get("court_shirt",false):low=1.151
  if p.top==6:low=1.29
  if p.top==7:low=1.319
  var opening=[]
  for i in 11:
   var t=i*.1
   var half=lerpf(.008,.078,t) if not vest else .092*sqrt(1.-pow(1.-t,2.))
   var y=lerpf(low,1.365,t)
   opening.append([y,-half,half])
   if i>0 and (vest or y<1.30 or round0 and y<1.352):
    for j in [-1,1]:
     var old=opening[i-1]
     b.rod(cloth(j*old[2],old[0],.007),cloth(j*half,y,.007),.005 if vest else .003,trim if p.top in [4,6,7] else edge,-1.,6)
  opening.append([1.374,-.082,.082])
  opening.append([1.38,-.078,.078])
  opening.append([1.383,-.075,.075])
  panel(opening,tint(skin,.95),.005,14)
  if vest:
   if p.top==6:
    # Elongated embroidered yoke, small cloth buttons and a double edge.
    var yoke=[[1.114,-.003,.003],[1.145,-.034,.034],[1.242,-.037,.037],[1.283,-.044,.044],[1.293,-.036,.036]]
    panel(yoke,tint(shirt,.88),.006)
    for j in [-1,1]:
     for i in range(1,yoke.size()):
      var a=yoke[i-1]
      var z=yoke[i]
      b.rod(cloth(j*a[2],a[0],.009),cloth(j*z[2],z[0],.009),.0031,trim,-1.,6)
     for i in 5:
      var center=cloth(j*.025,1.154+i*.029,.009)
      b.face(center-X*.004,center+U*.007,center+X*.004,center-U*.007,trim)
    for y in [1.15,1.19,1.23,1.27]:b.egg(cloth(0.,y,.011),Vector3(.006,.006,.004),LIGHT,8,5)
   if p.top==7:
    # Pin-tucked cotton top with a short rounded collar and three buttons.
    for j in [-1.,1.]:
     var rows=[]
     for k in 11:
      var t=k/10.
      var y=1.274+.089*t
      var outer=.046+.068*sqrt(maxf(0.,1.-(1.-t)*(1.-t)))
      var inner=.005+.079*sqrt(maxf(0.,1.-pow(1.-maxf(0.,t-.45)/.55,2.)))
      rows.append([y,j*inner,j*outer])
     panel(rows,cuff_color.lerp(Color("fff6de"),.63),.007,9)
    panel([[1.124,-.01,.01],[1.17,-.01,.01],[1.244,-.01,.01],[1.284,-.01,.01]],tint(shirt,.91),.002,4)
    for y in [1.25,1.192,1.134]:
     b.egg(cloth(0.,y,.006),Vector3(.007,.007,.003),trim,8,5)
    loft([[.924,profile(.924).x+.008,.182*scale_waist,.166*scale_waist],[.933,profile(.933).x+.008,.182*scale_waist,.166*scale_waist]],trim,0,36,true)
   if p.top==4:
    for y0 in [.965,.972]:
     loft([[y0,.999*profile(y0).x+.005,profile(y0).y+.005,profile(y0).z+.005],
      [y0+.004,profile(y0).x+.005,profile(y0).y+.005,profile(y0).z+.005]],trim,0,32,true)
   return
  if p.top==3:
   loft([[1.347,.106,.134,.125],[1.38,.101,.105,.107],[1.398,.094,.095,.096]],c,0,28)
   loft([[1.391,.098,.101,.101],[1.395,.098,.099,.10]],trim,0,28)
  else:
   for s in [-1.,1.]:
    var ring0=[]
    for i in 13:
     var a=lerpf(.79,PI,i/12.)
     var anchor=Vector3(.095*s*sin(a),1.388,-.095*cos(a))
     var outside=Vector3(.138*s*sin(a),1.35,-.124*cos(a))
     if i:
      b.face(ring0[0],anchor,outside,ring0[1],tint(c,1.06))
     ring0=[anchor,outside]
    # Soft peaked collar, creased along the roll line.
    var flap=[[1.256,.08,.082],[1.284,.046,.102],[1.316,.031,.122],[1.34,.046,.131],[1.356,.055,.108],[1.365,.061,.098],[1.378,.066,.081]]
    if round0:
     flap=[[1.27,.069,.071],[1.294,.048,.093],[1.316,.031,.11],[1.34,.008,.127],[1.356,.035,.106],[1.365,.046,.093],[1.378,.063,.081]]
    for row in flap:
     if s<0.:
      var q=row[1]
      row[1]=-row[2]
      row[2]=-q
    panel(flap,tint(c,1.1),.0145,7)
    for i in range(1,flap.size()):
     var first=flap[i-1]
     var last=flap[i]
     var j=1 if s<0. else 2
     b.rod(cloth(first[j],first[0],.015),cloth(last[j],last[0],.015),.0027,edge,-1.,5)
  var placket=[]
  for i in 16:
   var y=lerpf(1.106 if p.top==3 else .923,low,i/15.)
   placket.append([y,-.013,.013])
  panel(placket,tint(c,.925),.004)
  for i in (3 if p.top==3 or p.get("court_shirt",false) else 4):
   var y=low-.021-i*(.091 if p.top!=3 else .08)
   var v=cloth(0,y,.011)
   b.egg(v,Vector3(.008,.008,.0036),Color("f9edcf"),10,5)
   b.egg(v+F*.0033,Vector3(.0017,.003,.001),edge,5,3)
  if p.sari:return
  # Pocket, folded hem and the clip of an ink pen.
  var left=.047
  var right=.136
  panel([[1.111,.082,.106],[1.132,left,right],[1.176,left,right],[1.208,left,right]],tint(c,.956),.007,7)
  panel([[1.2,left,right],[1.209,left,right]],tint(c,1.087),.010,7)
  if p.top in [1,5]:
   b.rod(cloth(.104,1.196,.014),cloth(.104,1.243,.014),.005,Color("302f30"))
   b.rod(cloth(.104,1.183,.019),cloth(.104,1.234,.020),.0022,GOLD)
   b.egg(cloth(.104,1.237,.018),Vector3.ONE*.005,GOLD,7,4)
  panel([[1.272,-.145,.145],[1.279,-.145,.145]],tint(c,.81),.004,14,-1.)

 func necklace():
  var prev
  for i in 23:
   var a=(i-11)/11.
   var y=1.215+.159*pow(absf(a),1.65)
   var clearance=.019
   if p.sari:clearance+=.014*(1.-smoothstep(-.05,-.085,a*.086))
   if p.sari and p.top in [0,1,5] and a>0.:clearance+=.007*smoothstep(1.228,1.26,y)
   var pt=cloth(a*.086,y,clearance)
   if i:b.rod(prev,pt,.0027,GOLD if i%2 else LIGHT,-1.,5)
   prev=pt
  var pendant=cloth(0.,1.204,.033 if p.sari else .019)
  b.egg(pendant,Vector3(.011,.014,.005),GOLD,11,5)
  b.egg(pendant+F*.004,Vector3(.006,.008,.003),LIGHT,9,4)

 # Pleated sari pallu. The outer edges follow the body's changing depth,
 # pulled forward slightly above the blouse and converging at the shoulder.
 func drape():
  var dye=p.cloth
  var cuts=[0.,.024,.045,.12,.145,.159,.20,.29,.37,.48,.57,.68,.77,.85,.895,.961,.977,1.]
  var rows=[[.93,-.181,.069],[.954,-.18,.082],[.97,-.179,.099],
   [1.008,-.17,.139],[1.068,-.153,.166],[1.121,-.131,.181],[1.186,-.096,.19],
   [1.243,-.037,.197],[1.284,.005,.194],[1.316,.028,.19],[1.344,.047,.187],
   [1.365,.058,.183],[1.376,.066,.181],[1.383,.072,.179],[1.391,.079,.176]]
  for s in [1.]:
   var grid=[]
   var dyes=[]
   for row in rows:
    var y=row[0]
    var current=[]
    for i in cuts.size():
     var t=cuts[i]
     var x=lerpf(row[1],row[2],t)*shoulder/.207
     var extra=.023
     if s>0. and p.top in [0,1,5]:extra+=.008*smoothstep(1.228,1.26,y)
     var v=cloth(x,y,extra,s)
     if y<.973:
      var waist_z=(.187 if s>0. else .169)*scale_waist*pow(1.-pow(x/(.212*scale_waist),2.),.388)
      var aim=lerpf(waist_z*.86,waist_z+.018,smoothstep(.934,.955,y))
      v.z=lerpf(-s*aim,v.z,smoothstep(.954,.99,y))
     var t0=smoothstep(1.32,1.391,y)
     var shoulder_depth=sqrt(maxf(0.,(1.391-y)/.07))*.136
     v.z=-s*lerpf(maxf(absf(v.z),.067*smoothstep(1.015,1.203,y)),shoulder_depth,t0)
     if s>0. and p.top in [0,1,5] and y<1.388:
      v.z=minf(v.z,cloth(x,y,.032,s).z*(1.-smoothstep(1.374,1.393,y)))
     v.z-=s*(1.-t0)*.0045*sin(t*TAU*4.+y*2.)
     current.append(fit_shoulder(v))
     if i and not grid:
      var col=tint(dye,.98+.044*cos(t*TAU*4.+y*2.))
      if i in [1,3,5,15,17]:col=trim
      if i in [2,16]:col=trim.lerp(LIGHT,.57)
      dyes.append(col)
    grid.append(current)
   folded_cloth(grid,dyes,s)
  var w=scale_waist
  loft([[.856,.195*w,.164*w,.157*w],[.903,.211*w,.186*w,.174*w],
   [.929,.212*w,.188*w,.172*w],[.948,.211*w,.187*w,.17*w]],dye,0,32,true)
  loft([[.933,.214*w,.19*w,.175*w],[.944,.214*w,.19*w,.175*w]],trim,0,32,true)

 # Smooth the long direction of the cloth. The pleats still have distinct
 # fold lines along the warp.
 # A dupatta loops loosely from one shoulder to the other. The outer
 # selvedges are also used as the two free ends' shoulder attachment.
 func fit_shoulder(point):
  if point.y<1.321:return point
  # Match both ends to the uppermost supporting point in this shoulder
  # cross-section. Keep clearance for the edge of a rotating sleeve.
  var x=absf(point.x)
  var front=point.z<0.
  var z=absf(point.z)
  var y0=1.28
  for i in range(shape.size()-1,9,-1):
   var row=shape[i]
   var depth=row[2] if front else row[3]
   if x>row[1]:continue
   var reach=depth*pow(maxf(0.,1.-pow(x/row[1],2.)),.388)
   if z>reach:continue
   y0=row[0]
   if i<shape.size()-1:
    var hi=shape[i+1]
    var u=minf(1.,x/hi[1])
    var d=(hi[2] if front else hi[3])*pow(maxf(0.,1.-u*u),.388)
    var w=clampf((row[1]-x)/maxf(.001,row[1]-hi[1]),0.,1.)
    y0=lerpf(y0,hi[0],minf(w,clampf((reach-z)/maxf(.001,reach-d),0.,1.)))
   break
  var shoulder_r=.089*thickness
  var radial=pow((x-shoulder)/shoulder_r,2.)+pow(z/shoulder_r,2.)
  if radial<1.:y0=maxf(y0,1.286+.072*thickness*sqrt(1.-radial))
  var allowance=.009 if p.top in [4,6,7] else .020
  point.y=lerpf(point.y,minf(point.y,y0+allowance),smoothstep(1.324,1.389,point.y))
  return point

 func scarf():
  var grid=[]
  var dyes=[]
  var shade=p.cloth.lerp(shirt,.16)
  var across=[0.,.036,.08,.125,.155,.23,.3,.4,.48,.53,.59,.67,.75,.83,.89,.92,.963,1.]
  for l in across.size():
   var t=across[l]
   var points=[]
   var yarn=[]
   var dye=tint(shade,.98+.055*sin(t*TAU*4.))
   if l in [1,3,16]:dye=trim
   if l in [2,17]:dye=tint(trim,1.16)
   for i in 41:
    var u=(i-20.)/20.
    var hang=pow(maxf(0.,1.-u*u),.73)
    var x=u*(.169-.083*t)*shoulder/.207
    var y=1.391-(.232-.08*t)*hang
    var depth=absf(cloth(x,y,.031).z)
    var reach=lerpf(.124*sqrt(maxf(0.,(1.391-y)/.078)),depth,smoothstep(.04,.46,hang))
    var ridge=.007*sin(4.*TAU*t+.44*u)*hang
    points.append(fit_shoulder(Vector3(x,y,-reach-ridge)))
    if i:yarn.append(dye)
   grid.append(points)
   dyes.append(yarn)
  folded_cloth(grid,dyes,1.,true)

 # The mundani is gathered at the left shoulder and fans open behind the
 # waist. Its border runs along both sides, then turns across the lower
 # field with woven diamonds and a tiny fringe. One continuous rear mesh
 # follows the upper back before it is free to lift in a gust.
 func free_end(m,side):
  var sari=side==0
  var hem=.54 if sari else (.746 if side<0 else .691)
  var cuts=[0.,.015,.034,.064,.09,.11,.145,.185,.22,.25,.28,.315,.35,.39,.42,.45,.49,.53,.57,.61,.65,.69,.73,.77,.81,.85,.88,.9,.94,.978,1.]
  var levels=[hem,hem+.008,hem+.012,hem+.022,hem+.029,hem+.041,hem+.058,
   hem+.078,hem+.09,hem+.094,hem+.104,hem+.109,hem+.116,hem+.139]
  for y in [.746,.768,.812,.836,.89,.917,.943,.966,.99,1.019,1.063,1.102,1.144,1.182,1.219,1.251,1.281,1.316,1.343,1.363,1.377,1.385,1.391]:
   if y>levels.back()+.001:levels.append(y)
  var grid=[]
  var dyes=[]
  var shade=p.cloth if sari else p.cloth.lerp(shirt,.16)
  var gold=trim.lerp(LIGHT,.33)
  for j in levels.size():
   var y=levels[j]
   var low=1.-smoothstep(hem-.07,1.362,y)
   var free=1.-smoothstep(hem+.025,1.15,y)
   var left=lerpf(.079*shoulder/.207,-.206*scale_waist,low)
   var right=lerpf(.176*shoulder/.207,.165*scale_waist,low)
   if not sari:
    var center=side*lerpf(.1275*shoulder/.207,.118*scale_waist,low)
    var width=lerpf(.0415*shoulder/.207,.072*scale_waist,low)
    left=center-width
    right=center+width
   var row=[]
   var yarn=[]
   for i in cuts.size():
    var t=cuts[i]
    var x=lerpf(left,right,t)+.012*free*sin(y*8.+.51*side)
    var lift=(.017*sin(PI*t)+.004*sin(3.*PI*t)-.012*t)*free
    var supported=cloth(x,y,.016,-1.).z
    var hips=(.192*scale_waist+.016)*pow(maxf(.14,1.-pow(x/(.262*scale_waist),2.)),.32)
    var back=lerpf(hips,supported,smoothstep(.918,1.191,y))
    var shoulder_depth=sqrt(maxf(0.,(1.391-y)/.07))*.136
    back=lerpf(maxf(back,.091),shoulder_depth,smoothstep(1.315,1.391,y))
    var pleat=sin(TAU*t*(4. if sari else 3.)+.97*low+.47*side)
    var folds=pleat*(.006+.014*low)*(1.-smoothstep(1.27,1.391,y))
    var point=Vector3(x,y+lift,back+folds+.022*free)
    row.append(fit_shoulder(point))
    if i>0:
     var accent=i in [1,3,4,26,28,30]
     var col=shade
     if j in [1,3,5,9,11] or accent:col=trim
     if (i in [2,29] and j%2) or j in [4,10]:col=gold
     if j in [6,7,8] and i>4 and i<26:
      var phase=(i-5)%5
      var gem=phase==2 or (j==7 and phase in [1,3])
      if gem:col=gold if phase==2 else trim
     if j==13 and i%3==0 and sari:col=trim
     yarn.append(tint(col,.96+.11*pleat))
    if j==0 and i%2==1:
     var end=point+Vector3(.002*sin(i),-.021+.006*sin(1.43*i),.003)
     b.rod(point,end,.0022,trim,.0013,5)
     b.egg(point-U*.007,Vector3.ONE*.0031,gold,6,4)
   grid.append(row)
   dyes.append(yarn)
  folded_cloth(grid,dyes,-1.,true)
  var panel_node=b.flush(m.bodice)
  panel_node.name="Mundani" if sari else ("DupattaLeft" if side>0 else "DupattaRight")
  if not m.has("floating_cloth"):m.floating_cloth=[]
  m.floating_cloth.append(panel_node)
  var original=panel_node.mesh
  var arrays=original.surface_get_arrays(0)
  var verts=arrays[Mesh.ARRAY_VERTEX]
  var shapes=[]
  var mesh=ArrayMesh.new()
  # Normalised poses keep the shoulder normals stable. Relative normal
  # offsets of zero can become unit vectors in packed mesh storage.
  mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
  for name in ["Sway","Lift","Ripple","Seated","SwayLeft","Flutter"]:
   mesh.add_blend_shape(name)
   var blend=[]
   blend.resize(Mesh.ARRAY_MAX)
   var delta=PackedVector3Array()
   var n=arrays[Mesh.ARRAY_NORMAL].duplicate()
   delta.resize(verts.size())
   for k in verts.size():
    var pos=verts[k]
    var f=1.-smoothstep(hem-.05,1.25,pos.y)
    var gathered=maxf(.0,.962-pos.y)
    var support=smoothstep(.0,.16,gathered)
    match name:
     "Sway","SwayLeft":delta[k]=Vector3((.109 if sari else .092)*f,.032*f*pos.x,.013*pos.x*f)*((1. if name=="Sway" else -1.)/.32)
     "Lift":
      delta[k]=Vector3(.011*f*side,.069*f*f,.187*f)/.44
      n[k]=n[k].rotated(X,-.69*f)
     "Ripple","Flutter":
      var polarity=1. if name=="Ripple" else -1.
      delta[k]=Vector3(.012*cos(pos.y*11.),.018*sin(pos.x*16.),.022*sin(pos.y*17.+pos.x*5.))*f*polarity/.24
      n[k]=n[k].rotated(X,.46*cos(pos.y*17.+pos.x*5.)*f*polarity)
     "Seated":delta[k]=Vector3(.022*side*support,.84*gathered,-.018*support)
    delta[k]+=pos
   blend[Mesh.ARRAY_VERTEX]=delta
   blend[Mesh.ARRAY_NORMAL]=n
   shapes.append(blend)
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes)
  mesh.surface_set_material(0,original.surface_get_material(0))
  panel_node.mesh=mesh
  panel_node.custom_aabb=mesh.get_aabb().grow(.24)

 func folded_cloth(grid,dyes,s,nested=false):
  var prior=[]
  for i in grid.size():
   var row=grid[i]
   var above=grid[mini(i+1,grid.size()-1)]
   var below=grid[maxi(0,i-1)]
   var normals=[]
   for k in row.size()-1:
    var across=row[k+1]-row[k]
    var last_norm=(above[k]-below[k]).cross(across).normalized()*s
    var this_norm=(above[k+1]-below[k+1]).cross(across).normalized()*s
    if i>0:
     var idx=b.normals.size()
     var tint0=dyes[i][k] if nested else dyes[k]
     if s>0:
      b.face(below[k],row[k],row[k+1],below[k+1],tint0)
      b.normals[idx+1]=last_norm
      b.normals[idx+3]=prior[k][1]
     else:
      b.face(below[k],below[k+1],row[k+1],row[k],tint0)
      b.normals[idx+1]=prior[k][1]
      b.normals[idx+3]=last_norm
     b.normals[idx]=prior[k][0]
     b.normals[idx+2]=this_norm
    normals.append([last_norm,this_norm])
   prior=normals

 # Each half is hung from a shoulder pivot so it can lift away from the
 # body in motion. Both edges meet along the top seam.
 func towel(m):
  m.towel_ends=[]
  var anchor=Vector3(-.134*shoulder/.207,1.398,0.)
  var hem=p.towel_color.lerp(Color("772c23"),.86)
  for s in [1.,-1.]:
   var base=.989 if s>0. else .951
   var grid=[]
   var dyes=[]
   var cuts=[0.,.031,.062,.086,.146,.25,.36,.47,.58,.7,.81,.92,.95,.974,1.]
   var heights=[base,base+.008,base+.017,base+.023,base+.034,base+.04,base+.044,base+.051,base+.068,
    1.132,1.218,1.267,1.316,1.347,1.373,1.389,anchor.y]
   for l in heights.size():
    var y=heights[l]
    var current=[]
    var row_dyes=[]
    for i in cuts.size():
     var t=cuts[i]
     var hanging=smoothstep(1.28,1.05,y)
     var x=anchor.x+(t-.5)*.109+(.014 if s<0. else .011)*hanging
     var extra=.014
     if p.top not in [2,4]:extra+=.019*smoothstep(1.211,1.259,y)
     var z=absf(cloth(x,y,extra,s).z)
     var floor_z=(.154 if s>0 else .138)*scale_waist
     z=lerpf(z,maxf(z,floor_z),smoothstep(1.29,1.11,y))
     if p.sari:
      # Keep the towel above the pallu where the two cross at the waist.
      var support=maxf(floor_z+.03,absf(cloth(x,y,.041,s).z))
      z=lerpf(z,maxf(z,support),smoothstep(1.29,1.153,y))
     var turn=smoothstep(1.313,anchor.y,y)
     z=lerpf(maxf(z,.094),(.142 if p.top not in [2,4] else .129)*sqrt(maxf(0.,(anchor.y-y)/.086)),turn)
     if s>0. and p.top in [0,1,5] and y>1.3:
      # Allow room for the pointed lapel beneath the towel.
      var corner=.018*smoothstep(-.149,-.087,x)
      z+=corner*smoothstep(1.30,1.357,y)*(1.-smoothstep(1.376,anchor.y,y))
     z+=(1.-turn)*.005*sin(TAU*3*t+.9*hanging)
     var pt=Vector3(x,y+.004*hanging*sin(PI*t),-z*s)-anchor
     current.append(pt)
     if i:
      var dye=p.towel_color
      if l in [2,4,6] or i in [2,13]:dye=hem
      elif l==8:dye=GOLD
      row_dyes.append(dye)
     if not l and i%2:
      b.rod(pt,pt+Vector3(.001,-.013+.003*cos(i),0),.0026,p.towel_color,.0019,5)
    grid.append(current)
    dyes.append(row_dyes)
   folded_cloth(grid,dyes,s,true)
   m.towel_ends.append(b.flush(m.bodice,anchor))

 func arm_shape(rows,dye,pattern):
  var r=[]
  for row in rows:
   r.append([row[0],row[1]*thickness,row[2]*thickness,row[3]*thickness])
  loft(r,dye,pattern,16)

 func sleeve():
  var end=[-.193,-.253,-.01,-.288,-.144,-.22,-.288,-.145][p.top]
  var hem=.073 if p.top in [1,3,4,6,7] else .076
  arm_shape([[end,hem,hem,hem],[end+.035,hem+.002,hem+.002,hem+.004],
   [end*.5,.081,.083,.084],[end*.24,.085,.089,.089],[0.,.086,.089,.089],
   [.026,.079,.082,.082],[.05,.062,.066,.066],[.065,.04,.038,.038],[.071,.0,.0,.0]],shirt,p.pattern)
  var radius=hem*thickness
  if p.top==1:
   b.rod(U*(end-.006),U*(end+.015),radius+.007,cuff_color,radius+.009,18)
   b.rod(U*(end+.015),U*(end+.032),radius+.01,tint(cuff_color,.94),radius+.007,18)
   b.rod(U*(end+.032),U*(end+.036),radius+.008,tint(shirt,.74),radius+.004,18)
  elif p.top not in [3,6]:
   var dye=trim if p.top in [4,7] else tint(shirt,.94)
   b.rod(U*(end-.005),U*(end+.012),radius+.001,dye,radius+.004,18)
   b.rod(U*(end+.015),U*(end+.019),radius+.004,tint(dye,1.08),-1.,18)

 func arms(m,j):
  if p.top in [2,8]:
   # Sculpt the deltoid and upper arm together, with a rounded cap.
   arm_shape([[-.284,.049,.052,.056],[-.237,.052,.057,.059],
    [-.162,.06,.065,.065],[-.118,.062,.068,.068],[-.085,.059,.065,.066],
    [-.056,.065,.07,.071],[-.034,.071,.074,.074],[.001,.073,.078,.077],
    [.023,.069,.072,.073],[.046,.054,.057,.06],[.06,.033,.034,.037],[.065,.003,.005,.005]],skin,0)
  elif p.top not in [3,6]:
   arm_shape([[-.284,.049,.052,.056],[-.237,.052,.057,.059],
    [-.161,.058,.066,.064],[-.105,.063,.07,.07],[-.075,.061,.066,.067],
    [-.041,.066,.068,.07],[.005,.07,.074,.074]],skin,0)
  if p.top not in [2,8]:sleeve()
  m.arms.append(b.flush(m.body,Vector3(j*shoulder,1.286,0.)))
  if p.top in [3,6]:
   b.egg(Vector3.ZERO,Vector3.ONE*.072*thickness,shirt,14,8)
   arm_shape([[-.161,.055,.058,.058],[-.11,.062,.063,.064],[-.063,.071,.073,.073],[0.,.072,.072,.072]],shirt,p.pattern)
   b.rod(U*-.141,U*-.175,.062*thickness,cuff_color,.058*thickness,16)
   b.rod(U*-.166,U*-.171,.061*thickness,trim,.06*thickness,16)
  else:
   b.egg(Vector3.ZERO,Vector3(.051,.054,.056)*thickness,skin,14,8)
  arm_shape([[-.23,.032,.037,.038],[-.191,.033,.039,.04],[-.151,.04,.045,.047],
   [-.098,.051,.054,.057],[-.055,.055,.06,.059],[-.032,.054,.058,.058],[0.,.049,.052,.055]],skin,0)
  b.egg(U*-.23,Vector3(.032,.027,.038)*thickness,skin,12,7)
  wrist(j)
  m.fore.append(b.flush(m.arms.back(),Vector3.DOWN*.284))
  hand(m,j)
  if p.wrist==1 and j==1:
   var dial=Vector3(.041*thickness+.009,-.197,0.)
   # The forearm runs from the elbow towards local -Y. Place twelve
   # towards the knuckles. Both hands and the painted indices share
   # that orientation, even when the bar and wrist roll.
   var dial_frame=Node3D.new()
   dial_frame.name="WristDial"
   m.fore.back().add_child(dial_frame)
   dial_frame.transform=Transform3D(Basis(X,PI),dial)
   var ink=Color("33231e")
   b.rod(-U*.002,U*.011,.0022,ink,.0012,6)
   m.watch_hour=b.flush(dial_frame,Vector3.ZERO)
   b.rod(-U*.003,U*.016,.0017,ink,.0009,6)
   b.egg(X*.001,Vector3.ONE*.0023,GOLD,7,4)
   m.watch_minute=b.flush(dial_frame,X*.0015)

 func wrist(j):
  if p.wrist==1 and j==1:
   var dark=Color("42291e")
   var center=Vector3(.041*thickness,-.197,0.)
   b.rod(U*-.182,U*-.212,.043*thickness,dark,.04*thickness,16)
   b.rod(center-X*.003,center+X*.006,.024,GOLD,.023,18)
   b.rod(center+X*.006,center+X*.007,.02,Color("f6e5bc"),-1.,18)
   for i in 12:
    var offset=(-U).rotated(X,i*PI/6.)
    b.rod(center+X*.008+offset*(.013 if i==0 else .016),center+X*.008+offset*.019,.0016 if i==0 else .0012,Color("922718") if i==0 else dark,-1.,4)
   b.rod(center-F*.021,center-F*.026,.0037,GOLD,.0031,7)
  if p.wrist==2:
   for i in (5 if j==1 else 3):
    var y=-.212+i*.008
    var radius=(.045+i*.0007)*thickness
    b.rod(U*y,U*(y+.006),radius,GOLD if i%2==0 else LIGHT,radius+.001,16)
  if p.wrist==3 and j==-1:
   b.rod(U*-.207,U*-.196,.041*thickness,Color("882e1c"),.042*thickness,14)
   b.rod(U*-.203,U*-.2,.042*thickness,GOLD,.043*thickness,14)

 func hand(m,j):
  var width=lerpf(1.,thickness,.53)
  b.egg(Vector3(0,-.034,0),Vector3(.027,.046,.043)*width,skin,13,8)
  b.egg(Vector3(0,-.018,-.007),Vector3(.027,.034,.039)*width,skin,10,6)
  for k in 4:
   var joint=Vector3(.002*j,-.053,(k-1.5)*.019)*width
   var knuckle=joint+Vector3(-j*.005,-.034+.002*absf(k-1.),.001)
   var tip=knuckle+Vector3(-j*.018,-.025+.003*absf(k-1.),.001)
   if k==3:
    knuckle.y+=.006
    tip.y+=.009
   b.rod(joint,knuckle,.012*width,skin,.010*width,8)
   b.rod(knuckle,tip,.010*width,skin,.009*width,8)
   b.egg(knuckle,Vector3.ONE*.0105*width,skin,7,4)
   b.egg(tip,Vector3.ONE*.009*width,skin,7,4)
  var thumb=Vector3(-j*.026,-.062,-.049)*width
  b.rod(Vector3(0,-.019,-.019),thumb,.019*width,skin,.014*width,9)
  b.egg(thumb,Vector3.ONE*.014*width,skin,9,5)
  m.hands.append(b.flush(m.fore.back(),Vector3.DOWN*.23))
