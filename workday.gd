extends RefCounted
const Walkers=preload("res://pedestrian_jobs.gd")
const NAMES=["","Rajan","Leela","Mani","Gopi","Meena","Postal clerk"]
const Places=preload("res://places.gd")
const WORK=["","Chayakada","Paddy","Jetty","Banyan","Market","Post office"]
var target={}
var candidate={}
var refresh=0.
var best=INF
var info={}

func consider(g,kind,subject,person,owner,eye,radius):
 if not owner.is_visible_in_tree():return
 var point=owner.global_position+Vector3.UP*eye
 var d=g.actor.position.distance_to(point)
 if d>radius or g.cam.is_position_behind(point):return
 var screen=g.cam.unproject_position(point)/g.get_viewport().get_visible_rect().size
 if screen.x<.025 or screen.x>.975 or screen.y<.04 or screen.y>.935:return
 var offset=Vector2(screen.x-.5,(screen.y-.46)*.58)
 var score=offset.length()*46.+d*.20
 if score>=best or absf(offset.x)>.32:return
 # Facing a house must never let the player pick a person on the
 # far side of a solid wall. Ignore the pedestrian and traffic layers.
 var end=point
 if kind=="keeper":
  # The whole bazaar shell has one solid collider. Test up to the open hatch
  # and reject sight lines through the rear and side walls.
  var front=g.bazaar.sites[subject].base.z-g.bazaar.FRONT-.02
  var eye_pos=g.cam.global_position
  if eye_pos.z>=front:return
  end=eye_pos.lerp(point,inverse_lerp(eye_pos.z,point.z,front))
  if absf(end.x-point.x)>1.91 or end.y-owner.global_position.y<.8 or end.y-owner.global_position.y>2.23:return
 var ray=PhysicsRayQueryParameters3D.create(g.cam.global_position,end,1)
 if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return
 best=score
 candidate={"kind":kind,"subject":subject,"who":person,"node":owner,"height":eye}

func search(g):
 best=INF
 candidate={}
 for i in range(1,7):consider(g,"staff",i,NAMES[i],g.cast[i].root,1.36,22.)
 for a in g.households.visible:
  if a.m:consider(g,"resident",a,a.who,a.m.root,1.26*a.m.root.scale.y-a.m.lap_mix*.53,18.)
 if g.school.nearby and not g.school.playing:
  for i in g.school.people.people.size():
   var model=g.school.people.people[i]
   var eyes=1.38*model.root.scale.y-model.lap_mix*.19
   consider(g,"school",i,g.school.Cast.NAMES[i],model.root,eyes,18.)
 for id in g.bazaar.sites:
  var s=g.bazaar.sites[id]
  if s.open and s.has("keeper"):consider(g,"keeper",id,g.bazaar.JOB[id][1],s.keeper.root,1.37,17.)
 for w in g.walker:consider(g,"walker",w,w.who,w.m.root,1.25*w.m.root.scale.y,22.)
 for r in g.passengers.riders+g.passengers.calls:
  if r.state!="ride":consider(g,"guest",r,r.who,r.m.root,1.24,22.)
 for c in g.traffic:
  if not c.get("borrowed",false):
   consider(g,"driver",c,c.driver+" · "+c.label,c.body,1.47 if c.kind=="lorry" else 1.07,56.)
 if g.mode=="ride" and g.ride:
  candidate={"kind":"driver","subject":g.ride,"who":g.ride.driver+" · "+g.ride.label,"node":g.ride.body,"height":1.45}
  return
 if g.mode=="bus":
  candidate={"kind":"bus","subject":null,"who":"Jose · "+g.traffic_brain.service12.board(g)+" bus","node":g.bus,"height":1.68}
  return
 if not g.loan.coach:consider(g,"bus",null,"Jose · "+g.traffic_brain.service12.board(g)+" bus",g.bus,1.68,56.)

func toggle(g):
 if not target.is_empty():
  target={}
  info={}
  return
 search(g)
 if candidate.is_empty():
  g.message("Look towards a person or vehicle, then press 5.",3.)
  return
 target=candidate
 info=describe(g,target)
 refresh=0.

func available(t):
 if not is_instance_valid(t.node) or not t.node.is_visible_in_tree():return false
 if t.kind=="walker" and t.subject.get("regional",false) and not t.subject.active:return false
 if t.kind=="driver" and t.subject.get("borrowed",false):return false
 return true

# Keep the point in world coordinates so the journal and map can share
# a destination even while the tracked person is waiting or unloading.
func describe(g,t):
 var a=t.subject
 var d={}
 var loc=""
 var point=null
 match t.kind:
  "walker":
   d=Walkers.describe(g,a)
   point=d.point
   loc=d.destination
  "driver":
   var job=g.traffic_brain.jobs.describe(a)
   d={"current":job.now,"next":job.next,"remaining":job.get("remaining",-1.)}
   point=job.destination
   loc=job.get("place","")
   if loc!="":
    d.current=d.current.trim_suffix(" · "+loc)
    d.next=d.next.trim_suffix(" at "+loc)
  "bus":
   var service=g.traffic_brain.service12
   var upcoming=service.next_stop(g)
   loc=service.name_of(upcoming)
   point=g.route[upcoming]
   d={"current":"Boarding at "+service.name_of(g.stop_idx) if g.bus_wait>0. else "Bus to "+service.board(g),"next":"Depart for "+loc if g.bus_wait>0. else "Set down passengers and take fares"}
   var brain=g.traffic_brain
   d.remaining=fposmod(brain.stops[upcoming]-brain.coach.d,brain.coach.path.get_baked_length())
   if g.bus.get_meta("clearing",false):
    d.current="Clearing the road"
    d.next="Return to the bus"
  "guest":
   var method={"boat":"canoe","jeep":"jeep","bus":"bus"}.get(a.kind,"ride")
   if a.kind=="bus":
    var stops=g.traffic_brain.service12
    var i=stops.order.find(a.start)
    var to=a.get("alight",stops.order[(i+1)%stops.order.size()])
    loc=stops.name_of(to)
    point=g.route[to]
   else:
    loc="Post road" if a.kind=="boat" else "School"
    point=a.dest
   if a.get("regional",false) and a.state in ["errand","done"]:
    var phase=fposmod(a.time,49. if a.start==3 else 57.)
    var current=a.errand if phase<16. else ("Inspect paperwork" if phase<19. else "Wait for another delivery")
    var later="Inspect paperwork" if phase<16. else ("Wait for another delivery" if phase<19. else a.errand)
    return {"current":"Walk from "+loc if a.state=="errand" else current,"next":a.errand if a.state=="errand" else later,"place":loc,"point":a.work,"remaining":a.work.distance_to(a.m.root.global_position)}
   match a.state:
    "enter","ride":d={"current":("Boarding the " if a.state=="enter" else "Riding the ")+method,"next":"Get off at "+loc}
    "done","exit":d={"current":"Arrived at "+loc,"next":"Rest at the landing" if a.kind=="boat" else ("Wait by the school" if a.kind=="jeep" else "Leave the bus stop")}
    "walk":
     loc="Bus stop"
     point=a.home
     d={"current":"Walking to the bus stop","next":"Wait for the bus"}
    _:d={"current":"Waiting for a "+method,"next":"Travel to "+loc}
  "resident":
   if a.has("commuting"):return g.households.commutes.describe(g,a.commuting)
   if a.has("errand"):return g.households.travel.describe(g,a.errand)
   var going_home=a.task=="Walking home"
   loc=a.home if going_home or not a.outdoors else a.trip.place
   point=(a.trip.points.front() if going_home else a.trip.points.back()) if a.outdoors else a.world
   var activity=a.get("sand_label",a.trip.job) if a.task=="Working" else a.task
   if not a.outdoors:activity=a.role+" · "+activity
   var next_task=a.next
   if a.needs.get("resume","")!="":
    activity+=" · "+a.needs.reason
    next_task="Resume "+a.needs.resume.to_lower()
   if a.has("exchange"):
    next_task=activity
    activity="Talking to "+a.exchange.who
   d={"current":activity if a.queue.is_empty() else "Walking inside","next":next_task}
  "school":
   d=g.school.describe(a)
   point=d.point
   loc=d.place
  "keeper":
   loc="West Bazaar"
   point=g.bazaar.sites[a].point
   d=g.bazaar.describe(a,g.mins)
  "staff":
   loc=WORK[a]
   point=g.cast[a].root.global_position
   if a==1:
    if not g.chaya.busy and g.waiter.state!="idle":d=g.waiter.describe()
    else:d={"current":g.chaya.phase_label() if g.chaya.busy else "Waiting for tea orders","next":"Serve a glass" if g.chaya.busy else "Pull tea for a customer"}
   else:d=g.staff_jobs.describe(g,a)
 if point is Vector3:
  var area=Places.nearest(g,Vector2(point.x,point.z))
  d.point=point
  d.place=loc if t.kind in ["driver","bus"] or loc.contains(area) else area+" · "+loc
  if d.place=="":d.place=area
  if t.has("node") and d.get("remaining",-1.)<0.:
   d.remaining=point.distance_to(t.node.global_position)
 return d

# Keep a child's follow marker when the school and road trade rigs.
func _handoff(g):
 var kind=target.kind
 if kind not in ["school","resident"]:return
 var id=target.subject if kind=="school" else target.subject.pupil
 if id<0 or not g.households.pupils.has(id):return
 var child=g.households.pupils[id]
 if kind=="resident" and g.school.on_campus(id):
  target.kind="school"
  target.subject=id
  target.node=g.school.people.people[id].root
 elif kind=="school" and child.m and not g.school.on_campus(id):
  target.kind="resident"
  target.subject=child
  target.node=child.m.root

func tick(g,dt):
 refresh-=dt
 if refresh>0.:return
 refresh=.14
 if not target.is_empty():
  _handoff(g)
  if not available(target) or (target.kind=="bus" and g.loan.coach):
   g.message(target.who+"   ·   Out of sight or off duty",2.8)
   target={}
   info={}
  else:
   info=describe(g,target)
   return
 search(g)

func fit(h,x,y,s,pt,color,limit):
 while pt>12 and h.body.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>limit:pt-=1
 h.draw_string(h.body,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,limit,pt,color)

func draw(h):
 var g=h.g
 if target.is_empty():
  if not candidate.is_empty() and available(candidate):
   h.box(Rect2(29,147,308,39),h.panel,11)
   h.line_text(46,173,"5",17,h.gold)
   fit(h,71,173,"Follow "+candidate.who,16,h.white,253)
  return
 if not available(target) or info.is_empty():return
 var at=target.node.global_position+Vector3.UP*target.height
 var distance=roundi(at.distance_to(g.pos))
 h.box(Rect2(29,147,416,137),h.ink,14)
 fit(h,49,174,target.who,17,h.gold,261)
 h.line_text(316,174,"M   Map    5   Stop",15,h.mint)
 var condition=g.incidents.recovery.status(g,target.node)
 var now="%s · %s"%[condition.severity,preload("res://dispensary_care.gd").remaining(condition.hours)] if condition.hours>0 else info.current
 fit(h,49,204,now,18,h.white,374)
 var m=info.get("remaining",0.)
 var distance_text="%.1f km"%(m*.001) if m>=1000. else ("%d m"%ceili(m) if m>4. else "Here")
 var site=info.get("place","")
 fit(h,49,232,site,16,h.gold,296)
 h.line_text(420-h.body.get_string_size(distance_text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x,232,distance_text,15,h.gold)
 fit(h,49,261,"Next   "+info.next,16,h.mint,374)
 var v=g.cam.unproject_position(at+Vector3.UP*.89)
 var delta=at-g.pos
 var angle=wrapf(atan2(-delta.x,-delta.z)-g.yaw,-PI,PI)
 if g.cam.is_position_behind(at) or not Rect2(62,175,h.size.x-124,h.size.y-310).has_point(v):
  v=Vector2(h.size.x*.5-clampf(angle/PI,-1.,1.)*(h.size.x*.5-63.),h.size.y*.48)
 if distance>2 and (v.x>488 or v.y>305):
  h.box(Rect2(v.x-43,v.y-16,86,31),h.panel,14)
  h.line_text(v.x,v.y+5,"%d m"%distance,15,h.mint,null,true)
  h.draw_circle(v+Vector2(0,22),4,h.mint)
