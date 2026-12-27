extends RefCounted
# Chaya adi at the outside counter. Distances in metres, servings in ml.
const Craft=preload("res://craft.gd")
const HandForm=preload("res://hand_form.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ML=150.
const RAD=[.035,.026]
const H=[.112,.102]
const START=[1.16,3.13,5.10]
const FLOW=1.09
const FLIGHT=.259
const END=7.72
const TEA=Color("ba632e")
const MILK=Color("f6c989")
var busy=false
var active=false
var elapsed=0.
var board:Node3D
var cups=[]
var ml=[ML,0.]
var airborne=0.
var stream:MeshInstance3D
var saved_hero=true
var served=0.
var error=0.
var rest=[]
var tray:Node3D

func phase_label():
 if elapsed<START[0]:return "Rajan picks up the tea"
 if elapsed<START[1]-.34:return "First pull"
 if elapsed<START[2]-.34:return "Back into the steel tumbler"
 if elapsed<6.5:return "Final pull"
 return "Fresh chaya  ·  150 ml"

func setup(g):
 var m=g.cast[1]
 board=Node3D.new()
 board.name="ChayaAdi"
 g.add_child(board)
 board.position=m.root.position
 board.rotation.y=-PI/2
 var y=g.building_y(-9.,5.)+1.20-board.position.y
 rest=[Vector3(-.205,y,-.323),Vector3(.138,y,-.391)]
 for i in 2:cups.append(vessel(i,m.profile.skin))
 var b=Craft.new()
 b.rod(Vector3.ZERO,U*.004,.084,Color("d8d4c8"),.087,36)
 b.ring(U*.005,X,Z,.085,.002,Color("468383"),36)
 tray=b.flush(board,rest[1])
 rest[1].y+=.006
 stream=MeshInstance3D.new()
 board.add_child(stream)
 for i in 2:cups[i].node.position=rest[i]
 board.visible=false

# The glass and steel tumbler have different diameters. Keep each finger's
# reach in metres, then bend the joints around the actual outside wall.
static func glass_hand(b,i:int,skin:Color,wrist:Vector3):
 var s=2.*i-1.
 var wall=RAD[i]+.002
 var knuckles=[]
 for j in 4:
  var pad=[.0095,.0099,.0092,.0081][j]
  var height=[.079,.059,.040,.022][j]
  var reach=[.068,.074,.068,.055][j]
  var start=[.11,.21,.14,-.04][j]
  var contact=wall+pad
  var base=Vector3(s*(wall+.016),height,-contact*sin(start))
  knuckles.append(base)
  var points=[base]
  var outward=Vector3.ZERO
  for t in [.44,.76,1.]:
   var a=start+t*reach/contact
   outward=Vector3(s*cos(a),0.,-sin(a))
   # Press the pads against the wall while the index rises towards the rim.
   var y=height+[.005,.002,.001,.003][j]*t
   points.append(outward*(contact+.002-.003*t)+U*y)
  HandForm.digit(b,points,skin,pad,outward)
 HandForm.palm(b,wrist,knuckles,skin,X*s,.019)
 # The thumb comes around the near side and braces above the middle finger.
 var thumb=[Vector3(s*(wall+.012),.061,.029),Vector3(s*.026,.075,wall+.006),
  Vector3(s*.003,.081,wall+.013),Vector3(-s*.019,.079,wall+.006)]
 HandForm.digit(b,thumb,skin,.0135,Vector3(-.5*s,.25,.87),true)

func vessel(i,skin,parent=null):
 var n=Node3D.new()
 if parent:parent.add_child(n)
 else:board.add_child(n)
 var r=RAD[i]
 var h=H[i]
 var b=Craft.new()
 b.anatomical=true
 var metal=i==0
 var glint=Color("b7e4eb") if not metal else Color("f0ebdb")
 var dark=Color("6c757c") if metal else Color("d9f1e9")
 b.material.roughness=.23
 b.material.metallic=.65 if metal else .07
 if not metal:
  b.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  b.material.albedo_color.a=.21
 for k in 36:
  var a=Z.rotated(U,k*TAU/36.)
  var c=Z.rotated(U,(k+1)*TAU/36.)
  var tint=dark.lerp(glint,pow(.5+.5*sin(k*TAU*3./36.),3))
  b.face(a*(r+.002),c*(r+.002),c*(r+.002)+U*h,a*(r+.002)+U*h,tint)
  if metal:b.face(a*r,c*r,c*r+U*h,a*r+U*h,dark.darkened(.29))
 b.rod(Vector3.ZERO,U*.005,r+.002,dark,-1,36)
 b.flush(n)
 b=Craft.new()
 b.material.roughness=.24
 b.material.metallic=.48
 b.ring(U*h,X,Z,r+.001,.00195,glint,36)
 b.ring(U*.005,X,Z,r+.001,.0016,dark,36)
 if metal:
  for y in [.016,.021,.087,.093]:
   b.ring(U*y,X,Z,r+.002,.00093,glint,36)
 else:
  for k in 12:
   var a=Z.rotated(U,k*TAU/12.)*(r+.002)
   b.rod(a+U*.006,a+U*.049,.00064,glint,.00022,5)
 b.flush(n)
 # Curved finger pads follow the vessel, with the wrist solved to the palm.
 var s=2*i-1
 var wrist=Vector3(s*(r+.018),.053,.049)
 b=Craft.new()
 b.anatomical=true
 glass_hand(b,i,skin,wrist)
 var grip=b.flush(n)
 var liquid=MeshInstance3D.new()
 n.add_child(liquid)
 b=Craft.new()
 b.rod(Vector3.ZERO,U,.998,MILK,.98,32)
 var foam=b.flush(n)
 b=Craft.new()
 for k in 64:
  var a=Z.rotated(U,k*2.39996)*sqrt(float(k)/64.)*(r-.002)
  b.egg(a,Vector3.ONE*(.001+.00076*(k%3)),MILK.lerp(Color.WHITE,.16*(k%4)),7,4)
 var bubbles=b.flush(n)
 return {"node":n,"wrist":wrist,"grip":grip,"liquid":liquid,"foam":foam,"bubbles":bubbles}

func begin(g,close_up=true):
 if busy:
  if not close_up or active:return false
  cancel(g)
 if not g.cast[1].root.visible:return false
 elapsed=0.
 served=0.
 active=close_up
 busy=true
 saved_hero=g.hero.root.visible
 board.visible=true
 error=0.
 tick(g,0.)
 return true

func cancel(g):
 if active:g.hero.root.visible=saved_hero
 active=false
 busy=false
 served=0.
 board.visible=false
 for hand in g.cast[1].hands:hand.visible=true

func camera(g,_dt):
 if not active:return
 g.hero.root.visible=false
 var t=smoothstep(5.95,7.62,elapsed)
 var slide=smoothstep(0.,6.35,elapsed)
 g.cam.global_position=board.to_global(Vector3(-.28+.46*slide,1.45,-1.34+.08*slide).lerp(Vector3(.39,1.20,-.89),t))
 g.cam.look_at(board.to_global(Vector3(0,1.275,-.24).lerp(rest[1]+U*.064,t)))

# Height of the horizontal free surface above the inside base centre.
# Integrate across circular chords. During a pour the surface passes through
# the lowest point on the rim. Solve the required tilt for the remaining tea.
func volume(i,slope,level):
 var sum=0.
 var r=RAD[i]
 for j in 32:
  var x=(j+.5)*r/16.-r
  sum+=sqrt(r*r-x*x)*clampf(level+x*slope,0.,H[i]-.005)
 return sum*r/8.*1e6

func tilt_for(i,amount):
 var lo=0.
 var hi=PI*.499
 for j in 13:
  var a=(lo+hi)*.5
  var v=volume(i,tan(a),H[i]-.005-RAD[i]*tan(a))
  if v>amount:lo=a
  else:hi=a
 return lo

func serve_glass(cup,amount,tilt=0.):
 update_liquid(cup,1,absf(tilt),.004,clampf(amount,0.,ML),-1 if tilt>=0. else 1)

func fill(i,tilt,froth):
 update_liquid(cups[i],i,tilt,froth,ml[i],1-2*i)

func update_liquid(c,i,tilt,froth,amount,s):
 var r=RAD[i]
 c.liquid.visible=amount>.08
 c.foam.visible=amount>1. and tilt<.02 and froth>.0001
 c.bubbles.visible=c.foam.visible
 var level=amount*1e-6/(PI*r*r)
 if c.foam.visible:
  c.foam.position.y=.005+level-.0002
  c.foam.scale=Vector3(r,froth,r)
  c.bubbles.position.y=c.foam.position.y+froth
 if not c.liquid.visible:return
 var slope=tan(tilt)
 if tilt>.0001:
  var lo=-r*slope
  var hi=H[i]-.005
  for k in 16:
   var mid=(lo+hi)*.5
   if volume(i,slope,mid)>amount:hi=mid
   else:lo=mid
  level=hi
 var b=Craft.new()
 b.material.roughness=.29
 # The curved side and top meet at the same waterline even when tilted.
 for k in 32:
  var x0=cos(PI*k/32.)*r
  var x1=cos(PI*(k+1)/32.)*r
  var a=Vector3(s*x0,.005,sqrt(maxf(0.,r*r-x0*x0)))
  var d=Vector3(s*x1,.005,sqrt(maxf(0.,r*r-x1*x1)))
  var p=a+U*clampf(level+slope*x0,0.,H[i]-.005)
  var q=d+U*clampf(level+slope*x1,0.,H[i]-.005)
  if p.y<=.005 and q.y<=.005:continue
  var f=Vector3(1,1,-1)
  b.face(a,d,q,p,TEA)
  b.face(a*f,p*f,q*f,d*f,TEA)
  b.face(p,q,q*f,p*f,TEA.lightened(.14))
 set_mesh(c.liquid,b)

func set_mesh(node,b):
 if b.vertices.is_empty():
  node.visible=false
  return
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=b.vertices
 arrays[Mesh.ARRAY_NORMAL]=b.normals
 arrays[Mesh.ARRAY_COLOR]=b.colors
 arrays[Mesh.ARRAY_INDEX]=b.indices
 if not node.mesh:
  node.mesh=ArrayMesh.new()
  node.material_override=b.material
 node.mesh.clear_surfaces()
 node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 node.visible=true

# Track the same parcel at emission, in flight and on arrival. A fixed
# flight interval lets us recover the exact state after a slow frame.
func fraction(t):
 return smoothstep(0.,FLOW,t)

func pour_lip(source,release,y):
 var u=clampf(release/FLOW,0.,1.)
 var height=.456+.169*smoothstep(0.,.77,u)-.034*smoothstep(.81,1.,u)
 return Vector3((2*source-1)*(.078+.027*sin(PI*u)),y+height,-.352-.032*sin(PI*u))

func jet(source,t,target):
 var a=maxf(0.,t-FLOW)
 var d=minf(FLIGHT,t)
 if a>=d:return
 var b=Craft.new()
 b.anatomical=true
 b.material.roughness=.23
 var previous=Vector3.ZERO
 var width=0.
 for j in 23:
  var age=lerpf(a,d,j/22.)
  var release=t-age
  var lip=pour_lip(source,release,target.y)
  var horizontal=target-lip
  horizontal.y=0.
  var v=clampf(release/FLOW,0.,1.)
  var rate=ML*1e-6*6.*v*(1.-v)/FLOW
  var arrival=ML*fraction(release)
  var surface=target.y+.005+arrival*1e-6/(PI*RAD[1-source]*RAD[1-source])
  var initial=(lip.y-surface-4.905*FLIGHT*FLIGHT)/FLIGHT
  var pos=lip+horizontal*(age/FLIGHT)-U*(initial*age+4.905*age*age)
  var speed=sqrt(horizontal.length_squared()/(FLIGHT*FLIGHT)+pow(initial+9.81*age,2))
  var radius=sqrt(rate/(PI*maxf(.01,speed)))
  if j>0:b.rod(previous,pos,width,Color("da884a"),radius,9)
  previous=pos
  width=radius
 if d==FLIGHT:
  for j in 8:
   var u=fposmod(10.*t+j*.413,1.)
   var p=previous+Z.rotated(U,j*2.4)*(.004+u*.015)+U*(.006+.043*u*(1.-u))
   b.egg(p,Vector3.ONE*.0016,MILK,5,3)
 set_mesh(stream,b)

func tick(g,dt):
 var m=g.cast[1]
 if not busy:
  if served>0.:
   served-=dt
   if served<=0. or not m.root.visible:board.visible=false
  return
 if not m.root.visible:
  cancel(g)
  return
 elapsed+=dt
 var now=elapsed
 m.root.rotation.y=rotate_toward(m.root.rotation.y,board.rotation.y,dt*4.)
 var turn=0 if now<2.78 else (1 if now<4.75 else 2)
 var source=turn%2
 var dest=1-source
 var t=now-START[turn]
 var out=fraction(t)
 var arrived=fraction(t-FLIGHT)
 ml[source]=ML*(1.-out)
 ml[dest]=ML*arrived
 airborne=ML*(out-arrived)
 var sign0=1-2*source
 var high=smoothstep(-.35,-.002,t)-smoothstep(FLOW,FLOW+.38,t)
 var angle=tilt_for(source,ml[source])*high
 var low=rest[dest]+Vector3(sign0*.091-rest[dest].x,.046,-.352-rest[dest].z)
 var lip=pour_lip(source,t,low.y)
 var lift=smoothstep(.41,.81,now)-smoothstep(6.72,7.12,now)
 var hold=smoothstep(.03,.40,now)-smoothstep(7.15,7.55,now)
 stream.visible=false
 for i in 2:
  var c=cups[i]
  var target=Vector3((2*i-1)*.137,low.y+.056,-.352)
  var tilt=angle if i==source else 0.
  var spin=Basis(Z,-sign0*tilt)
  if i==source:
   target=target.lerp(lip-spin*Vector3(sign0*RAD[i],H[i],0),high)
  else:
   var catch=smoothstep(-.19,0.,t)-smoothstep(FLOW+FLIGHT,FLOW+FLIGHT+.18,t)
   target=target.lerp(low,catch)
  c.node.position=rest[i].lerp(target,lift)
  c.node.basis=spin
  var froth=.007*(.25+.375*turn)*smoothstep(0.,.48,arrived) if i==dest else .005*(1.-high) if turn>0 else 0.
  fill(i,tilt,froth)
  var wrist=c.node.to_global(c.wrist)
  var scale0=m.root.global_basis.get_scale().x
  var arm=m.arms[i]
  var pole=board.global_basis*Vector3((2*i-1)*1.19,-1.,.63)
  var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*scale0,.23*scale0)
  g.aim_down(arm,elbow-arm.global_position,scale0,hold)
  g.aim_down(m.fore[i],wrist-elbow,scale0,hold)
  c.grip.visible=hold>.998
  m.hands[i].visible=not c.grip.visible
  if c.grip.visible:error=maxf(error,wrist.distance_to(m.hands[i].global_position))
 if t>0. and t<FLOW+FLIGHT:jet(source,t,low)
 m.head.rotation=m.head.rotation.lerp(Vector3(-.34+.09*high,-sign0*.14*high,.026*sin(now*2.9)),hold)
 if now>=END:
  cancel(g)
  board.visible=true
  served=4.
