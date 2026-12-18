extends RefCounted
# The steering body stays level. Wings, feathered thighs, hocks, toes and
# the two neck pivots move around it, including during the player's scoop.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SCALE=Color("dca24a")
const COMB=Color("c83723")
const SOLE=Color("f2bf67")
const DARK=Color("252126")
const UPPER=.086
const LOWER=.096

# Bowed, tapered vane with a raised midrib and two differently lit sides.
static func feather(b,start,end,axis,r,arch,c):
 var prev=start
 var width=Vector3.ZERO
 var ridge=start
 for i in 5:
  var t=[.29,.62,.84,.96,1.][i]
  var p=start.lerp(end,t)+arch*4.*t*(1.-t)
  var w=axis*r*[.73,1.,.87,.5,.04][i]
  var mid=p+arch.normalized()*.006*(1.-t)
  b.face(prev-width,p-w,mid,ridge,c)
  b.face(ridge,mid,p+w,prev+width,c.lightened(.092))
  prev=p
  width=w
  ridge=mid

static func build(g,chicken,hue,i):
 var b=Craft.new()
 var neck_color=hue.lerp(Color("e0a65b"),.26 if i%3!=2 else .08)
 var tail_color=Color("25413b") if i%3!=2 else Color("b7a68c")
 b.egg(Vector3(0,.222,.015),Vector3(.123,.136,.191),hue,12,7)
 b.egg(Vector3(0,.235,-.087),Vector3(.101,.119,.118),neck_color)
 b.egg(Vector3(0,.235,.131),Vector3(.094,.105,.106),hue.lightened(.07))
 # Overlapping sickle feathers sit behind the short saddle coverts.
 for j in range(-4,5):
  var f=j*.25
  var tip=Vector3(.089*f,.412-.088*f*f,.318+.027*f*f)
  var cross=Vector3(1,-f*.48,.18*f).normalized()
  feather(b,Vector3(.026*f,.223,.14),tip,cross,.035,Vector3(0,.049,-.014),tail_color.lightened(.102*(j%2+1)))
  feather(b,Vector3(.062*f,.252,.099),tip.lerp(Vector3(.078*f,.223,.152),.48),cross,.029,U*.035,hue.lightened(.088))
 var trunk=b.flush(chicken)
 var neck_at=Vector3(0,.225,-.102)
 b.rod(Vector3.ZERO,Vector3(0,.132,-.056),.086,neck_color,.051,10)
 for a in 10:
  var ray=Vector3(cos(a*TAU/10.),0,sin(a*TAU/10.))
  feather(b,Vector3(0,.109,-.044)+ray*.048,ray*.097-U*.043,ray.cross(U),.031,ray*.017,neck_color)
 var neck=b.flush(trunk,neck_at)
 b.egg(Vector3.ZERO,Vector3(.064,.073,.073),neck_color,10,6)
 for j in 4:
  b.egg(Vector3(0,.066+j*.004,-.049+.025*j),Vector3(.014,.018+.006*j,.019),COMB,7,4)
 b.egg(Vector3(0,.058,-.009),Vector3(.017,.024,.064),COMB,8,4)
 for k in [-1.,1.]:
  b.egg(Vector3(.014*k,-.047,-.058),Vector3(.013,.028,.014),COMB,7,4)
  b.egg(Vector3(.052*k,.008,-.031),Vector3(.014,.016,.016),SOLE,8,4)
  b.egg(Vector3(.061*k,.008,-.035),Vector3.ONE*.01,DARK,7,4)
  b.egg(Vector3(.068*k,.012,-.039),Vector3.ONE*.003,Color.WHITE,5,3)
 b.rod(Vector3(0,-.005,-.046),Vector3(0,-.022,-.129),.025,SOLE,.002,6)
 b.rod(Vector3(0,-.025,-.055),Vector3(0,-.023,-.118),.013,SCALE,.002,6)
 var head=b.flush(neck,Vector3(0,.135,-.055))
 var wings=[]
 var legs=[]
 for k in [-1.,1.]:
  b.egg(Vector3(k*.022,-.051,.035),Vector3(.052,.076,.13),hue.lightened(.085))
  for j in 6:
   var f=j*.2
   var col=hue.lerp(tail_color,.17+f*.39)
   feather(b,Vector3(k*.05,-.042,-.026+.06*f),Vector3(k*.053,-.167+.12*f,.097+.136*f),Vector3(0,.91,-.41),.031,X*k*.023,col)
   feather(b,Vector3(k*.039,-.018,-.068+.107*f),Vector3(k*.072,-.112+.071*f,.025+.147*f),Z,.034,X*k*.021,hue.lightened(.134-.02*j))
  wings.append(b.flush(trunk,Vector3(k*.087,.29,-.031)))
  b.egg(-U*.032,Vector3(.04,.059,.048),hue,8,4)
  b.rod(-U*.056,-U*UPPER,.018,SCALE,.011,6)
  var thigh=b.flush(trunk,Vector3(k*.053,.163,-.011))
  b.rod(Vector3.ZERO,-U*LOWER,.011,SCALE,.008,6)
  for j in 4:b.rod(-U*(.022+.016*j),-U*(.024+.016*j),.011,SCALE.darkened(.16),.011,6)
  var shin=b.flush(thigh,-U*UPPER)
  b.egg(Vector3.ZERO,Vector3(.014,.009,.016),SCALE,6,3)
  # Three splayed toes with curved nails and a smaller backward hallux.
  for tip in [Vector3(-.035,-.004,-.044),Vector3(0,-.004,-.066),Vector3(.035,-.004,-.044),Vector3(.004,-.004,.029)]:
   var joint=tip*.58+U*.003
   b.rod(Vector3.ZERO,joint,.007,SCALE,.005,5)
   b.rod(joint,tip,.005,SOLE,.003,5)
   b.rod(tip,tip+tip.normalized()*.009-U*.004,.003,Color("805328"),.0005,4)
  var foot=b.flush(shin,-U*LOWER)
  for part in [thigh,shin,foot]:
   part.visibility_range_end=36.
   part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  legs.append([thigh,shin,foot])
 var h={"body":chicken,"phase":i*4.3,"step":i*2.1,"clock":i*4.3,"wings":wings,"chasing":false,"spooked":0.,"trunk":trunk,"neck":neck,"head":head,"legs":legs}
 animate(h,0.,0.,false,false)
 return h

static func animate(h,dt,speed,feeding,alarm,tuck=0.):
 h.clock+=dt
 var t=h.clock
 var pace=smoothstep(.02,.59,speed)
 h.step=fmod(h.step+dt*minf(32.,speed*TAU/.211),TAU)
 var bob=.009*pace*absf(sin(h.step))
 h.trunk.position.y=bob
 var peck=0. if alarm else pow(maxf(0.,sin(t*(9.6 if feeding else 4.87))),3.)*(1.-pace*.82)
 h.neck.rotation=Vector3(-1.864*peck+.085*pace*sin(h.step*2.)+.086*float(alarm),.24*sin(t*2.53),0.)
 h.head.rotation=Vector3(.85*peck,.27*sin(t*3.7)*(1.-peck),.108*sin(t*2.1))
 for k in 2:
  h.wings[k].rotation.z=(2*k-1)*((.84+.62*sin(t*32.))*(1.-.56*tuck) if alarm else .029+.019*sin(t*3.))
  var phase=h.step+k*PI
  var rise=pace*maxf(0.,sin(phase))
  var heel=Vector3(0,.011+.041*rise*rise+.041*tuck,-.017+.059*pace*cos(phase)+.042*tuck)
  var leg=h.legs[k]
  # Solve in the sagittal plane with the hock pointing back. During
  # support the toe plane remains horizontal regardless of body bob.
  var delta=heel-Vector3(0,.163+bob,-.011)
  var length=clampf(delta.length(),.015,UPPER+LOWER-.0001)
  var along=(length*length+UPPER*UPPER-LOWER*LOWER)/(2.*length)
  var axis=delta.normalized()
  var knee=axis*along+Vector3(0,axis.z,-axis.y)*sqrt(maxf(0.,UPPER*UPPER-along*along))
  var shin=delta-knee
  var a=atan2(-knee.z,-knee.y)
  var d=atan2(-shin.z,-shin.y)
  leg[0].rotation.x=a
  leg[1].rotation.x=d-a
  leg[2].rotation.x=-d+.23*rise-.58*tuck
