extends RefCounted
# An orchard visitor. These birds react to the pebble's path, regardless of
# the selected marker. No damage, drops, or invisible collision walls.
const C=preload("res://craft.gd")
var obj:Node3D
var wings=[]
var head
var legs
var at:Vector3
var state="perch"
var home_angle=0.
var age=0.
var out:Vector3
var side:Vector3

func setup(g,tree,angle):
 var b=C.new()
 home_angle=angle+.72
 var radial=Vector3(cos(angle),0,sin(angle))
 at=tree.center+Vector3.UP*2.73+radial*2.04
 # Finish the rising branch with a horizontal fork through both claws.
 var across=Basis(Vector3.UP,home_angle).x
 var elbow=-radial*.19-Vector3.UP*.042
 b.rod(tree.center+Vector3(.16,1.93,.04)-at,elbow,.067,Color("64412a"),.039,7)
 b.rod(elbow,-across*.07,.039,Color("64412a"),.029,7)
 b.rod(-across*.08,across*.19,.03,Color("785034"),.023,9)
 b.rod(across*.139,across*.24+radial*.08+Vector3.UP*.037,.014,Color("795337"),.004,6)
 var twig=b.flush(g,at)
 twig.visibility_range_end=38.
 at.y+=.116
 var dark=Color("21202a")
 var amber=Color("fbb824")
 b.egg(Vector3.ZERO,Vector3(.061,.061,.111),Color("75492f"))
 b.rod(Vector3(0,.008,.067),Vector3(0,-.019,.193),.039,dark,.019)
 b.rod(Vector3(0,-.019,.192),Vector3(0,-.021,.209),.019,Color("e7dfcb"),.016)
 obj=b.flush(g,at)
 b.egg(Vector3.ZERO,Vector3(.051,.053,.057),dark)
 b.rod(Vector3(0,-.004,-.038),Vector3(0,-.008,-.098),.019,amber,.003)
 for s in [-1.,1.]:
  b.egg(Vector3(.046*s,.006,-.005),Vector3(.006,.014,.021),amber,6,4)
  b.egg(Vector3(.051*s,.009,-.01),Vector3.ONE*.007,dark,6,4)
 head=b.flush(obj,Vector3(0,.054,-.085))
 for s in [-1.,1.]:
  var foot=Vector3(.027*s,-.086,0.)
  b.rod(Vector3(.025*s,-.04,.012),foot,.006,amber,.005)
  for toe in [-1.,0.,1.]:
   var joint=foot+Vector3(toe*.009,-.008,-.024)
   b.rod(foot,joint,.0043,amber,.0037,5)
   b.rod(joint,joint+Vector3(0,-.019,-.005),.0037,amber,.0014,5)
  b.rod(foot,foot+Vector3(0,-.017,.025),.004,amber,.002,5)
 legs=b.flush(obj)
 obj.visibility_range_end=34.
 for sign0 in [-1.,1.]:
  b.egg(Vector3(.089*sign0,0,.059),Vector3(.116,.015,.061),dark)
  b.egg(Vector3(.104*sign0,0,.059),Vector3(.026,.016,.058),Color("ebe6d8"))
  var wing=b.flush(obj,Vector3(.043*sign0,.022,-.038))
  wing.visibility_range_end=34.
  wings.append(wing)
 settle()

func settle():
 age=0.
 state="perch"
 obj.position=at
 head.rotation=Vector3.ZERO
 legs.rotation.x=0.
 obj.rotation=Vector3(0,home_angle,0)
 for i in 2:wings[i].rotation=Vector3(0,(-1. if i else 1.)*1.48,0)

func startle(g):
 state="flee"
 age=0.
 out=(at-g.pos)*Vector3(1,0,1)
 if out.length_squared()<.05:out=Vector3.RIGHT
 out=out.normalized()
 side=out.cross(Vector3.UP)
 if "loan" in g and g.loan.voice.online and not g.muted:g.loan.voice.one("myna",.24,1.12,at)

func tick(g,dt):
 if state=="perch":
  if at.distance_squared_to(g.pos)>35.*35.:return
  var light=not ("mins" in g) or (g.mins>=348 and g.mins<1120)
  if obj.visible!=light:obj.visible=light
  if light:
   var t=g.game_time+home_angle
   head.rotation.y=.39*tanh(5.*sin(t*1.84))
   head.rotation.x=-.29*pow(maxf(0.,cos(2.6*t)),10.)
  return
 age+=dt
 if age>=7.:
  settle()
  return
 # Sidestep first, flap up and out in a circuit, flare on landing.
 var turn=age*TAU/7.
 var lift=1.-exp(-5.6*minf(age,7.-age))
 var p=at+side*(5.6*sin(turn)+1.22*lift)+out*4.6*(1.-cos(turn))
 p.y+=lift*1.6+3.7*sin(.5*turn)
 var delta=p-obj.position
 obj.rotation=Vector3(atan2(delta.y,Vector2(delta.x,delta.z).length())*.54,atan2(-delta.x,-delta.z),.31*lift)
 obj.position=p
 legs.rotation.x=-1.16*lift
 head.rotation=Vector3.ZERO
 for i in 2:
  wings[i].rotation=Vector3(0.,0.,(1. if i else -1.)*(.17+.86*sin(age*39.)))
