extends RefCounted
static func run(g):
 var shops=g.shops
 var saved=g.actor.position
 var clock=g.mins
 var closed=shops.sites.size()==4 and shops.markets.size()>0
 var clear=true
 var morning=true
 g.actor.position=Vector3(12.,0.,11.)
 g.mins=181.
 shops.tick(g)
 for r in shops.sites:
  closed=closed and r.locked and r.shutter.visible and not r.room_lamp.visible and not r.porch_lamp.visible and (r.shutter.collision_layer&1)!=0
  if r.has("produce"):closed=closed and not r.produce.visible
  var start=shops.TIMES[r.kind][0]
  var end=shops.TIMES[r.kind][1]
  morning=morning and not shops.is_open(r.kind,start-.1) and shops.is_open(r.kind,start) and shops.is_open(r.kind,end-.1) and not shops.is_open(r.kind,end)
 for panel in shops.markets:closed=closed and panel.visible
 g.check(closed,"3 AM shutters cover shops, room and veranda lamps go out, doors block entry")
 for r in shops.sites:
  for z in [-.4,1.5,1.97]:
   g.actor.position=r.center+r.rot*Vector3(r.door,.38,z)
   shops.tick(g)
   clear=clear and not r.locked and r.shutter.collision_layer==0 and shops.nearby(g.actor.position)==r.kind
  g.actor.position=r.center+r.rot*Vector3(r.door,.38,2.63)
  shops.tick(g)
  clear=clear and r.locked
  g.actor.position=r.center+r.rot*Vector3(r.door,.38,1.99)
  shops.tick(g)
  clear=clear and r.locked and (r.shutter.collision_layer&1)!=0
 g.check(clear,"closing waits for the last visitor to step clear of the doorway")
 g.mins=600.
 shops.tick(g)
 for r in shops.sites:
  morning=morning and not r.locked and not r.shutter.visible and r.room_lamp.visible and r.porch_lamp.visible and r.shutter.collision_layer==0
  if r.has("produce"):morning=morning and r.produce.visible
 for panel in shops.markets:morning=morning and not panel.visible
 g.check(morning,"opening times vary by building, with daylight access and goods restored")
 _boiler(g)
 g.actor.position=saved
 g.mins=clock
 shops.tick(g)

# Test the boiler independently from the shutters. A last guest can keep the
# counter visible after the cook has gone home, including on a saved night.
static func _boiler(g):
 var shop=g.cafe_layout.period
 var counter=g.shops.sites.filter(func(r):return r.kind=="CHAYA").front()
 var attached=not shop.steam.is_empty()
 for w in shop.steam:attached=attached and counter.produce.is_ancestor_of(w)
 for node in g.get_children():
  if node is CPUParticles3D:
   var p=counter.rot.transposed()*(node.position-counter.center)
   if absf(p.x)<4.22 and absf(p.z-3.2)<.6 and p.y>1.:attached=false
 g.check(attached,"Tea steam belongs to the samovar, with no stray emitter in front of the shutters")
 var ok=true
 var game_time=g.game_time
 for t in [299.99,300.,900.,1199.99,1200.,181.,395.,1440.+181.,1440.+300.]:
  g.mins=t
  g.shops.tick(g)
  var opening=fposmod(t,1440.)>=300. and fposmod(t,1440.)<1200.
  for w in shop.steam:ok=ok and w.visible==opening and w.is_visible_in_tree()==opening
  ok=ok and shop.fry.visible==(opening and fposmod(t,1440.)>=900.)
 g.check(ok,"Tea steam and evening snacks follow opening, closing, midnight and morning jumps")
 var wisp=shop.steam.front()
 var before=wisp.position
 g.game_time+=1./60.
 g.shops.tick(g)
 g.check(wisp.position.distance_to(before)>.0001,"Open samovar wisps keep moving on consecutive simulation ticks")
 g.game_time=game_time
 g.actor.position=counter.center+counter.rot*Vector3(counter.door,.38,1.5)
 g.mins=1200.
 g.shops.tick(g)
 g.check(not counter.locked and not shop.fry.visible and shop.steam.all(func(w):return not w.visible),"Closing stops steam even when the exit stays open for a visitor")
