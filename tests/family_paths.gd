extends SceneTree
# Exercise the actual family roster and terrain. Gates open when a
# resident approaches. Passing vehicles and moving people aren't the
# static obstacles this test is meant to cover.
const Planner=preload("res://family_paths.gd")

func _initialize():run.call_deferred()
var bad={}
var probes=0
var gaps={}
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 for r in g.gates.all:r.block.disabled=true
 await physics_frame
 var planner=Planner.new()
 var start=Time.get_ticks_usec()
 planner.setup(g)
 print("Family paths setup ms ",(Time.get_ticks_usec()-start)*.001)
 var all=g.households.families
 if all.size()!=190:bad["house count"]=all.size()
 var routes=[]
 var furthest=0.
 var jobs={}
 var max_time=0
 var work=[]
 var name=[]
 var seats=0
 start=Time.get_ticks_usec()
 for h in all:
  for member in h.family:
   if member.elder:continue
   var k=member.slot
   var kind="school" if member.pupil>=0 else ("bus" if member.child else "work")
   var before=Time.get_ticks_usec()
   var path=planner.route(g,h,kind,k)
   max_time=maxi(max_time,Time.get_ticks_usec()-before)
   if path.points[0]!=h.frame*Vector3(0.,.35,2.565) or path.points[3].distance_to(path.gate.plot.gate)>.12:bad["veranda or gate "+str(h.index)]=true
   if path.distances.size()!=path.points.size() or path.length<4.:bad["length "+str(h.index)]=true
   for j in range(1,path.distances.size()):
    if path.distances[j]<=path.distances[j-1]:bad["duplicate waypoints "+str(h.index)]=true
   jobs[path.job]=jobs.get(path.job,0)+1
   if kind=="school":
    furthest=maxf(furthest,path.length)
    seats+=1
    if path.points.back()!=g.school.ENTRANCE:bad["school "+str(h.index)]=true
   else:
    work.append(path.points[-1])
    name.append("%d %d %s"%[h.index,k,path.place])
   routes.append([h,kind,path,k])
 print("All ",routes.size()," routes ms ",(Time.get_ticks_usec()-start)*.001," slowest us ",max_time," farthest school ",furthest," jobs ",jobs)
 if seats!=40 or routes.size()<570:bad["missing trips"]=true
 # A different first visit must not reshuffle the destination claims.
 var other=Planner.new()
 other.setup(g)
 for i in range(routes.size()-1,-1,-1):
  var row=routes[i]
  var replay=other.route(g,row[0],row[1],row[3])
  if replay.points!=row[2].points or replay.job!=row[2].job:bad["unstable trip "+str(row[0].index)]=true
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=CapsuleShape3D.new()
 query.shape.height=1.45
 query.shape.radius=.29
 query.collision_mask=1
 var state=g.get_world_3d().direct_space_state
 for i in work.size():
  for j in i:
   if work[i].distance_to(work[j])<.68:bad["shared stop "+name[i]+" "+name[j]]=work[i]
 for row in routes:
  var h=row[0]
  var path=row[2]
  var prev=path.points[0]
  for p in path.points:
   var count=maxi(1,ceili(prev.distance_to(p)*3.))
   for j in count:
    var q=prev.lerp(p,float(j)/count)
    if g.river_depth(q.x,q.z)>.12 and not g.crossing_at(q.x,q.z):bad["water "+str(q.snapped(Vector3.ONE))]=true
    var diff=absf(q.y-g.surface_height(q.x,q.z))
    if diff>.16 and q.distance_to(path.points[0])>2.:gaps[str(q.snapped(Vector3.ONE))]=diff
    query.transform.origin=q+Vector3.UP*.98
    for hit in state.intersect_shape(query):
     if hit.collider!=g.walls:continue
     var body=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
     if bad.has(body.position):continue
     bad[body.position]=true
     print("BLOCK ",h.index," ",path.place," at ",q," by ",body.position," ",body.shape.size)
    probes+=1
   prev=p
 print("Ground errors ",gaps.size()," ",str(gaps).substr(0,560))
 print("Obstructions ",bad.size()," ",str(bad).substr(0,510)," samples ",probes)
 quit(int(not bad.is_empty() or not gaps.is_empty()))
