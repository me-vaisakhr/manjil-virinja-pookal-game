extends RefCounted
# The two assistants work at opposite ends of the same counter. The
# middle is reserved for customers. Props share the household tool pool.
const X=Vector3.RIGHT
const U=Vector3.UP
const F=Vector3.FORWARD
const BRASS=Color("d5a349")
const DARK=Color("382b24")
const TEAK=Color("884825")
const WOOD=Color("b97641")
const ORANGE=Color("ffa01e")
const RED=Color("c84424")
const GREEN=Color("7faa2b")

static func _fruit(b,p,c):
 b.egg(p,Vector3(.062,.057,.061),c,10,6)
 b.rod(p+U*.05,p+U*.073+X*.007,.005,DARK,.003,5)
 b.egg(p+U*.055+X*.017,Vector3(.025,.006,.011),GREEN,6,3)

static func _crate(b,sort):
 # Set the top of the tray at waist height. All dimensions remain in
 # actor space so the worker can reach the nearest row at either height.
 for x in [-.37,.37]:
  for z in [.34,.655]:
   b.box(Vector3(x,.417,-z),Vector3(.058,.842,.058),TEAK)
  b.box(Vector3(x,.253,-.496),Vector3(.049,.078,.35),WOOD)
 b.box(Vector3(0.,.797,-.496),Vector3(.89,.075,.48),WOOD)
 for j in [-1.,1.]:
  for y in [.85,.906]:
   b.box(Vector3(0.,y,-.496+.219*j),Vector3(.88,.049,.027),WOOD)
   b.box(Vector3(.428*j,y,-.496),Vector3(.027,.049,.43),TEAK)
  for x in [-.364,.364]:
   b.egg(Vector3(x,.851,-.496+.236*j),Vector3(.009,.009,.004),DARK,6,3)
 for j in 6:
  for i in 3:
   var c=(RED if j<3 else ORANGE) if sort else GREEN.lerp(ORANGE,.4*(i%2))
   _fruit(b,Vector3((j-2.5)*.136,.888+.008*sin(j+i),-.359-i*.138),c)

static func _part(work,m,i,key):
 if not work.meshes.has(key):
  var b=preload("res://craft.gd").new()
  b.anatomical=true
  match key:
   "Fruit crate","Mango crate":_crate(b,key=="Fruit crate")
   "Tomato":_fruit(b,Vector3.ZERO,RED)
   "Balance":
    b.rod(-X*.258,X*.258,.012,BRASS,-1.,8)
    b.rod(Vector3.ZERO,U*.094,.01,DARK,-1.,8)
    b.egg(Vector3.ZERO,Vector3(.026,.024,.018),BRASS)
   "Mango pan","Weights":
    for j in 3:
     var edge=(X*cos(j*TAU/3.)+F*sin(j*TAU/3.))*.138
     b.rod(Vector3.ZERO,-U*.294+edge,.0035,DARK,-1.,4)
    b.rod(-U*.331,-U*.29,.069,BRASS,.147,16)
    if key=="Weights":
     b.rod(-U*.29,-U*.22,.047,DARK,.044,9)
     b.rod(-U*.22,-U*.201,.025,BRASS,-1.,8)
    else:
     _fruit(b,-U*.241-X*.06,ORANGE)
     _fruit(b,-U*.241+X*.062,GREEN)
  var n=b.flush(m.root)
  work.meshes[key]=n.mesh
  n.free()
 return work._piece(m,i,key)

static func pose(work,g,a,t):
 var m=a.m
 var sort=m.root.global_position.x>g.bazaar.ROW.produce[2]
 # Face across the end of the counter, clear of the central shopping spot.
 m.root.rotation.y=PI+(-.97 if sort else .97)
 work._open(m)
 var crate=_part(work,m,0,"Fruit crate" if sort else "Mango crate")
 crate.transform=Transform3D.IDENTITY
 if sort:
  # Inspect one fruit, put it in the second tray, then reach for the next.
  var phase=fposmod(t/5.7,1.)
  var up=smoothstep(.07,.31,phase)-smoothstep(.54,.81,phase)
  var across=smoothstep(.33,.8,phase)
  var hand=smoothstep(.33,.8,phase)-smoothstep(.84,1.,phase)
  var item=_part(work,m,1,"Tomato")
  var fruit=Vector3(-.196+.373*across,.983+.365*up,-.418+.074*up)
  item.transform=Transform3D(Basis(X,up*sin(t*4.)),fruit)
  # The next fruit is picked from behind the stack as the hand comes back.
  item.visible=phase>=.055 and phase<.833
  m.head.rotation=Vector3(-.454+.322*up,.28-.54*hand,0.)
  var grip=fruit-X*.04-U*.024
  grip.x=-.236+.373*hand
  grip.y+=.087*sin(PI*clampf((phase-.84)/.16,0.,1.))
  g.reach_hand(m,0,m.root.to_global(grip))
  g.reach_hand(m,1,m.root.to_global(Vector3(.312,.955,-.288)))
 else:
  # The beam rocks about the grip while gravity keeps both pans level.
  var phase=fposmod(t/8.6,1.)
  var lift=smoothstep(.06,.29,phase)-smoothstep(.67,.94,phase)
  var balance=_part(work,m,1,"Balance")
  var tilt=.104*sin(t*4.)*lift*(1.-.73*smoothstep(.32,.5,phase))
  balance.transform=Transform3D(Basis(F,tilt),Vector3(-.048,1.365+.185*lift,-.414))
  for i in 2:
   var pan=_part(work,m,2+i,"Mango pan" if i==0 else "Weights")
   pan.transform=Transform3D(Basis.IDENTITY,balance.transform*(X*(i*2.-1.)*.246))
  m.head.rotation=Vector3(-.25+.254*lift,.26*sin(t*1.62),0.)
  g.reach_hand(m,0,balance.to_global(U*.084))
  g.reach_hand(m,1,m.root.to_global(m.work_props[3].position+X*.077-U*.232))
 for i in range(m.work_count,m.work_props.size()):m.work_props[i].hide()
