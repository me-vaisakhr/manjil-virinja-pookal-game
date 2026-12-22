extends RefCounted

# Each plate is fixed to the interior face of the wall. Its local -Z
# points into the room, so the player cannot operate it through plaster.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const IN=Vector3.FORWARD
const ACTION="Switchboard"
const FAN="tea_fan_off"
var boards=[]
var homes=preload("res://home_power.gd").new()

func setup(g,home_light):
 var home=Vector3(-11.,g.building_y(-11.,23.),23.)
 _install(g,"HOME",home,Basis(U,PI*.5),Vector3(1.04,1.64,1.361),home_light)
 for room in g.rooms:
  var u=1.574 if room.has("produce") else 1.17
  var h=1.769 if room.kind=="CHAYA" else 1.64
  _install(g,room.kind,room.center,room.rot,Vector3(u,h,1.361),room.room_lamp)
 sync(g)

func _install(g,kind,center,rot,at,light):
 var pair=kind=="CHAYA"
 var c=Craft.new()
 var oak=Color("683c26")
 var black=Color("272425")
 var brass=Color("b48542")
 var ivory=Color("f1dbad")
 var width=.24 if pair else .152
 c.box(Vector3.ZERO,Vector3(width,.19,.055),oak)
 c.box(IN*.028,Vector3(width-.012,.178,.007),Color("8b5234"))
 var top=U*(2.89-at.y)
 c.rod(U*.093,top,.009,black)
 for j in [-1.,1.]:
  var p=U*.068*j+IN*.032
  c.rod(p,p+IN*.004,.006,brass)
 var mounts=[-.052,.052] if pair else [0.]
 for x in mounts:
  var p=X*x
  c.rod(p+IN*.03,p+IN*.071,.048,black,.043,18)
  c.rod(p+IN*.071,p+IN*.077,.033,brass,.032,18)
  c.rod(p+IN*.077,p+IN*.08,.029,black,.029,18)
 var node=c.flush(g,center+rot*at)
 node.basis=rot
 node.visibility_range_end=16.
 node.name=kind.capitalize()+"Switchboard"
 var toggles=[]
 for x in mounts:
  c.rod(Vector3.ZERO,IN*.04,.008,brass)
  c.rod(IN*.028,IN*.056,.012,ivory,.015,10)
  c.egg(IN*.056,Vector3(.015,.015,.009),ivory,10,5)
  var lever=c.flush(node,X*x+IN*.08)
  lever.visibility_range_end=12.
  toggles.append(lever)
 # The chayakada already has two glowing bulbs parented to its room lamp.
 # The other shades need a filament as well as the existing soft point light.
 if not pair:
  var bulbs=Craft.new()
  bulbs.material.emission_enabled=true
  bulbs.material.emission=Color("ffd791")
  bulbs.material.emission_energy_multiplier=1.2
  for side in [-1.,1.]:
   var socket=Vector3(side*2.72,2.331,-.81)
   if kind=="HOME":socket=Vector3(.02+.95*side,2.247,.7)
   bulbs.egg(center+rot*socket-light.position,Vector3(.052,.068,.052),ivory,12,6)
  var glow=bulbs.flush(light)
  glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  glow.visibility_range_end=28.
 boards.append({"kind":kind,"node":node,"light":light,"levers":toggles,"key":"dark_"+kind})

func sync(g):
 g.feast.yard.sync_power(g)
 for b in boards:
  var off=g.flags.get(b.key,false)
  b.light.visible=not off and (not g.flags.get("mains_home",false) if b.kind=="HOME" else g.shops.is_open(b.kind,g.mins))
  b.levers[0].rotation.x=.67 if off else -.67
  if b.levers.size()==2:
   b.levers[1].rotation.x=.67 if g.flags.get(FAN,false) else -.67

func nearby(g):
 if g.mode!="foot" or g.cafe.locked() or g.chaya.active or g.groves.busy() or not g.board.is_empty():return null
 var p=g.actor.position
 for b in boards:
  if p.distance_squared_to(b.node.position)>3.35:continue
  var q=b.node.to_local(p)
  if q.z>-.17 or Vector2(q.x,q.z).length_squared()>.81:continue
  if b.kind=="HOME":
   if g.inside(p):return b
  elif g.room_for(p)==b.kind and g.shops.is_open(b.kind,g.mins):return b
 return null

func prompt(g):
 if homes.prompt(g):return true
 var b=nearby(g)
 if not b:return false
 g.active=ACTION
 if b.kind=="HOME" and g.flags.get("mains_home",false):
  g.prompt="Lights   ·   Main switch off"
  return true
 g.prompt="Turn lights off" if b.light.visible else "Turn lights on"
 if b.levers.size()==2:g.prompt+="    ·    X   Fan "+("on" if g.flags.get(FAN,false) else "off")
 return true

func use(g,fan=false):
 if homes.use(g,fan):return
 var b=nearby(g)
 if not b or (fan and b.levers.size()!=2):return
 if b.kind=="HOME" and g.flags.get("mains_home",false):
  g.message("Turn on the main switch beneath the porch meter.")
  return
 var key=FAN if fan else b.key
 g.flags[key]=not g.flags.get(key,false)
 sync(g)
 g.sound(1450.,.036,.23,.25)
 g.message(("Ceiling fan" if fan else "Room lights")+(" off" if g.flags[key] else " on"),1.15)
 prompt(g)
 g.save_game()
