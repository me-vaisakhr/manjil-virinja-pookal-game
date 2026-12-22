extends RefCounted
# A single diner. Pose after the ordinary locomotion/seat, cloth and face
# passes so the same action can use a child's, adult's or senior's skeleton.
const Food=preload("res://refreshments.gd")
const Portrait=preload("res://portrait.gd")
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const RIM=Vector3(0.,.102,.026)
const STEP=.58
const GLASS=Vector3(.058,.051,.031)
const PINCH=Vector3(.104,.048,.038)
const FRUIT=Vector3(-.129,.045,-.02)
var active=false
var elapsed=0.
var duration=0.
var fraction=1.
var id=""
var m
var model:Node3D
var seated=false
var pocket=false
var _food=Food.new()
var _rest:Transform3D
var _piece:Node3D
var _hand:MeshInstance3D
var _old_head:Basis
var _old_cup=false
var _old_hand=true
var _drink=false
var _long=false
var _count=0
var _period=0.
var _beats=0
var _sound=""
var _clink=false
var _size=1.
var _grip_size=1.
var _axis:Basis
var _label=""
var _last_fill=Vector2(-1.,-1.)
var wrist_error=0.
var lip_error=0.
var contacts=0
var dipping=false
var in_hand=false

func phase_label():
 return _label

func begin(_g,diner,serving:Node3D,item:String,sitting=true,packed=false):
 if active or not is_instance_valid(serving) or not is_instance_valid(diner.root):return false
 if item not in Food.SIP and item not in Food.PORTIONS:return false
 if packed and item not in ["banana","pazhampori"]:return false
 m=diner
 model=serving
 id=item
 seated=sitting
 pocket=packed
 _rest=model.global_transform
 _drink=id in Food.SIP
 _long=id in ["banana","pazhampori"]
 _sound="sip" if _drink else ("crunch" if id in ["murukku","biscuit"] else "bite")
 _count=Food.PORTIONS.get(id,2 if id=="water" else 3)
 _period=2.65 if id in Food.DISH else (1.72 if id=="water" else (2.17 if _long else 2.28))
 elapsed=0.
 duration=STEP+_period*_count+.72
 fraction=1.
 _beats=0
 _clink=false
 _last_fill=Vector2(-1.,-1.)
 wrist_error=0.
 lip_error=0.
 contacts=0
 dipping=false
 in_hand=false
 _label="Reaching for the glass" if _drink else ("Taking a snack" if pocket else "Taking a bite")
 _old_cup=m.get("holding_cup",false)
 _old_hand=m.hands[1].visible
 _old_head=m.head.basis
 m.holding_cup=true
 _size=m.root.global_basis.get_scale().x
 _grip_size=clampf(_size,.79,1.06)
 if not _drink:
  _piece=_food.bite(m.root,id)
  _piece.hide()
  if pocket:model.hide()
 _hand=_make_hand(m.profile.skin)
 _hand.hide()
 active=true
 return true

func cancel():
 if not active:return
 if is_instance_valid(model) and _drink:
  model.global_transform=_rest
  _food.remaining(model,fraction)
 if is_instance_valid(m.root):
  m.holding_cup=_old_cup
  m.hands[1].visible=_old_hand
  m.head.basis=_old_head
  for p in m.face_anim.pupils:p[0].position=p[1]
  m.face_anim.mouth.set_blend_shape_value(1,0.)
 for n in [_piece,_hand]:
  if is_instance_valid(n):
   n.hide()
   n.queue_free()
 _piece=null
 _hand=null
 active=false
 in_hand=false
 dipping=false
 _label=""

func _pulse(t,a,b,c,d):
 return smoothstep(a,b,t)-smoothstep(c,d,t)

# A finger runs from knuckle to pad, with rounded joints and a nail on
# the distal phalanx. The palm follows the food frame, not the camera.
func _finger(b,points,skin,radius):
 var old=points[0]
 for i in range(1,points.size()):
  var d=points[i]
  var r=radius*(1.-.21*i/points.size())
  b.rod(old,d,radius,skin,r,9)
  b.egg(d,Vector3.ONE*r,skin,8,6)
  old=d

func _make_hand(skin):
 var b=Craft.new()
 b.anatomical=true
 if _drink:
  b.egg(Vector3(.046,.052,.017),Vector3(.020,.038,.032),skin,14,10)
  for i in 4:
   var y=.027+i*.016
   var points=[Vector3(.048,y,.019)]
   for j in 6:
    var a=j*.42
    points.append(Vector3(.037*cos(a),y+.001*sin(a),-.037*sin(a)))
   _finger(b,points,skin,.0093)
  _finger(b,[GLASS,Vector3(.025,.075,.032),Vector3(-.009,.075,.037)],skin,.013)
 elif _long:
  b.egg(Vector3(-.088,.037,-.03),Vector3(.052,.024,.03),skin,14,10)
  for i in 4:
   var x=-.052-i*.016
   _finger(b,[Vector3(x,.031,-.037),Vector3(x,.009,-.029),Vector3(x,.008,.003),Vector3(x,.015,.022)],skin,.0098)
  _finger(b,[Vector3(-.099,.044,-.032),Vector3(-.071,.063,-.018),Vector3(-.055,.056,.008)],skin,.014)
 else:
  b.egg(Vector3(.072,.041,.023),Vector3(.044,.023,.034),skin,14,10)
  for i in 4:
   var a=(i-1.5)*.016
   var tip=Vector3(.011+.008*i,.011+.003*absf(i-1.),.004+.011*i)
   _finger(b,[Vector3(.051,.036,a+.024),Vector3(.032,.026,a+.019),tip],skin,.0102)
  _finger(b,[Vector3(.081,.043,-.006),Vector3(.045,.03,-.023),Vector3(.007,.014,-.017)],skin,.013)
 return b.flush(m.root)

# Lean from the hips without displacing either knee or the soles. Small
# diners reach a little farther over the edge of the table.
func _pose(g,reach,look,open,chew,tilt,weight):
 var lean=0. if pocket else weight*(.052+reach*(.095+.76*maxf(0.,.92-_size)))
 var prior=m.body.global_transform
 var hip=m.hips.global_position
 var rot=Basis(_axis.x,-lean)
 var moved=Transform3D(rot*prior.basis,hip+rot*(prior.origin-hip))
 m.body.global_transform=moved
 for leg in m.legs:leg.global_basis=rot.inverse()*leg.global_basis
 if seated:rest_table(g,m,_rest.origin-Y*.009)
 g.finish_clothes(m)
 var chin=-.35*look+.29*tilt+.017*chew+.35*lean
 var glance=-.105*look
 m.head.basis=_old_head.slerp(Basis.from_euler(Vector3(chin,glance,.024*chew)),weight)
 var f=m.face_anim
 f.mouth.set_blend_shape_value(0,.065+.08*chew)
 f.mouth.set_blend_shape_value(1,clampf(open+.33*chew,0.,1.))
 for p in f.pupils:
  p[0].position.y=lerpf(p[0].position.y,p[1].y-.0017*look,weight)
 var face=m.head.get_node("Portrait")
 return face.to_global(Portrait._front(m.profile,0.,.063-.004*open,.005))

static func rest_table(g,diner,table_world:Vector3):
 var axis=diner.root.global_basis.orthonormalized()
 var factor=diner.root.global_basis.get_scale().x
 var table=axis.inverse()*(table_world-diner.root.global_position)
 for i in 2:
  var s=i*2.-1.
  # Hands lie flat beside the plate. Keep the wrists above the desk joint,
  # even when a young diner has to sit on a booster.
  var pos=Vector3(s*(.181 if i else .216),table.y+.041*factor,maxf(-.268,-.381*factor))
  var wrist=diner.root.global_position+axis*pos
  var arm=diner.arms[i]
  var fore=diner.fore[i]
  var elbow=g.limb_joint(arm.global_position,wrist,axis*Vector3(1.28*s,-.6,.15),.284*factor,.23*factor)
  g.aim_down(arm,elbow-arm.global_position,factor)
  g.aim_down(fore,wrist-elbow,factor)
  var fingers=Vector3(-.18*s,-.081,-1.).normalized()
  var edge=fingers.cross(Y).normalized()
  var up=edge.cross(fingers).normalized()
  var hand=axis*Basis(up*s,-fingers,edge*s)
  diner.hands[i].global_basis=hand.scaled(Vector3.ONE*factor)

func _ik(g,frame:Transform3D,anchor:Vector3,w:float):
 var arm=m.arms[1]
 var axis=_axis
 var scale0=_size
 var wrist=frame*anchor
 # Raise the reaching hand over the table edge before curling the fingers.
 var blend=sin(w*PI)
 var home=m.hands[1].global_position
 var arc=Vector3(.035,.021,-.028) if pocket else Vector3(.054,.146,-.012)
 var target=home.lerp(wrist,w)+axis*arc*blend*scale0
 var high=smoothstep(.19,.33,(target.y-_rest.origin.y)/scale0) if not pocket else .63
 var low=Vector3(1.5,-.37+clampf(1.05-_size,0.,.34)*1.8,.20)
 var pole=axis*low.lerp(Vector3(.95,-1.7,.15),high)
 var delta=target-arm.global_position
 var excess=maxf(0.,delta.length()-.509*scale0)
 if excess>.0001:
  arm.global_position+=delta.normalized()*minf(excess,.083*scale0)
 var elbow=g.limb_joint(arm.global_position,target,pole,.284*scale0,.23*scale0)
 var follow=smoothstep(0.,.65 if pocket else .31,w)
 g.aim_down(arm,elbow-arm.global_position,scale0,follow)
 g.aim_down(m.fore[1],target-elbow,scale0,follow)
 var contact=w>.999
 if not contact:
  var current=m.hands[1].global_basis.orthonormalized()
  var aim=Quaternion(Vector3.DOWN,(frame.origin-target).normalized())
  m.hands[1].global_basis=current.slerp(Basis(aim),w).scaled(Vector3.ONE*scale0)
 _hand.visible=contact
 m.hands[1].visible=not contact
 if contact:
  var grip=frame.basis.scaled(Vector3.ONE*_grip_size)
  _hand.global_transform=Transform3D(grip,wrist-grip*anchor)
  wrist_error=maxf(wrist_error,m.hands[1].global_position.distance_to(wrist))

func _emit(g,kind,point):
 if "contacts" in g and g.contacts:g.contacts.emit(g,kind,point,-8.)

func _beat(g,j,mouth):
 if _beats>j:return
 _beats=j+1
 _emit(g,_sound,mouth)

func tick(g,dt:float):
 if not active:return
 if not is_instance_valid(m.root) or not is_instance_valid(model):
  cancel()
  return
 elapsed=minf(elapsed+dt,duration)
 _axis=m.root.global_basis.orthonormalized()
 var u=(elapsed-STEP)/_period
 var j=clampi(floori(u),0,_count-1)
 var t=u-j
 var weight=_pulse(elapsed,0.,STEP-.026,duration-.51,duration)
 if _drink:_sip(g,j,t,weight)
 elif _long:_snack(g,j,t,weight)
 else:_plate(g,j,t,weight)
 if elapsed>=duration:cancel()

func _sip(g,j,t,w):
 var lift=_pulse(elapsed,STEP,STEP+.61,duration-1.09,duration-.55)
 var close=_pulse(t,.16,.366,.674,.892)
 var contact=_pulse(t,.367,.452,.604,.67)
 var take=smoothstep(.455,.6,t)
 fraction=clampf(1.-(j+take)/_count,0.,1.)
 var tilt=contact*g.chaya.tilt_for(1,maxf(1.,150.*fraction)) if contact>0. else 0.
 var mouth=_pose(g,1.-lift,.96-.92*close,.22*contact,0.,tilt,w)
 var basis=_axis*Basis(X,tilt)
 var target=mouth-basis*RIM
 # The cup is held at chest height between sips, keeping the rim at the
 # lips while the base rises. Set it down in the same spot when empty.
 var rest=m.head.global_position+_axis*Vector3(.133,-.19,-.302)*_size
 var center=_rest.origin.lerp(rest,lift).lerp(target,close)
 center+=Y*.03*sin(lift*PI)
 var frame=Transform3D(basis,center)
 model.global_transform=frame
 if Vector2(fraction,tilt)!=_last_fill:
  _food.remaining(model,fraction,tilt,Z)
  _last_fill=Vector2(fraction,tilt)
 if contact>.999:
  contacts+=1
  lip_error=maxf(lip_error,(frame*RIM).distance_to(mouth))
 if take>.005:_beat(g,j,mouth)
 if not _clink and elapsed>=duration-.55:
  _clink=true
  _emit(g,"glass",_rest.origin)
 _ik(g,frame,GLASS,w)
 in_hand=lift>0.
 _label="Picking up the glass" if elapsed<STEP+.39 else ("Returning the glass" if fraction<=.001 else "Sip %d of %d"%[j+1,_count])

# The exposed end of the fruit or fritter gets closer to the fingertips
# after each bite. The unbitten end stays in the same grasp throughout.
func _snack(g,j,t,w):
 var lift=smoothstep(STEP,STEP+.59,elapsed)
 var close=_pulse(t,.16+.024*j,.425,.516,.79) if pocket else _pulse(t,.18,.425,.516,.776)
 var chew=_pulse(t,.524,.614,.884,1.)*(.5+.5*sin(34.*t))
 var opening=_pulse(t,.30,.415,.46,.56)
 var look=lerpf(1.18 if pocket else .83,.17,close)
 var mouth=_pose(g,1.-lift,look,opening,chew,0.,w)
 var base=_axis*Basis(Y,PI)
 var source=_rest.origin
 var rest=m.head.global_position+_axis*Vector3(.112,-.207,-.294)*_size
 var ready=_axis*Basis(Y,-2.34)*Basis(Z,.52)
 var bite=_axis*Basis(Y,-2.03)*Basis(Z,.416)
 if pocket:
  # Bring the snack up from the waist, hold it upright clear of the
  # shirt between bites and lower the peel before letting go.
  lift*=smoothstep(.59,1.21,duration-elapsed)
  source=m.hips.global_position+_axis*Vector3(.17,.127,-.153)*_size
  rest=m.head.global_position+_axis*Vector3(.104,-.246-.018*clampf(j+t,0.,2.),-.326)*_size
  base=_axis*Basis(Y,-2.63)*Basis(Z,.42)
  ready=_axis*Basis(Y,-1.96)*Basis(Z,1.02)
  bite=_axis*Basis(Y,-1.9)*Basis(Z,.54)
  if m.get("attention",0.)<.05:
   var support=w*(.88+.12*close)
   m.arms[0].rotation.x=lerpf(m.arms[0].rotation.x,-.056,support)
   m.fore[0].rotation=m.fore[0].rotation.lerp(Vector3(1.23,-.16,.5),support)
 var basis=base.slerp(ready,lift).slerp(bite,close)
 var tip=Food.banana_point(_count-j) if id=="banana" else Vector3(.081-.054*j,.018,0.)
 var center=source.lerp(rest,lift).lerp(mouth-basis*tip,close)
 var frame=Transform3D(basis,center)
 if close>.999 and t<.47:
  contacts+=1
  lip_error=maxf(lip_error,(frame*tip).distance_to(mouth))
 if t>=.47:_beat(g,j,mouth)
 fraction=clampf(1.-_beats/float(_count),0.,1.)
 if lift>0. and not in_hand:
  in_hand=true
  _food.remaining(model,0.)
 _piece.visible=in_hand and (fraction>0. or (pocket and id=="banana" and lift>0.))
 _piece.global_transform=frame
 _food.remaining(_piece,fraction)
 _ik(g,frame,FRUIT,w)
 _label="Taking a bite" if close>.47 else ("Chewing" if _beats else "Picking up the snack")

func _from_plate(i):
 match id:
  "puttu":return Vector3((i-1)*.065-.008,.055,.032)
  "appam":return Vector3((i-1)*.048-.035,.039,.03)
  "idli":return Vector3(-.078+.092*i,.038,-.019+.06*i)
  "dosa":return Vector3(-.002+(i-1)*.071,.062,.033)
  "meals":return [Vector3(-.041,.039,.025),Vector3(.021,.039,.053),Vector3(-.002,.039,-.008)][i]
  "unda":return Vector3(0.,.022*i,0.)
 return Vector3(.01*(1-i*2),.009,0.)

func _plate(g,j,t,w):
 var sauce=id in Food.DISH
 var tear=_pulse(t,.012,.107,.119,.178)
 var scoop=_pulse(t,.09,.275,.338,.487) if sauce else 0.
 var dip=_pulse(t,.207,.277,.313,.403) if sauce else 0.
 var high=_pulse(t,.092,.202,.467,.7)
 var close=_pulse(t,.361,.605,.702,.953)
 var chew=_pulse(t,.705,.769,.94,1.)*(.5+.5*sin(46.*t))
 var opening=_pulse(t,.481,.596,.646,.737)
 var mouth=_pose(g,1.-close,.92-.74*close,opening,chew,0.,w)
 var ix=_count-1-j
 var dest=_rest*_from_plate(ix)
 var next=_rest*_from_plate(maxi(0,ix-1))
 dest=dest.lerp(next,smoothstep(.771,.992,t))
 var approach=_rest*Vector3(.085,.029,-.05)
 var take=dest.lerp(approach,scoop)
 take+=_axis*Vector3(.009*tear,.074*high-.074*dip+.003*tear,.012*tear)
 var basis=(_axis*Basis(Y,.12+tear*.19)).slerp(_axis*Basis(Y,1.01)*Basis(Z,-.88),close)
 var tip=Vector3(0.,.012,.014)
 var center=take.lerp(mouth-basis*tip,close)
 center+=_axis*Vector3(.055,.032,-.044)*sin(close*PI)
 var frame=Transform3D(basis,center)
 if close>.999 and t<.652:
  contacts+=1
  lip_error=maxf(lip_error,(frame*tip).distance_to(mouth))
 if t>=.652:_beat(g,j,mouth)
 fraction=clampf(1.-_beats/float(_count),0.,1.)
 _food.remaining(model,1.-(j+int(t>=.093))/float(_count))
 _piece.global_transform=frame
 _piece.visible=t>=.093 and t<.652
 in_hand=_piece.visible
 dipping=dip>.95
 _ik(g,frame,PINCH,w)
 var dipping_label={"puttu":"Mixing in kadala curry","dosa":"Dipping into chammanthi","appam":"Soaking up the stew"}.get(id,"Dipping into sambar")
 _label=dipping_label if dip>.06 else ("Taking a bite" if close>.38 else ("Chewing" if chew>.001 else ("Tearing the dosa" if id=="dosa" else "Picking up a bite")))
