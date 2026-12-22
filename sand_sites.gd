extends RefCounted

# World-space marks shared by foot placement, pan arcs and the scenery.
# Both stops face down local +Z. The load is handled on local +X.
const Craft=preload("res://craft.gd")
const BOARD=preload("res://fonts/board.tres")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const TIMBER=Color("603e29")
const PLANK=Color("a67547")
const BAMBOO=Color("bf9550")
const COIR=Color("785330")
const IRON=Color("494744")
const LIME=Color("ffebb4")
const RED=Color("af3624")
const MORTAR=Color("9c8972")
const LATERITE=[Color("ad502d"),Color("a94a2a"),Color("c3683a"),Color("be5931"),Color("9a4229")]
const LANES=[-.38,-1.76]
const RISE=.5
const LANDING=1.9
const RUN=1.9
const HEIGHT=.9
const SHORE_HEIGHT=.56
const SHORE_X=10.42
const PICKUP_NAME="River sand"
const SITE_NAME="Building site"
var source:Array[Vector3]=[]
var dump:Array[Vector3]=[]
var dig:Array[Vector3]=[]
var tip:Array[Vector3]=[]
var sieve:Vector3
var registration:Vector3
var foreman:Vector3
var pile:Vector3
var river:Vector3
var site:Vector3
var ladder:MeshInstance3D
var heap:MeshInstance3D
var heap_shape:CollisionShape3D
var shore:Array[MeshInstance3D]=[]
var shore_shapes:Array[CollisionShape3D]=[]
var held=-1
var amount=-1.
var noise=RandomNumberGenerator.new()

func setup(g,truck):
 noise.seed=198406
 river=_ground(g,Vector3(truck.RIVER.x,0.,truck.RIVER.y))
 site=_ground(g,Vector3(truck.SITE.x,0.,truck.SITE.y))
 registration=_ground(g,river+X*2.6+Z*1.3)
 for lane in LANES:
  var z=river.z+lane
  # The two approaches end on opposite sides of each heap. Farther
  # downstream the bank curves, so follow its surveyed edge to wade out.
  var x=g.bank_at(z,true)+3.39
  source.append(Vector3(x,g.river_bed(x,z),z))
  dump.append(_ground(g,Vector3(SHORE_X+1.,0.,z)))
  dig.append(_ground(g,Vector3(SHORE_X-1.25,0.,z)))
  tip.append(foot(g,river+X*1.55+Z*lane))
 foreman=_ground(g,site-X*3.6-Z*2.4)
 pile=_ground(g,site-X*3.6+Z*1.21)
 _bank(g)
 _worksite(g)
 _ladder(g)
 for stop in truck.car.duty.stops:
  _tracks(g,stop,true)
  _tracks(g,stop,false)
 _sand(g)
 for i in 2:_shore(g,i)
 stockpile(g,0)
 # Vehicles index fixed walls on first use. Include newly laid walls if
 # another service has already inspected the roads during village setup.
 if g.walls.has_meta("district_grid"):g.walls.remove_meta("district_grid")
 update(g,0.)

func _ground(g,p:Vector3)->Vector3:
 return Vector3(p.x,g.surface_height(p.x,p.z),p.z)

func foot(g,p:Vector3)->Vector3:
 var floor_point=_ground(g,p)
 var d=p-river
 if d.x<1.34 or d.x>LANDING+RUN:return floor_point
 for lane in LANES:
  if absf(d.z-lane)>.42:continue
  var finish=river+X*(LANDING+RUN)+Z*lane
  floor_point.y=lerpf(river.y+RISE,g.surface_height(finish.x,finish.z),maxf(0.,(d.x-LANDING)/RUN))
  break
 return floor_point

# Keep the angle of repose fixed as the volume changes. The visual pile
# and its walkable hull are built once, and scaled together on each pour.
func pile_height(delivered:float)->float:
 return HEIGHT*pow(clampf(delivered,0.,1.),1./3.)

func update(_g,delivered:float):
 var fill=clampf(delivered,0.,1.)
 if fill==amount:return
 amount=fill
 heap.visible=fill>0.
 heap_shape.disabled=not heap.visible
 if not heap.visible:return
 heap.scale=Vector3.ONE*(pile_height(fill)/HEIGHT)
 heap_shape.scale=heap.scale

# Both workers take turns, starting in lane zero. While drawing down
# the stock an odd last measure is on the second worker's side.
func stockpile(g,n:int):
 var count=clampi(n,0,10)
 var first=0 if count%2==0 or g.sand.stage!="loading" else 1
 var key=count*2+first
 if held==key:return
 held=key
 for i in 2:
  var pans=count/2+int(i==first and count%2==1)
  shore[i].visible=pans>0
  shore_shapes[i].disabled=pans==0
  if pans>0:
   shore[i].scale=Vector3.ONE*pow(pans/5.,1./3.)
   shore_shapes[i].scale=shore[i].scale

func _batch(b,root,title,reach=90.):
 var model=b.flush(root)
 model.name=title
 model.visibility_range_end=reach
 model.visibility_range_end_margin=3.
 if reach<50.:model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return model

func _sand(g):
 var b=Craft.new()
 var previous=[]
 for j in 11:
  var row=[]
  var r=j*.1
  for i in 33:
   var a=i*TAU/32.
   var radius=r*(1.+.052*sin(3.*a)+.031*cos(5.*a)+.024*sin(12.*a))
   var relief=.066*sin(4.*a-3.*r)+.029*cos(9.*a+r)
   var h=HEIGHT*(1.-r)+(relief+.028)*sin(PI*r)-.075*pow(r,8.)
   var p=Vector3(cos(a)*radius*1.55,h,sin(a)*radius*1.8)
   row.append(p)
   if i and j:
    var tone=Color("cb975a").lerp(Color("a36a37"),.3*r+noise.randf_range(.02,.22))
    b.face(previous[i-1],previous[i],p,row[i-1],tone)
  previous=row
 heap=_batch(b,g,"Delivered river sand",73.)
 heap.position=pile
 heap_shape=_walkable(g,heap)

func _walkable(g,model):
 var hull=CollisionShape3D.new()
 hull.shape=model.mesh.create_trimesh_shape()
 hull.shape.backface_collision=true
 hull.position=model.position
 g.walls.add_child(hull)
 return hull

func _shore(g,lane):
 var b=Craft.new()
 var centre=_ground(g,Vector3(SHORE_X,0.,dig[lane].z))
 # Low overlapping cones with darker wet toes and small wash channels.
 # Follow the slope of the bank under the river-facing skirt.
 var previous=[]
 var toes=[]
 for j in 9:
  var r=j/8.
  var row=[]
  for i in 25:
   var a=i*TAU/24.
   var spread=1.+.036*sin(5.*a+lane)+.023*cos(3.*a-lane)
   var edge=Vector3(.85*cos(a),0.,.93*sin(a))*spread
   if j==0:toes.append(g.surface_height(centre.x+edge.x,centre.z+edge.z)-centre.y)
   var wash=.016*sin(6.*a+r*2.+lane)+.009*cos(9.*a-r)
   var h=SHORE_HEIGHT*(1.-r)+wash*sin(PI*r)+toes[i]*r-.033*pow(r,6.)
   var p=edge*r+Y*h
   row.append(p)
   if i and j:
    var damp=.56*r+.14*sin(5.*a+r+lane)+noise.randf_range(.01,.21)
    var tone=Color("c89862").lerp(Color("765339"),damp)
    b.face(previous[i-1],previous[i],p,row[i-1],tone)
  previous=row
 var mound=_batch(b,g,"Washed bank sand %d"%lane,60.)
 mound.position=centre
 shore.append(mound)
 shore_shapes.append(_walkable(g,mound))

func _bank(g):
 var b=Craft.new()
 _apron(g,b,true)
 for lane in LANES:_ramp(g,b,lane)
 _board(g,b,_ground(g,river+X*3.+Z*3.4),-1.98,"മണൽക്കടവ്","RIVER SAND",Color("205d56"))
 _vallam(g,b,river+X*5.17-Z*5.61)
 _batch(b,g,"River sand landing")
 for lane in 2:
  var bank=dig[lane]
  var start=river+X*3.95+Z*LANES[lane]
  for i in 3:
   var p=start.lerp(bank,i/3.)+Z*(.09 if i%2 else -.09)
   var at=_ground(g,p)+Y*.022
   var slope=Basis(Z,atan2(g.surface_height(p.x+.11,p.z)-g.surface_height(p.x-.11,p.z),.22))
   var turn=slope*Basis(Y,.13 if i%2 else -.13)
   var damp=Color("936337").lerp(Color("745034"),i/3.)
   b.box(at,Vector3(.176,.005,.075),damp,turn)
   b.box(at+turn.x*.089,Vector3(.078,.005,.101),damp,turn)
 # Damp gravel and coarse rejects collect along the toe of the washed bank.
 for i in 89:
  var z=river.z+noise.randf_range(-4.1,4.1)
  var distance=noise.randf_range(-.31,1.15)
  var p=_ground(g,Vector3(g.bank_at(z,true)+distance,0.,z))
  if minf(dig[0].distance_to(p),dig[1].distance_to(p))<.28:continue
  var size=noise.randf_range(.026,.097)
  b.egg(p+Y*.009,Vector3(1.,.51,.85)*size,[MORTAR,COIR,IRON,PLANK][i%4],5,3)
 sieve=_ground(g,river+X*5.36+Z*2.08)
 _sieve(g,b,sieve)
 _batch(b,g,"Screen and washed gravel",34.)

func _ramp(g,b,lane):
 var head=river+X*LANDING+Y*RISE+Z*lane
 var toe=_ground(g,head+X*RUN)
 var slope=Basis(Z,atan2(toe.y-head.y,RUN))
 var half=Z*.42
 # One walkable surface across the small gaps between timber boards.
 var lip=head-X*.56
 g.col_mesh(PackedVector3Array([lip-half,head-half,head+half,lip-half,head+half,lip+half,
  head-half,toe-half,toe+half,head-half,toe+half,head+half]))
 g.solid(head.x-.175,head.z,.35,.82,RISE-.015,river.y)
 for i in 4:
  var off=Z*(i-1.5)*.21
  var shade=PLANK*noise.randf_range(.86,1.15)
  b.box(head+off-X*.28-Y*.032,Vector3(.56,.064,.204),shade)
  b.box((head+toe)*.5+off-slope.y*.032,Vector3(head.distance_to(toe),.064,.204),shade,slope)
 for i in 6:
  b.box(head.lerp(toe,(i+.6)/6.)+slope.y*.006,Vector3(.048,.016,.81),TIMBER,slope)
 for side in [-1.,1.]:
  var off=Z*.313*side
  for dx in [-.45,-.09]:
   var post=head+off+X*dx
   b.box(post-Y*.31,Vector3(.085,.45,.085),TIMBER)
  b.box(head+off-X*.27-Y*.102,Vector3(.55,.074,.096),TIMBER)
  b.box(head.lerp(toe,.455)+off-slope.y*.104,Vector3(1.78,.08,.083),TIMBER,slope)
  var mid=head.lerp(toe,.5)+off
  b.box(mid-Y*.183,Vector3(.088,.212,.088),TIMBER)
  b.rod(head+off-X*.1-Y*.42,head.lerp(toe,.58)+off-Y*.094,.033,PLANK,-1,5)

func _ladder(g):
 var b=Craft.new()
 var top=site+Y*1.85+Z*2.64
 var foot_point=_ground(g,site+Z*3.22)
 var along=(top-foot_point).normalized()
 for side in [-1.,1.]:
  var off=side*X*.31
  b.rod(foot_point+off,top+off+along*.12,.04,TIMBER,.035,7)
  b.rod(top+off-along*.07,top+off+along*.035,.046,COIR,-1.,7)
 for i in range(1,8):
  var step=foot_point.lerp(top,i/7.)
  b.box(step,Vector3(.737,.046,.083),PLANK)
  for side in [-1.,1.]:
   var point=step+X*.308*side
   b.rod(point-along*.048,point-along*.018,.044,COIR,-1.,6)
 ladder=_batch(b,g,"Tailboard ladder",63.)
 ladder.hide()

func _worksite(g):
 var b=Craft.new()
 _apron(g,b,false)
 _board(g,b,_ground(g,site-X*3.26+Z*4.86),1.24,"വീടുപണി","BUILDING SITE",Color("973f29"))
 var front=_ground(g,site-X*7.1)
 _house(g,b,front)
 _batch(b,g,"Laterite house under construction",126.)
 _scaffold(g,b,front+Z*1.17)
 _bench(g,b,foreman-X*1.13)
 _materials(g,b,front+X*1.41-Z*3.94)
 _batch(b,g,"Masons' staging and tally desk",58.)

# Lay a worn strip over the same bank lattice that supports barefoot
# workers. The damp band disappears just below the wave trough.
func _apron(g,b,bank):
 var origin=river if bank else site
 var side=1. if bank else -1.
 var previous=[]
 for j in 25:
  var row=[]
  var z=origin.z+(j-12)*(.388 if bank else .454)
  var edge=absf(j-12)/12.
  var left=-1.62+.67*pow(edge,5.)+noise.randf_range(-.22,.18)
  var right=g.bank_at(z,true)-origin.x+1.9 if bank else 8.+noise.randf_range(-.34,.25)
  for i in 25:
   var x=lerpf(left,right,i/24.)
   var depth=sin(i*.72+j)*.045+pow(edge,9.)*(.35*cos(i*2.1)-.32*signf(j-12))
   var p=_ground(g,Vector3(origin.x+side*x,0.,z+depth))+Y*.013
   row.append(p)
   if i and j:
    var wet=smoothstep(right-4.2,right-.88,x) if bank else .2*pow(edge,4.)
    var dry=Color("cea065") if bank else Color("b97545")
    var clay=dry.lerp(Color("946036"),wet)*noise.randf_range(.958,1.04)
    if bank:b.face(previous[i-1],row[i-1],p,previous[i],clay)
    else:b.face(previous[i-1],previous[i],p,row[i-1],clay)
  previous=row

# The turn-in and departure scrape different arcs, even on the same
# side of the road. End each pair of wheel marks at the tarmac.
func _tracks(g,stop,arrival):
 var b=Craft.new()
 var path=stop.path
 var start=maxf(stop.turn-4.,0.) if arrival else 0.
 var end=stop.d if arrival else minf(24.,stop.d)
 var steps=ceili((end-start)/.37)
 for side in [-1.,1.]:
  var prev=[]
  for i in steps+1:
   var d=lerpf(start,end,float(i)/steps)
   var along=path.sample_baked(minf(stop.d,d+.24))-path.sample_baked(maxf(0.,d-.24))
   var across=Vector3(along.z,0.,-along.x).normalized()
   var p=path.sample_baked(d)+across*(side*.86)
   if g.road_distance(p.x,p.z)<3.52:
    prev=[]
    continue
   var wide=across*noise.randf_range(.119,.157)
   var a=_ground(g,p-wide)+Y*.026
   var c=_ground(g,p+wide)+Y*.026
   if not prev.is_empty():
    var shade=Color("92623b")*noise.randf_range(.92,1.07)
    b.face(prev[0],a,c,prev[1],shade)
    b.face(prev[0]+Y*.003,prev[0].lerp(a,.16)+Y*.003,prev[1].lerp(c,.34)+Y*.003,prev[1].lerp(c,.2)+Y*.003,shade.darkened(.12))
   prev=[a,c]
 if not b.vertices.is_empty():_batch(b,g,"Tyre tracks",43.)

func _board(g,b,p,angle,heading,subheading,dye):
 var frame=Basis(Y,angle)
 var center=p+Y*1.49
 b.box(center,Vector3(2.03,.768,.071),TIMBER,frame)
 b.box(center+frame.z*.036,Vector3(1.97,.71,.026),LIME,frame)
 b.box(center+frame.z*.052,Vector3(1.915,.659,.014),dye,frame)
 for side in [-1.,1.]:
  var post=p+frame.x*side*.824-frame.z*.08
  b.box(post+Y*.86,Vector3(.094,2.04,.094),TIMBER,frame)
  g.solid(post.x,post.z,.12,.12,1.94,post.y-.092)
  for d in [-.23,.23]:
   var pin=center+frame.x*.887*side+frame.z*.058+Y*d
   b.rod(pin,pin+frame.z*.009,.016,MORTAR,-1.,6)
 for line in 2:
  var label=Label3D.new()
  label.text=heading if line==0 else subheading
  label.language="ml" if line==0 else "en"
  label.font=BOARD if line==0 else ThemeDB.fallback_font
  label.font_size=52
  label.outline_size=0
  label.double_sided=false
  label.pixel_size=minf(.0064 if line==0 else .0039,1.65/label.font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,52).x)
  label.modulate=LIME if line==0 else Color("ffc75a")
  label.position=center+frame.z*.067+Y*(.102 if line==0 else -.174)
  label.rotation.y=angle
  label.visibility_range_end=44.
  g.add_child(label)

# A work canoe hauled clear of the channel onto a pair of timber rollers.
func _vallam(g,b,p):
 for z in [-1.19,1.15]:
  b.rod(p+Z*z-X*.62,p+Z*z+X*.62,.075,TIMBER,-1.,7)
 var last=[]
 for j in 15:
  var t=(j-7)/7.
  var width=.465*(1.-t*t)+.028
  var mid=p+Z*t*2.06+Y*(.073+.394*pow(t,4.))
  var row=[]
  for side in [-1.,1.]:
   var base=mid+X*width*side*.49
   var gunwale=mid+X*width*side+Y*.345
   var points=[base,base.lerp(gunwale,.51),base.lerp(gunwale,.81),base.lerp(gunwale,.91),gunwale]
   if j:
    var old=last[row.size()]
    for k in 4:b.face(old[k],old[k+1],points[k+1],points[k],[Color("33271f"),TIMBER,RED,Color("3f2b20")][k])
    b.rod(old[-1],gunwale,.027,PLANK,-1.,5)
   if j%2==0:b.rod(base,gunwale-X*side*.035,.021,TIMBER,-1.,5)
   row.append(points)
  if j:b.face(last[0][0],row[0][0],row[1][0],last[1][0],TIMBER)
  if j in [0,14]:b.face(row[0][0],row[1][0],row[1][-1],row[0][-1],TIMBER)
  if j in [3,7,11]:b.box(mid+Y*.286,Vector3(width*1.82,.046,.185),PLANK)
  last=row
 b.rod(p+Vector3(-.25,.402,-1.15),p+Vector3(.22,.41,1.13),.023,BAMBOO)
 b.box(p+Vector3(.17,.434,.887),Vector3(.156,.024,.48),TIMBER,Basis(Y,.202))
 var tie=p+Vector3(-.735,.034,1.47)
 b.rod(tie-Y*.09,tie+Y*.416,.059,TIMBER)
 b.rod(tie+Y*.299,p+Vector3(0,.78,2.06),.016,COIR,-1.,5)
 g.solid(p.x,p.z,.78,3.49,.456,p.y-.01)

func _sieve(g,b,p):
 var frame=Basis(Z,.96)
 for side in [-1.,1.]:
  b.box(p+Z*side*.542+frame.x*.85,Vector3(1.74,.074,.062),PLANK,frame)
  var top=p+frame.x*1.54+Z*side*.53
  b.rod(p+X*1.52+Z*side*.53,top,.041,TIMBER,-1.,6)
  b.rod(top-frame.x*.054,top+frame.x*.048,.056,COIR,-1.,6)
 for edge in [.08,1.61]:
  b.box(p+frame.x*edge,Vector3(.082,.082,1.1),PLANK,frame)
 for i in 19:
  b.box(p+frame.x*.85+Z*(i-9)*.054,Vector3(1.47,.009,.009),IRON,frame)
 for i in 27:
  b.box(p+frame.x*(.142+.054*i),Vector3(.008,.01,1.06),IRON,frame)
 b.egg(p+X*.691,Vector3(.66,.44,.61),Color("bf8f53"),12,6)
 for i in 14:
  var q=p+Z*noise.randf_range(-.52,.59)-X*noise.randf_range(.04,.28)
  b.egg(q+Y*.038,Vector3(.082,.067,.076),MORTAR*noise.randf_range(.62,1.04),5,3)
 g.solid(p.x+.79,p.z,1.31,1.03,1.29,p.y)

# Dressed laterite in a running bond. Every second course begins with
# half a stone. The core shows through the relieved joints as mortar.
func _wall(g,b,start,axis,length,courses,base=0):
 var width=axis*length
 var across=axis.cross(Y).abs()
 var low=start+Y*(base*.203)
 var p=low+width*.5
 var h=courses*.203
 var size=width+across*.19
 b.box(p+Y*(h*.5-.013),size+Y*(h-.018),MORTAR)
 g.solid(p.x,p.z,size.x,size.z,h,p.y)
 for j in courses:
  var x=0.
  while x<length-.002:
   var end=minf(length,x+(.198 if x==0. and (j+base)%2==1 else .396))
   if length-end<.096:end=length
   var mid=low+axis*((x+end)*.5)+Y*(j+.5)*.203
   var brick=axis*(end-x-.016)+across*noise.randf_range(.204,.224)+Y*.184
   b.box(mid,brick,LATERITE[noise.randi()%LATERITE.size()])
   x=end

func _house(g,b,front):
 var center=front-X*2.7
 b.box(center-Y*.142,Vector3(5.91,.327,8.83),Color("988671"))
 # The centre doorway remains walkable. Window sills sit four courses up.
 for part in [[-4.2,1.14,12],[-3.06,1.43,4],[-1.63,.92,12],[.71,.92,12],[1.63,1.43,4],[3.06,1.14,11]]:
  _wall(g,b,front+Z*part[0],Z,part[1],part[2])
 for side in [-1.,1.]:
  var p=front-X*5.28+Z*4.088*side
  _wall(g,b,p,X,2.46,8 if side>0 else 11)
  _wall(g,b,p+X*2.46,X,2.71,10 if side>0 else 12)
  var window=front+Z*2.345*side+Y*.812
  for edge in [-1.,1.]:
   b.box(window+Z*edge*.673+Y*.711,Vector3(.176,1.422,.082),TIMBER)
  for h in [.041,1.381]:b.box(window+Y*h,Vector3(.174,.082,1.29),TIMBER)
  for i in range(-4,5):
   var bar=window+Z*i*.136
   b.rod(bar+Y*.08,bar+Y*1.34,.011,IRON,-1.,5)
  var jamb=front+Z*.663*side
  b.box(jamb+Y*1.1,Vector3(.226,2.2,.09),TIMBER)
  g.solid(jamb.x,jamb.z,.224,.084,2.2,front.y)
 _wall(g,b,front-X*5.39-Z*4.2,Z,3.41,9)
 _wall(g,b,front-X*5.39-Z*.79,Z,2.14,4)
 _wall(g,b,front-X*5.39+Z*1.35,Z,2.85,8)
 b.box(front+Y*2.166,Vector3(.22,.113,1.27),TIMBER)
 for z in [-2.345,0.,2.345]:
  var lintel=front+Z*z+Y*2.33
  b.box(lintel,Vector3(.229,.184,1.43),MORTAR)
  g.solid(lintel.x,lintel.z,.229,1.43,.184,lintel.y-.092)
 # A partially laid top course and exposed rods leave room for the roof.
 _wall(g,b,front-Z*4.2,Z,3.34,2,12)
 _wall(g,b,front-Z*.86,Z,2.17,1,12)
 for corner in [front-Z*4.088,front+Z*4.088,front-X*5.39-Z*4.088,front-X*5.39+Z*4.088]:
  var high=2.95 if corner.x>front.x-1. else 1.94
  for x in [-.052,.052]:
   for z in [-.052,.052]:
    var pin=corner+Vector3(x,high,z)
    b.rod(pin-Y*1.23,pin+Y*(.6+noise.randf_range(-.07,.07)),.011,IRON,-1.,5)
  for i in 3:
   var hoop=corner+Y*(high-.15+i*.256)
   for s in [-1.,1.]:
    b.box(hoop+X*s*.06,Vector3(.012,.012,.128),IRON)
    b.box(hoop+Z*s*.06,Vector3(.128,.012,.012),IRON)

func _scaffold(g,b,wall):
 var foot_point=wall+X*.39
 for z in [0.,1.48,2.96]:
  for x in [0.,.78]:
   var pole=foot_point+Z*z+X*x
   var top=pole+X*noise.randf_range(-.075,.06)+Z*.045+Y*noise.randf_range(3.24,3.72)
   b.rod(pole,top,.052,BAMBOO,.037,7)
   g.solid(pole.x,pole.z,.107,.107,3.35,pole.y)
   for j in 8:
    var seam=pole.lerp(top,(j+.3)/8.)
    b.rod(seam,seam+Y*.024,.054-.001*j,COIR,-1.,6)
   for y in [1.21,2.31]:
    var tie=pole.lerp(top,y/(top.y-pole.y))
    b.rod(tie-Y*.061,tie+Y*.063,.071,COIR,-1.,7)
  var cross=foot_point+Z*z+Y*1.247
  b.rod(cross-X*.155,cross+X*.951,.056,BAMBOO,-1.,7)
 for y in [1.14,2.31]:
  var rail=foot_point+Y*y+X*.81
  b.rod(rail-Z*.175,rail+Z*3.21,.048,BAMBOO,-1.,7)
 for x in [-.056,.168,.392,.616]:
  b.box(foot_point+Vector3(x,1.335,1.49),Vector3(.212,.056,3.47),PLANK*noise.randf_range(.74,1.08))
 var outer=foot_point+X*.867
 b.rod(outer+Y*.29,outer+Y*2.36+Z*3.02,.036,PLANK,-1.,6)
 b.rod(outer+Y*2.18,outer+Y*.16+Z*3.08,.036,PLANK,-1.,6)
 g.solid(outer.x,outer.z+1.49,.09,2.94,2.33,outer.y)
 # Level line and bob pinned against the unfinished wall.
 var end=wall+Vector3(.161,2.66,-.327)
 b.rod(end,end+Z*3.24,.004,Color("e3ae83"),-1.,5)
 b.rod(end,end-Y*1.81,.005,COIR,-1.,5)
 b.rod(end-Y*1.81,end-Y*1.92,.036,IRON,.004,7)
 for i in 4:
  b.box(foot_point+Vector3(.317,1.463+i*.2,.26),Vector3(.203,.199,.387),LATERITE[i],Basis(Y,.052*i))

func _bench(g,b,p):
 b.box(p+Y*.879,Vector3(.707,.061,1.54),PLANK)
 g.solid(p.x,p.z,.706,1.54,.914,p.y)
 for x in [-.26,.26]:
  for z in [-.65,.65]:
   b.box(p+Vector3(x,.406,z),Vector3(.076,.895,.076),TIMBER)
  b.box(p+Vector3(x,.76,0.),Vector3(.04,.18,1.51),TIMBER)
 # The open ruled account book, carpenter's pencil and steel tumbler.
 var book=p+Y*.922+Z*.158
 b.box(book,Vector3(.358,.024,.526),Color("7e3022"))
 for side in [-1.,1.]:
  var page=book+Y*.017+Z*.126*side
  b.box(page,Vector3(.337,.015,.244),LIME)
  b.box(page+Y*.008+Z*.054*side,Vector3(.33,.002,.004),RED)
  for i in 12:
   var line=page+Vector3((i-5.5)*.025,.009,0.)
   b.box(line,Vector3(.001,.001,.22),Color("86919a"))
   if i<8:b.box(line+Z*noise.randf_range(-.025,.025)+Y*.001,Vector3(.006,.002,noise.randf_range(.055,.129)),IRON)
 var pencil=book+Vector3(.034,.035,.057)
 b.rod(pencil,pencil+Vector3(.13,0.,.077),.006,RED,-1.,6)
 var glass=p+Y*.91-Z*.518
 b.rod(glass,glass+Y*.132,.039,Color("b9c2bb"),.053,12)
 b.rod(glass+Y*.132,glass+Y*.134,.048,Color("69371b"),-1.,12)
 var plan=p+Vector3(-.23,.952,.11)
 b.rod(plan-Z*.43,plan+Z*.43,.046,LIME,-1.,10)
 b.rod(plan-Z*.075,plan-Z*.043,.048,RED,-1.,10)

func _materials(g,b,p):
 # A staggered stack of laterite, spare cement bags on battens, and a
 # water drum. The aisle between these and the payment table stays open.
 for j in 5:
  for i in (3 if j<4 else 2):
   for k in 3:
    var block=p+Vector3((k-1)*.224,j*.199+.113,i*.411)
    b.box(block,Vector3(.214,.195,.396),LATERITE[(i+j+k)%5],Basis(Y,noise.randf_range(-.023,.023)))
 g.solid(p.x,p.z+.407,.677,1.193,.996,p.y)
 var drum=p+Z*1.52
 b.rod(drum,drum+Y*.889,.288,Color("2d6d73"),-1.,14)
 for band in [.038,.314,.62,.877]:
  b.rod(drum+Y*(band-.013),drum+Y*(band+.014),.301,IRON,-1.,14)
 b.rod(drum+Y*.89,drum+Y*.895,.269,Color("335459"),-1.,14)
 g.solid(drum.x,drum.z,.56,.56,.9,p.y)
 var pallet=p-X*.108-Z*.966
 for z in [-.298,.298]:b.box(pallet+Y*.066+Z*z,Vector3(.89,.116,.085),TIMBER)
 for i in 6:b.box(pallet+Y*.142+X*(i-2.5)*.144,Vector3(.13,.047,.97),PLANK)
 for i in 4:
  for side in [-1.,1.]:
   var sack=pallet+Y*(.219+i*.14)+X*side*.196
   b.egg(sack,Vector3(.213,.096,.405),Color("dbc89f"),8,4)
   b.box(sack+Y*.087,Vector3(.144,.012,.201),Color("b1663c"))
   for z in [-.235,.235]:b.box(sack+Z*z,Vector3(.405,.066,.024),Color("956549"))
 g.solid(pallet.x,pallet.z,.89,.947,.722,pallet.y)
