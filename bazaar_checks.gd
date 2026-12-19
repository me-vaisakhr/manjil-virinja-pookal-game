extends RefCounted
# Exercise the actual standing capsule, timetable, saved positions and bus
# loop. Query fixed scenery only so passing vehicles cannot flake the test.
const Y=Vector3.UP
const Z=Vector3.BACK
const Circuit=preload("res://village_circuits.gd")
const Contact=preload("res://wheel_contact.gd")

static func _clear(g,p,size):
 var query=PhysicsShapeQueryParameters3D.new()
 var box=BoxShape3D.new()
 box.size=size
 query.shape=box
 query.collision_mask=1
 query.transform=Transform3D(Basis.IDENTITY,p)
 return g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

static func _walk(g,a,b):
 var query=PhysicsShapeQueryParameters3D.new()
 var body=CapsuleShape3D.new()
 body.height=1.73
 body.radius=.32
 query.shape=body
 query.collision_mask=1
 var n=ceili(a.distance_to(b)/.185)
 var last=g.surface_height(a.x,a.z)
 for i in n+1:
  var p=a.lerp(b,float(i)/n)
  var h=g.surface_height(p.x,p.z)
  if absf(last-h)>.13 or g.river_depth(p.x,p.z)>.01:return false
  p.y=h+.929
  last=h
  query.transform=Transform3D(Basis.IDENTITY,p)
  if not g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
   print("Blocked west market approach ",p)
   return false
 return true

static func _traffic(g):
 var row=g.bazaar.sites
 # Both directions on the terminal circuit share the same outer sweep.
 var path=Circuit.circuit(g,0)
 for i in path.point_count:
  var q=path.get_point_position(i)
  if q.x> -35.:continue
  for s in row.values():
   var gap=(q-s.base).abs()-s.wall.shape.size*.5
   if maxf(gap.x,gap.z)<3.:return false
  if absf(q.x-g.bazaar.BAY.x)<3.91 and absf(q.z-g.bazaar.BAY.z)<5.7:return false
 var grid=Contact.new()
 grid.g=g
 grid._map()
 grid.g=null
 for s in row.values():
  var k=Vector2i(floori(s.base.x/8.),floori(s.base.z/8.))
  var indexed=false
  for b in grid.districts.get(k,[]):
   if b[3]==s.wall:indexed=true
  if not indexed:return false
 return true

static func run(g):
 var market=g.bazaar
 var old=g.actor.position
 var mins=g.mins
 var daytime=true
 var nighttime=true
 var contact=true
 var signs=market.signs.size()>=2
 var safe=true
 var times=true
 var reached={}
 # Approach from the east edge of the turning ground. Follow the pedestrian
 # apron to the far end then walk up to each counter separately.
 var corner=Vector3(-39.,0.,6.3)
 var access=_walk(g,Vector3(-39.,0.,-6.9),corner) and _walk(g,corner,Vector3(-77.,0.,6.3))
 g.actor.position=Vector3(-58.,0.,7.)
 g.mins=630.
 market.tick(g)
 for id in ["grocery","produce","market","textile","sandals","watches","barber","repair"]:
  if not market.sites.has(id):continue
  var s=market.sites[id]
  var p=s.point
  var begin=market.ROW[id][3]*60.
  var end=market.ROW[id][4]*60.
  times=times and not market.is_open(id,begin-.01) and market.is_open(id,begin) and market.is_open(id,end-.01) and not market.is_open(id,end)
  daytime=daytime and s.open and not s.shutter.visible and s.goods.visible and s.lamp.visible and s.keeper.root.is_visible_in_tree()
  daytime=daytime and s.keeper not in g.cast and s.display.mesh.surface_get_array_len(0)>4000
  signs=signs and s.signboard.text==market.ROW[id][1] and s.signboard.font.has_char(0x0d15)
  signs=signs and not market.title(id).is_empty() and market.hours(id)!=""
  if market.nearby(p)==id and market.nearby(s.base)=="" and market.nearby(p-Z*2.)=="":reached[id]=true
  access=access and _walk(g,p-Z*.7,p+Z*.602)
  var ray=PhysicsRayQueryParameters3D.create(p+Y*.68,p+Y*.68+Z*1.42,1)
  var hit=g.get_world_3d().direct_space_state.intersect_ray(ray)
  contact=contact and not hit.is_empty() and hit.collider==g.walls and absf(hit.position.z-8.)<.025
  safe=safe and market.relocate(s.base)==p and market.relocate(p)==p
  for other in market.sites.values():
   if other!=s and absf(other.base.x-s.base.x)<4.38:safe=false
 g.check(reached.size()==8 and signs,"Eight signed West Bazaar counters have distinct customer positions and road directions")
 g.check(daytime and market.clock_hands.size()==6,"Stock, shopkeepers, counter lamps and clock hands appear during business hours")
 g.check(access and contact and safe,"Player can walk the market frontage to every solid counter, including after loading an older save")
 g.check(_traffic(g) and _clear(g,market.BAY+Y*1.41,Vector3(3.7,2.62,7.4)),"Repair bay and shops clear the bus loop and use the vehicle collision grid")
 g.mins=1400.
 market.tick(g)
 for id in market.sites:
  var s=market.sites[id]
  nighttime=nighttime and not s.open and s.shutter.is_visible_in_tree() and not s.goods.visible and not s.lamp.visible and not s.keeper.root.visible
  nighttime=nighttime and market.nearby(s.point)==id
 g.check(times and nighttime,"Individual opening hours bring down the shutters and leave closed counters discoverable")
 g.actor.position=old
 g.mins=mins
 market.tick(g)
