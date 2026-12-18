extends RefCounted
# Short-coated village dog. The spine runs toward -Z, with all dimensions
# in metres. Every moving pivot is inside its parent, including the tail.
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const COAT=Color("bc7439")
const TAN=Color("d8944e")
const CREAM=Color("f5dfb3")
const INK=Color("251b19")
var b=preload("res://craft.gd").new()
var spine
var neck
var head
var eyes=[]
var ears=[]
var jaw
var tail=[]
var legs=[]
var meal
var root
var sit=0.
var down=0.
var sleep=0.
var sniff=0.
var walk=0.
var run=0.
var wag=0.
var wag_phase=0.
var stride=0.
var look=0.
var happy=0.
var afraid=0.

func make(g):
 root=Node3D.new()
 root.name="VillageDog"
 g.add_child(root)
 root.position=g.dog_home
 # Taper the ribcage into a tucked flank and round the haunches.
 var last=[]
 for ring in [[-.32,.02,.048,.072],[-.253,.01,.132,.173],[-.134,.0,.147,.195],[.008,.005,.124,.167],[.105,.026,.105,.127],[.207,.016,.131,.144],[.283,.021,.101,.113],[.337,.029,.024,.039]]:
  var row=[]
  for i in 14:
   var a=TAU*i/14.
   row.append(Vector3(cos(a)*ring[2],ring[1]+sin(a)*ring[3],ring[0]))
  if not last.is_empty():
   for i in 14:
    var j=(i+1)%14
    var col=CREAM if i in [9,10,11] else (TAN if i in [8,12] else COAT)
    b.face(last[i],last[j],row[j],row[i],col)
  else:
   for i in 14:b.face(row[(i+1)%14],row[i],F*.33,F*.33,CREAM)
  last=row
 for i in 14:b.face(last[i],last[(i+1)%14],Vector3(0,.029,.343),Vector3(0,.029,.343),COAT)
 b.egg(Vector3(0,-.024,-.245),Vector3(.114,.153,.104),CREAM,12,8)
 spine=b.flush(root)
 b.rod(Vector3.ZERO,F*.266,.139,COAT,.091,12)
 b.rod(-U*.056,-U*.067+F*.236,.097,CREAM,.047,11)
 neck=b.flush(spine,Vector3(0,.052,-.187))
 # A broad brow tapering to the muzzle, pale cheeks, dark lips and nose.
 b.egg(Vector3.ZERO,Vector3(.124,.127,.144),TAN,14,10)
 b.egg(Vector3(0,-.037,-.076),Vector3(.112,.076,.091),CREAM,12,7)
 b.rod(Vector3(0,-.026,-.096),Vector3(0,-.038,-.214),.075,CREAM,.044,10)
 b.egg(Vector3(0,-.016,-.214),Vector3(.045,.031,.027),INK,11,6)
 b.egg(Vector3(0,-.072,-.153),Vector3(.063,.018,.069),INK,10,5)
 b.egg(Vector3(0,.035,-.115),Vector3(.016,.043,.020),CREAM)
 for side in [-1,1]:
  b.egg(Vector3(.035*side,-.049,-.18),Vector3(.033,.033,.047),CREAM)
  b.egg(Vector3(.064*side,.057,-.094),Vector3(.026,.011,.022),COAT)
  for k in 3:b.egg(Vector3(.064*side,-.042-.011*(k%2),-.162-.012*k),Vector3.ONE*.0024,INK,5,4)
 head=b.flush(neck,F*.278)
 b.egg(Vector3(0,-.011,-.062),Vector3(.054,.023,.076),CREAM)
 b.egg(Vector3(0,.008,-.064),Vector3(.049,.013,.072),INK)
 b.egg(Vector3(0,.013,-.101),Vector3(.035,.011,.048),Color("d67b74"))
 jaw=b.flush(head,Vector3(0,-.079,-.078))
 for side in [-1,1]:
  b.egg(Vector3.ZERO,Vector3(.021,.018,.014),INK,10,6)
  b.egg(Vector3(side*.003,.001,-.008),Vector3(.015,.015,.01),Color("683715"))
  b.egg(Vector3(0,.002,-.014),Vector3(.011,.014,.007),INK)
  b.egg(Vector3(-.004,.009,-.02),Vector3.ONE*.0039,Color.WHITE,6,4)
  eyes.append(b.flush(head,Vector3(side*.068,.032,-.116)))
  var left=Vector3(-.056,-.007,.018)
  var right=Vector3(.056,-.007,.018)
  var tip=Vector3(side*.048,.164,.039)
  var back=Vector3(0,.037,.069)
  var front=Vector3(0,.027,-.017)
  for v in [[left,right],[right,tip],[tip,left]]:
   b.face(v[0],v[1],front,front,COAT)
   b.face(v[1],v[0],back,back,Color("834225"))
  b.face(Vector3(-.034,.02,-.01),Vector3(.034,.02,-.01),Vector3(side*.039,.134,.024),front,Color("914c37"))
  ears.append(b.flush(head,Vector3(side*.076,.067,.003)))
 var parent=spine
 for i in 7:
  var a=.045-.0046*i
  var hue=COAT if i<4 else (TAN if i<5 else CREAM)
  b.egg(Vector3.ZERO,Vector3.ONE*a,hue,9,5)
  b.rod(Vector3.ZERO,-F*.063,a,hue,a-.0046)
  parent=b.flush(parent,Vector3(0,.074,.266) if i==0 else -F*.063)
  tail.append(parent)
 for rear in [true,false]:
  for side in [-1,1]:
   var hip=Vector3(side*(.089 if rear else .096),.006,.188 if rear else -.191)
   var leg={"hip":hip,"rear":rear,"side":side}
   b.egg(-U*.067,Vector3(.076,.133,.102) if rear else Vector3(.065,.126,.075),COAT,10,7)
   b.rod(Vector3.ZERO,-U*.2,.076 if rear else .064,TAN,.044)
   leg.upper=b.flush(root)
   b.egg(Vector3.ZERO,Vector3.ONE*.045,TAN)
   b.rod(Vector3.ZERO,-U*.17,.044,TAN,.029)
   leg.lower=b.flush(root)
   b.egg(Vector3.ZERO,Vector3.ONE*.031,TAN)
   b.rod(Vector3.ZERO,-U*.09,.029,CREAM,.023)
   leg.ankle=b.flush(root)
   b.egg(F*.014,Vector3(.04,.031,.059),CREAM,10,6)
   for j in [-1,0,1]:
    b.egg(Vector3(j*.02,-.008,-.055+abs(j)*.006),Vector3(.015,.02,.023),CREAM,7,5)
   leg.paw=b.flush(root)
   legs.append(leg)
 b.egg(Vector3.ZERO,Vector3(.032,.027,.082),Color("8eabb6"))
 b.face(-F*.057,Vector3(0,.031,.11),Vector3(0,-.026,.11),-F*.057,Color("486274"))
 meal=b.flush(g)
 meal.visible=false
 pose(g,0.,0.,0.,"stand",0.,0.,false)

# Build each chain in dog space so that rotation of the back never moves a
# planted paw. The hock folds behind the stifle, elbows bend the other way.
func link(node,a:Vector3,z:Vector3,length:float):
 var v=z-a
 node.position=a
 node.basis=Basis(Quaternion(Vector3.DOWN,v.normalized())).scaled_local(Vector3(1,v.length()/length,1))

func feet(g):
 for i in 4:
  var r=legs[i]
  var hip=spine.transform*r.hip
  var phase=fposmod(stride+lerpf([0.,.5,.25,.75][i],[.0,.095,.45,.545][i],run),1.)
  var contact=lerpf(.619,.31,run)
  var swing=maxf(0.,(phase-contact)/(1.-contact))
  var sweep=phase/contact if phase<contact else 1.-smoothstep(0.,1.,swing)
  var paw=Vector3(r.side*.111,.031,.232 if r.rear else -.224)
  paw.z+=(sweep-.5)*contact*lerpf(.708,1.44,run)*walk
  paw.y+=sin(PI*swing)*lerpf(.061,.119,run)*walk
  if r.rear:
   paw.x+=.033*(sit+down)
   paw.z-=.20*sit+.164*down
  else:
   paw.z-=.037*sit+.267*down
   paw.x+=.017*down
  var at=root.to_global(paw)
  if not r.has("sample") or at.distance_squared_to(r.sample)>.001:
   r.sample=at
   r.ground=g.surface_height(at.x,at.z)
  paw.y+=clampf(r.ground-root.position.y,-.067,.09) if g.canine.is_on_floor() else 0.
  var ankle=paw+Vector3(0,.091,.011)
  var knee
  if r.rear:
   ankle+=Vector3(.0,-.017,.039)
   ankle=ankle.lerp(paw+Vector3(0,.017,.125),sit+down)
   knee=g.limb_joint(hip,ankle,F,.204,.178)
   knee=knee.lerp(paw+Vector3(0,.124,-.019),sit+down)
  else:
   ankle=ankle.lerp(paw+Vector3(0,.014,.112),down)
   knee=g.limb_joint(hip,ankle,-F,.164,.154)
   knee=knee.lerp(ankle+Vector3(0,.025,.165),down)
  link(r.upper,hip,knee,.2)
  link(r.lower,knee,ankle,.17)
  link(r.ankle,ankle,paw,.09)
  r.paw.position=paw
  r.paw.rotation.x=-.28*sin(swing*TAU)*walk

func pose(g,dt,t,speed,state,gaze,bark,scared):
 var resting=state in ["lie","sleep"]
 down=move_toward(down,float(resting),dt*1.67)
 sit=minf(1.-down,move_toward(sit,float(state in ["sit","pet","feed"]),dt*1.97))
 sleep=move_toward(sleep,float(state=="sleep" and down>.92),dt*1.33)
 sniff=move_toward(sniff,float(state=="sniff"),dt*1.7)
 happy=move_toward(happy,float(state in ["pet","feed","greet","follow"]),dt*3.)
 afraid=move_toward(afraid,float(scared),dt*4.)
 walk=move_toward(walk,smoothstep(.04,.66,speed),dt*7.)
 run=move_toward(run,smoothstep(1.39,2.85,speed),dt*4.)
 stride=fposmod(stride+dt*speed/lerpf(.708,1.44,run),1.)
 look=move_toward(look,clampf(gaze,-.69,.69),dt*3.7)
 var phase=TAU*stride
 var bounce=(.012*sin(phase*2.)+.027*run*sin(phase))*walk
 var breath=.005*sin(t*lerpf(3.37,1.65,sleep))
 spine.position=U*(.431-.121*sit-.239*down+bounce+breath+.018*bark)
 spine.rotation.x=.62*sit+.043*down-.287*sniff+.097*sin(phase)*walk*run
 neck.rotation.x=.738-spine.rotation.x-.313*down-.717*sleep-1.54*sniff+.127*bark-.32*run
 neck.rotation.y=look*.53
 head.rotation.x=-neck.rotation.x-spine.rotation.x+.147*happy+.24*bark-.39*sniff+.032*sin(t*2.5)*(1.-sleep)
 head.rotation.y=look*.47+.166*sleep
 head.rotation.z=(.064*sin(t*1.81)+.137*happy*sin(t*5.4))*(1.-sleep)
 jaw.rotation.x=-.404*bark-(.183+.056*sin(t*14.))*maxf(run,happy)
 if state=="feed":jaw.rotation.x=-.124-.097*cos(t*15.)
 for i in 2:
  var shut=1.-smoothstep(.011,.104,absf(fposmod(t,4.37)-2.1))
  eyes[i].scale.y=maxf(.047,(1.-shut)*(1.-sleep)*(1.-.31*happy))
  ears[i].rotation.x=.17*smoothstep(.87,1.,sin(t*3.+i))+.39*happy+.6*sleep+.61*afraid+.117*walk*sin(phase*2.+i)
  ears[i].rotation.z=(1.-2.*i)*(.12+.38*sleep+.24*happy)
 # The first segment grows out of the sacrum. Counter-rotate its pitch
 # as the pelvis sits, then ease the tail flat along the ground at rest.
 var rest=down+sit
 wag=move_toward(wag,(.14+.51*happy)*(1.-down)*(1.-.85*afraid),dt*2.)
 wag_phase=fposmod(wag_phase+dt*(5.7+9.*happy),TAU)
 for i in tail.size():
  var swing=sin(wag_phase-.44*i)
  if i==0:
   var pitch=lerpf(-.25+.96*afraid+.28*run,.47,rest)
   var sweep=wag*swing+.51*rest
   tail[i].basis=spine.basis.inverse()*Basis(U,sweep)*Basis(X,pitch)
  else:
   tail[i].rotation.x=lerpf(-.27+.32*afraid,-.063,rest)
   tail[i].rotation.y=.21*wag*swing+.213*rest
 feet(g)
