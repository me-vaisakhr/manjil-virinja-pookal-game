extends RefCounted
# Worker-local poses. Feet at the root, looking down -Z as in cast.gd.
const Craft=preload("res://craft.gd")
const Nuance=preload("res://nuance.gd")
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const O=Vector3.ZERO
const STEEL=Color("98a2a0")
const IRON=Color("455155")
const SAND=Color("c38b50")
const READY=Vector3(.386,.264,-.698)
const HANDLE=Vector3(-.17,1.045,-.312)
const WET_PAN=Vector3(0.,.006,-.575)
# The dry pan sits beside the worker, clear of the mound in front.
const PAN=Vector3(-.411,.006,-.286)
const TURN=.962
const RIM=Vector3(.217,.054,0.)
const SHAFT=.918
const GRIP=.326
const PACKETS=64

static func _pan(b):
 # Hammered iron basin. The sides and rolled lip leave the inside open
 # so an empty pan is distinct from the heaped one on the return trip.
 b.rod(O,U*.009,.133,IRON,.14,24)
 for i in 24:
  var a=X.rotated(U,i*TAU/24.)
  var d=X.rotated(U,(i+1)*TAU/24.)
  var p=a*.235+U*.097
  var q=d*.235+U*.097
  var steel=STEEL.darkened(.08+.022*(i%4))
  b.face(a*.13,d*.13,d*.205+U*.047,a*.205+U*.047,steel.darkened(.24))
  b.face(a*.205+U*.047,d*.205+U*.047,q,p,steel)
  b.rod(p,q,.008,STEEL.lightened(.2),-1.,6)

static func _shovel(b):
 # Bound hardwood shaft, D handle, socket and the turned-up edges
 # of a steel scoop. The blade is raked back from the shaft.
 var wood=Color("9a6336")
 b.rod(-F*.073,-F*.824,.021,wood,.017,10)
 b.rod(-F*.032,-F*.167,.029,IRON,.022)
 for k in 4:b.rod(-F*(.173+.008*k),-F*(.181+.008*k),.023,Color("d8a95e").darkened(.09*(k%2)))
 for s in [-1.,1.]:b.rod(-F*.806,-F*SHAFT+X*.079*s,.014,IRON)
 b.rod(-F*SHAFT-X*.084,-F*SHAFT+X*.084,.02,wood)
 var blade=Basis(X,.64)
 b.box(O,Vector3(.211,.012,.264),IRON,blade)
 b.box(blade*(F*.127),Vector3(.212,.013,.028),STEEL,blade)
 for s in [-1.,1.]:
  var edge=blade*(X*.104*s+U*.012)
  b.box(edge,Vector3(.011,.029,.234),IRON,blade)
  b.rod(blade*(X*.069*s+U*.008-F*.078),blade*(X*.063*s+U*.008+F*.052),.004,STEEL)

static func _notes(b):
 var ink=Color("456354")
 for i in 3:
  var frame=Basis(U,(i-1)*.15)
  var centre=U*.004*i
  b.box(centre,Vector3(.151,.004,.075),Color("c9ce97"),frame)
  b.box(centre+U*.002,Vector3(.138,.001,.064),ink,frame)
  b.box(centre+U*.003,Vector3(.125,.001,.056),Color("aac08a"),frame)
  b.rod(centre+U*.003,centre+U*.005,.021,ink,-1.,12)
  for s in [-1.,1.]:
   b.box(centre+frame*X*.048*s+U*.004,Vector3(.009,.001,.055),ink,frame)

static func _ledger(b):
 var cloth=Color("843b28")
 b.box(O,Vector3(.247,.014,.177),cloth)
 b.box(U*.01,Vector3(.235,.012,.165),Color("ebdab2"))
 b.box(U*.016,Vector3(.003,.002,.166),cloth)
 for side in [-1.,1.]:
  var centre=X*.059*side+U*.017
  for j in 7:
   b.box(centre+F*(.053-.019*j),Vector3(.096,.001,.0014),Color("99a099"))
  b.box(centre+X*.018,Vector3(.0014,.001,.137),cloth)
  for j in 4:
   b.box(centre-X*.023+F*(.06-.019*j),Vector3(.037+.01*(j%2),.001,.005),IRON)

static func _piece(h,key):
 var props=h.sand_work.props
 if not props.has(key):
  var b=Craft.new()
  match key:
   "Shovel":_shovel(b)
   "Pan":_pan(b)
   "Head pad":
    b.ring(O,X,F,.085,.026,Color("d7bb88"),20)
    b.ring(U*.01,X,F,.097,.009,Color("804536"),20)
   "Sand":
    b.rod(U*.009,U*.092,.131,SAND.darkened(.2),.225,18)
    b.egg(U*.092,Vector3(.226,.082,.226),SAND,18,7)
    for k in 12:
     var a=X.rotated(U,k*2.4)
     b.egg(a*(.051+.037*(k%4))+U*(.164-.007*(k%4)),Vector3(.028,.012,.024),SAND.lightened(.036*(k%3)),6,3)
   "Scoop":b.egg(U*.021,Vector3(.103,.047,.122),SAND,9,5)
   "Wages":_notes(b)
   "Ledger":_ledger(b)
   "Pencil":
    var shaft=Vector3(-.1,.132,.026)
    b.rod(O,shaft*.104,.002,Color("bb875c"),.007,6)
    b.rod(shaft*.104,shaft,.007,Color("32577d"),-1.,6)
   "Pebble":b.egg(O,Vector3(.045,.032,.037),Color("746354"),6,4)
   "Ridge":b.egg(O,Vector3(.141,.054,.083),SAND,9,4)
   "Pour":b.egg(O,Vector3(.85,1.,.83),SAND,5,3)
  var item=b.flush(h.root)
  if key=="Pour":
   var batch=MultiMesh.new()
   batch.transform_format=MultiMesh.TRANSFORM_3D
   batch.mesh=item.mesh
   batch.instance_count=PACKETS
   item.free()
   item=MultiMeshInstance3D.new()
   item.multimesh=batch
   item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   h.root.add_child(item)
  item.name=key
  props[key]=item
 h.sand_work.used[key]=true
 return props[key]

static func _fill(h,level):
 if level<=.002:return
 var scale0=Vector3(.68+.32*level,level,.68+.32*level)
 var sand=_piece(h,"Sand")
 sand.transform=h.sand_work.props.Pan.transform*Transform3D(Basis.from_scale(scale0),O)

# Analytic clumps keep flowing between low-rate updates and disappear at
# the receiving surface. Each stream uses just one draw call on the web.
static func _flow(h,from:Vector3,time:float,span:float,drop:float,range0:float,radius:float):
 if time<=0.:return
 var scale0=h.root.global_basis.get_scale().x
 var fall=4.905/scale0
 var duration=sqrt(drop/fall)
 if time>span+duration:return
 var batch=_piece(h,"Pour").multimesh
 var count=0
 for k in PACKETS:
  var age=time-span*k/(PACKETS-1.)
  if age<0.:break
  if age>duration:continue
  var t=age/duration
  var spread=radius*(.82+.93*t)
  var p=from+F*(range0*t*(1.+.105*sin(k*9.1)))-U*fall*age*age
  p+=X*spread*sin(k*3.9)+F*spread*cos(k*5.4)
  var r=radius*(.66+.27*sin(k*2.1))
  batch.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3(r,r*1.14,r)),p))
  count+=1
 batch.visible_instance_count=count

static func _stance(g,h,height:float,lean:float,depth:float,turn:float,grade=0.):
 h.body.rotation=Vector3(lean,turn,0.)
 h.body.position=U*height+F*depth-h.body.basis*h.hips.position
 h.hips.basis=Basis(X,-.6*lean)
 for i in 2:
  var side=i*2.-1.
  var ankle=Vector3(side*.129,.061,side*.033)
  ankle.y+=grade*ankle.z
  g.plant(h,i,h.root.to_global(ankle),h.root.global_basis*(F+X*side*.147-U*grade))

# A carrier facing the channel sets the basin on the sloping riverbed.
# Use the same contact for lowering, both shovel strokes and the lift.
static func _grade(g,h):
 var p=h.root.to_global(WET_PAN)
 return clampf((h.root.global_position.y-g.surface_height(p.x,p.z))/(-WET_PAN.z*h.root.global_basis.get_scale().x),0.,.31)

static func _basin(grade):
 return Transform3D(Basis(X,-atan(grade)),WET_PAN+U*grade*WET_PAN.z)

static func _hold(g,h,i,at:Vector3):
 g.reach_hand(h,i,h.root.to_global(at))

# The mesh in sand_sites.gd starts 1.01 m ahead of the worker and leans
# at .96 radians. The thrown sand loses momentum there and falls through.
static func _sift(h,release:Vector3,time:float):
 if time<=0. or time>.96:return
 var scale0=h.root.global_basis.get_scale().x
 var start=release*scale0
 var batch=_piece(h,"Pour").multimesh
 var count=0
 for i in PACKETS:
  var age=time-.25*i/(PACKETS-1.)
  if age<0.:break
  var height=.79+.121*sin(i*3.1)
  var hit=Vector3(.19*sin(i*5.6),height,-1.01-height/tan(.96))
  var duration=sqrt((start.y-height)/4.905)
  var p=start.lerp(hit,age/duration)
  p.y=start.y-4.905*age*age
  if age>duration:
   var drop=age-duration
   p=hit+F*(.32*drop)-U*(4.905*drop*drop)
   if p.y<.41:continue
  var r=(.032+.009*sin(i*1.8))/scale0
  batch.set_instance_transform(count,Transform3D(Basis.from_scale(Vector3(r,r*1.18,r)),p/scale0))
  count+=1
 batch.visible_instance_count=count

static func _scoop(g,h,q:float,job:String,grade=0.):
 # Plant the edge, lever it under the sand, then turn from the hips.
 # Lift alongside the body before sweeping the blade over the sideboard.
 var press=smoothstep(.02,.26,q)-smoothstep(.29,.49,q)
 var lift=smoothstep(.29,.49,q)-smoothstep(.81,1.,q)
 var cast_out=smoothstep(.47,.59,q)-smoothstep(.71,.83,q)
 var roll=smoothstep(.52,.68,q)-smoothstep(.73,.87,q)
 var unload=job in ["screen","unload"]
 var pos=Vector3(.386,.264,-.491) if unload else READY
 var low=Vector3(.373,-.014,-.483) if unload else Vector3(.457,-.015,-.734)
 var high=Vector3(.713,1.19,-.497) if unload else Vector3(.369,.465,-.625)
 var release=Vector3(.078,1.29,-1.156) if unload else Vector3(.014,.384,-.573)
 var handle=HANDLE
 var high_grip=Vector3(-.165,1.331,-.328) if unload else Vector3(-.214,1.162,-.322)
 var last_grip=Vector3(-.202,1.396,-.323) if unload else Vector3(-.264,1.218,-.293)
 if job=="dredge":
  low.y+=grade*low.z
  high.y=.844
  release.y=.756
  high_grip.y=1.268
  last_grip.y=1.286
 elif job=="dig":
  low=Vector3(.311,-.015,-1.041)
  release=PAN+U*.456
  last_grip=Vector3(-.178,1.218,-.064)
 pos=pos.lerp(low,press).lerp(high,lift).lerp(release,cast_out)
 handle=handle.lerp(Vector3(-.139,.768-.7*grade,-.317),press).lerp(high_grip,lift).lerp(last_grip,cast_out)
 var axis=(handle-pos).normalized()
 var across=U.cross(axis).normalized()
 var frame=Basis(across,axis.cross(across),axis)*Basis(-F,roll*1.45)
 var tool=_piece(h,"Shovel")
 tool.transform=Transform3D(frame,pos)
 var turn=.409*cast_out if job=="dig" else 0.
 var reach=.067*press if job=="dig" else 0.
 _stance(g,h,.694-(.157+.365*grade)*press+.043*lift-reach,-.399-(.432+.69*grade)*press+.169*lift-reach,-.065*press,-.135+.218*cast_out+turn,grade)
 h.head.rotation=Vector3(-.285+.202*press,-.138+.17*cast_out+turn,0.)
 h.arms[1].position+=Vector3(-.023,.0,-.038)*(cast_out if unload else 1.-lift)
 _hold(g,h,0,pos+axis*SHAFT)
 _hold(g,h,1,pos+axis*(SHAFT-GRIP))
 var load=smoothstep(.24,.35,q)-smoothstep(.57,.716,q)
 if load>.002:
  var scoop=_piece(h,"Scoop")
  scoop.transform=tool.transform*Transform3D(Basis(X,.64)*Basis.from_scale(Vector3(1.,load,1.)),O)
 if job=="screen":
  _sift(h,release,(q-.59)*2.5)
 elif unload:
  var k=h.root.global_basis.get_scale().x
  _flow(h,release,(q-.57)*2.,.245,release.y+.96/k,3.25/k+release.z,.046)
 elif job=="dredge":
  _flow(h,release,(q-.57)*1.9,.234,release.y-.081-grade*WET_PAN.z,.006,.031)
 else:
  _flow(h,release,(q-.57)*2.,.25,release.y-.081,.006,.031)

static func _level(g,h,t):
 # Reach out with the blade clear, set the cutting lip on the ground,
 # pull the loose sand back, then lift at the end of the stroke.
 var extend=smoothstep(.015,.37,t)-smoothstep(.4,.855,t)
 var drag=smoothstep(.24,.376,t)-smoothstep(.843,.975,t)
 var axis=Vector3(-.64,.0,.43+.32*extend).normalized()*cos(.85)+U*sin(.85)
 var across=U.cross(axis).normalized()
 var frame=Basis(across,axis.cross(across),axis)
 var lip=frame*Basis(X,.64)*(F*.141-U*.006)
 var pos=Vector3(.365+.085*extend,.004-lip.y+.178*(1.-drag),-.469-.369*extend)
 var tool=_piece(h,"Shovel")
 tool.transform=Transform3D(frame,pos)
 _stance(g,h,.59-.077*extend,-.653-.25*extend,-.057,-.12+.183*extend)
 h.head.rotation=Vector3(-.21+.124*extend,-.27,0.)
 for i in 2:_hold(g,h,i,pos+axis*(SHAFT-GRIP*i))
 if drag>.002:
  var ridge=_piece(h,"Ridge")
  ridge.transform=Transform3D(Basis(across,U,across.cross(U))*Basis.from_scale(Vector3(1.,drag,1.)),(pos+axis*.117)*Vector3(1.,0.,1.))

static func _sort(g,h,t):
 var bend=smoothstep(.015,.255,t)-smoothstep(.277,.462,t)
 var aside=smoothstep(.452,.746,t)-smoothstep(.781,.997,t)
 var squat=bend+aside
 _stance(g,h,.536-.175*squat,-.742-.468*squat,-.104,.091+.38*aside)
 h.head.rotation=Vector3(-.335+.389*squat,.06+.146*aside,0.)
 var take=Vector3(-.15,.033,-.5)
 var drop=Vector3(-.46,.033,-.31)
 var stone=take.lerp(Vector3(-.2,.572,-.57),smoothstep(.275,.464,t)).lerp(drop,smoothstep(.49,.735,t))
 var palm=stone+U*.025
 var rest=Vector3(-.269,.538,-.414)
 _hold(g,h,0,rest.lerp(palm,smoothstep(0.,.241,t)-smoothstep(.767,1.,t)))
 _hold(g,h,1,h.root.to_local(h.knees[1].global_position)+Vector3(.04,.069,-.013))
 # Pick one loose stone and roll it off to the side of the work area.
 var amount=smoothstep(.02,.175,t)-smoothstep(.862,1.,t)
 if amount>.002:
  var pebble=_piece(h,"Pebble")
  var roll=smoothstep(.755,.975,t)
  pebble.position=stone-X*.186*roll-U*.034*(1.-amount)
  pebble.basis=Basis(F,-5.*roll)*Basis.from_scale(Vector3.ONE*amount)

static func _record(g,h,t):
 var check=smoothstep(.615,.742,t)-smoothstep(.872,.997,t)
 var line=smoothstep(.314,.414,t)
 var stroke=smoothstep(.066,.324,t)-line+smoothstep(.412,.654,t)-smoothstep(.751,.966,t)
 var write=smoothstep(.021,.074,t)-smoothstep(.298,.339,t)+smoothstep(.375,.417,t)-smoothstep(.625,.669,t)
 _stance(g,h,.741,-.107+.08*check,0.,-.063*check)
 h.head.rotation=Vector3(-.46+.418*check,.19-.11*stroke-.42*check,0.)
 var book=_piece(h,"Ledger")
 book.transform=Transform3D(Basis(X,.388-.16*check),Vector3(.029,1.04-.071*check,-.373))
 _hold(g,h,1,book.transform*Vector3(.092,-.035,0.))
 var pen=_piece(h,"Pencil")
 var tip=Vector3(-.104+.092*stroke,.018+.05*(1.-write),.016+.019*line*(1.-smoothstep(.75,.98,t))+.006*sin(t*TAU*22.)*write)
 pen.transform=book.transform*Transform3D(Basis(U,.083*cos(t*TAU*18.)*write),tip)
 _hold(g,h,0,pen.transform*Vector3(-.046,.061,.012))

static func _pad(h):
 var pad=_piece(h,"Head pad")
 pad.transform=h.body.transform*h.head.transform*Transform3D(Basis.IDENTITY,Vector3(0.,.349,-.014))
 return pad.position

static func _headpan(g,h,action,t,wet=false):
 var lowering=action=="return" and t>=.8
 var rising=action=="lift" or lowering
 var second=smoothstep(.701,.8,t)
 if lowering:t=(1.-t)*5.
 var tipping=action in ["tip","dump"]
 var grade=_grade(g,h) if wet and rising else 0.
 var grasp=smoothstep(.025,.218,t) if rising else 1.
 var rise=smoothstep(.218,.63,t) if rising else 1.
 var squat=grasp*(1.-rise)
 var swivel=TURN*(1.-smoothstep(.0,.67,rise)) if not wet and rising else 0.
 var ready=1.-grasp
 var push=smoothstep(.16,.356,t)-smoothstep(.63,.848,t) if tipping else 0.
 var tilt=smoothstep(.23,.402,t)-smoothstep(.608,.79,t) if tipping else 0.
 if rising or tipping:
  _stance(g,h,.741-(.38+.152*grade)*squat-.047*ready,-.061-(1.149+.44*grade)*squat-.142*push-.338*ready,-.104*squat+.13*push+.024*rise,-.135*ready+swivel*grasp,grade)
  var watch=(smoothstep(.526,.672,t)-smoothstep(.753,.907,t)) if rising else 0.
  h.head.rotation=Vector3(-.05+.187*squat+.064*push+.285*watch-.235*ready,-.138*ready,0.)
 else:
  # The worker looks ahead, keeping the pad level as the shoulders turn.
  h.head.rotation=Vector3(-.038,-h.body.rotation.y,-h.body.rotation.z)
 var at=_pad(h)+U*.023
 var size0=h.root.global_basis.get_scale().x
 var release=Vector3(0.,maxf(1.662,1.55/size0),-.453)
 if rising:
  # Let the knees take the strain before the elbows raise the load.
  var chest=smoothstep(.611,.822,t)
  var clear_face=Vector3(0.,1.318+.437*chest,-.519+.184*smoothstep(.34,1.,chest))
  var ground=_basin(grade).origin if wet else PAN.rotated(U,-TURN)
  at=ground.lerp(clear_face,rise).rotated(U,swivel).lerp(at,smoothstep(.816,.985,t))
 elif tipping:
  var clear0=smoothstep(.0,.208,t)-smoothstep(.797,1.,t)
  at=at.lerp(Vector3(0.,1.766,-.302),clear0).lerp(release,push)
 var pan=_piece(h,"Pan")
 pan.transform=Transform3D(Basis(U,swivel)*Basis(X,-1.01*tilt-atan(grade)*(1.-rise)),at)
 var amount=1.-smoothstep(.335,.608,t) if tipping else 1.
 if action!="return":_fill(h,amount)
 for i in 2:
  if action=="return" and i==0 and second==0.:continue
  var target=pan.transform*(RIM*Vector3(i*2.-1.,1.,1.))
  if action=="return" and i==0 and second<1.:
   var hand=h.root.to_local(h.hands[i].to_global(-U*.052))
   target=hand.lerp(target,second)
  var high=smoothstep(.92,1.715,at.y)
  h.arms[i].position+=Vector3(0.,.069,-.039)*high
  h.arms[i].position+=F*(.094*grade*squat)
  if i==1:h.arms[i].position+=Vector3(-.023,.0,-.038)*ready
  var rest=READY+(HANDLE-READY).normalized()*(SHAFT-GRIP*i)
  _hold(g,h,i,rest.lerp(target,grasp))
 if tipping:
  var lip=release+Basis(X,-1.01)*(U*.097+F*.235)
  if action=="dump":
   _flow(h,lip,(t-.335)*1.9,.517,lip.y-h.get("sand_heap",.37)/size0,.98/size0+lip.z,.056)
  else:_flow(h,lip,(t-.335)*1.9,.517,lip.y-.439/size0,.275,.056)

# The ordinary stride follows the riverbed below the plank. Correct the
# clamped terrain offset before pitching the steps to the actual incline.
static func _plank(g,h,travel:Vector3,dt):
 var root=h.root
 var base=root.global_position
 var gap=base.y-g.surface_height(base.x,base.z)
 if absf(gap)<.003 and absf(h.sand_work.get("slope",0.))<.002:return
 var size0=root.global_basis.get_scale().x
 h.body.position.y+=clampf(gap/size0,-.13,.12)
 var frame=root.global_basis.orthonormalized()
 var run=travel.dot(-frame.z)
 var grade=clampf(atan(travel.y/run),-.32,.32) if absf(run)>.001 else 0.
 var pitch=move_toward(h.sand_work.get("slope",0.),grade,dt*1.98)
 h.sand_work.slope=pitch
 if absf(pitch)<.002:return
 var ankles=[]
 var angles=[]
 var lower=0.
 for i in 2:
  var p=root.to_local(h.feet[i].global_position)
  p.y-=p.z*tan(pitch)
  var leg=root.to_local(h.legs[i].global_position)-p
  var reach=sqrt(maxf(.01,.71*.71-.003-leg.x*leg.x-leg.z*leg.z))
  lower=maxf(lower,leg.y-reach)
  ankles.append(p)
  angles.append(Basis(frame.x,pitch)*h.feet[i].global_basis)
 h.body.position.y-=lower
 for i in 2:
  g.plant(h,i,root.to_global(ankles[i]),-frame.z)
  h.feet[i].global_basis=angles[i]

static func _climb(g,h,t):
 # The foot sits on uneven ground and the top hooks over the tailgate.
 # Keep one sole on each rung, reversing the same contacts to descend.
 var up=smoothstep(0.,.63,t)
 var over=smoothstep(.63,.84,t)
 var settle=smoothstep(.84,1.,t)
 var effort=smoothstep(0.,.09,t)-smoothstep(.84,1.,t)
 var back=h.root.global_basis.z.normalized()
 var bottom=h.root.global_position+back*(.58*up+.4*over)
 var yard=bottom-back*3.22
 var rise=1.85+g.surface_height(yard.x,yard.z)-g.surface_height(bottom.x,bottom.z)
 var above=(rise+.05)*up
 var height=up*7.
 var hold=roundi(height)
 var phase=smoothstep(maxf(0.,hold-.5),minf(7.,hold+.5),height)
 var size0=h.root.global_basis.get_scale().x
 # Alternate diagonals. While the left foot goes up, the right hand
 # reaches and the left palm remains still relative to the timber.
 var push=cos(PI*height)
 var transfer=smoothstep(.43,.64,t)-smoothstep(.74,.97,t)
 var reach=effort*(1.-smoothstep(.42,.6,t))
 var brace=sin(PI*over)
 var lean=.046+.397*reach+.72*transfer-.165*brace+.073*(1.-settle)*over
 var sway=reach*push+brace*.64
 var hips=Vector3(.057*sway,.751-.167*reach-.211*transfer+.051*brace,.11+.219*reach+.126*transfer)
 hips.z*=1.-over
 hips.y-=.034*reach*cos(TAU*height)
 h.body.rotation=Vector3(-lean,-.123*sway,-.088*sway)
 h.hips.basis=Basis(X,.53*lean)*Basis(U,.174*sway)
 h.head.rotation=Vector3(.409*reach+.312*transfer-.26*brace,.107*sway,-.045*sway)
 var feet=[]
 var move=lerpf(maxf(0.,hold-1.),minf(7.,hold+1.),phase)
 for i in 2:
  var side=i*2.-1.
  var rung=move if i==hold%2 else float(hold)
  var lift=sin(PI*phase) if i==hold%2 else 0.
  var delta=Vector3(0.,rise*rung/7.+.023*minf(1.,rung)-above,.58*(up-rung/7.))
  # Clear the next rung with the whole shoe, then set the toe down.
  var ankle=Vector3(.129*side,.061,.116)+delta/size0+Vector3(.024*side,.041,.173)*lift
  # The first foot clears the hook and takes the load on the deck.
  # The trailing foot stays on the top rung until the first lands.
  var step=smoothstep(.5*i,.5*i+.5,over)
  var deck=Vector3(.129*side,.061,.033*side)+F*.4/size0
  var foot=ankle.lerp(deck,step)+Vector3(0.,.18,.035)*sin(PI*step)-F*.4*over/size0
  foot.y+=.105*sin(PI*settle) if i==1 else 0.
  feet.append(foot)
  # Solve for the shorter available leg extension before both IK writes.
  # This preserves the support foot even on a steeply sloped work site.
  var offset=h.body.basis*X*(side*.104)
  var d=foot-hips-offset
  hips.y=minf(hips.y,foot.y-offset.y+sqrt(maxf(.001,.705*.705-d.x*d.x-d.z*d.z)))
 h.body.position=hips-h.body.basis*h.hips.position
 for i in 2:
  var side=i*2.-1.
  g.plant(h,i,h.root.to_global(feet[i]),h.root.global_basis*(F+X*side*.46*effort))
  # Keep the palm on one rail while the other hand advances. Hand targets
  # are in metres on the real worksite, including its uneven grade.
  var free=i!=hold%2
  var grip=minf(rise+.062,(move if free else hold)*rise/7.+1.05*size0)
  var rail=Vector3(.31*side,grip-above,.58*(up-grip/rise))/size0
  var lift=sin(PI*phase) if free else 0.
  var latch=smoothstep(.005+.019*i,.085+.019*i,t)-smoothstep(.35+.042*i,.455+.041*i,t)
  # Fan the arms out for balance over the tailgate. Keep the hands
  # ahead of the knees when moving from the ladder onto the load.
  var balance=transfer+.183*brace
  var free_hand=Vector3(side*(.27+.217*balance),.779+.109*balance,.014-.493*balance-.079*side*brace)
  var shoulder=h.body.transform*h.arms[i].position
  var palm=free_hand.lerp(rail+Vector3(.055*side,.018,.071)*lift,latch)
  _hold(g,h,i,shoulder+(palm-shoulder).limit_length(.562))
  g.HandForm.flex(h.hands[i],.58*balance,.83*latch*(1.-lift))

static func _wages(g,h,paying,t):
 # Count into the right hand, extend, release once, and fold away.
 # Both actors use a common height and meet at half the 1.04 m gap.
 var size0=h.root.global_basis.get_scale().x
 var reach=smoothstep(.411,.587,t)-smoothstep(.691,.901,t)
 var count=smoothstep(.038,.145,t)-smoothstep(.36,.456,t)
 var flick=.5-.5*cos(t*TAU*7.5)
 var collect=smoothstep(.724,.89,t)
 _stance(g,h,.74,-.068-.116*reach,.037*reach,0.)
 h.head.rotation=Vector3(-.294+.22*reach-.047*count*flick,0.,0.)
 var cash=Vector3(-.074,1.013,-.321)
 var right=Vector3(-.263,.789,-.127)
 var left=Vector3(.254,.782,-.119)
 if paying:
  right=right.lerp(cash+Vector3(.044*flick,.039*flick,0.)*count,smoothstep(0.,.15,t)-smoothstep(.709,.968,t))
  left=left.lerp(Vector3(.091-.073*flick,1.045+.029*flick,-.351),count)
 else:
  right=right.lerp(cash,collect)
  left=left.lerp(Vector3(.065,1.022,-.354),collect)
 var out=Vector3(-.061,1.015,-.52)/size0
 right=right.lerp(out,reach)
 _hold(g,h,0,right)
 _hold(g,h,1,left)
 if (t<.65)==paying:
  var wages=_piece(h,"Wages")
  wages.position=right+Vector3(.061,.022,0.)/size0
  wages.basis=(Basis(U,0. if paying else PI)*Basis(F,.24*count*flick)).scaled(Vector3.ONE/size0)

static func pose(g,h,action:String,t:float,clock:float):
 t=clampf(t,0.,1.)
 if not h.has("sand_work"):
  h.sand_work={"props":{},"used":{},"clock":clock,"point":h.root.global_position,"g":g}
 var work=h.sand_work
 work.used.clear()
 var dt=clampf(clock-work.clock,0.,.14)
 var walking=action in ["walk","carry","return","wet_return"]
 var travel=h.root.global_position-work.point
 var speed=0.
 if walking and dt>.0001:
  speed=minf(1.73,travel.length()/dt)
 work.clock=clock
 work.point=h.root.global_position
 h.hips.basis=Basis.IDENTITY
 h.head.basis=Basis.IDENTITY
 if not walking:
  # A scripted stationary mark owns its stance from the moment the
  # worker arrives. Drop the previous walking targets and heel event.
  if work.get("walking",false):preload("res://stride.gd").reset(h)
  h.stride=0.
  h.grounded=[null,null]
 work.walking=walking
 var was_walker=h.get("pedestrian")
 h.pedestrian=true
 g.pose(h,dt,speed)
 if was_walker==null:h.erase("pedestrian")
 else:h.pedestrian=was_walker
 if walking or action=="wait":_plank(g,h,travel,dt)
 else:work.slope=0.
 match action:
  "screen","unload":_scoop(g,h,t,action)
  "sort":_sort(g,h,t)
  "level":_level(g,h,t)
  "record":_record(g,h,t)
  "climb":_climb(g,h,t)
  "dig","dredge":
   var stroke=mini(1,int(t*2.))
   var q=t*2.-stroke
   var grade=_grade(g,h) if action=="dredge" else 0.
   _piece(h,"Pan").transform=_basin(grade) if action=="dredge" else Transform3D(Basis(U,TURN),PAN)
   var fill=smoothstep(.766,.915,q) if action=="dredge" else smoothstep(.677,.833,q)
   _fill(h,.5*(stroke+fill))
   _scoop(g,h,q,action,grade)
   _pad(h)
  "wet_lift","wet_return":_headpan(g,h,action.trim_prefix("wet_"),t,true)
  "carry","return","lift","tip","dump":_headpan(g,h,action,t)
  "pay","receive":_wages(g,h,action=="pay",t)
 for key in work.props:work.props[key].visible=work.used.has(key)
 Nuance.tick(g,h,dt,action in ["pay","receive"],action=="pay" and t<.52,action=="wait")
 g.finish_clothes(h)

static func clear(h):
 if not h or not h.has("sand_work"):return
 var work=h.sand_work
 for prop in work.props.values():prop.free()
 h.erase("sand_work")
 h.head.basis=Basis.IDENTITY
 h.hips.basis=Basis.IDENTITY
 h.stride=0.
 h.grounded=[null,null]
 work.g.pose(h,0.,0.)
 work.g.finish_clothes(h)
