extends RefCounted
# A single timeline in the counter's local frame. Each prop has one trajectory
# shared by both hands, with a short hold before the giver lets go.
const Props=preload("res://exchange_goods.gd")
const Fingers=preload("res://hand_form.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var active=false
var wearer
var keeper
var previous
var site
var stage
var money
var goods
var item
var saved={}
var key=""
var shop=""
var cost=0
var length=0.
var light
var lens_side=1.

func duration():
 return length

func start(g,id,k,paid,before):
 shop=id
 key=k
 cost=paid
 lens_side=-1. if id in ["market","grocery"] else 1.
 if id=="meena":
  for room in g.rooms:
   if room.kind=="STORES":
    site={"shell":g,"keeper":g.cast[5],"prop":room.produce,
     "frame":Transform3D(room.rot,room.center+room.rot*Vector3(-1.57,.194,2.054))}
    break
  if not site:
   length=0.
   return
 else:site=g.bazaar.counter(g,id)
 keeper=site.keeper
 previous=before
 wearer=before
 saved={"cam":g.cam.global_transform,"fov":g.cam.fov,"near":g.cam.near,
  "hero":before.root.global_transform,"visible":g.hero.root.visible,"carry":g.carry.visible,
  "keeper":keeper.root.transform,"staff":keeper.root.visible,"prop":site.prop.visible,
  "sample":site.has("sample") and site.sample.visible}
 stage=Node3D.new()
 stage.name="Exchange"
 site.shell.add_child(stage)
 if site.has("frame"):stage.transform=site.frame
 money=Props.cash(absi(cost)) if cost else null
 if money:stage.add_child(money)
 goods=Props.goods(g,k)
 length=4.25
 if id=="watches":length=6.55
 if id in ["sandals","textile","barber"]:length=5.7
 if cost==0:length-=2.05
 active=true
 if not goods:
  length=0.
  stop(g)
  return
 stage.add_child(goods)
 item=goods.get_node("Item")
 # A warm counter light stays close to the merchandise even at dusk.
 light=OmniLight3D.new()
 stage.add_child(light)
 light.omni_range=2.35
 light.light_color=Color("fff0d6")
 light.light_energy=.86
 light.position=Vector3(.16,1.99,1.48)
 site.prop.hide()
 if site.has("sample"):site.sample.hide()
 g.carry.hide()
 keeper.root.show()
 g.cam.near=.012

func stop(g):
 if not active:return
 active=false
 stage.hide()
 stage.queue_free()
 if not is_same(previous,g.hero):
  previous.root.hide()
  previous.root.queue_free()
 keeper.root.transform=saved.keeper
 keeper.root.visible=saved.staff
 site.prop.visible=saved.prop
 if site.has("sample"):site.sample.visible=saved.sample
 g.hero.root.global_transform=saved.hero
 g.hero.root.visible=saved.visible
 if g.hero.fore[1].has_node("WristDial"):g.hero.fore[1].get_node("WristDial").show()
 g.carry.visible=saved.carry
 for m in [g.hero,keeper]:
  g.pose(m,0.,0.)
  g.finish_clothes(m)
  m.root.reset_physics_interpolation()
 g.cam.global_transform=saved.cam
 g.cam.fov=saved.fov
 g.cam.near=saved.near
 g.cam.reset_physics_interpolation()
 wearer=null
 keeper=null
 previous=null
 site=null
 saved.clear()

func caption(g,elapsed):
 var t=elapsed+(2.05 if cost==0 else 0.)
 var label="Garage keys" if shop=="repair" else ("Banana fritter" if key=="snack" else g.stalls.GOODS[key][0])
 if cost<0:return "Selling  ·  "+label if t<2.05 else "Receiving ₹%d"%-cost
 if t<2.05:return "Paying ₹%d"%cost
 if shop=="barber":return label
 if t<4.1:return label if cost==0 else "Receiving  ·  "+label
 if shop=="watches" and key.begins_with("watch") and t<5.48:return "Fastening the watch"
 return label

func _place(g,m,dt,at,yaw,lean):
 var s=m.root.global_basis.get_scale().x
 m.root.global_transform=stage.global_transform*Transform3D(Basis(Y,yaw).scaled(Vector3.ONE*s),at)
 g.pose(m,dt,0.)
 m.body.rotation=Vector3(-lean,0.,0.)
 m.body.position=Y*.79-m.body.basis*(Y*.79)
 m.head.rotation=Vector3(-.26,.02,0.)

# Solve to the wrist, then orient the palm independently. Bend the elbow out
# and down on both sides of the counter. Keep the original limb lengths.
func _palm(g,m,i,contact,dir,normal,weight,curl=.13):
 if weight<=0.:return
 var side=i*2.-1.
 var s=m.root.global_basis.get_scale().x
 var d=stage.global_basis*dir.normalized()
 var n=stage.global_basis*normal.normalized()
 var hand=Basis(-n*side,-d,n.cross(d)*side).orthonormalized()
 var wrist=stage.to_global(contact)-(.074*d+.024*n)*s
 var base=m.arms[i].global_position
 var pole=m.root.global_basis*Vector3(side*.91,-1.,.35)
 var elbow=g.limb_joint(base,wrist,pole,.284*s,.23*s)
 var y=(elbow-wrist).normalized()
 var z=hand.x.cross(y).normalized()
 var twist=Basis(y.cross(z),y,z)
 g.aim_down(m.arms[i],elbow-base,s,weight)
 m.fore[i].global_basis=m.fore[i].global_basis.orthonormalized().slerp(twist,weight).scaled(Vector3.ONE*s)
 m.hands[i].global_basis=m.hands[i].global_basis.orthonormalized().slerp(hand,weight).scaled(Vector3.ONE*s)
 Fingers.flex(m.hands[i],.52 if curl<.1 else .1,weight*curl)

func _view(g,at,target,angle):
 g.cam.global_position=stage.to_global(at)
 g.cam.look_at(stage.to_global(target),Y)
 g.cam.fov=angle

func _pass(g,obj,time,cash):
 var forward=(cost>0)==cash
 var giver=wearer if forward else keeper
 var taker=keeper if forward else wearer
 var sign0=1. if forward else -1.
 var side=1. if cash else -1.
 var z=Z*sign0
 var meet=Vector3(.13*side,1.258 if cash else 1.218,1.106)
 if shop=="market":meet.x-=.072
 if shop=="produce":meet.y+=.125
 if shop=="meena":meet.y-=.105
 var begin=meet+z*.355+X*side*.071-Y*.049
 var end=meet-z*.355+X*side*.071-Y*.038
 var offer=smoothstep(.32,1.18,time)
 var collect=smoothstep(1.46,2.16,time)
 var take=smoothstep(.53,1.19,time)
 var release=smoothstep(1.47,2.12,time)
 var p=begin.lerp(meet,offer).lerp(end,collect)
 p.y+=.035*sin(PI*(offer+collect))
 if shop=="watches" and not cash:
  p=p.lerp(Vector3(.158 if key=="band" else -.158,.956,1.348),smoothstep(1.68,2.06,time))
 obj.position=p
 obj.visible=time>=0. and (not cash or time<2.28)
 var depth=.046 if cash else (.084 if shop in ["watches","textile","sandals","repair"] else .054)
 var giver_i=1 if side*sign0>0. else 0
 var give_at=begin.lerp(meet,offer).lerp(begin,release)+z*depth
 var take_at=end.lerp(meet,take).lerp(end,collect)-z*depth
 if time<=1.46:give_at=p+z*depth
 if time>=1.18:take_at=p-z*depth
 _palm(g,giver,giver_i,give_at,-z,Y,1.-release,.0 if cash else .048)
 _palm(g,taker,1-giver_i,take_at,z,Y,take,.0 if cash else .048)
 return p

# Keep a consistent dial frame as the watch travels from the open box to
# the same wrist used by the in-game time check. The other hand does the work.
func _fit(g,t):
 var i=0 if key=="band" else 1
 var side=2.*i-1.
 var m=wearer
 var base=m.root.global_basis.orthonormalized()
 var s=m.root.global_basis.get_scale().x
 var shoulder=m.arms[i].global_position
 var wrist=m.root.to_global(Vector3(-.014*side,1.233,-.356))
 var elbow=g.limb_joint(shoulder,wrist,base*Vector3(.73*side,-1.,-.3),.284*s,.23*s)
 var axis=(elbow-wrist).normalized()
 var up=(Y+base.z*(.09+.35*smoothstep(5.29,6.19,t))).normalized()
 var z=(up*side).cross(axis).normalized()
 var fore=Basis(axis.cross(z),axis,z)
 var w=smoothstep(3.85,4.70,t)
 g.aim_down(m.arms[i],elbow-shoulder,s,w)
 m.fore[i].global_basis=m.fore[i].global_basis.orthonormalized().slerp(fore,w).scaled(Vector3.ONE*s)
 m.hands[i].basis=Basis(X,.11*w)
 m.head.rotation.x=-.48
 var point=m.fore[i].to_global(Vector3(.043*side,-.197,0.))
 var dial=stage.to_local(point)
 var top=stage.global_basis.inverse()*fore.x*side
 var toward=stage.global_basis.inverse()*fore.z
 var rotation=Basis(top.cross(toward),top,toward)
 var lift=smoothstep(4.39,5.16,t)
 var loose=goods.position+Y*.033
 var move=loose.lerp(dial,lift)+Y*.112*sin(PI*lift)
 var press=smoothstep(4.04,4.36,t)-smoothstep(5.29,5.85,t)
 if key=="band":
  goods.position.x=.158
  move.x=lerpf(.158,dial.x,lift)
 item.visible=t<5.16
 item.transform=Transform3D(Basis.IDENTITY.slerp(rotation,lift),move-goods.position)
 var hand_at=move-X*.052*side+Y*.015
 _palm(g,m,1-i,hand_at,-Z,-Y,press,.43)
 var focus=move.lerp(dial,smoothstep(4.92,5.25,t))
 if t>=5.16 and key.begins_with("watch"):
  # Preserve the selected case, crown, markings and clock hands on the
  # close shot. Underneath it the avatar has the normal wrapped strap.
  item.show()
  var watch=item.get_child(0)
  watch.get_node("Leather").hide()
  watch.get_node("Buckle").hide()
  var anchor=m.fore[i].get_node("WristDial")
  anchor.hide()
  item.position=stage.to_local(anchor.global_position)-goods.position+top*.004
 if t<5.57:
  _view(g,focus+Vector3(.147*side,.338,-.141),focus,31.)
 else:
  var normal=fore.x*side
  g.cam.global_position=point+(normal*(.204-.035*smoothstep(5.57,6.55,t))+axis*.012)*s
  g.cam.look_at(point,-fore.z)
  g.cam.fov=30.

func _reveal(g,t,dt):
 var p=smoothstep(4.09,5.69,t)
 _place(g,wearer,dt,Vector3(0,0,2.09+.26*p),PI-.68+.46*p,.02)
 wearer.head.rotation.x=-.15
 if shop=="sandals":
  _view(g,Vector3(.47,.31,2.74+.21*p),Vector3(0,.127,2.13+.26*p),36.)
 elif shop=="textile":
  _view(g,Vector3(.65,1.04,3.98+.18*p),Vector3(0,.845,2.09+.26*p),56.)
 else:
  _view(g,Vector3(.36,1.65,2.82+.12*p),stage.to_local(wearer.head.global_position)+Y*.117,35.)

func _barber(g,t,dt):
 _place(g,wearer,dt,Vector3(0,0,2.07),PI-.22,.02)
 _place(g,keeper,dt,Vector3(.57,0,1.90),1.95,.095)
 var face=stage.to_local(wearer.head.global_position)
 var p=smoothstep(2.05,3.91,t)
 var touch=face+Vector3(.156-.055*p,.146+.067*p+.014*sin(t*17.),.022+.045*sin(p*PI))
 if key=="shave":touch=face+Vector3(.11,.079-.042*p,.125)
 goods.hide()
 if item.get_parent()!=stage:item.reparent(stage,false)
 item.position=touch
 item.rotation=Vector3(1.32,PI,.28*sin(t*16.))
 g.grasp(keeper,1,stage.to_global(touch+X*.063),1.)
 _view(g,face+Vector3(.52,.33,.72),face+Vector3(.142,.132,0.),36.)

func pose(g,elapsed,dt):
 var t=elapsed+(2.05 if cost==0 else 0.)
 var reveal=shop in ["sandals","textile","barber"] and t>=4.1
 var fitted=shop=="watches" and t>=5.16
 wearer=g.hero if fitted or reveal else previous
 previous.root.visible=is_same(wearer,previous)
 g.hero.root.visible=is_same(wearer,g.hero)
 var lean=.13+.127*sin(PI*clampf(t/4.15,0.,1.))
 _place(g,wearer,dt,Vector3(0,-.194 if shop=="meena" else 0.,1.792),0.,lean)
 _place(g,keeper,dt,Vector3(0,.146,.432),PI,lean+.08)
 var first=money if cost>=0 else goods
 var second=goods if cost>=0 else money
 if first:first.hide()
 second.hide()
 if reveal:
  item.hide()
  _reveal(g,t,dt)
 elif t>=2.05 and shop=="barber":
  _barber(g,t,dt)
 elif t>=4.10 and shop=="watches":
  goods.show()
  goods.position=Vector3(-.158,.956,1.348)
  # The previous accessory comes off before the new band is closed.
  if not fitted:
   for arm in previous.fore:
    for accessory in ["WristDial","WristAccessory"]:
     if arm.has_node(accessory):arm.get_node(accessory).hide()
  _fit(g,t)
 else:
  if first and t<2.26:
   var p=_pass(g,first,t,cost>=0)
   if t<.84:
    _view(g,Vector3(lens_side*(1.66-.24*t),1.707,1.37),Vector3(0,1.367,1.10),39.)
   elif t<2.05:
    _view(g,p+Vector3(lens_side*.24,.41,.172),p,33.)
  if t>=2.05:
   var p=_pass(g,second,t-2.05,cost<0)
   var angle=38. if shop=="watches" else 43.
   var offset=Vector3(lens_side*.348,.367,.138-.231*smoothstep(3.05,4.,t))
   _view(g,p+offset,p+Y*.029,angle)
  elif t>=1.75 and shop!="barber":
   _pass(g,second,t-2.05,cost<0)
 for m in [wearer,keeper]:
  g.finish_clothes(m)
  m.root.reset_physics_interpolation()
 var shape=g.cam.get_viewport().get_visible_rect().size.aspect()
 if shape<1.28:g.cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(g.cam.fov)*.5)*1.28/maxf(.52,shape)))
 g.cam.reset_physics_interpolation()
