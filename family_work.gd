extends RefCounted
# Each worker carries their own joint targets. The geometry is shared
# across the village and follows the rig when it is rotated or streamed.
const Craft=preload("res://craft.gd")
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
  "Road worker","Field worker":
   b.rod(U*.13,-U*1.16,.021,CANE,.028)
   b.box(-U*1.10,Vector3(.092,.086,.103),DARK)
   if key=="Field worker":
    b.box(-U*1.122+F*.092,Vector3(.158,.018,.198),STEEL,Basis(X,-.17))
   else:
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
 for item in a.m.work_props:item.hide()
 a.m.work_count=0

func _pour(m,key,slot,tip,drop,active):
 if not active:return
 var flow=_piece(m,slot,key)
 flow.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(1.,drop,1.)),tip)

func pose(g,a,dt,clock):
 var m=a.m
 var job="Tiffin" if a.task=="Lunch break" else a.trip.job
 var t=clock*(.96+.018*(m.profile.seed%7))+fposmod(m.profile.seed,61.)*.174
 var phase=fposmod(t*.24,1.)
 var lift=smoothstep(.09,.39,phase)-smoothstep(.55,.88,phase)
 var twist=sin(t*4.3)
 var item=_piece(m,0,job)

 var at=Vector3(0.,1.009+.137*lift,-.343)
 var frame=Basis(U,.164*twist)*Basis(X,-.29*lift)
 var right=-X*.112
 var left=X*.112
 m.head.rotation=Vector3(-.327+.138*lift,.09*twist,0.)
 match job:
  "Tiffin":
   frame=Basis.IDENTITY
   at=Vector3(.081,1.099,-.327)
   m.head.rotation.x=-.34+.225*lift
   var mouth=m.root.to_local(m.head.to_global(Vector3(-.033,.069,-.163)))
   right=(-X*.027+U*.046+F*.037*twist).lerp(mouth-at,lift)
  "Field worker","Road worker":
   var stroke=1.-smoothstep(.02,.59,phase)+smoothstep(.59,.81,phase)
   var down=Vector3(.242,-.83+.49*stroke,-.43-.66*stroke).normalized()
   var crossbar=down.cross(F).normalized()
   frame=Basis(crossbar,-down,crossbar.cross(-down))
   at=Vector3(-.112,1.027+.286*stroke,-.264-.062*stroke)
   right=O
   left=-U*.244
   m.head.rotation.x=-.43+.23*stroke
  "Coconut farmer","Fruit picker":
   at=Vector3(.033,.979+.21*lift,-.343)
   frame=Basis(X,(-.144 if job=="Fruit picker" else -.102)+.023*twist)*Basis(F,-.04+.037*lift)
   right=U*.367
   left=O
   m.head.rotation.x=.424+.181*lift
  "Plantain grower":
   at=Vector3(0.,.868+.104*lift,-.334)
   frame=Basis(X,-1.03*lift)
   right=-X*.08+U*.211
   left=X*.12+U*.068
   var tip=at+frame*(F*.369+U*.138)
   _pour(m,"Water",1,tip,tip.y-.033,lift>.72)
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
   frame=Basis(U,.145*twist)
   left=X*.162
   right=Vector3(-.067+.072*twist,.053+.11*lift,.061*cos(3.9*t))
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
