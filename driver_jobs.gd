extends RefCounted
# Jobs are measured along the live lane, so waiting for a pedestrian, a hail
# or a borrowed lorry cannot complete a delivery by elapsing a timer.
const Places=preload("res://places.gd")
const Connections=preload("res://road_services.gd")
const Geometry=preload("res://separation.gd")
const Contact=preload("res://wheel_contact.gd")
const Freight={"goods":"rice","classic":"pepper","lorry":"produce"}
const CARGO={"lorry":[262914,46020,74388],"goods":[373224,46200,92592],"classic":[173886,35688,58152]}
var courses=[]
var services={}
var bays=[]
var grid={}
var initialized=false

func setup(g):
 var survey=Contact.new()
 survey.g=g
 survey._map()
 grid=survey.districts
 survey.g=null
 for c in g.traffic:
  if not services.has(c.path):
   services[c.path]=_stops(g,c)
 # A connection is made only on physically shared road, in the same
 # direction, at the end of the pull-out. Never swap a vehicle at a bend.
 for path in services:
  for bay in services[path]:
   bay.links=Connections.links(services,path,bay)
 for c in g.traffic:_assign(c,services[c.path],true)
 initialized=true

func _stops(g,c):
 var path=c.path
 var list=[]
 var candidates=[]
 for row in 5:
  for col in 5:
   candidates.append([Places.name_at(col,row),g.junction(col,row)])
 for pair in candidates:
  var q=pair[1]
  var anchor=Vector3(q.x,g.tyre_height(q.x,q.y)+.49,q.y)
  var at=path.get_closest_offset(anchor)
  if path.sample_baked(at).distance_to(anchor)>14.:continue
  for delta in [48.,-48.,67.,-67.,90.,-90.,112.,-112.,138.,-138.]:
   var d=fposmod(at+delta,path.get_baked_length())
   var bay={"d":d,"title":pair[0],"span":19.5,"offset":3.45}
   var center=_sample(path,bay,d)
   if absf(center.x)<63. and absf(center.z)<59.:continue
   if not _safe(g,path,bay):continue
   center.y=g.tyre_height(center.x,center.z)+.49
   bay.pos=center
   list.append(bay)
   break
 list.sort_custom(func(a,b):return a.d<b.d)
 return list

static func _sample(path,bay,d):
 var length=path.get_baked_length()
 var p=path.sample_baked(fposmod(d,length))
 var delta=absf(wrapf(d-bay.d,-length*.5,length*.5))
 if delta>=bay.span:return p
 var forward=path.sample_baked(fposmod(d+.45,length))-path.sample_baked(fposmod(d-.45,length))
 return p+Vector3.UP.cross(forward).normalized()*bay.offset*(1.-smoothstep(2.,bay.span,delta))

func _safe(g,path,bay):
 # Survey the whole manoeuvre against the longest lorry, river and posts.
 for i in range(-ceili(bay.span),ceili(bay.span)+1):
  var d=bay.d+i
  var p=Geometry.flat(_sample(path,bay,d))
  var f=Geometry.flat(_sample(path,bay,d+.5)-_sample(path,bay,d-.5)).normalized()
  var u=Vector2(f.y,-f.x)
  var center=p+f*.4
  if center.x>g.bank_at(center.y,true)-5. and center.x<g.bank_at(center.y,false)+5.:return false
  var cell=Vector2i(floori(center.x/8.),floori(center.y/8.))
  for b in grid.get(cell,[]):
   if b[3] and b[3].disabled:continue
   if Geometry.overlaps(center,u,Vector2(1.39,3.71),b[0],Vector2.RIGHT,b[1],.17):return false
 return true

func _assign(c,stops,initial=false):
 if stops.is_empty():return
 var nearest=INF
 var idx=0
 for i in stops.size():
  var gap=fposmod(stops[i].d-c.d,c.path.get_baked_length())
  if gap>stops[i].span+6. and gap<nearest:
   idx=i
   nearest=gap
 var prev=c.get("duty",{})
 c.duty={"stops":stops,"idx":idx,"bay":stops[idx],"time":0.,"done":prev.get("done",0),
  "loaded":prev.get("loaded",true),"last":c.d,"state":"travel","path":c.path,
  "visited":prev.get("visited",[]),"links":prev.get("links",0),
  "meters":prev.get("meters",0.),"since":0.}
 _plan(c)
 if not initial:c.next_scan=0.

func _release(c):
 if not c.has("bay"):return
 bays.erase(c.bay)
 c.erase("bay")
 c.next_scan=0.

func reset(c):
 _release(c)
 c.erase("pickup")
 c.erase("resting")
 c.erase("look_for_bay")
 if c.has("duty"):
  if c.model=="goods" and c.duty.state=="handling":
   _rice(c,5 if c.duty.loaded else 0)
  c.duty.last=INF

# Before taking the first metre out of a layby, yield to a car alongside
# or within three seconds of the merge. A fast through car otherwise
# meets the slow driver's swept nose at an angle and both wait forever.
func _can_rejoin(g,c):
 var brain=g.traffic_brain
 var me=brain.by_body.get(c.body)
 if not me:return true
 var loc=c.path.sample_baked(c.d)
 var lane=Geometry.flat(loc)
 var axis=Geometry.flat(c.path.sample_baked(c.d+1.)-loc).normalized()
 for other in brain.neighbours(me,49.):
  var rel=other.p-lane
  if absf(rel.cross(axis))>other.h.x+1.67:continue
  var along=rel.dot(axis)
  if along>other.h.y+me.h.y+3.:continue
  if other.person:
   if along> -6.:return false
   continue
  var velocity=Vector2(-other.x.y,other.x.x)*other.speed*(-1. if other.role=="bus" else 1.)
  if velocity.dot(axis)>.1 and along> -other.h.y-me.h.y-velocity.dot(axis)*3.-2.:return false
  if along> -other.h.y-me.h.y-.8 and absf(rel.cross(axis))<other.h.x+1.:return false
 return true

func request(g,c,dt,goal,occupied):
 if not c.has("duty"):return goal
 var job=c.duty
 var length=c.path.get_baked_length()
 if not is_finite(job.last) or job.path!=c.path or absf(wrapf(c.d-job.last,-length*.5,length*.5))>2.:
  _release(c)
  if not services.has(c.path):return goal
  _assign(c,services[c.path])
  job=c.duty
 var travel=wrapf(c.d-job.last,-length*.5,length*.5)
 job.meters+=maxf(travel,0.)
 job.since+=maxf(travel,0.)
 job.last=c.d
 if c.has("road_speed"):
  var outskirts=smoothstep(55.,118.,maxf(absf(c.body.position.x),absf(c.body.position.z)))
  goal=lerpf(goal,goal*c.road_speed/c.target,outskirts)
 # A fresh coat of paint may have replaced the bare cargo bed.
 if c.has("empty") and not job.loaded and job.state!="handling":
  if c.art.get_node("Body/paint").mesh!=c.empty:_load(c,false)
 var bay=job.bay
 var distance=wrapf(bay.d-c.d,-length*.5,length*.5)
 if job.state=="leaving":
  if distance< -bay.span-1.:
   _release(c)
   _next(c)
   job.state="travel"
  return goal
 if job.state=="travel":
  var ahead=fposmod(bay.d-c.d,length)
  if ahead>bay.span+maxf(16.,c.vel*c.vel/4.6+4.):return goal
  # Call ahead before committing to the layby. A driver whose customer
  # takes priority can skip this stop, but never completes its work.
  if ahead<bay.span-.02:
   _next(c)
   return goal
  if occupied or c==g.ride or not c.get("plan",{}).is_empty() or c.get("rollback",0.)>0.:return goal
  for used in bays:
   if used.pos.distance_squared_to(bay.pos)<14.*14.:
    if ahead<bay.span+1.:_next(c)
    return goal
  bays.append(bay)
  c.bay=bay
  job.state="parking"
  c.next_scan=0.
 if job.state=="parking":
  if distance>.065 or absf(c.vel)>.12:
   return minf(goal,minf(maxf(0.,distance)*2.,sqrt(maxf(0.,distance)*4.)))
  job.state="handling"
  job.period=({"lorry":12.,"matador":8.5,"saloon":9.,"auto":5.,"taxi":6.}[c.kind]+posmod(hash(c.driver),4))
 if occupied:return 0.
 # A boarding transaction freezes service only while a door is in use.
 # A fare already seated in an auto or taxi ends the wait at the stand.
 if c==g.ride:
  # Suspend the delivery. Never mark an interrupted handover complete.
  if not _can_rejoin(g,c):return 0.
  job.state="leaving"
  return 0.
 # If the camera follows a vehicle beyond closing, it finishes parking
 # and remains at the yard until roster() can retire it out of sight.
 job.time=minf(job.time+dt,job.period)
 if c.model=="goods":
  var progress=clampf((job.time/job.period-.12)*1.35,0.,1.)
  var filling=job.loaded==job.has("changed")
  _rice(c,roundi((progress if filling else 1.-progress)*5.))
 if job.time>=job.period*.52 and not job.has("changed"):
  job.changed=true
  job.loaded=not job.loaded
  if c.kind=="lorry" and c.model!="goods":_load(c,job.loaded)
 if job.time>=job.period:
  # Clock out only after actually reaching the yard and handing over the
  # consignment. Count it once, even if a gap in traffic takes a while.
  if not job.has("break_left"):
   job.done+=1
   job.visited.append(bay.title)
   if job.visited.size()>4:job.visited.pop_front()
   var seed0=posmod(hash(c.driver),9)
   job.break_left=(9.+seed0) if (job.done+seed0)%3==0 else 0.
  if c==g.ride:job.break_left=0.
  elif c.get("finishing",false):
   c.resting=true
   job.break_left=0.
   return 0.
  elif job.break_left>0.:
   c.resting=true
   job.break_left=maxf(0.,job.break_left-dt)
   return 0.
  c.erase("resting")
  if not _can_rejoin(g,c):return 0.
  job.erase("break_left")
  job.state="leaving"
  job.time=0.
  job.erase("changed")
  c.next_scan=0.
 return 0.

func _plan(c):
 var j=c.duty
 var upcoming=j.stops[(j.idx+1)%j.stops.size()]
 j.change={}
 j.then=upcoming.title
 if j.stops.size()<2:return
 var links=j.bay.links
 var count=links.size()
 if count==0:return
 for k in count:
  var link=links[posmod(hash(c.driver)+j.links+k,count)]
  if link.next==j.bay.title or (not c.has("line") and link.next in j.visited):continue
  # Keep local drivers returning to their home district on scheduled
  # branches, and through services on regional freight / commuter lines.
  if c.has("line"):
   if link.path not in c.line or j.bay.title!="Kadavu":continue
  elif link.path.has_meta("kadavu"):continue
  if not c.has("line") and link.next==upcoming.title and upcoming.title not in j.visited:continue
  j.change=link
  j.then=link.next
  return

func _next(c):
 var j=c.duty
 var link=j.change
 var same_stop=not j.visited.is_empty() and j.visited[-1]==j.bay.title
 if not link.is_empty() and same_stop and j.time==0. and j.state=="leaving" and c.plan.is_empty() and c.rollback<=0. and not c.called:
  var gap=wrapf(c.d-j.bay.d,-c.path.get_baked_length()*.5,c.path.get_baked_length()*.5)
  var next_d=fposmod(link.d+gap,link.path.get_baked_length())
  if link.path.sample_baked(next_d).distance_to(c.body.position)<.048:
   c.d=next_d
   c.recorded=next_d
   c.path=link.path
   j.path=c.path
   j.last=c.d
   j.stops=services[c.path]
   j.idx=link.idx
   j.bay=j.stops[j.idx]
   j.links+=1
   j.since=0.
   c.next_scan=0.
   _plan(c)
   return
 j.idx=(j.idx+1)%j.stops.size()
 j.bay=j.stops[j.idx]
 j.since=0.
 _plan(c)

func _purpose(c,loaded):
 var i=c.duty.done/2
 if c.kind=="lorry":
  var freight=Freight[c.model]
  return ["Deliver "+freight,"Unload "+freight,"Check delivery note","Unloading "+freight,"Collect receipt"] if loaded else ["Collect "+freight,"Load "+freight,"Weigh consignment","Loading "+freight,"Secure the load"]
 if c.kind=="matador":
  return ["Carry mail","Hand over mailbags","Check addresses","Unloading mailbags","Sign delivery book"] if loaded else ["Collect post","Collect outbound mail","Check seals","Loading mailbags","Sign dispatch book"]
 if c.kind=="saloon":
  return [["Visit family","Call on relatives","Park outside","Visiting family","Say goodbye"],["Buy provisions","Shop for the family","Check list","Buying groceries","Pack groceries"],["Take a break","Stop for tea","Order tea","Tea break","Settle the bill"]][(c.duty.done+posmod(hash(c.driver),3))%3]
 var fare=["workers","shoppers","passengers"][posmod(hash(c.driver)+i,3)]
 return ["Take "+fare,"Drop off "+fare,"Pull in","Let passengers out","Collect fare"] if loaded else ["Seek a fare","Pick up passengers","Join the stand","Waiting for a fare","Board passengers"]

func describe(c):
 var result={"now":"On the road","next":"Continue to the next stop","destination":c.body.position,"completed":0,"place":"","action":"","remaining":0.}
 if not c.has("duty"):return result
 var j=c.duty
 var here=j.bay.title
 var handling=j.state=="handling"
 var leaving=j.state=="leaving"
 var loaded=j.loaded!=j.has("changed")
 var steps=_purpose(c,loaded)
 result.destination=j.bay.pos
 result.completed=j.done
 result.place=here
 result.action=steps[1]
 result.remaining=fposmod(j.bay.d-c.d,j.path.get_baked_length())
 result.now=steps[0]+" · "+here
 result.next=steps[1]+" at "+here
 if j.state=="parking":result.now="Pulling in · "+here
 if handling:
  result.remaining=0.
  var stage=2 if j.time<j.period*.14 else (3 if j.time<j.period*.88 else 4)
  result.action=steps[stage]
  result.now=result.action+" · "+here
  result.next=steps[stage+1] if stage<4 else "Depart for "+j.then
  if j.time>=j.period:
   result.action="Waiting for a gap"
   result.now=result.action+" · "+here
  if c.model=="goods" and c.has("course") and stage==3:
   result.now+=" · %d sacks"%(mini(c.course,4)*12)
 elif leaving:
  var other=j.stops[(j.idx+1)%j.stops.size()]
  var length=j.path.get_baked_length()
  result.remaining=fposmod(other.d-c.d,length)
  if not j.change.is_empty():
   var link=j.change
   other=services[link.path][link.idx]
   result.remaining=fposmod(other.d-link.d,link.path.get_baked_length())-wrapf(c.d-j.bay.d,-length*.5,length*.5)
  result.destination=other.pos
  result.place=j.then
  result.action=_purpose(c,j.loaded)[1]
  result.now="Leaving "+here
  result.next=result.action+" at "+j.then
 if not c.body.visible:
  result.now="Off duty"
  result.next="Resume the route at shift start"
 elif c.get("clearing",false):
  result.now=c.get("clear_action","Clearing the road")
  result.next="Return to vehicle · "+here
 elif c.has("pickup"):
  result.destination=c.bay.pos
  result.remaining=maxf(0.,wrapf(c.bay.d-c.d,-j.path.get_baked_length()*.5,j.path.get_baked_length()*.5))
  result.action="Passenger drop-off" if c.bay.drop else "Passenger pickup"
  result.now={"pulling":"Pulling over","parked":"Parked at the roadside","leaving":"Merging back into traffic"}[c.pickup]
  result.next=result.action if c.pickup=="pulling" else "Resume route to "+here
 elif c.get("resting",false):
  var night=c.get("finishing",false)
  result.action="Sleeping in the cab" if night else "Resting between jobs"
  result.now=result.action+" · "+here
  result.next="Start morning shift" if night else "Depart for "+j.then
  result.remaining=0.
 elif c.called:result.now="Answering your hail"
 elif c.get("finishing",false):
  result.now="Parking for the night" if handling else "Finishing the shift · "+here
  result.next="Rest until morning"
 return result

# In the original .kv models, the ropes and seams are embedded between
# the last tread and the cab bulkhead of Body/paint. Keep all vertex IDs
# intact for the coachworks' livery masks. Only remove the lashing faces.
func _load(c,loaded):
 var panel=c.art.get_node_or_null("Body/paint")
 var sacks=c.art.get_node_or_null("Body/fabric")
 if not panel or not sacks:return
 if loaded:
  if panel.mesh==c.get("empty"):panel.mesh=c.full
  sacks.visible=true
  return
 if panel.mesh!=c.get("full") and panel.mesh!=c.get("empty"):
  var span=CARGO[c.model]
  if panel.mesh.surface_get_array_index_len(0)!=span[0]:return
  c.full=panel.mesh
  var arrays=panel.mesh.surface_get_arrays(0)
  var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  var a=span[1]
  var b=span[2]
  # The workshop pivots reference absolute index spans. Degenerate
  # the rope faces in place so future bonnet, instrument and steering
  # extraction still sees its exact factory offsets after unloading.
  for i in range(a,b):indices[i]=0
  arrays[Mesh.ARRAY_INDEX]=indices
  c.empty=ArrayMesh.new()
  c.empty.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  c.empty.surface_set_material(0,panel.mesh.surface_get_material(0))
 panel.mesh=c.empty
 sacks.visible=false

# The goods body's cargo is built in four courses of twelve sacks.
# Remove the ties first, work down from the top, reverse to load up.
func _rice(c,level):
 var sacks=c.art.get_node_or_null("Body/fabric")
 if not sacks or c.get("course",-1)==level:return
 c.course=level
 if not c.has("stack"):c.stack=sacks.mesh
 if level==5:
  sacks.mesh=c.stack
  _load(c,true)
  return
 _load(c,false)
 if not level:return
 if courses.is_empty():
  var a=c.stack.surface_get_arrays(0)
  var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  if indices.size()!=86772:return
  for i in range(1,5):
   a[Mesh.ARRAY_INDEX]=indices.slice(0,19872*i)+indices.slice(79488,80052)
   var mesh=ArrayMesh.new()
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   mesh.surface_set_material(0,c.stack.surface_get_material(0))
   courses.append(mesh)
 sacks.mesh=courses[level-1]
 sacks.visible=true
