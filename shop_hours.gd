extends RefCounted
# Hours are local game time and independent of weather or accelerated clocks.
const TIMES={"CHAYA":[300,1200],"STORES":[420,1200],"POST OFFICE":[540,1020],"SCHOOL":[480,1020]}
const Craft=preload("res://craft.gd")
const IRON=Color("363a36")
const BRASS=Color("daa954")
var sites=[]
var markets=[]
var trading=true

static func is_open(kind,minutes):
 if not TIMES.has(kind):return true
 var t=fposmod(minutes,1440.)
 return t>=TIMES[kind][0] and t<TIMES[kind][1]

static func opens(kind):
 if not TIMES.has(kind):return ""
 return "%d AM"%int(TIMES[kind][0]/60.)

func nearby(pos):
 for r in sites:
  var p=r.rot.transposed()*(pos-r.center)
  if absf(p.x)>4.45 or p.z< -3.05 or p.z>5.23:continue
  if p.z<1.85 or absf(p.x-r.door)<1.52 or (r.has("produce") and p.x<1.):return r.kind
 return ""

# Locally painted timber planks, two crossbars, strap hinges and padlock.
func _boards(c,x,z,bottom,top,width,color):
 var h=top-bottom
 var y=(bottom+top)*.5
 var n=ceili(width/.178)
 var w=width/n
 c.box(Vector3(x,y,z-.036),Vector3(width,h,.052),Color("3b3024"))
 for i in n:
  var shade=.91+.12*sin(5.17*i)
  c.box(Vector3(x-width*.5+w*(i+.5),y,z),Vector3(w-.006,h,.063),color*shade)
 for offset in [-.36,.36]:
  c.box(Vector3(x,y+h*offset,z+.049),Vector3(width,.089,.038),color*.81)
  for edge in [-1,1]:
   var k=Vector3(x+edge*(width*.5-.121),y+h*offset,z+.08)
   c.box(k,Vector3(.234,.052,.021),IRON)
   for j in [-1,1]:c.rod(k+Vector3(j*.082,0,.01),k+Vector3(j*.082,0,.021),.014,BRASS)
 c.box(Vector3(x,y,z+.051),Vector3(.078,h-.002,.045),color*.87)
 c.box(Vector3(x,y,z+.09),Vector3(.408,.061,.031),IRON)
 c.box(Vector3(x+.09,y-.051,z+.117),Vector3(.046,.092,.026),IRON)
 c.box(Vector3(x+.09,y-.109,z+.138),Vector3(.086,.075,.039),BRASS)

func setup(g):
 for r in g.rooms:
  if not TIMES.has(r.kind):continue
  var c=Craft.new()
  var trim={"CHAYA":Color("518174"),"STORES":Color("935b39"),"SCHOOL":Color("476f69"),"POST OFFICE":Color("804631")}[r.kind]
  r.door=2.81 if r.has("produce") else 0.
  _boards(c,r.door,1.543,.34,2.23,1.706,trim)
  var node=StaticBody3D.new()
  node.name=r.kind.capitalize()+" shutters"
  node.transform=Transform3D(r.rot,r.center)
  node.collision_layer=0
  node.collision_mask=0
  node.visible=false
  g.add_child(node)
  var block=CollisionShape3D.new()
  block.shape=BoxShape3D.new()
  block.shape.size=Vector3(1.82,1.90,.15)
  block.position=Vector3(r.door,1.285,1.54)
  node.add_child(block)
  if r.has("produce"):
   # The counter already has a static collider. Fit the planks into its top.
   _boards(c,-1.58,3.27,1.195,2.30,4.41,trim)
  var mesh=c.flush(node)
  mesh.material_override=g.plaster
  mesh.visibility_range_end=103.
  var plaque=Vector3(r.door,1.67,1.663)
  var board=Craft.new()
  board.box(plaque,Vector3(1.36,.269,.044),Color("272e26"))
  board.flush(node)
  var words=g.text3(node,plaque+Vector3.BACK*.028,"OPENS   "+opens(r.kind),.00335)
  words.visibility_range_end=22.
  r.shutter=node
  r.locked=false
  sites.append(r)
 # The surrounding settlements have exterior-only shops. A shared mesh
 # slides in front of the shelves within the existing solid building footprint.
 var c=Craft.new()
 _boards(c,0.,3.061,.578,2.761,7.42,Color("86604a"))
 var template=c.flush(g)
 var mesh=template.mesh
 g.remove_child(template)
 template.free()
 for f in g.frontages:
  if f.kind!="shop":continue
  var panel=MeshInstance3D.new()
  panel.mesh=mesh
  panel.material_override=g.plaster
  panel.transform=Transform3D(Basis(Vector3.UP,atan2(f.forward.x,f.forward.z)),f.center)
  panel.visibility_range_end=166.
  panel.visible=false
  g.add_child(panel)
  markets.append(panel)

func tick(g):
 var p=g.actor.position
 var market=is_open("STORES",g.mins)
 if trading!=market:
  trading=market
  for panel in markets:panel.visible=not market
 for r in sites:
  var closed=not is_open(r.kind,g.mins)
  # The boiler follows service hours, even when the last visitor delays
  # the shutters. This runs every tick and immediately after loading or sleep.
  if r.kind=="CHAYA" and g.cafe_layout.has("period"):
   g.cafe_layout.period.advance(g.game_time,not closed,fposmod(g.mins,1440.),not g.flags.get("tea_fan_off",false))
  if closed:
   # A visitor may still be seated inside or standing in the opening,
   # including after loading an old save. Leave the exit and light for them.
   var local=r.rot.transposed()*(p-r.center)
   if absf(local.x)<4.22 and local.z> -3.11 and local.z<(1.52 if r.locked else 2.135):closed=false
   if not r.locked and r.has("produce") and absf(local.x+1.58)<2.55 and absf(local.z-3.27)<.51:closed=false
  if closed==r.locked:continue
  r.locked=closed
  r.shutter.collision_layer=(1|32) if closed else 0
  r.shutter.visible=closed
  r.room_lamp.visible=not closed and not g.flags.get("dark_"+r.kind,false)
  r.porch_lamp.visible=not closed
  if r.has("produce"):r.produce.visible=not closed
