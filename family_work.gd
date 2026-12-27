extends RefCounted
# Each worker carries their own joint targets. The geometry is shared
# across the village and follows the rig when it is rotated or streamed.
const Craft=preload("res://craft.gd")
const HandForm=preload("res://hand_form.gd")
const Nuance=preload("res://nuance.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const F=Vector3.FORWARD
const O=Vector3.ZERO
const CANE=Color("bd823a")
const FIBRE=Color("ca994b")
const STEEL=Color("a8b7bc")
const DARK=Color("332821")
const IVORY=Color("f8e8be")
const LEAF=Color("5c813e")
const TEA=Color("b66c34")
const RED=Color("9c4129")
var meshes={}

func _shape(parent,key):
 if key=="Pouring cup":key="Tea shop helper"
 if meshes.has(key):return meshes[key]
 var b=Craft.new()
 match key:
  "Tiffin":
   b.rod(-U*.064,U*.021,.117,STEEL,.122,12)
   b.egg(U*.023,Vector3(.108,.036,.108),IVORY)
   b.egg(U*.049+X*.021,Vector3(.068,.018,.058),TEA)
   b.egg(U*.054-X*.043,Vector3(.029,.009,.021),LEAF,6,3)
  "Wet earth":
   b.egg(O,Vector3(.083,.044,.061),Color("765038"),8,4)
   b.egg(X*.055-F*.035,Vector3(.04,.029,.036),Color("543a28"),6,3)
   b.egg(-X*.064-F*.018,Vector3(.035,.026,.042),Color("976846"),6,3)
  "Road worker","Field worker":
   if key=="Field worker":
    var socket=-U*(HOE_LENGTH-.01)
    b.rod(U*BUTT,socket-U*.047,HOE_RADII.x,CANE,HOE_RADII.y)
    b.box(socket,Vector3(.092,.086,.103),DARK)
    b.box(socket-F*.10,Vector3(.158,.020,.20),STEEL)
    b.box(socket-F*.198,Vector3(.176,.020,.020),STEEL.lightened(.21))
   else:
    b.rod(U*.13,-U*1.16,PICK_RADII.x,CANE,PICK_RADII.y)
    b.box(-U*1.10,Vector3(.092,.086,.103),DARK)
    for sign0 in [-1,1]:
     b.rod(-U*1.1,-U*1.077+F*.245*sign0,.044,STEEL,.008,5)
  "Fruit picker","Coconut farmer":
   var tip=U*(3.85 if key=="Fruit picker" else 5.68)
   b.rod(-U*.68,tip,.023,CANE,.015)
   for j in range(1,int(tip.y/.47)+1):
    b.rod(U*(j*.47),U*(j*.47+.024),.026,DARK)
   b.rod(tip-U*.07,tip+U*.074,.029,STEEL,.017)
   b.rod(tip+U*.074,tip+F*.154,.017,STEEL,.009)
  "Plantain grower":
   b.rod(-U*.136,U*.076,.127,Color("466c66"),.13,12)
   b.rod(U*.076,U*.085,.126,STEEL,.131,12)
   b.rod(-U*.078,F*.342+U*.123,.041,STEEL,.019)
   b.rod(F*.342+U*.123,F*.369+U*.138,.019,STEEL,.04)
   b.rod(-X*.105+U*.04,-X*.105+U*.211,.013,DARK)
   b.rod(X*.105+U*.04,X*.105+U*.211,.013,DARK)
   b.rod(-X*.105+U*.211,X*.105+U*.211,.013,DARK)
  "Tea shop helper":
   b.rod(-U*.078,U*.082,.051,STEEL,.065,10)
   b.rod(U*.082,U*.084,.059,TEA,.059,10)
  "Tea","Water":
   b.rod(O,-U,.007 if key=="Tea" else .012,TEA if key=="Tea" else Color("80a7b4"),-1.,5)
  "Mail bundle","Letter":
   for n in (5 if key=="Mail bundle" else 1):
    var top=U*(n*.012)
    var col=IVORY if n%2==0 else Color("a8ccde")
    b.box(top,Vector3(.191,.011,.128),col)
    b.box(top+U*.006+F*.036-X*.065,Vector3(.028,.003,.034),RED)
    for l in 3:b.box(top+U*.006+X*.023-F*l*.012,Vector3(.087,.003,.004),DARK)
  "Post clerk","Office clerk":
   b.box(O,Vector3(.293,.035,.213),RED if key=="Post clerk" else LEAF)
   b.box(U*.021,Vector3(.264,.011,.193),IVORY)
   for j in 6:b.box(U*.028+F*(.073-j*.029),Vector3(.211,.002,.003),DARK)
   b.box(U*.028+X*.062,Vector3(.003,.002,.163),RED)
  "Pencil":
   b.rod(O,U*.137,.008,CANE)
   b.rod(-U*.018,O,.002,DARK,.008)
  "Mechanic":
   b.ring(O,X,U,.185,.024,DARK,16)
   for j in 6:
    b.rod(O,(X*cos(j*TAU/6.)+U*sin(j*TAU/6.))*.183,.005,STEEL,-1.,5)
   b.rod(F*.036,-F*.054,.036,STEEL)
  "Spanner":
   b.rod(O,X*.172,.016,STEEL)
   b.ring(O,X,U,.029,.01,STEEL,8)
  "Coir worker":
   for s in [-1.,1.]:
    for j in 10:
     var a=X*(j*.039-.195)+F*(.012*s*(-1 if j%2 else 1))
     b.rod(a,a+X*.039+F*2.*a.z,.016,FIBRE if s>0. else CANE,-1.,5)
  "Tailor":
   b.box(O,Vector3(.323,.068,.163),IVORY)
   for i in [.101,.123]:b.box(X*i,Vector3(.012,.073,.167),CANE)
   b.box(-X*.105,Vector3(.067,.071,.166),RED)
  "Fish seller":
   b.egg(O,Vector3(.158,.058,.046),STEEL)
   b.face(-X*.105,-X*.207+U*.071,-X*.18,-X*.207-U*.071,Color("536570"))
   for s in [-1.,1.]:b.egg(X*.106+U*.016+F*.033*s,Vector3.ONE*.013,DARK,6,3)
  "Mill worker","Market assistant":
   b.rod(-U*.103,U*.014,.117,CANE,.178,12)
   b.rod(U*.014,U*.02,.18,FIBRE,.178,12)
   if key=="Mill worker":b.egg(U*.02,Vector3(.17,.039,.17),IVORY)
   else:
    for j in 6:b.egg(U*.029+(X*cos(j)+F*sin(j))*.103,Vector3(.053,.062,.053),LEAF if j%2 else Color("e18e29"),7,4)
  _:
   b.box(O,Vector3(.207,.135,.158),FIBRE)
   b.box(O,Vector3(.009,.139,.163),IVORY)
   b.box(O,Vector3(.211,.142,.009),IVORY)
 var sample=b.flush(parent)
 meshes[key]=sample.mesh
 sample.free()
 return meshes[key]

func _piece(m,slot,key):
 if not m.has("work_props"):m.work_props=[]
 if m.work_props.size()<=slot:
  var prop=MeshInstance3D.new()
  prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  m.root.add_child(prop)
  m.work_props.append(prop)
 var item=m.work_props[slot]
 if item.name!=key:
  item.name=key
  item.mesh=_shape(m.root,key)
 m.work_count=slot+1
 if not item.visible:item.show()
 return item

func hide_tools(a):
 if not a.m or not a.m.has("work_props"):return
 _open(a.m)
 for item in a.m.work_props:item.hide()
 a.m.work_count=0

func _pour(m,key,slot,tip,drop,active):
 if not active:return
 var flow=_piece(m,slot,key)
 flow.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(1.,drop,1.)),tip)

# The cutting edge points back towards the worker. Each hand turns around
# the shaft, with its centre 52 mm from the animated wrist.
const HOE_LENGTH=.845
const BUTT=.054
const HOE_EDGE=Vector3(0.,-HOE_LENGTH,.208)
const PICK_EDGE=Vector3(0.,-1.077,.245)
const GRIP=.215
const PICK_GRIP=.285
const PALM=Vector3.DOWN*.052
const HOE_RADII=Vector2(.019,.026)
const PICK_RADII=Vector2(.021,.028)

static func shaft_radius(spacing:float,i:int):
 var h=-spacing*i
 if spacing==PICK_GRIP:
  return lerpf(PICK_RADII.x,PICK_RADII.y,inverse_lerp(.13,-1.16,h))
 return lerpf(HOE_RADII.x,HOE_RADII.y,inverse_lerp(BUTT,-HOE_LENGTH-.037,h))

func _fist(m,side,radius=.020):
 var skin=m.profile.skin
 var key=str(skin,side,"/",radius)
 if meshes.has(key):return meshes[key]
 var b=Craft.new()
 b.anatomical=true
 var knuckles=[]
 for j in 4:
  var z=[-.030,-.010,.010,.029][j]
  var pad=[.010,.0104,.0097,.0086][j]
  var axis=PALM+Vector3.BACK*z
  var base=axis+X*side*(radius+.019)+U*[.003,-.004,-.001,.009][j]
  var points=[base]
  knuckles.append(base)
  var reach=[.071,.079,.075,.059][j]
  var outward=Vector3.ZERO
  for t in [.43,.75,1.]:
   var a=t*reach/(radius+pad)
   outward=Vector3(side*cos(a),-sin(a),0.)
   points.append(axis+outward*(radius+pad+.003-.004*t)-F*.003*t)
  HandForm.digit(b,points,skin,pad,outward)
 # Arch the palm over the handle while retaining both the base knuckles
 # and the original wrist. A straight loft would intersect the shaft.
 var first=b.vertices.size()
 var length_axis=X*side*(radius+.019)+PALM
 var back=(X*side+U*.82).normalized()
 HandForm.palm(b,O,knuckles,skin,back,.017)
 var arch=.0049+.68*(radius-.019)
 for j in range(first,b.vertices.size()):
  var t=clampf(b.vertices[j].dot(length_axis)/length_axis.length_squared(),0.,1.)
  if t==0. or t==1.:continue
  b.vertices[j]+=back*arch*sin(t*PI)
  var tangent=length_axis+back*PI*arch*cos(t*PI)
  b.normals[j]=Quaternion(length_axis.normalized(),tangent.normalized())*b.normals[j]
 # The thumb closes across the index side of the power grip.
 var far=PALM-X*side*(radius+.015)
 HandForm.digit(b,[Vector3(.008*side,-.013,-.022),
  Vector3(-.016*side,-.020,-.034),far+U*.018+F*.036,
  far+X*side*.003-U*.006+F*.028],skin,.014,(-X*side+F*.35).normalized(),true)
 var item=b.flush(m.root)
 meshes[key]=item.mesh
 item.free()
 return meshes[key]

func _open(m):
 if not m.has("free_hands"):return
 for i in 2:m.hands[i].mesh=m.free_hands[i]
 m.erase("free_hands")
 m.erase("tool_grip")
 m.erase("field_pause")

func _grasp(g,m,tool,spacing):
 if not m.has("free_hands"):
  m.free_hands=[m.hands[0].mesh,m.hands[1].mesh]
 if m.get("tool_grip",0.)!=spacing:
  m.tool_grip=spacing
  for i in 2:m.hands[i].mesh=_fist(m,i*2.-1.,shaft_radius(spacing,i))
 var basis=tool.global_basis
 var size0=basis.y.length()
 for i in 2:
  var side=i*2.-1.
  var grip=tool.to_global(-U*spacing*i)
  var wrist_axis=(basis.x*side*.83+basis.z*.55).normalized()
  var shaft=basis.y.normalized()
  var hand=Basis(wrist_axis.cross(shaft),wrist_axis,shaft).scaled(Vector3.ONE*size0)
  var wrist=grip-hand*PALM
  var arm=m.arms[i]
  var reach=wrist-arm.global_position
  arm.global_position+=reach.normalized()*clampf(reach.length()-.5*size0,0.,.054*size0)
  var pole=m.root.global_basis*Vector3(side*1.12,-.86,.47)
  var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*size0,.23*size0)
  g.aim_down(arm,elbow-arm.global_position,size0)
  g.aim_down(m.fore[i],wrist-elbow,size0)
  m.hands[i].global_basis=hand

# A short-handled hoe is drawn across the crest of the varambu. Start the
# pull under load, rise through the knees and let the blade drop faster
# than it was lifted. The rear hand stays clear of the collar throughout.
func _hoe(g,a,tool,lift,pull,pause):
 var m=a.m
 var size0=m.root.global_basis.get_scale().x
 var depth=preload("res://paddy_beds.gd").WORK_SETBACK+lerpf(.079,-.079,pull)
 var yaw=-.581+.187*pull+.217*lift
 var grip=Vector3(-.132+.02*lift-.012*pull,0.,-.454+.087*pull-.36*(size0-.96))
 # Solve the low blade angle at the actual bank, independent of stature.
 var reach=(depth/size0+grip.z)/cos(yaw)
 var pitch=asin(clampf(reach/HOE_EDGE.length(),-.95,.95))+atan2(HOE_EDGE.z,-HOE_EDGE.y)
 var low=Basis(U,yaw)*Basis(X,pitch)*HOE_EDGE
 var contact=m.root.to_global(grip+low)
 var ground=(g.surface_height(contact.x,contact.z)-m.root.position.y)/size0
 # Wet soil rolls up on the near side of the cutting edge, then settles
 # back into the bank as the blade rises. Never carry it through the air.
 var load=smoothstep(.02,.86,pull)*(1.-smoothstep(.0,.084,lift))
 if load>.001:
  var earth=_piece(m,1,"Wet earth")
  var mound=grip+low+Basis(U,yaw)*(-F*.038)
  mound.y=ground-.057+.068*load
  earth.transform=Transform3D(Basis(U,yaw)*Basis(X,pull*.67),mound)
 grip.y=lerpf(ground-low.y,1.212,lift)
 grip.z=lerpf(grip.z,-.369,lift)
 tool.transform=Transform3D(Basis(U,yaw)*Basis(X,lerpf(pitch,1.708,lift)),grip)
 # Lead with the lower hand's foot. Transfer the weight toward the back
 # heel during the draw, keeping both soles planted on the path.
 var hip=Vector3(.029-.043*pull,.61+.108*lift+.012*pull,.071+.04*pull-.052*lift)
 m.body.rotation=Vector3(-.70+.432*lift+.142*pull,.145-.05*lift-.091*pull,.022*pull)
 m.body.position=hip-m.body.basis*m.hips.position
 for i in 2:
  var side=2.*i-1.
  var foot=m.root.to_global(Vector3(.174*side,0.,-.13*side))
  foot.y=g.surface_height(foot.x,foot.z)+.061*size0
  g.plant(m,i,foot,m.root.global_basis*(F+X*side*.16))
 m.head.rotation=Vector3(-.19+.13*lift+.32*pause,.12*(pull-lift),0.)
 _grasp(g,m,tool,GRIP)

func _dig(g,a,tool,clock,dt,field):
 var m=a.m
 var size0=m.root.global_basis.get_scale().x
 # Stagger adjacent stations along the bund. Slight variations in tempo
 # keep the gathering, lift and quicker downswing independent of the clock.
 var lane=m.root.position.x/3. if field else a.seed
 var phase=fposmod(clock*.383+.172*lane+.043*sin(clock*.93+a.seed),1.)
 m.field_pause=move_toward(m.get("field_pause",0.),float(a.greet>.51 or a.has("exchange")),dt*2.1)
 var breath=preload("res://family_recovery.gd").dig_pause(a,clock,phase)
 var pause=maxf(breath,smoothstep(0.,1.,m.field_pause))
 var drop=smoothstep(.756,1.,phase)
 if field:
  # Accelerate down to contact rather than easing to a stop in mid-air.
  var fall=clampf((phase-.778)/.222,0.,1.)
  drop=fall*fall*(1.5-.5*fall)
 var lift=(smoothstep(.30,.715,phase)-drop)*(1.-pause)
 var pull=lerpf(smoothstep(0.,.29,phase)-smoothstep(.44,.73,phase),.71,pause)
 if field:
  _hoe(g,a,tool,lift,pull,pause)
  return
 # The pick is longer than the field hoe. Cock it above the shoulder
 # before the downstroke. Transfer weight onto the front leg on impact.
 var edge=PICK_EDGE
 var at=Vector3(-.227+.044*lift,0.,-.424+.140*pull)
 var yaw=-.557-.055*pull-.053*lift
 var depth=.86+.068-.136*pull
 var reach=(depth/size0+at.z)/cos(yaw)
 var pitch=asin(clampf(reach/edge.length(),-.95,.95))+atan2(edge.z,-edge.y)
 var low=Basis(U,yaw)*Basis(X,pitch)
 var tip=m.root.to_global(at+low*edge)
 var ground=(g.surface_height(tip.x,tip.z)-m.root.position.y)/size0
 at.y=lerpf(ground-(low*edge).y,1.325,lift)
 at.z=lerpf(at.z,-.272,lift)
 tool.transform=Transform3D(Basis(U,yaw)*Basis(X,lerpf(pitch,2.36,lift)),at)
 var hips=Vector3(.043-.096*lift,.569+.146*lift+.031*pull,.092-.067*lift+.047*pull)
 _brace(g,m,hips,Vector3(-.695+.637*lift+.14*pull,.12-.036*lift,.06*lift),.208,.162)
 m.head.rotation=Vector3(-.05-.34*lift+.28*pause,.15*(pull-lift),0.)
 _grasp(g,m,tool,PICK_GRIP)

# Work in the actor's own space. A stable footprint lets the pelvis move
# behind the heels in a squat while the shins and arms solve independently.
func _brace(g,m,hip,angles,width,stride):
 m.body.rotation=angles
 var stance=[]
 var h=m.root.global_basis.get_scale().x
 for i in 2:
  var side=2.*i-1.
  var foot=m.root.to_global(Vector3(side*width,0.,-side*stride))
  foot.y=g.surface_height(foot.x,foot.z)+.061*h
  stance.append(foot)
  var socket=m.body.basis*(X*(.104*side))
  var leg=m.root.to_local(foot)-hip-socket
  var span=Vector2(leg.x,leg.z)
  hip.y=minf(hip.y,hip.y+leg.y+sqrt(maxf(.06,.706*.706-span.length_squared())))
 m.body.position=hip-m.body.basis*m.hips.position
 m.work_squat=smoothstep(.68,.39,hip.y)
 for i in 2:
  g.plant(m,i,stance[i],m.root.global_basis*(F+X*(2.*i-1.)*.258))

func pose(g,a,dt,clock):
 var m=a.m
 var job="Tiffin" if a.task=="Lunch break" else a.trip.job
 var t=clock*(.96+.018*(m.profile.seed%7))+fposmod(m.profile.seed,61.)*.174
 var phase=fposmod(t*.24,1.)
 var lift=smoothstep(.09,.39,phase)-smoothstep(.55,.88,phase)
 var twist=sin(t*4.3)
 if job=="Post clerk" and a.get("post_station",-1)==1:job="Mail bundle"
 if job=="Market assistant" and a.trip.get("place","")==g.bazaar.ROW.produce[0] and not a.get("walking",false):
  preload("res://produce_work.gd").pose(self,g,a,t)
  Nuance.tick(g,m,dt,a.get("greet",0.)>0.,a.get("greet",0.)>0.,false)
  return
 var item=_piece(m,0,job)
 if job in ["Field worker","Road worker"]:
  _dig(g,a,item,clock,dt,job=="Field worker")
  for i in range(m.work_count,m.work_props.size()):m.work_props[i].hide()
  Nuance.tick(g,m,dt,a.greet>0.,a.greet>0.,false)
  return
 _open(m)

 var at=Vector3(0.,1.009+.137*lift,-.343)
 var frame=Basis(U,.164*twist)*Basis(X,-.29*lift)
 var right=-X*.112
 var left=X*.112
 m.head.rotation=Vector3(-.327+.138*lift,.09*twist,0.)
 match job:
  "Tiffin":
   frame=Basis.IDENTITY
   at=Vector3(-.081,1.099,-.327)
   m.head.rotation.x=-.34+.225*lift
   var mouth=m.root.to_local(m.head.get_node("Portrait").to_global(Vector3(.033,.069,-.163)))
   # These legacy targets are in arm-index order. Hold the tin with
   # arm 0 and carry the food with arm 1, on the local +X side.
   right=-X*.112
   left=(X*.027+U*.046+F*.037*twist).lerp(mouth-at,lift)
  "Coconut farmer","Fruit picker":
   at=Vector3(.033,.979+.21*lift,-.343)
   frame=Basis(X,(-.144 if job=="Fruit picker" else -.102)+.023*twist)*Basis(F,-.04+.037*lift)
   right=U*.367
   left=O
   m.head.rotation.x=.424+.181*lift
  "Plantain grower":
   # Bend first, then roll the can at the handle. The far hand supports
   # the wall of the can and the stream follows the rose down to the soil.
   var bend=smoothstep(.038,.317,phase)-smoothstep(.68,.956,phase)
   var pour=smoothstep(.24,.41,phase)-smoothstep(.55,.739,phase)
   var sweep=sin((phase-.48)*TAU)*pour
   var hip=Vector3(.053*bend,.722-.208*bend,.028+.116*bend)
   _brace(g,m,hip,Vector3(-.137-.747*bend,-.14*sweep,-.045*bend),.183,.164)
   at=Vector3(.062*sweep,.867-.354*bend,-.328-.164*bend)
   frame=Basis(U,-.26*sweep)*Basis(X,-1.04*pour)
   right=-X*.061+U*.211
   left=X*.126+U*.016
   m.head.rotation=Vector3(-.301+.498*bend,-.079*sweep,0.)
   var tip=at+frame*(F*.369+U*.138)
   var world_tip=m.root.to_global(tip)
   var ground=(g.surface_height(world_tip.x,world_tip.z)-m.root.global_position.y)/m.root.global_basis.get_scale().x
   _pour(m,"Water",1,tip,maxf(.001,tip.y-ground),pour>.63)
   HandForm.flex(m.hands[0],0.,.86)
   HandForm.flex(m.hands[1],.12,.3)
  "Tea shop helper":
   at=Vector3(.10-.086*lift,1.008-.084*lift,-.363)
   frame=Basis.IDENTITY
   left=X*.053
   var high=_piece(m,1,"Pouring cup")
   var tilt=Basis(F,1.42*lift)
   var lip=at+Vector3(-.215*maxf(0.,1.-lift*1.23),.198+.452*lift,0.)
   high.transform=Transform3D(tilt,lip-tilt*(U*.082+X*.065))
   right=high.position-at-X*.047
   _pour(m,"Tea",2,lip,lip.y-at.y-.083,lift>.83)
  "Mail bundle":
   # Lift one inland letter, check the address and sort it to the side.
   at=Vector3(.084,.995,-.345)
   frame=Basis(X,.16)
   left=X*.062-U*.026
   var sheet=_piece(m,1,"Letter")
   var read=smoothstep(.0,.38,phase)-smoothstep(.55,.86,phase)
   var set_aside=smoothstep(.46,.76,phase)-smoothstep(.83,.99,phase)
   var offset=Vector3(-.142*read-.22*set_aside,.061+.208*read,.02*read)
   sheet.visible=phase<.85 or phase>.96
   sheet.transform=Transform3D(Basis(X,.16+.54*read),at+frame*offset)
   right=offset-X*.091
   m.head.rotation=Vector3(-.4+.21*read,.12+.34*set_aside,0.)
  "Office clerk","Post clerk":
   frame=Basis(X,.29)
   left=X*.136
   var tip=Vector3(-.105+.191*fposmod(t*.64,1.),.028,.067-.028*floorf(fposmod(t*.64,6.)))
   var pen=_piece(m,1,"Pencil")
   pen.transform=Transform3D(Basis(F,.54)*Basis(X,.41),at+frame*tip)
   right=tip+frame.transposed()*(pen.basis.y*.062)
  "Mechanic":
   frame=Basis(U,.06*twist)*Basis(F,.64*lift)
   left=X*.182
   var key=_piece(m,1,"Spanner")
   key.transform=Transform3D(Basis(F,PI+.51*twist),at-frame.z*.047)
   right=frame.transposed()*(key.transform*(X*.144)-at)
  "Coir worker":
   frame=Basis(X,t*3.1)*Basis(U,.12*twist)
   left=X*.152
   right=-X*(.07+.091*lift)
  "Market assistant","Mill worker":
   # Set the load down, drive up through both legs, then turn while
   # holding it level. Delay the presentation until the arms are clear.
   var rise=smoothstep(.08,.425,phase)-smoothstep(.62,.944,phase)
   var turn=smoothstep(.346,.531,phase)-smoothstep(.575,.754,phase)
   var extend=sin(PI*rise)
   var hip=Vector3(-.055*turn,.34+.395*rise+.026*extend,.196-.181*rise)
   _brace(g,m,hip,Vector3(-1.052+.967*rise,.44*turn,-.044*turn),.211,.042)
   frame=Basis(U,.44*turn)
   at=Vector3(hip.x,0.,0.)+frame*(F*(.479-.13*rise+.041*extend))
   var base=m.root.to_global(at)
   var floor_y=(g.surface_height(base.x,base.z)-m.root.global_position.y)/m.root.global_basis.get_scale().x
   at.y=lerpf(.103+floor_y,.975,rise)+.069*extend+.071*turn
   m.head.rotation=Vector3(.369-.607*rise+.139*turn,.204*turn,0.)
   left=X*.176+U*.011
   right=-X*.176+U*.011
   for hand in m.hands:HandForm.flex(hand,0.,.58)
  "Tailor","Fish seller":
   left=X*.146
   right=Vector3(-.096+.051*twist,.041,.043*cos(t*3.6))
  _:right+=Vector3(.082,.062,.036)*lift
 for i in range(m.work_count,m.work_props.size()):
  if m.work_props[i].visible:m.work_props[i].hide()
 item.transform=Transform3D(frame,at)
 g.reach_hand(m,0,m.root.to_global(item.transform*right))
 g.reach_hand(m,1,m.root.to_global(item.transform*left))
 Nuance.tick(g,m,dt,a.get("greet",0.)>0.,a.get("greet",0.)>0.,false)
