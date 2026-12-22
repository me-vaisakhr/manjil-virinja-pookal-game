extends RefCounted
# A recipe borrows the waiter's hands until the tray is ready. Coordinates
# are relative to the actual shop, including the camera and all moving food.
const Art=preload("res://kitchen_art.gd")
const Food=preload("res://refreshments.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const recipes={
 "dosa":[6.55,"Coconut chammanthi"],
 "appam":[5.5,"Vegetable stew"],
 "idli":[5.15,"Hot sambar"],
 "puttu":[5.25,"Kadala curry"]
}
const SERVE=3.1
var active=false
var caption=""
var elapsed=0.
var id=""
var shell:Node3D
var parts={}
var platter:Node3D
var plate:Vector3
var pieces=[]
var curry:Node3D
var eye:Vector3
var focus:Vector3
var steam=[]
var clock=0.
var heat_at:Vector3
var heat=0.
var cooling=[]
var until_stir=16.
var origin:Vector3
var cook:Node3D
var ladle:Node3D
var hands=[]
var grips=[]

func setup(g):
 shell=g.cafe_layout.shell
 plate=shell.to_local(g.cafe_layout.kitchenTop)+U*.007
 cook=g.cast[1].root
 origin=g.cafe_layout.kitchen
 ladle=g.waiter.ladle
 hands=g.cast[1].hands
 for side in [-1,1]:grips.append(Art.grip(cook,g.cast[1].profile.skin,side))
 Art.fixtures(shell)
 parts=Art.moving(shell)
 _reset_tools()
 _make_steam()

func _reset_tools():
 for key in parts:
  if key!="fire":parts[key].hide()
 _place("lid",Art.RACK)
 _place("tube",Art.MAKER)
 _place("cap",Art.MAKER+U*.259)

func _place(key,p,basis=Basis.IDENTITY):
 var node=parts[key]
 node.transform=Transform3D(basis,p)
 node.show()
 return node

func _make_steam():
 # A soft, feathered plume. Each source recycles its wisps for the life
 # of the shop. No new images, particles or materials on a recipe change.
 var image=Image.create(48,72,false,Image.FORMAT_RGBA8)
 for y in 72:
  for x in 48:
   var v=(y-35.5)/36.
   var u=(x-23.5)/24.+.26*sin(4.8*v)
   var f=maxf(0.,1.-u*u-v*v)
   image.set_pixel(x,y,Color(1.,.985,.94,f*f))
 var cloud=ImageTexture.create_from_image(image)
 for i in 4:
  var source=Node3D.new()
  shell.add_child(source)
  source.hide()
  for k in 5:
   var w=Sprite3D.new()
   w.texture=cloud
   w.billboard=BaseMaterial3D.BILLBOARD_ENABLED
   w.pixel_size=.0019
   w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   source.add_child(w)
  steam.append(source)

func _vapour(index,point,amount):
 vapour_at(steam[index],point,amount,clock)

# Domestic stoves share the tea shop's steam texture and motion.
static func vapour_at(source,point,amount,seconds):
 source.visible=amount>.01
 if not source.visible:return
 source.position=point
 for i in source.get_child_count():
  var w=source.get_child(i)
  var t=fposmod(seconds*(.83+i*.041)+.2*i,1.)
  var a=i*2.4+.46*sin(3.*seconds)
  w.position=Vector3(.037*cos(a)+t*.036*sin(5.*t+a),.034+t*.196,.042*sin(a)+t*.031)
  w.scale=Vector3.ONE*(.5+1.16*t)
  w.modulate.a=amount*.37*sin(PI*t)

func prime(cam,enable):
 if enable:
  _place("golden",Art.PAN+U*.003)
  _vapour(0,Art.PAN,1.)
  _frame(Art.PAN,Vector3(-.24,.356,.251))
  shot(cam)
 else:
  parts.golden.hide()
  steam[0].hide()

func ambient(g,dt):
 var open=g.shops.is_open("CHAYA",g.mins)
 parts.fire.visible=open
 clock+=dt
 var near=active or g.actor.position.distance_squared_to(origin)<16.*16.
 _vapour(0,heat_at,heat if active else 0.)
 _vapour(1,Art.POT.idli,.48 if near and open else 0.)
 for i in range(cooling.size()-1,-1,-1):
  var meal=cooling[i]
  if not is_instance_valid(meal.node) or not meal.node.visible or clock>=meal.end:
   steam[meal.slot].hide()
   cooling.remove_at(i)
  else:
   _vapour(meal.slot,shell.to_local(meal.node.global_position)+U*.03,smoothstep(0.,17.,meal.end-clock) if near else 0.)
 var w=g.waiter
 # Never claim the kettle from a customer. Retrace the same aisle if
 # the player calls him while he is tending the curry.
 var needed=g.cafe.owns_kettle() or g.cafe.menu.active or g.chaya.busy or g.tea_service.customer!=null
 if w.dish_id=="simmer" and w.state in ["prep_walk","kitchen"]:
  if not open or needed or w.blocked>.72:w.go_back(g)
  return
 if not near or not open or needed or not cook.visible or w.state!="idle" or g.hunger.aisle_busy:return
 until_stir-=dt
 if until_stir<=0. and w.prepare(g,"simmer"):
  until_stir=32.+12.*sin(clock*.37)

func begin(g,recipe,model):
 active=true
 id=recipe
 elapsed=0.
 platter=model
 platter.global_transform=Transform3D(shell.global_basis,shell.to_global(plate))
 platter.show()
 curry=platter.get_node("Curries")
 curry.hide()
 pieces=[]
 for child in platter.get_children():
  if child.has_meta("piece"):
   pieces.append(child)
   child.hide()
 ladle.hide()
 animate(g,0.)

func done():
 return active and elapsed>=recipes[id][0]+SERVE

func finish():
 if not active:return
 active=false
 cook.position=origin
 ladle.show()
 _release_grips()
 _reset_tools()
 steam[0].hide()
 if is_instance_valid(platter) and not platter.is_queued_for_deletion():
  for n in pieces+[curry]:
   n.transform=Transform3D.IDENTITY
   n.show()
  steam_plate(platter)
 pieces=[]
 platter=null
 curry=null

func steam_plate(model):
 if cooling.size()==2:steam[cooling.pop_front().slot].hide()
 var slot=3 if cooling and cooling[0].slot==2 else 2
 cooling.append({"slot":slot,"node":model,"end":clock+26.})

func _frame(p,offset):
 focus=p
 eye=p+offset

func shot(cam):
 cam.global_position=shell.to_global(eye)
 cam.look_at(shell.to_global(focus),U)

func _release_grips():
 for i in 2:
  if grips[i].visible:
   grips[i].hide()
   hands[i].show()

func _grip(g,node,offset,hand=1,weight=1.):
 var m=g.cast[1]
 var r=m.root.global_basis.orthonormalized()
 var p=node.to_global(offset)
 var side=hand*2-1
 var wrist=p+r*Vector3(.028*side,.014,.056)
 g.waiter._hand(g,m,hand,wrist,-r.z,r.x,weight)
 if weight<.94 or hands[hand].global_position.distance_to(wrist)>.054:return
 var slope=0.
 if node==parts.blade:slope=-.32
 elif node==parts.scoop:slope=-.66
 elif node==parts.spoon:slope=-1.07
 elif node!=parts.tube and node!=parts.pusher:return
 var axis=node.global_basis.orthonormalized()
 var forward=(axis.x+axis.y*slope).normalized()
 if node==parts.tube:forward=axis.y
 if node==parts.pusher:forward=-axis.y
 var across=forward.cross(U).normalized()
 if across.length_squared()<.99:return
 hands[hand].hide()
 grips[hand].global_transform=Transform3D(Basis(forward,across.cross(forward),across),p)
 grips[hand].show()

func _pour(key,p,top):
 var height=top.y-p.y
 if height>.002:_place(key,p,Basis.IDENTITY.scaled(Vector3(1.,height,1.)))

# Move his feet before the gait pass. Apply the lean and grips afterwards.
func step(dt):
 elapsed+=dt
 var t=elapsed
 var gravy=t-recipes[id][0]
 var z=plate.z
 if gravy>=0.:
  z=lerpf(Art.POT[id].z-.145,plate.z-.112,smoothstep(.62,1.66,gravy))
 elif id=="puttu":
  z=lerpf(Art.MAKER.z-.15,plate.z+.014,smoothstep(1.08,2.46,t))
 elif id=="idli":
  var carry=smoothstep(1.52,2.49,t)-smoothstep(2.58,3.33,t)+smoothstep(3.36,4.3,t)
  z=lerpf(Art.RACK.z-.14,plate.z-.016,carry)
 else:
  z=lerpf(Art.PAN.z+.1,plate.z,smoothstep(-1.5,-.35,gravy))
 var pose_weight=smoothstep(.0,.7,t)*(1.-smoothstep(1.96,2.96,gravy))
 var next=origin+shell.global_basis.z*((z+1.7)*pose_weight)
 if id=="puttu":next-=shell.global_basis.x*.182*(smoothstep(1.38,2.36,t)-smoothstep(-.45,.25,gravy))
 var prev=cook.position
 cook.position=prev.move_toward(next,dt*1.65)
 return prev.distance_to(cook.position)/maxf(dt,.0001)

func animate(g,dt):
 _release_grips()
 var t=elapsed
 var gravy=t-recipes[id][0]
 var m=g.cast[1]
 var lean=smoothstep(.0,.39,t)-smoothstep(2.16,2.88,gravy)
 g.waiter._bend(g,m,.24*lean)
 m.head.rotation.x=-.31*lean
 heat=0.
 for key in ["scoop","spoonful","milk","blade","pusher","spoon"]:parts[key].hide()
 if gravy>=0.:
  if t-dt<recipes[id][0]:_reset_tools()
  _gravy(g,gravy)
 elif id=="idli":_idli(g,t)
 elif id=="puttu":_puttu(g,t)
 else:_griddle(g,t)
 if t>dt:
  if id in ["appam","dosa"] and t>=1.01 and t-dt<1.01:g.contacts.emit(g,"sizzle",shell.to_global(Art.PAN),-12.)
  if id=="dosa" and t>=4.56 and t-dt<4.56:g.contacts.emit(g,"sizzle",shell.to_global(Art.PAN),-17.)
  if gravy>=1.32 and gravy-dt<1.32:g.contacts.emit(g,"tea",shell.to_global(plate),-15.)
  if gravy>=-.42 and gravy-dt<-.42:g.contacts.emit(g,"glass",shell.to_global(plate),-13.)
  if t>=.52 and t-dt<.52:g.contacts.emit(g,"glass",shell.to_global(focus),-16.)

func _gravy(g,t):
 for n in pieces:
  n.show()
  n.position=Vector3.ZERO
 var pot=Art.POT[id]
 var bowl=plate+Food.BOWL
 var lift=smoothstep(.48,1.42,t)
 var empty=smoothstep(1.43,2.09,t)
 var tilt=smoothstep(1.31,1.76,t)-smoothstep(2.,2.35,t)
 var retreat=smoothstep(2.1,2.72,t)
 var p=pot+Z.rotated(U,t*7.)*.031*(1.-lift)
 p=p.lerp(bowl+U*.164,lift-retreat)+U*.078*sin(PI*(lift-retreat))
 var r=Basis(X,tilt*1.13)
 var spoon=_place("spoon",p-Z*.035*tilt,r)
 var fill="fill_"+id
 var stream="stream_"+id
 parts[stream].hide()
 parts[fill].visible=t<1.68
 if t<1.68:_place(fill,spoon.position,r)
 if t>=1.43 and t<2.09:_pour(stream,bowl+U*.017*empty,p-U*.013)
 curry.visible=empty>0.
 curry.scale.y=maxf(.01,empty)
 curry.position.y=Food.BOWL.y*(1.-empty)
 _grip(g,spoon,Vector3(-.176,.155,0.),1,smoothstep(.0,.28,t)-smoothstep(2.33,2.73,t))
 if t>2.55:spoon.hide()
 heat_at=plate+U*.033
 heat=.8
 caption=recipes[id][1] if t<2.23 else "Ready to serve"
 if t<.95:
  _frame(pot+U*.03,Vector3(-.29,.34,.181))
 else:
  _frame(plate+Vector3(.002,.058,-.002),Vector3(-.202,.326,-.209)*lerpf(1.16,.97,smoothstep(1.,3.,t)))

func _idli(g,t):
 var rack=Art.RACK
 var lift=smoothstep(.56,1.42,t)
 # Rest the hot lid against the splashback, leaving both hands free.
 var lid=_place("lid",rack+X*.249*lift+U*(.199*sin(PI*lift)-.068*lift),Basis(Z,1.45*lift))
 _grip(g,lid,U*.085,1,smoothstep(.13,.55,t)-smoothstep(1.27,1.57,t))
 heat_at=rack
 heat=.24+1.35*lift-.9*smoothstep(1.45,3.91,t)
 caption="Opening the idli thattu" if t<1.2 else "Lifting the steamed idlis"
 for i in 4:
  var at=rack+Art.IDLIS[i]
  if i<2:
   var a=t-1.2-i*1.81
   var slide=smoothstep(.0,.46,a)
   var spoon=smoothstep(.46,1.34,a)
   var end=plate+Vector3(-.078+.092*i,.007,-.019+.06*i)
   at=at.lerp(end,spoon)+U*.166*sin(PI*spoon)
   if a>=.0 and a<1.81:
    var blade=_place("blade",at-X*.158*(1.-slide+smoothstep(1.34,1.81,a)))
    _grip(g,blade,Vector3(-.243,.067,0.),0,slide-smoothstep(1.34,1.81,a))
   pieces[i].visible=spoon>=1.
   if pieces[i].visible:
    parts["cake"+str(i)].hide()
    continue
  _place("cake"+str(i),at+Vector3(.078,-.007,.019))
 if t<1.58:_frame(rack+U*.085,Vector3(.111,.395,-.359))
 elif t<4.82:_frame((rack+plate)*.5+U*.075,Vector3(.148,.768,-.009))
 else:_frame(plate+U*.043,Vector3(-.206,.357,-.2))

func _puttu(g,t):
 var open=smoothstep(.65,1.17,t)
 var move=smoothstep(1.08,2.45,t)
 var push=smoothstep(2.74,4.29,t)
 var lower=smoothstep(4.24,4.88,t)
 var cap=_place("cap",Art.MAKER+U*(.259+.121*open)+Z*.162*open)
 _grip(g,cap,U*.032,1,smoothstep(.23,.65,t)-smoothstep(1.03,1.21,t))
 cap.visible=t<1.21
 # Turn the kutti on its side, then drive the perforated disc along
 # its bore. Each section is revealed only after reaching the rim.
 var axis=Basis(U,-.71*move)
 var turn=axis*Basis(Z,-PI*.5*move)
 var mouth=plate+Vector3(-.091,.155,-.036)
 var tube_pos=Art.MAKER.lerp(mouth-axis.x*.259,move)+U*.23*sin(PI*move)
 tube_pos+=Vector3(.012,.092,.09)*lower
 var tube=_place("tube",tube_pos,turn)
 _grip(g,tube,Vector3(-.085,.114,0.),1,smoothstep(1.11,1.49,t))
 heat_at=tube_pos+turn.y*.26
 heat=.8*open
 if t>=2.28:
  var rod=_place("pusher",tube_pos+axis.x*(.052+.207*push),axis*Basis(Z,PI*.5))
  _grip(g,rod,U*.256,0,smoothstep(2.28,2.71,t))
  for i in 3:
   var front=.195*push-(2-i)*.065
   var length=clampf(front/.065,0.,1.)
   var n=pieces[i]
   n.visible=length>.0
   if not n.visible:continue
   var center=Vector3(-.0725+.065*i,.034,.032)
   var drop=smoothstep(4.18+.055*(2-i),4.49+.052*(2-i),t)
   var rice=mouth-plate+axis.x*(front-.0325*length)
   n.basis=axis.slerp(Basis.IDENTITY,drop)*Basis.from_scale(Vector3(length,1.,1.))
   n.position=rice.lerp(center,drop)-n.basis*center
   if drop>.0:
    heat_at=plate+U*.04
    heat=1.
 caption="Opening the puttu kutti" if t<1.3 else "Steamed rice and grated coconut"
 if t<1.48:_frame(Art.MAKER+U*(.129+.084*open),Vector3(.125,.323,-.425))
 elif t<2.46:_frame(tube_pos+turn.y*.171,Vector3(.11,.363,-.419))
 else:_frame(plate+Vector3(-.107,.139,.023),Vector3(.232,.267,-.384))

func _griddle(g,t):
 var dosa=id=="dosa"
 var pan=Art.PAN+U*(.005 if dosa else .013)
 var lift=smoothstep(.17,.97,t)
 var tilt=smoothstep(.93,1.24,t)-smoothstep(1.47,1.72,t)
 var pour=smoothstep(1.,1.55,t)
 var spread=smoothstep(1.66,3.23,t)
 var flip=smoothstep(3.84,4.56,t)
 var load=4.9 if dosa else 3.85
 var pan_to_plate=smoothstep(load+.47,load+1.35,t)
 var angle=Basis.IDENTITY
 if not dosa:
  var swirl=sin(spread*PI)*.335
  angle=Basis(X,swirl*sin(spread*TAU))*Basis(Z,swirl*cos(spread*TAU))
  pan+=U*(.061*sin(spread*PI))
  var wok=_place("wok",pan,angle)
  _grip(g,wok,Vector3(0.,.076,.168),1,sin(spread*PI))
 var handoff=1.86 if not dosa else 3.52
 if t<handoff:
  var tip=Art.BATTER.lerp(pan+U*.135,lift)+U*.085*sin(PI*lift)
  var spiral=Z.rotated(U,spread*TAU*2.5)*.099*spread
  var press=smoothstep(1.51,1.85,t) if dosa else 0.
  tip=tip.lerp(pan+U*.024+spiral,press)
  tip+=U*.111*smoothstep(handoff-.23,handoff,t)
  var scoop=_place("scoop",tip-Z*.036*tilt,Basis(X,1.16*tilt))
  _grip(g,scoop,Vector3(-.19,.106,0.),0,smoothstep(0.,.25,t)-smoothstep(handoff-.23,handoff,t))
  if t<1.33:_place("spoonful",scoop.position,scoop.basis)
  if t>=1. and t<1.55:_pour("milk",pan,tip-U*.024)
 var size=.37*pour+.63*spread
 heat_at=pan
 heat=.65*pour
 var disc=pan
 if dosa:
  var a=clampf((t-3.84)/.72,0.,1.)
  disc+=U*(.864*a*(1.-a))
  angle=Basis(X,PI*(flip if flip<.5 else flip-1.))
  if t>=3.27 and t<4.84:
   var pull=smoothstep(3.26,3.84,t)-smoothstep(4.44,4.84,t)
   var blade=_place("blade",pan-X*.22*(1.-pull)+U*.096*sin(PI*flip),Basis(Z,.35*sin(PI*flip)))
   _grip(g,blade,Vector3(-.252,.071,0.),0,pull)
 var fold=smoothstep(load,load+.47,t)
 var key=("fresh" if flip<.5 else "golden") if dosa else "appam"
 for name in ["fresh","golden","appam"]:parts[name].hide()
 if size>.001 and fold<1.:
  var rolled=1.-fold*.975 if dosa else 1.
  _place(key,disc+U*.002,angle*Basis.from_scale(Vector3(size,1.,size*rolled)))
 if t>=load:
  var center=Vector3(-.001,.041,.033) if dosa else Vector3(-.037,.0075,.026)
  var from=pan+U*(.032 if dosa else .003)
  var meal=from.lerp(plate+center,pan_to_plate)+U*.195*sin(PI*pan_to_plate)
  for n in pieces:
   n.visible=fold>(.25 if dosa else .999)
   n.position=meal-center-plate
   if dosa:
    n.scale=Vector3(1.,maxf(.01,fold),maxf(.01,fold))
    n.position.z+=.091*(1.-fold)
  var at=meal-U*(.033 if dosa else .002)
  var slide=smoothstep(load,load+.33,t)-smoothstep(load+1.35,load+1.65,t)
  var blade=_place("blade",at-X*.215*(1.-slide))
  _grip(g,blade,Vector3(-.253,.073,0.),0,slide)
  heat_at=meal
 caption="Pouring the batter"
 if t>=1.58:caption="Spreading the dosa" if dosa else "Swirling the appachatti"
 if t>=3.32:caption="Flipping the dosa" if dosa else "Steaming the centre"
 if t>=load:caption="Rolling the roast" if dosa else "Lifting the appam"
 if t<1.68:_frame(pan+Vector3(0.,.063,-.155*(1.-lift)),Vector3(-.114,.339,.329))
 elif t<3.35:_frame(pan,Vector3(-.137,.423,.081))
 elif t<load+.47:_frame(pan+U*(.081+.061*sin(PI*flip) if dosa else .081),Vector3(-.092,.266,.424))
 else:_frame(pan.lerp(plate,pan_to_plate)+U*(.056+.159*sin(PI*pan_to_plate)),Vector3(-.104,.402,.332))
