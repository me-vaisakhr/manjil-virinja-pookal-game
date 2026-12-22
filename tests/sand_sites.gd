extends SceneTree

const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var errors=[]
var walks=0

func _initialize():run.call_deferred()

func check(ok,detail):
 if not ok:errors.append(detail)

func walk(g,points):
 g.actor.position=points[0]+Y*.045
 g.actor.velocity=Vector3.ZERO
 for target in points.slice(1):
  var reached=false
  for tick in 250+ceili(target.distance_to(g.actor.position)*30.):
   var delta=target-g.actor.position
   var horizontal=Vector3(delta.x,0.,delta.z)
   if horizontal.length()<.06:
    check(absf(delta.y)<.065,"Vertical error at %s, got %s"%[target,g.actor.position])
    reached=true
    break
   g.actor.velocity=horizontal.normalized()*2.48-Y*.7
   g.actor.move_and_slide()
  if not reached:
   errors.append("Walk blocked heading to %s by %s"%[target,g.actor.position])
   return
 walks+=1

func floor_at(g,p):
 var space=g.get_world_3d().direct_space_state
 var q=PhysicsRayQueryParameters3D.create(p+Y*1.2,p-Y*.5,1)
 var hit=space.intersect_ray(q)
 return hit.position.y if hit else -INF

func shore_storage(g,s):
 var original=[s.shore[0].mesh,s.shore[1].mesh]
 var stage=g.sand.stage
 for step in [["outbound",0],["outbound",1],["outbound",5],["outbound",10],["loading",9],["loading",5],["loading",1],["loading",0]]:
  g.sand.stage=step[0]
  s.stockpile(g,step[1])
  await physics_frame
  for i in 2:
   var mound=s.shore[i]
   var pans=(step[1]+(i if step[0]=="loading" else 1-i))/2
   check(mound.mesh==original[i],"Rebuilt bank mesh")
   check(mound.visible==(pans>0) and s.shore_shapes[i].disabled==(pans==0),"Invisible bank obstruction")
   var height=floor_at(g,mound.position)-mound.position.y
   check(absf(height-s.SHORE_HEIGHT*pow(pans/5.,1./3.))<.015,"Wrong bank height at "+str([step,i,height]))
 g.sand.stage=stage
 s.stockpile(g,10)
 await physics_frame

func body_probe():
 var probe=PhysicsShapeQueryParameters3D.new()
 probe.collision_mask=1|4
 probe.shape=CapsuleShape3D.new()
 probe.shape.height=1.65
 probe.shape.radius=.295
 return probe

func temple_access(g):
 var plot=g.holy_sites.plots[4]
 var temple=g.feast.sites[4]
 var home=plot.homes[0]
 var veranda=temple.to_global(Vector3(home.at.x,.34,home.at.y+2.92))
 var entry=Vector3(home.end.x,g.surface_height(home.end.x,home.end.y),home.end.y)
 var lane=preload("res://courts.gd").staff_lane(plot)
 var path=[]
 # Start in the courtyard, pass through the side opening and reach the
 # veranda. The public approach must also work directly from the road.
 for p in lane.slice(0,-1):path.append(temple.to_global(p))
 path.append(veranda)
 walk(g,path)
 walk(g,[entry,veranda,entry])
 # Sweep the actual lorry collider around the bend, including the cab's
 # forward offset. Exclude the terrain under the tyres, not the compound.
 var truck=g.sand.truck
 var c=truck.car
 var bay=c.duty.stops[1]
 var hull=c.collider.get_child(0)
 var probe=PhysicsShapeQueryParameters3D.new()
 probe.shape=hull.shape
 probe.collision_mask=1
 probe.exclude=[g.floor_forms.get_rid(),g.actor.get_rid()]
 var state=g.get_world_3d().direct_space_state
 var steps=ceili((bay.d-bay.turn)*10.)
 var route={"path":bay.path,"plan":{},"loop":false}
 for j in steps+1:
  var d=lerpf(bay.turn,bay.d,float(j)/steps)
  var pose=truck.ground(g,g.traffic_brain.pose(route,d))
  probe.transform=pose*hull.transform
  var hits=state.intersect_shape(probe,1)
  if hits:
   check(false,"Lorry turns through "+str(hits[0].collider.get_path())+" at "+str(pose.origin))
   break
 print("Kadavu temple approaches and ",steps+1," turning positions")

func old_trips(g):
 var truck=g.sand.truck
 var c=truck.car
 var original=truck.save_data()
 for bay in c.duty.stops:
  var length=118.504707 if bay.id=="site" else 136.776154
  var level=5 if bay.id=="site" else 0
  var data={"to":bay.id,"parked":false,"d":length*.85,"speed":2.,"level":level,"done":3,
   "plan":{"from":6.,"exit":8.,"taper":2.,"end":12.,"shift":1.}}
  truck.restore(g,data)
  check(truck.stop=="road" and absf(c.d-bay.d*.85)<.001 and c.plan.is_empty(),"Old route "+bay.id)
  var pos=c.body.position
  truck.restore(g,JSON.parse_string(JSON.stringify(truck.save_data())))
  check(c.body.position.distance_to(pos)<.001 and c.course==level,"Rescaled twice on "+bay.id)
  data.d=length+1.
  truck.restore(g,data)
  check(c.d==bay.d and c.vel==0.,"Stopped at end of "+bay.id)
  for tick in 2:truck.request(g,c,c.target)
  check(truck.stop==bay.id and c.duty.done==4 and c.course==level,"Arrive exactly once at "+bay.id)
 truck.restore(g,original)

func worker_paths(g,river):
 var sand=g.sand
 var s=sand.sites
 var shift=sand.shift
 sand.truck.restore(g,{"to":"river" if river else "site","parked":true})
 s.update(g,0. if river else 1.)
 await physics_frame
 var blocker=sand.truck.car.collider
 var probe=body_probe()
 var state=g.get_world_3d().direct_space_state
 var tests=0
 for i in ([0,1] if river else [2,3,4]):
  var a=sand.crew[i]
  var h=g.households.families[a.family]
  g.households._prepare(g,h)
  var start=a.sand_dest[0][0]
  var begin=Vector3(start.x,g.tyre_height(start.x,start.y)+.01,start.y)
  var first=-1
  for j in a.trip.points.size():
   if begin.distance_to(a.trip.points[j])<.03:first=j
  check(first>=0,"Missing surveyed approach "+str(i))
  if first<0:continue
  var path=a.trip.points.slice(first)
  check(path[-1].distance_to(shift.rest[i])<.021,"Final mark outside yard "+str(i))
  walk(g,path)
  if river:path.append(s.dig[i])
  elif i!=4:path.append(s.foot(g,s.site+Z*3.22))
  for j in range(1,path.size()):
   var count=ceili(path[j-1].distance_to(path[j])*12.)
   for k in count+1:
    var p=s.foot(g,path[j-1].lerp(path[j],float(k)/count))
    probe.transform.origin=p+Y*.91
    for hit in state.intersect_shape(probe):
     if hit.collider!=g.walls and hit.collider!=blocker:continue
     var piece=hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
     check(false,"Worker %d at %s blocked by %s at %s"%[i,p,hit.collider.name,piece.global_position])
    for other in range(2):
     var mate=shift.rest[other+(0 if river else 2)]
     if shift.rest[i]!=mate:check(mate.distance_to(p)>.58,"Crosses waiting worker %d by %.2f"%[i,mate.distance_to(p)])
    tests+=1
 print("Swept ",tests," approach samples with lorry at ",sand.truck.stop)

func relief(g):
 var sand=g.sand
 var shift=sand.shift
 var s=sand.sites
 var worker={}
 var nearest=INF
 var origin=g.pos
 sand.action="load"
 sand.start=s.registration
 sand.relief=0
 # Sample both changes of shift, including the walk back to registration.
 for k in ceili((2.*shift.approach+shift.cycle-1.)*20.):
  sand.elapsed=k*.05
  sand._player_step(g,.05)
  shift._mark(worker,shift.rest[0],0.)
  shift.loading(g,worker,0,sand.elapsed,0)
  nearest=minf(nearest,g.actor.position.distance_to(worker.world))
 check(nearest>.58,"Walk through relieved worker at %.2f m"%nearest)
 print("Minimum relief spacing ",nearest)
 sand.cancel(g)
 g.pos=origin
 g.actor.position=origin
 sand.due=0
 sand.elapsed=0.

func handoffs(g):
 var sand=g.sand
 var shift=sand.shift
 var s=sand.sites
 var probe=body_probe()
 var state=g.get_world_3d().direct_space_state
 var a={}
 var boss={}
 var nearest=INF
 var clearance=INF
 for i in 2:
  var t=i*shift.STEP_IN+1.5
  shift.unloading(g,a,i,t,1.)
  check(a.world.distance_to(s.foot(g,s.site+Z*3.22))<.001,"Ladder starts above ground")
  shift.unloading(g,a,i,t+.63*shift.CLIMB,1.)
  check(a.world.distance_to(s.site+Z*2.64+Y*1.90)<.001,"Missed top rung")
 for pos in [s.foreman+X*1.14,s.foreman+X+Z*.85,s.site+X*4.]:
  g.actor.position=pos
  for i in [2,3]:
   var previous=shift.rest[i]
   for k in int(shift.PAY_SLOT*20.):
    var t=(i-2)*shift.PAY_SLOT+k*.05
    shift.pay(g,a,i,t)
    check(previous.distance_to(a.world)<.11,"Jump in wage collection route")
    previous=a.world
    if a.sand_action=="receive":
     shift.pay(g,boss,4,t)
     check(absf(a.world.distance_to(s.foreman)-1.04)<.001,"Wage exchange distance")
     check(absf(angle_difference(a.yaw,boss.yaw+PI))<.001,"Crew facing away during payment")
    nearest=minf(nearest,a.world.distance_to(shift.rest[5-i]))
    clearance=minf(clearance,a.world.distance_to(g.actor.position))
    probe.transform.origin=a.world+Y*.91
    for hit in state.intersect_shape(probe):
     if hit.collider==g.walls or hit.collider==sand.truck.car.collider:
      check(false,"Pay walk hits "+str(hit.collider.name)+" at "+str(a.world))
   check(previous.distance_to(shift.rest[i])<.11,"Did not return to mark")
 check(nearest>.58 and clearance>.58,"Pay walk crosses another worker or the player")
 print("Minimum pay spacing ",nearest," between workers, ",clearance," from the player")

func wayfinding(g,s):
 var a=g.hud.atlas
 g.show_map=true
 g.hud.queue_redraw()
 for i in 4:await process_frame
 for caption in ["Grocery","Chayakada","Home","School","Post office","West Bazaar",s.PICKUP_NAME,s.SITE_NAME]:
  check(a.places.any(func(hit):return hit[2]==caption),"Missing regional marker "+caption)
 for point in [s.registration,s.foreman]:
  var name0=s.SITE_NAME if point==s.foreman else s.PICKUP_NAME
  for zoom in [1.,13.]:
   a.zoom=zoom
   a.centre=Vector2.ZERO if zoom==1. else a.planar(point)
   a.queue_redraw()
   for i in 2:await process_frame
   var found=a.places.filter(func(hit):return hit[2]==name0 and hit[0].size==Vector2.ONE*26.)
   if found.size()!=1:
    check(false,"Missing icon for "+name0+" at zoom "+str(zoom))
    continue
   var m=InputEventMouseButton.new()
   m.position=a.get_global_transform_with_canvas()*found[0][0].get_center()
   m.button_index=MOUSE_BUTTON_LEFT
   for down in [true,false]:
    m.pressed=down
    a.handle(g.hud,m)
   check(a.pin_name==name0 and a.pin==a.planar(point),"Icon selects wrong place")
   check(a.navigator.destination==a.pin and a.navigator.radius<1.5,"Directions stop short of "+name0)
   check(a.route.metres>50. and a.route.offroad<30.,"Missing road route to "+name0)
   a.clear_pin()
 g.show_map=false
 g.hud.queue_redraw()
 await process_frame
 for i in 2:
  g.trails.book={"paid_day":g.day} if i else {}
  g.trails.open(g)
  var rows=g.actions
  check(rows.size()<=5,"Notebook shortcut unavailable")
  var sand=rows.filter(func(row):return row[0]=="Sand deliveries")
  check(sand.size()==1 and sand[0][1].is_valid(),"Missing notebook entry")
  if not sand.is_empty():
   g.choose(rows.find(sand[0]))
   check(g.dialogue.begins_with("Sand deliveries") and g.actions.size()<=5,"Cannot open sand notebook")
   g.choose(i)
   var target=s.foreman if i else s.registration
   check(a.pin==a.planar(target) and a.navigator.destination==a.pin,"Notebook points to wrong crew")
   a.clear_pin()
 print("Checked both notebook choices and map icons at two zoom levels")

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.actor.collision_mask=1
 await physics_frame
 var s=g.sand.sites
 check(s.source.size()==2 and s.dump.size()==2 and s.dig.size()==2 and s.tip.size()==2,"Need two collection and loading lanes")
 await shore_storage(g,s)
 await worker_paths(g,true)
 relief(g)
 walk(g,[g.sand.shift.rest[0],s.registration])
 for i in 2:
  var dig=s.dig[i]
  var tip=s.tip[i]
  var source=s.source[i]
  var dump=s.dump[i]
  var crest=s.shore[i].position
  check(absf(g.river_depth(source.x,source.z)-.51)<.04,"Collection must be in the shallows")
  check(absf(g.river_bed(source.x,source.z)-source.y)<.01,"Hands and feet must use the riverbed")
  check(g.river_depth(dump.x,dump.z)==0. and g.river_depth(dig.x,dig.z)==0.,"Stock must be handled from dry ground")
  check(dig.x<crest.x and crest.x<dump.x and dump.x<source.x,"Path crosses the stockpile")
  walk(g,[dump,source,dump])
  check(is_equal_approx(tip.y-s.river.y,.5),"Incorrect lifting platform height")
  for j in 29:
   var p=s.foot(g,dig.lerp(tip,j/28.))
   check(absf(floor_at(g,p)-p.y)<.022,"Animation / ramp mismatch at "+str(p))
  walk(g,[dig,tip,dig])
 s.stockpile(g,0)
 check(not s.ladder.visible,"No ladder while lorry is away")
 var previous=0.
 var original=s.heap.mesh
 for fill in [0.,.025,.2,.5,1.,1.25,0.]:
  s.update(g,fill)
  await physics_frame
  var height=floor_at(g,s.pile)-s.pile.y
  print("Delivered ",fill," height ",height," expected ",s.pile_height(fill))
  check(absf(height-s.pile_height(fill))<.012,"Sand collision mismatch")
  check((fill<=0.)==s.heap_shape.disabled and s.heap.visible!=(fill<=0.),"Invisible obstruction")
  check(s.heap.mesh==original,"Heap rebuilt during delivery")
  if fill>0.:check(height+.001>=previous,"Pile shrank")
  previous=height
 s.update(g,1.)
 await physics_frame
 await worker_paths(g,false)
 temple_access(g)
 old_trips(g)
 handoffs(g)
 var waiting=g.sand.shift.rest[3]
 var first=g.sand.shift.rest[2]
 var cab=s.foot(g,s.site-X*1.7-Z*1.7)
 walk(g,[waiting,first,cab,s.foreman])
 await wayfinding(g,s)
 print("Worksite walks ",walks,", errors ",errors)
 quit(int(not errors.is_empty()))
