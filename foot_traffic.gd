extends RefCounted
# Nearby people owned by systems outside the original cast. Query the
# visible lists rather than walking every household or the scene tree.
const RANGE_SQ=55.*55.
const PUPILS=preload("res://school_cast.gd").PUPILS
const CAROL=preload("res://christmas_carol.gd").FORM
var seen={}
var eye=Vector3.ZERO

func _add(rows,m,mobile:bool,child:bool=false,standing:bool=false):
 if not m or m.get("ride_active",false) or m.get("avatar",false):return
 var root=m.get("root")
 if not is_instance_valid(root) or seen.has(root) or root.is_queued_for_deletion():return
 if not root.is_visible_in_tree() or root.global_position.distance_squared_to(eye)>RANGE_SQ:return
 seen[root]=true
 var row={"root":root,"model":m,"mobile":mobile,"child":child}
 # Finish a sidestep if somebody was already standing at the target.
 # Keep seats, tools and hand contacts at their exact scripted marks.
 if standing and not mobile:row.standing=true
 rows.append(row)
 return row

func _resident(rows,a):
 if not a.get("m") or a.get("on_bus",false):return
 var task=a.get("task","")
 var moving=a.get("walking",false)
 # An indoor task changes when the walk starts, before the person
 # reaches the bed. Omit only the actual sleep and wake animations.
 if task=="Sleeping" and not moving:return
 # Bus steps, ladders and the lorry bed own the whole pose, including
 # position. Pushing a worker there would detach them from the vehicle.
 # In the village these are integer trip IDs. on_bus covers all three
 # transit states. Standalone passengers may carry the trip directly.
 var trip=a.get("commuting",a.get("errand"))
 if trip is Dictionary and trip.get("state") in ["enter","ride","exit"]:return
 var standing=task in ["Getting ready","Waiting for the bus","Waiting at school","Back from school"]
 if task=="Working" and a.has("sand_role"):
  var job=a.get("sand_action","")
  if job in ["climb","unload","dredge","wet_lift","wet_return"]:return
  moving=job in ["walk","return","carry"]
 elif task=="Working" and a.has("post_station"):
  if a.has("post_run"):moving=a.post_run.walking
  standing=true
 elif a.has("event_guest"):
  standing=task not in ["Sharing sadya","Waiting for sadya"]
 var row=_add(rows,a.m,moving,a.get("child",false),standing)
 # A short trip between work marks has no room for a wide passing arc.
 if row and (a.has("post_station") or task=="Working"):row.on_task=true

func collect(g)->Array:
 var rows=[]
 if not g.get("actor"):return rows
 eye=g.actor.position
 seen.clear()
 # The old cast includes the auto queue, patrol, porters, district
 # walkers and ordinary bus passengers. Their original steering stays.
 var cast=g.get("cast")
 if cast:
  for m in cast:
   if m:seen[m.root]=true
 var incidents=g.get("incidents")
 if incidents and incidents.station.officer and incidents.station.phase not in ["driving","returning"]:
  _add(rows,incidents.station.constable,false)
 var homes=g.get("households")
 if homes and homes.get("visible"):
  for a in homes.visible:_resident(rows,a)
 # Guests may arrive one update before the household list is refreshed.
 # The musicians and wedding couple have their own physical stage bodies.
 var events=g.get("events")
 if events and events.get("guests") and events.guests.get("present"):
  for a in events.guests.present:_resident(rows,a)
 var post=g.get("post")
 if post and post.get("rounds"):
  _add(rows,post.rounds.get("m"),post.rounds.get("walking")==true,false,true)
 var school=g.get("school")
 if school and school.get("nearby") and school.get("people") and school.people.get("people"):
  var pupils=school.people.people
  for i in pupils.size():
   var m=pupils[i]
   if not m:continue
   # Leave active players on the pitch under their ball controller.
   var roaming=m.get("team",-1)<0
   var pose=m.get("school_pose")
   _add(rows,m,roaming and pose in ["walk","run","carry"],i<PUPILS,roaming and pose in ["idle","cheer","address","notice","dismiss"])
 var ferry=g.get("shuttle")
 if ferry and ferry.get("riders") and ferry.phase!="closed":
  for i in ferry.riders.size():
   if i==ferry.active and ferry.phase in ["board","cross","land"]:continue
   _add(rows,ferry.riders[i].m,i==ferry.active and ferry.phase in ["approach","walk"],false,true)
 var river=g.get("river_visits")
 if river and river.get("visitors"):
  for r in river.visitors:
   if r.phase in ["wade","return"] and r.distance<=0.:_add(rows,r.m,true)
 var cafe=g.get("cafe")
 if cafe and cafe.get("stall"):_add(rows,cafe.stall.get("keeper"),false)
 var bazaar=g.get("bazaar")
 if bazaar and bazaar.get("sites"):
  for id in bazaar.sites:_add(rows,bazaar.sites[id].get("keeper"),false)
 var feast=g.get("feast")
 if feast and feast.get("prayers"):
  var prayers=feast.prayers
  # Both staff and visitors clear their stride explicitly when they
  # reach a service mark, even when the frame is shorter than 1/60 s.
  for group in [prayers.get("people"),prayers.get("leaders")]:
   if group:
    for m in group:
     if m:_add(rows,m,m.get("stride",0.)>0. and not m.get("praying",false))
 if feast and feast.get("band") and feast.band.get("members"):
  # Here only the parent marches. Rejoin each singer's original place
  # in formation instead of accumulating the previous frame's sidestep.
  for i in feast.band.members.size():
   var m=feast.band.members[i]
   var row=_add(rows,m,feast.band.get("walking")==true,m.get("profile",{}).get("child",false),true)
   if row and i<CAROL.size() and row.root.get_parent() is Node3D:
    row.target=row.root.get_parent().to_global(Vector3(CAROL[i][1],0.,CAROL[i][2]))
 seen.clear()
 return rows
