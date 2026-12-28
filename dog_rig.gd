extends RefCounted
# Short-coated village dog. The spine runs toward -Z, with all dimensions
# in metres. Every moving pivot is inside its parent, including the tail.
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
const Legs=preload("res://canine_legs.gd")
const COAT=Color("b46530")
const TAN=Color("d88a42")
const CREAM=Color("f7e3b8")
var form=preload("res://canine_shape.gd").new()
var shake=preload("res://canine_shake.gd").new()
var growing=false
var youth=0.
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
var previous=Vector3.INF
var facing=0.
var glance=0.
var steer=0.
var step_length=.708

func make(g):
 root=Node3D.new()
 root.name="VillageDog"
 g.add_child(root)
 root.position=g.dog_home
 b.anatomical=true
 spine=form.surface(root,Vector3.ZERO,form.trunk)
 neck=form.surface(spine,Vector3(0,.052,-.187),form.throat)
 head=form.surface(neck,F*.278,form.skull)
 jaw=form.surface(head,Vector3(0,-.079,-.078),form.chin)
 for side in [-1,1]:
  var eye=form.surface(head,Vector3(side*.061,.028,-.125),form.eye.bind(side))
  eye.rotation.y=-side*.35
  eyes.append(eye)
  ears.append(form.surface(head,Vector3(side*.076,.067,.003),form.ear.bind(side,0.)))
 var parent=spine
 for i in 7:
  parent=form.surface(parent,Vector3(0,.074,.266) if i==0 else -F*.063,form.brush.bind(i))
  tail.append(parent)
 Legs.build(b,root,legs)
 b.egg(Vector3.ZERO,Vector3(.032,.027,.082),Color("8eabb6"))
 b.face(-F*.057,Vector3(0,.031,.11),Vector3(0,-.026,.11),-F*.057,Color("486274"))
 meal=b.flush(g)
 meal.visible=false
 pose(g,0.,0.,0.,"stand",0.,0.,false)

# Kuttu has a shorter nose, larger paws and soft folded ears. His ears
# gradually stand up over the same fourteen days as the collision body.
func age(t):
 if not growing:
  form.puppy=true
  form.replace(head,form.skull)
 growing=true
 var amount=1.-clampf(t,0.,1.)
 head.scale=Vector3(1.+.29*amount,1.+.26*amount,1.-.04*amount)
 if is_equal_approx(youth,amount):return
 youth=amount
 for i in 2:
  var side=i*2-1
  form.replace(ears[i],form.ear.bind(side,youth))
  eyes[i].scale.x=1.+.136*youth
 for r in legs:
  r.paw.scale=Vector3(1.+.23*youth,1.,1.+.16*youth)
  r.erase("sample")
  r.erase("plant")

# Build each chain in dog space so that rotation of the back never moves a
# planted paw. The hock folds behind the stifle, elbows bend the other way.
func link(node,a:Vector3,z:Vector3,length:float):
 var v=z-a
 node.position=a
 node.basis=Basis(Quaternion(Vector3.DOWN,v.normalized())).scaled_local(Vector3(1,v.length()/length,1))

func feet(g,moving=false):
 var crouch=smoothstep(0.,1.,down)
 var seated=minf(1.-crouch,smoothstep(0.,1.,sit))
 var supported=growing or g.canine.is_on_floor()
 for i in 4:
  var r=legs[i]
  var hip=spine.transform*r.hip
  var phase=fposmod(stride+lerpf([0.,.5,.25,.75][i],[.0,.095,.45,.545][i],run),1.)
  var contact=lerpf(.619,.31,run)
  var swing=maxf(0.,(phase-contact)/(1.-contact))
  var sweep=phase/contact if phase<contact else 1.-smoothstep(0.,1.,swing)
  var paw=Vector3(r.side*.111,.031,.232 if r.rear else -.224)
  var travel=(.5-sweep)*contact*step_length*walk
  # During a turn the pads touch down along an arc around the hips.
  var turn=travel*steer/.245
  paw=paw.rotated(U,turn)+F.rotated(U,turn*.5)*(travel*(1.-absf(steer)))
  # On a gallop the hind feet finish pushing back after lift-off while
  # the forefeet stretch forward before catching the dog's weight.
  var reach=swing if r.rear else 1.-swing
  paw.z+=(1. if r.rear else -1.)*run*walk*.093*sin(PI*minf(reach/.45,1.))
  paw.y+=sin(PI*swing)*lerpf(.061,.119,run)*walk
  if r.rear:
   paw.x+=r.side*.033*(seated+crouch)
   paw.z-=.20*seated+.164*crouch
  else:
   paw.z-=.037*seated+.267*crouch
   paw.x+=r.side*.017*crouch
  paw=Legs.contact_point(g,root,r,paw,supported,moving and walk>.35 and seated+crouch<.1,swing)
  var ankle=paw+Vector3(0,.091,.011)
  var knee
  if r.rear:
   ankle+=Vector3(.0,-.017,.039)
   ankle=ankle.lerp(paw+Vector3(0,.017,.125),seated+crouch)
   knee=g.limb_joint(hip,ankle,F,.204,.178)
   knee=knee.lerp(paw+Vector3(0,.124,-.019),seated+crouch)
  else:
   ankle=ankle.lerp(paw+Vector3(0,.014,.112),crouch)
   knee=g.limb_joint(hip,ankle,-F,.164,.154)
   knee=knee.lerp(ankle+Vector3(0,.025,.165),crouch)
  link(r.upper,hip,knee,.2)
  # The loaded shoulder and haunch bunch, relaxing as the leg extends.
  var load=sin(PI*minf(1.,phase/contact))*walk
  var bulge=.085*load+.048*(1.-smoothstep(.22,.36,hip.distance_to(ankle)))
  r.upper.basis=r.upper.basis.scaled_local(Vector3(1.+bulge,1.,1.+.62*bulge))
  link(r.lower,knee,ankle,.17)
  link(r.ankle,ankle,paw,.09)
  r.paw.position=paw
  r.paw.rotation.x=r.pitch*(1.-sin(PI*swing)*walk)-.28*sin(swing*TAU)*walk

func pose(g,dt,t,speed,state,gaze,bark,scared):
 if root.is_inside_tree():form.detail(root.get_viewport().get_camera_3d(),root)
 var resting=state in ["lie","sleep"]
 down=move_toward(down,float(resting),dt*1.67)
 sit=minf(1.-down,move_toward(sit,float(state in ["sit","pet","feed"]),dt*1.97))
 sleep=move_toward(sleep,float(state=="sleep" and down>.92),dt*1.33)
 sniff=move_toward(sniff,float(state=="sniff"),dt*1.7)
 happy=move_toward(happy,float(state in ["pet","feed","greet","follow"]),dt*3.)
 afraid=move_toward(afraid,float(scared),dt*4.)
 var distance=root.position.distance_squared_to(previous)
 var yaw=angle_difference(facing,root.rotation.y) if distance<.55 else 0.
 var turning=clampf(yaw*.245/maxf(.001,dt),-1.16,1.16)*(1.-maxf(sit,down))
 var moving=distance<.55 and (absf(yaw)>.0001 or distance>.0000001)
 previous=root.position
 facing=root.rotation.y
 var pace=speed+absf(turning)
 walk=move_toward(walk,smoothstep(.04,.66,pace),dt*7.)
 run=move_toward(run,smoothstep(1.39,2.85,speed),dt*4.)
 if pace>.04:
  var target=turning/pace
  steer=target if walk<.25 else move_toward(steer,target,dt*6.)
 step_length=lerpf(lerpf(.708,1.44,run),.32,absf(steer))
 stride=fposmod(stride+dt*pace/step_length,1.)
 look=move_toward(look,clampf(gaze,-.69,.69),dt*3.7)
 var phase=TAU*stride
 var bounce=(.012*sin(phase*2.)+.027*run*sin(phase))*walk
 var breath=.005*sin(t*lerpf(3.37,1.65,sleep))
 var seated=smoothstep(0.,1.,sit)
 var crouch=smoothstep(0.,1.,down)
 var shift=sin(phase+.36)*walk*(1.-.71*run)
 spine.position=U*(.431-.121*seated-.239*crouch+bounce+breath+.018*bark)+X*.014*shift
 spine.rotation=Vector3(.62*seated+.043*crouch-.287*sniff-.118*sin(phase-.28)*walk*run,.052*shift,-.054*shift)
 neck.rotation.x=.738-spine.rotation.x-.313*down-.717*sleep-1.54*sniff+.127*bark-(.55+.10*sin(phase))*run
 neck.rotation.y=look*.53
 head.rotation.x=-neck.rotation.x-spine.rotation.x+.147*happy+.24*bark-.39*sniff+.032*sin(t*2.5)*(1.-sleep)
 head.rotation.y=look*.47+.166*sleep
 head.rotation.z=(.064*sin(t*1.81)+.137*happy*sin(t*5.4))*(1.-sleep)
 jaw.rotation.x=-.404*bark-(.183+.056*sin(t*14.))*maxf(run,happy)
 if state=="feed":jaw.rotation.x=-.124-.097*cos(t*15.)
 # The eyes lead the head, then settle when the muzzle catches up.
 glance=move_toward(glance,clampf(gaze*1.1-look+.038*sin(t*3.3),-.25,.25),dt*4.2)
 for i in 2:
  var shut=1.-smoothstep(.011,.104,absf(fposmod(t,4.37)-2.1))
  eyes[i].scale.y=maxf(.047,(1.-shut)*(1.-sleep)*(1.-.31*happy+.33*youth))
  eyes[i].rotation.y=(1.-2.*i)*.35+glance*(1.-sleep)
  var lift=1.-.68*youth
  ears[i].rotation.x=lift*(.17*smoothstep(.87,1.,sin(t*3.+i))+.39*happy+.6*sleep+.61*afraid)+.117*walk*sin(phase*2.+i)
  ears[i].rotation.z=(1.-2.*i)*(.12+.38*sleep+.24*happy)*lift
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
 if not growing:shake.advance(g,self,dt,state,scared)
 feet(g,moving)
