extends RefCounted
const Names=preload("res://places.gd")
static func run(g):
 var map=g.hud.atlas
 var position=g.pos
 Names.build(g)
 var right=true
 for n in Names.centres:
  var p=Names.centres[n]
  g.pos=Vector3(p.x,0.,p.y)
  if map.district()!=n.to_upper():right=false
 g.pos=position
 for district in g.districts:
  if Names.centres.get(district[0])!=district[1]:right=false
 g.check(right and Names.centres.size()==25,"All 25 junction names resolve to the same place on the HUD and road map")
 var labels={}
 for obj in g.get_node("Outlying villages").get_children():
  if obj.has_meta("village"):labels[obj.get_meta("village")]=true
 print("Road signs by settlement ",labels.keys())
 g.check(labels.size()==24,"Roadside names mark the village approaches")
 # Normal play initialises duties from roster(). Tests skip the opening shift.
 if not g.traffic_brain.jobs.initialized:g.traffic_brain.jobs.setup(g)
 var drivers=true
 for c in g.traffic:
  var d=g.journal.describe(g,{"kind":"driver","subject":c,"node":c.body})
  if not d.has_all(["point","remaining","place","current","next"]) or not Names.centres.has(d.place) or not c.has("duty") or d.point.distance_to(c.duty.bay.pos)>.01 or d.remaining<0.:
   print("Missing itinerary ",c.driver," ",d)
   drivers=false
 g.check(drivers,"Every driver has a named workplace, an arrival task and a mapped destination")
 var on_foot=true
 for w in g.walker+g.district_life.records:
  var detail=g.journal.describe(g,{"kind":"walker","subject":w})
  if not detail.has_all(["place","point"]) or detail.next.is_empty() or detail.current.is_empty():on_foot=false
 g.check(on_foot,"Village and regional pedestrians have mapped activities and next steps")
 var idx=g.stop_idx
 var stops=g.traffic_brain.service12
 var match_calls=true
 for i in stops.order:
  g.stop_idx=i
  var details=g.journal.describe(g,{"kind":"bus","subject":null,"node":g.bus})
  if details.point!=g.route[stops.next_stop(g)] or details.place!=stops.label(g):match_calls=false
 g.stop_idx=idx
 g.check(match_calls and stops.order.size()>=16 and stops.path.get_baked_length()>5000.,"Coach journal matches each live platform on a route over five kilometres")
 var key=InputEventKey.new()
 key.keycode=KEY_B
 key.pressed=true
 map.handle(g.hud,key)
 var open=map.transit and map.zoom==1.
 map.handle(g.hud,key)
 g.check(open and not map.transit,"B toggles the bus service on the map without ringing the bell")
