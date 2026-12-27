extends RefCounted
# The open-front stall occupies the gap between the grocery and the palms.
# Local +Z faces the road. Service takes place directly across the counter.
const Craft=preload("res://craft.gd")
const Looks=preload("res://identity.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WOOD=Color("693924")
const INK=Color("33281e")
const MINT=Color("387065")
const CREAM=Color("ebd6a0")
const OCHRE=Color("c28840")
const TIN=Color("807968")
const NAME="Balan’s tea stall"
const MENU=["chaya","kattan","pazhampori","water"]
var shell
var point:Vector3
var keeper
var seats=[]
var shutter
var display
const Counter=preload("res://counter_service.gd")
var arrival={}
var at_counter=0.
const Pull=preload("res://stall_pull.gd")
var pull
var work_time=-.6

func setup(g):
 if is_instance_valid(shell):return
 shell=Node3D.new()
 shell.name="BazaarTeaStall"
 g.add_child(shell)
 var base=Vector3(-39.29,.095,9.50)
 shell.transform=Transform3D(Basis(U,PI),base)
 point=shell.to_global(Z*2.68)
 point.y=g.surface_height(point.x,point.z)+.026
 var b=Craft.new()
 # Blackened plinth, painted matchboard and a lean-to roof patched in tin.
 b.box(U*-.094,Vector3(2.54,.188,2.54),Color("653629"))
 for i in 19:
  var p=Vector3((i-9)*.133,1.24,-1.19)
  b.box(p,Vector3(.131,2.47,.061),MINT.darkened(.15+.09*cos(i*7.28)))
  for j in 2:b.box(p+U*(.31*sin(i*4.2+j)+.41)+Z*.031,Vector3(.061,.019,.002),WOOD)
 for sign0 in [-1.,1.]:
  for z in [-1.14,1.16]:
   var p=Vector3(1.21*sign0,0,z)
   b.box(p+U*1.24,Vector3(.108,2.52,.108),WOOD)
   b.box(p+U*.17,Vector3(.16,.34,.16),INK)
   b.rod(p+U*1.79,p+U*2.26-X*sign0*.39,.044,INK,-1,5)
  for k in 12:
   var p=Vector3(1.205*sign0,.095+.178*k,-.076)
   b.box(p,Vector3(.048,.172,2.1),WOOD if k<5 else Color("906039"))
 for i in 25:
  var p=Vector3((i-12)*.108,2.58,.34)
  var roof=Basis(X,.091)
  var tin=Color("605648").lerp(Color("98432d"),.29+.27*sin(i*7.7))
  b.box(p,Vector3(.109,.032,3.5),tin,roof)
  b.box(p+U*.027,Vector3(.033,.041,3.5),tin.darkened(.14),roof)
 for z in [-.6,1.12,2.01]:
  b.box(Vector3(0.,2.458-z*.091,z),Vector3(2.69,.103,.094),INK)
 # Sign, worn cream trim and a tucked-up split bamboo blind.
 var board=Vector3(0.,2.055,1.997)
 b.box(board,Vector3(2.64,.38,.072),Color("712f22"))
 for edge in [-1.,1.]:
  b.box(board+U*edge*.164+Z*.038,Vector3(2.62,.012,.006),OCHRE)
  b.rod(board+X*1.18*edge,board+X*1.18*edge+U*.29,.012,INK)
 var label=g.text3(shell,board+Z*.041,"ബാലന്റെ ചായക്കട",.0041,0.,CREAM)
 label.font=preload("res://fonts/board.tres")
 label.language="ml"
 label.visibility_range_end=43.
 b.rod(Vector3(-1.28,1.89,1.12),Vector3(1.28,1.89,1.12),.066,OCHRE,-1,14)
 for i in 6:b.ring(Vector3((i-2.5)*.45,1.89,1.12),U,Z,.068,.007,INK,10)
 # Recessed kickboard and a solid counter on which glasses land.
 for i in 16:
  b.box(Vector3((i-7.5)*.15,.345,1.19),Vector3(.146,.7,.11),MINT.darkened(.1+.09*cos(i*3.)))
 for y in [.08,.685]:b.box(Vector3(0,y,1.24),Vector3(2.44,.092,.08),WOOD)
 for z in [1.285,1.467,1.649]:
  b.box(Vector3(0,.73,z),Vector3(2.49,.06,.18),Color("78452a").darkened(.13*sin(z*17.)))
 # Separate trestle bench with a clear way in from either end.
 for z in [1.898,2.079]:
  b.box(Vector3(0,.419,z),Vector3(1.46,.052,.176),WOOD.lightened(.07 if z>2. else .02))
 for sign0 in [-1.,1.]:
  var p=Vector3(sign0*.59,0,1.99)
  b.box(p+U*.188,Vector3(.078,.417,.239),INK)
  b.box(p+U*.015,Vector3(.121,.11,.33),WOOD)
  var seat=Z*1.99+X*.41*sign0
  var approach=shell.to_global(Vector3(.41*sign0,0.,2.68))
  approach.y=point.y
  seats.append({"stall":true,"index":seats.size(),"desk":-1,"back":false,
   "pos":shell.to_global(seat),"seatTop":shell.to_global(seat+U*.445),"yaw":PI,
   "plate":shell.to_global(seat+U*.76-Z*.43),"approach":approach,
   "side":shell.to_global(Z*1.99+X*1.067*sign0),"sideApproach":shell.to_global(Z*2.68+X*1.067*sign0)})
 b.box(Vector3(0,.16,1.99),Vector3(1.201,.065,.054),WOOD)
 b.flush(shell).visibility_range_end=83.
 g.solid(base.x,base.z,2.52,2.52,2.55,base.y-.15)
 g.solid(base.x,base.z-1.468,2.49,.545,.76,base.y)
 g.solid(base.x,base.z-1.99,1.46,.36,.5,base.y-.055)
 shutter=Craft.new()
 for j in 13:
  shutter.box(Vector3((j-6)*.176,1.3,1.24),Vector3(.17,1.08,.08),MINT.darkened(.16+.08*cos(j*13.)))
 shutter.box(Vector3(0,1.26,1.296),Vector3(2.32,.098,.055),INK)
 shutter=shutter.flush(shell)
 shutter.visibility_range_end=58.
 _wares()
 # Keep this shopkeeper out of the indexed actors used by saved errands.
 var old=g.rng.state
 var profile=Looks.preset(1)
 profile.seed+=714
 profile.shirt=Color("ac7948")
 profile.age=53
 profile.beard=2
 profile.pattern=2
 profile.hair=4
 keeper=g.person(shell.to_global(Z*.94),profile.shirt,profile.cloth,0,false,0.,Looks.derive(profile))
 g.cast.pop_back()
 g.rng.state=old
 keeper.root.name="Balan"
 g.pose(keeper,0.,0.)
 g.finish_clothes(keeper)
 tick(g,0.)

func _wares():
 var b=Craft.new()
 var p=Vector3(-.935,.76,1.42)
 # Coal-fired brass boiler, blackened skirt, bands, tap and flue.
 b.rod(p,p+U*.118,.16,INK,.141,18)
 b.rod(p+U*.118,p+U*.419,.14,Color("91632e"),.143,22)
 for y in [.143,.165,.38,.411]:b.ring(p+U*y,X,Z,.144,.005,OCHRE,18)
 b.rod(p+U*.421,p+U*.482,.148,TIN,.048,18)
 b.rod(p+U*.473,p+U*.786,.04,INK,.042,16)
 b.rod(p+U*.176+Z*.125,p+U*.176+Z*.221,.012,OCHRE)
 b.rod(p+U*.176+Z*.217,p+U*.133+Z*.217,.011,OCHRE)
 for j in 2:
  var shelf=Vector3(0,1.06+.469*j,-.97)
  b.box(shelf,Vector3(2.39,.043,.361),INK)
  for i in 8:
   var q=shelf+U*.022+X*((i-3.5)*.264)
   var h=.17+.04*sin(i*j+4.3*i)
   b.rod(q,q+U*h,.086,CREAM if i%3==0 else MINT.darkened(.47),.088,12)
   b.rod(q+U*h,q+U*(h+.035),.09,WOOD,.073,12)
   b.box(q+Z*.089+U*h*.55,Vector3(.116,.062,.009),OCHRE)
 for j in 5:
  var q=Vector3(.873+.089*(j%3),.76,1.334+.109*(j/3))
  b.rod(q,q+U*.111,.036,TIN,.024,12)
  b.ring(q+U*.006,X,Z,.036,.003,CREAM,12)
 var basket=Vector3(.953,.76,1.62)
 b.rod(basket,basket+U*.033,.13,WOOD,.15,18)
 for i in 6:
  var a=basket+U*(.045+.027*(i/3))+X*(.057*(i%3-1))
  b.rod(a-Z*.078,a+Z*.078,.026,OCHRE.darkened(.05*(i%3)),.019,9)
 display=b.flush(shell)
 display.visibility_range_end=28.

func prompt(g):
 if not shell or g.actor.position.distance_squared_to(point)>3.1:return false
 var p=shell.to_local(g.actor.position)
 if p.z<1.6 or absf(p.x)>1.37:return false
 var opened=g.shops.is_open("CHAYA",g.mins)
 g.active="Bazaar tea" if opened else "Closed"
 g.prompt="Sit at Balan’s tea stall" if opened else "Balan’s tea stall opens at 5 AM"
 return true

func seat_at(p):
 return seats[1 if shell.to_local(p).x>=0. else 0]

func tick(g,dt):
 if not shell:return
 var near=g.actor.position.distance_squared_to(point)
 var opened=g.shops.is_open("CHAYA",g.mins)
 shutter.visible=not opened
 display.visible=opened
 keeper.root.visible=opened and near<40.*40.
 if not keeper.root.visible or near>15.*15.:
  if pull:
   if pull.busy:
    pull.park(keeper)
    g.pose(keeper,0.,0.)
    g.finish_clothes(keeper)
   pull.board.hide()
  work_time=-.6
  arrival.clear()
  return
 var c=g.cafe
 var here=c.at_stall()
 var x=shell.to_local(c.table.pos).x if here else 0.
 at_counter=move_toward(at_counter,x,dt*.84)
 keeper.root.position=shell.to_global(Z*.94+X*at_counter)
 g.pose(keeper,dt,0.)
 var local=shell.to_local(g.actor.position)
 var guest=near<4. and local.z>1.6 and absf(local.x)<1.37 and g.get("mode") in [null,"foot"]
 # Greet a new visitor once the hot tea is down. Sitting at a bench
 # always takes precedence, including mid-pour.
 if not pull and at_counter==0.:
  pull=Pull.new()
  pull.prepare(keeper)
 if pull:pull.board.show()
 var working=pull and pull.busy and not here
 var visit=Counter.visit(arrival,(guest and (not working or arrival.has("age"))) or here,dt)
 if here:visit=-1.
 if here or at_counter!=0. or (visit>=0. and visit<3.):
  if pull and pull.busy:pull.park(keeper)
  work_time=-3.25
 else:
  work_time+=dt
  if work_time>=Pull.DURATION:
   pull.park(keeper)
   work_time=-8.
 working=work_time>=0.
 keeper.head.rotation=Vector3(-.21 if here else 0.,0.,0.)
 g.small_motion(keeper,dt,near<5.,Counter.talking(visit),near>=5. and not working)
 if working:pull.perform(g,keeper,work_time)
 elif not here and visit>=0.:
  if not arrival.has("side"):arrival.side=-1. if local.x>0. else 1.
  Counter.tea(g,keeper,visit,arrival.side)
 if here and c.phase=="pour_stall":
  var t=clampf(c.elapsed/1.5,0.,1.)
  var slide=smoothstep(.19,.78,t)
  var pos=c.table.plate-shell.global_basis.z*.33*(1.-slide)
  pos.y+=.135*sin(PI*slide)
  c.customer.model.global_position=pos
  var wrist=pos+shell.global_basis*Vector3(.071,.074,-.074)
  g.waiter._hand(g,keeper,1,wrist,shell.global_basis.z,U,.98*(smoothstep(.0,.2,t)-smoothstep(.79,.99,t)))
 g.finish_clothes(keeper)

func directory_row(g):
 return [NAME+"    ·    5 AM – 8 PM",g.stalls.pin.bind(g,point,NAME)]
