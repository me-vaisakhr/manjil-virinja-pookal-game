extends RefCounted
# Kadavu station, the duty constable and a separate road-going patrol Jeep.
# The incident ledger owns cases. This unit owns only the trip and its crew.
const Finish=preload("res://building_finish.gd")
const Craft=preload("res://craft.gd")
const Fleet=preload("res://fleet.gd")
const Paint=preload("res://enamel.gd")
const Crew=preload("res://beat_cast.gd")
const Hull=preload("res://separation.gd")
const MapRoute=preload("res://atlas_route.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const BASE=Vector3(-86.,0.,0.)
const BAY=Vector3(-80.45,.49,0.)
const WALK=Vector3(-86.,0.,-4.45)
const ENTRY=Vector3(-86.,.03,-3.3)
const DESK=Vector3(-86.,.04,-1.3)
const BLUE=Color("193452")
const MILK=Color("ffefc7")
const RED=Color("ae382c")
const TEAK=Color("603529")
const GOLD=Color("ecbe61")
const WALL=Color("edd4a1")
const HALF=Vector2(.91,1.83)
var entry=ENTRY
var desk=DESK
var jeep:Node3D
var art:Node3D
var collider:AnimatableBody3D
var officer:Node3D
var constable
var speed=0.
var at_scene=false
var phase="station"
var crew=Crew.new()
var scene=Vector3.ZERO
var base:Node3D
var beacon:MeshInstance3D
var light:OmniLight3D
var navigation=MapRoute.new()
var car={}
var wheels=[]
var elapsed=0.
var spin=0.
var hinge={}
var returning=false
var clock=0.
var waypoints=[]
var trail=[]
var stall=0.
var driver_exit=Vector3.ZERO
var pending=Vector3.INF
var pass_retry=0.
var local_call=false
var pursuit=false
var tailing=false
var cruise=0.
var chase_goal=Vector3.INF
var plan_due=0.
var pace=0.

func setup(g):
 if jeep:return
 var seed0=g.rng.state
 _building(g)
 _vehicle(g)
 var p=Crew.Looks.preset(0)
 p.merge({"female":false,"age":39,"hair":3,"shirt":Crew.KHAKI,"cloth":Color("9e804f"),"top":5,"bottom":4,
  "footwear":3,"expression":3,"trim":Color("826639"),"manner":3,"wrist":0},true)
 constable=crew._spawn(g,p)
 crew._uniform(constable)
 g.cast.erase(constable)
 officer=constable.root
 officer.name="Duty constable"
 officer.transform=Transform3D(Basis.IDENTITY,desk)
 officer.show()
 crew.play(g,constable,.01,0.,"write",0.)
 g.finish_clothes(constable)
 g.rng.state=seed0

func _solid(g,b,p,d,col):
 if col==WALL:Finish.wash(b,p,d,col,Basis.IDENTITY,0.)
 else:Finish.board(b,p,d,col)
 g.solid(BASE.x+p.x,p.z,d.x,d.z,d.y,p.y-d.y*.5)
 g.walls.get_child(-1).set_meta("police_station",true)

func _label(g,node,p,words,width,yaw=PI,ml=false,col=MILK):
 var label=g.text3(node,p,words,.01,yaw,col)
 if ml:
  label.font=preload("res://fonts/board.tres")
  label.language="ml"
 label.pixel_size=width/maxf(1.,label.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x) if label.font else width/maxf(1.,words.length()*29.)
 label.outline_size=1
 label.visibility_range_end=65.
 return label

func _building(g):
 base=Node3D.new()
 base.name="Kadavu Police Station"
 g.add_child(base)
 base.position=BASE
 var b=Craft.new()
 for s in [-1.,1.]:
  _solid(g,b,Vector3(s*4.,1.46,.35),Vector3(.19,3.38,5.12),WALL)
  Finish.wash(b,Vector3(s*4.,.34,.35),Vector3(.22,1.,5.13),RED.darkened(.16),Basis.IDENTITY,0.)
  var x=s*2.48
  # Deep reveals, a projecting sill and timber shutters around real openings.
  var sill=b.vertices.size()
  _solid(g,b,Vector3(x,.36,-2.15),Vector3(3.04,1.22,.2),WALL)
  Finish.wash(b,Vector3(x,.31,-2.15),Vector3(3.05,1.04,.235),RED.darkened(.16),Basis.IDENTITY,0.)
  Finish.reveal(b,sill,Vector3(x,1.64,-2.15),Basis(U,PI),.84)
  for side in [-1.,1.]:
   Finish.wash(b,Vector3(x+side*1.178,1.675,-2.15),Vector3(.68,1.41,.20),WALL,Basis.IDENTITY,0.)
   Finish.board(b,Vector3(x+side*.87,1.675,-2.16),Vector3(.10,1.41,.26),TEAK)
   Finish.board(b,Vector3(x+side*1.195,1.67,-2.29),Vector3(.52,1.30,.06),BLUE)
   for i in 6:Finish.board(b,Vector3(x+side*1.195,1.16+i*.197,-2.329),Vector3(.45,.119,.025),BLUE.lightened(.084))
  var bars=b.vertices.size()
  for i in 9:b.rod(Vector3(x-.736+.184*i,.96,-2.16),Vector3(x-.736+.184*i,2.38,-2.16),.016,BLUE)
  Finish.mark(b,bars,Finish.IRON,0.,false)
  Finish.board(b,Vector3(x,.966,-2.18),Vector3(1.885,.102,.37),TEAK)
  for k in [1.,3.88]:
   var leg=X*s*k-Z*3.47
   _solid(g,b,leg+U*1.37,Vector3(.16,3.09,.16),TEAK)
   var pier=b.vertices.size()
   b.box(leg+U*.21,Vector3(.29,.55,.29),MILK)
   b.box(leg+U*.52,Vector3(.258,.073,.258),RED)
   Finish.mark(b,pier,Finish.PLINTH)
  Finish.board(b,Vector3(s*.969,1.22,-2.15),Vector3(.106,2.52,.261),TEAK)
 _solid(g,b,Vector3(0.,1.46,2.90),Vector3(8.1,3.38,.21),WALL)
 Finish.wash(b,Vector3(0.,2.72,-2.15),Vector3(8.,.69,.20),WALL,Basis.IDENTITY,0.)
 b.box(Vector3(0.,2.95,.22),Vector3(8.78,.16,6.43),TEAK)
 b.box(Vector3(0.,2.83,-3.49),Vector3(8.92,.21,.20),TEAK)
 # Keep the 4.44 m ridge. Allow clearance for the 3.15 m wall tops
 # at the hips so the side wall and ceiling cannot pierce the tiles.
 preload("res://tiled_roof.gd").hip(b,Vector3(0.,3.,-.16),4.65,3.86,.84,1.44,Color("a74529"))
 # Bilingual enamel fascia and station number.
 b.box(Vector3(0.,2.81,-4.02),Vector3(5.25,.85,.11),BLUE)
 for v in [-.39,.39]:b.box(Vector3(0.,2.81+v,-4.087),Vector3(5.23,.029,.015),GOLD)
 _label(g,base,Vector3(0.,2.964,-4.09),"കടവ് പോലീസ് സ്റ്റേഷൻ",3.96,PI,true)
 _label(g,base,Vector3(0.,2.625,-4.09),"KADAVU  POLICE  STATION",3.06,PI,false,GOLD)
 # Main counter, intake ledger, corded telephone, file shelves and waiting bench.
 _solid(g,b,Vector3(-1.81,.42,-.54),Vector3(2.73,.94,.83),TEAK)
 b.box(Vector3(-1.81,.91,-.54),Vector3(2.89,.074,.98),Color("834830"))
 b.box(Vector3(-1.73,.96,-.54),Vector3(.58,.032,.34),MILK)
 for i in 8:b.box(Vector3(-1.73,.977,-.665+.036*i),Vector3(.42,.003,.005),BLUE)
 b.box(Vector3(-2.83,1.,-.54),Vector3(.24,.109,.217),BLUE)
 b.rod(Vector3(-2.97,1.105,-.55),Vector3(-2.69,1.105,-.55),.027,BLUE)
 for s in [-1.,1.]:b.rod(Vector3(-2.83+.131*s,1.09,-.55),Vector3(-2.83+.131*s,1.13,-.55),.058,BLUE)
 _solid(g,b,Vector3(-1.57,1.03,2.49),Vector3(3.2,2.28,.47),TEAK)
 for i in 4:
  for j in 14:
   var f=Vector3(-2.94+.206*j,.415+i*.48,2.175)
   b.box(f,Vector3(.174,.385,.264),[BLUE,RED,Color("766e49"),Color("43655a")][(j+i)%4])
   b.box(f-Z*.14,Vector3(.13,.052,.016),MILK)
 _solid(g,b,Vector3(3.43,.17,.04),Vector3(.59,.61,2.43),TEAK)
 b.box(Vector3(3.68,.69,.04),Vector3(.089,.56,2.43),TEAK)
 b.box(Vector3(1.88,1.82,2.72),Vector3(2.25,1.08,.1),BLUE)
 _label(g,base,Vector3(1.88,1.83,2.658),"DUTY  ROSTER",1.62)
 # Frosted lamps under the veranda.
 for s in [-1.,1.]:
  b.rod(Vector3(s*2.52,2.57,-2.66),Vector3(s*2.52,2.97,-2.66),.016,TEAK)
  b.rod(Vector3(s*2.52,2.60,-2.66),Vector3(s*2.52,2.67,-2.66),.168,BLUE,.04)
  b.egg(Vector3(s*2.52,2.54,-2.66),Vector3.ONE*.076,MILK)
 # Follow the terrain to avoid a floating walkway or a lip in the doorway.
 for i in 12:
  var x=-4.02+i*.67
  var z=-3.75 if i<5 or i>6 else -7.47
  var a=g.surface_height(BASE.x+x,0.)+.016
  var h=g.surface_height(BASE.x+x+.67,0.)+.016
  b.face(Vector3(x,a,z),Vector3(x+.67,h,z),Vector3(x+.67,h,2.85),Vector3(x,a,2.85),Color("9b5334"))
 var station=b.flush(base)
 station.material_override=g.architecture
 station.visibility_range_end=185.
 light=OmniLight3D.new()
 light.position=Vector3(0.,2.15,-2.39)
 light.omni_range=6.
 light.light_color=Color("ffe6be")
 light.light_energy=1.65
 base.add_child(light)
 if g.walls.has_meta("district_grid"):g.walls.remove_meta("district_grid")

func _vehicle(g):
 jeep=Node3D.new()
 jeep.name="Police Jeep"
 g.add_child(jeep)
 jeep.transform=Transform3D(Basis(U,PI),BAY)
 collider=g.make_barrier(jeep,1.74,1.62,3.56)
 art=Fleet.mount(jeep,"jeep")
 Paint.apply(art,"jeep",{"body":Color("435443"),"roof":Color("435443"),"trim":Color("253532")})
 for child in art.get_children():
  if child.name.begins_with("Wheel"):wheels.append(child)
 var b=Craft.new()
 for s in [-1.,1.]:
  var leaf=art.get_node("FrontR" if s<0 else "FrontL")
  b.box(Vector3(.048*s,.037,-.331),Vector3(.025,.203,.593),BLUE)
  b.flush(leaf)
  _label(g,leaf,Vector3(.066*s,.046,-.331),"POLICE",.496,s*PI*.5)
 b.box(Vector3(0.,.064,1.731),Vector3(.704,.162,.046),RED)
 _label(g,art,Vector3(0.,.071,1.759),"POLICE",.59,0.)
 b.box(Vector3(0.,1.411,.28),Vector3(.602,.085,.232),BLUE)
 b.rod(Vector3(0.,1.445,.28),Vector3(0.,1.483,.28),.112,BLUE)
 b.flush(art)
 b.rod(Vector3(0.,1.483,.28),Vector3(0.,1.623,.28),.102,Color("c53021"),.088,14)
 beacon=b.flush(art)
 var glow=StandardMaterial3D.new()
 glow.albedo_color=RED
 glow.emission_enabled=true
 glow.emission=Color("ff2809")
 glow.emission_energy_multiplier=0.
 beacon.material_override=glow

func _floor(g,p):
 p.y=g.surface_height(p.x,p.z)+.012
 return p

func _state(next):
 phase=next
 elapsed=0.
 if next not in ["approach","collect","respond","office"]:pace=0.

func dispatch(g,location:Vector3):
 if not jeep:setup(g)
 if phase!="station":
  if scene.distance_squared_to(location)>16.:pending=location
  return
 scene=location
 tailing=false
 chase_goal=Vector3.INF
 plan_due=0.
 returning=false
 pending=Vector3.INF
 at_scene=false
 # The officer can reach the junction outside the station more quickly
 # on foot. Keep the Jeep parked clear of the short route instead of
 # pulling it across somebody standing in the forecourt.
 local_call=location.distance_to(entry)<15. and location.z< -3.95
 if local_call:
  waypoints=[entry,WALK]
  if location.x> -81.9:waypoints.append(Vector3(-82.4,0.,-6.69))
  var goal=location.move_toward(waypoints.back(),2.08)
  if goal.distance_to(WALK)>1.:waypoints.append(goal)
  _state("approach")
  return
 _door(g,false)
 waypoints=[entry,WALK,Vector3(-79.,0.,-4.45),driver_exit]
 _state("respond")

func mount_for_pursuit(g,location):
 # Retrace the route to the actual driver's door. A response on foot from
 # the station starts without a trail and uses the forecourt instead.
 scene=location
 at_scene=false
 pursuit=true
 plan_due=0.
 if local_call:
  local_call=false
  _door(g,false)
  waypoints=[]
  if officer.position.z> -3.95:waypoints.append_array([entry,WALK])
  elif officer.position.x< -82.:waypoints.append(WALK)
  waypoints.append_array([Vector3(-79.,0.,-4.45),driver_exit])
  _state("respond")
 else:
  _return_to_jeep(g)

func _return_to_jeep(g):
 waypoints=trail.duplicate()
 waypoints.reverse()
 # A suspect can walk around the officer. Don't retrace those circles
 # when the driver door is already within unobstructed walking distance.
 if waypoints.size()>1 and officer.position.distance_to(driver_exit)<12.:
  var ray=PhysicsRayQueryParameters3D.create(officer.position+U*.8,driver_exit+U*.8,1|2|4)
  if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():waypoints=[driver_exit]
 _state("collect")

func follow(g,player,velocity,moving):
 var change=tailing!=moving
 tailing=moving
 scene=player
 var gap=Hull.flat(player-jeep.position).length()
 var closing=jeep.basis.z.dot(player-jeep.position)
 if moving:
  chase_goal=player+velocity.normalized()*clampf(velocity.length()*2.6,14.,29.)
  cruise=clampf(velocity.dot(jeep.basis.z)+(gap-7.)*.85,0.,13.)
  if closing<0.:cruise=0.
 else:
  chase_goal=player
  cruise=0.
 if phase!="driving" or not car.plan.is_empty():return
 if not moving and gap<11. and speed<.35 and (stall>.65 or change):
  _door(g,true)
  _state("exiting")
  return
 if plan_due>0. and not change:return
 var end=car.path.get_point_position(car.path.point_count-1)
 var left=car.path.get_baked_length()-car.d
 if not change and left>16. and end.distance_to(chase_goal)<22.:return
 if not moving and (end.distance_to(player)<13. or car.get("destination",Vector3.INF).distance_to(player)<5.):return
 if closing<1. and speed>.5:return
 if not moving and gap<11.:return
 plan_due=1.65
 _route(g,false)

func recall(g):
 pending=Vector3.INF
 tailing=false
 if phase=="station" or returning:return
 returning=true
 at_scene=false
 if local_call:
  waypoints=[]
  if officer.position.x> -81.9:waypoints.append(Vector3(-82.4,0.,-6.69))
  waypoints.append_array([WALK,entry,desk])
  _state("office")
 elif phase in ["scene","approach"]:
  _return_to_jeep(g)
 elif phase=="respond":
  waypoints.clear()
  if officer.position.z> -3.:waypoints.append(Vector3(-79.,0.,-4.45))
  waypoints.append_array([WALK,entry,desk])
  _state("office")
 elif phase=="boarding":
  _door(g,true)
  var reverse_time=hinge.duration/1.55-elapsed
  _state("home_exit")
  elapsed=maxf(0.,reverse_time)

func _door(g,out):
 var ground=art.to_global(Vector3(-1.51,0.,-.39))
 var y=g.surface_height(ground.x,ground.z)-art.global_position.y
 hinge=g.Hinge.plan(art,"jeep",-1.,y,g.JEEP_SEAT,.844,1.8)
 hinge.progress=1. if out else 0.
 driver_exit=_floor(g,art.to_global(hinge.start))

func _actor(g,dt,pace,action=""):
 constable.on_round=pace>0.
 crew.play(g,constable,dt,pace,action,clock)
 g.finish_clothes(constable)

func _walk(g,dt):
 if waypoints.is_empty():return true
 var target=_floor(g,waypoints.front())
 var delta=target-officer.position
 var desired=4.2 if pursuit or (phase=="collect" and not returning) else 2.12
 if waypoints.size()==1:desired=minf(desired,sqrt(12.*delta.length()))
 pace=move_toward(pace,desired,dt*8.)
 if delta.length_squared()>.0001:
  officer.rotation.y=rotate_toward(officer.rotation.y,atan2(-delta.x,-delta.z),dt*6.8)
  officer.position=_floor(g,officer.position.move_toward(target,dt*pace))
 _actor(g,dt,pace)
 if officer.position.distance_squared_to(target)<.003:
  if phase=="approach" and not local_call and waypoints.size()>1:trail.append(target)
  waypoints.pop_front()
 return waypoints.is_empty()

func _ride(g,dt):
 g.pose(constable,dt,0.,2)
 officer.global_transform=art.global_transform*Transform3D(Basis(U,PI).scaled(Vector3.ONE*.844),g.JEEP_SEAT)
 constable.body.position=U*.101-constable.body.basis*(U*.79)
 g.StepIn.seated(g,constable,art,g.JEEP_SEAT,.844,"jeep",-1.)
 if "inertia" in g:g.inertia.apply_live(art,constable,.53)
 var wheel=art.get_node("Steering")
 for i in 2:g.grasp(constable,i,wheel.to_global(X*(.18 if i==0 else -.18)),1.)
 g.finish_clothes(constable)

func _boarding(g,dt,out):
 constable.pedestrian=false
 # The stock hinge solver also tracks which door is open on the player's Jeep.
 var old=g.open_side
 var time=elapsed*1.55
 g.Hinge.play(g,constable,hinge,time,out,dt)
 g.open_side=old
 g.finish_clothes(constable)
 if time<hinge.duration:return
 if not out:
  _route(g,phase=="reboard")
  return
 constable.pedestrian=true
 officer.transform=Transform3D(Basis(U,officer.rotation.y),driver_exit)
 if phase=="home_exit":
  waypoints=[Vector3(-79.,0.,-4.45),WALK,entry,desk]
  _state("office")
 elif returning:
  _door(g,false)
  _state("reboard")
 else:
  _approach(g)
  _state("approach")

func _approach(g):
 # Where no verge is available immediately beside the report, walk the
 # remaining road on its edge. Follow it back to the same door on recall.
 trail=[driver_exit]
 waypoints=[]
 var point=_floor(g,scene)
 var cursor=driver_exit
 if cursor.distance_to(point)>11.:
  var ids=navigation.network.get_id_path(navigation._nearest(g,Hull.flat(cursor)),navigation.network.get_closest_point(Hull.flat(point)))
  var shoulder=1.
  for i in range(1,ids.size()):
   var p=navigation.sites[ids[i]]
   var forward=navigation.sites[ids[i-1]].direction_to(p)
   var edge=Vector2(forward.y,-forward.x)
   if i==1:shoulder=1. if (Hull.flat(cursor)-p).dot(edge)>=0. else -1.
   var q=p+edge*2.93*shoulder
   var step=_floor(g,Vector3(q.x,0.,q.y))
   if step.distance_to(point)<4.1:break
   cursor=step
   waypoints.append(cursor)
 var stop=point.move_toward(cursor,2.1)
 var ray=PhysicsRayQueryParameters3D.create(cursor+U*.72,stop+U*.72,1|2|4)
 var wall=g.get_world_3d().direct_space_state.intersect_ray(ray)
 if wall:stop=wall.position+wall.normal*.49
 if stop.distance_to(point)<cursor.distance_to(point):waypoints.append(stop)

func _clear(g,p,f):
 if g.river_depth(p.x,p.y)>.1 or g.crossing_at(p.x,p.y):return false
 if g.road_distance(p.x,p.y)<3.91:return false
 for junction in g.traffic_brain.junctions:
  if p.distance_squared_to(junction)<64.:return false
 var axis=Vector2(f.y,-f.x)
 if not g.walls.has_meta("district_grid"):
  var probe=preload("res://wheel_contact.gd").new()
  probe.g=g
  probe._map()
 var walls=g.walls.get_meta("district_grid")
 for row in walls.get(Vector2i(floori(p.x*.125),floori(p.y*.125)),[]):
  if row[3] and row[3].disabled:continue
  if Hull.overlaps(p,axis,HALF,row[0],Vector2.RIGHT,row[1],.3):return false
 for other in g.traffic_brain.neighbours_point(p,8.):
  if other.body!=jeep and other.body!=officer and Hull.overlaps(p,axis,HALF,other.p,other.x,other.h,.48):return false
 return true

func _add(g,path,point):
 var v=Vector3(point.x,g.tyre_height(point.x,point.y)+.49,point.y)
 if not path.point_count or path.get_point_position(path.point_count-1).distance_squared_to(v)>.015:path.add_point(v)

func _route(g,back):
 # Use the same road graph as the atlas, with a left-hand lane offset.
 # Route endpoints stay on a dry verge, short of the actual crash site.
 var origin=Hull.flat(jeep.position)
 var path=Curve3D.new()
 var target=Hull.flat(BAY if back else (chase_goal if tailing else scene))
 var on_road=not back and origin.distance_to(Hull.flat(BAY))>1.
 var forward=Hull.flat(jeep.basis.z).normalized()
 var nav=navigation
 if nav.sites.is_empty():nav._build(g)
 var a=nav._nearest(g,origin)
 if a<0:a=nav.network.get_closest_point(origin)
 var b=nav._nearest(g,target)
 if b<0:b=nav.network.get_closest_point(target)
 if tailing and a==b:
  # The bike may be circling the patrol car. Remain seated and hold the
  # current line rather than stepping out into a moving vehicle.
  if phase=="driving":return
  b=nav.network.get_closest_point(origin+forward*12.)
 var ids=nav.network.get_id_path(a,b)
 var points=PackedVector2Array()
 for id in ids:points.append(nav.sites[id])
 if points.size()<5 and not back and (not tailing or points.size()<2):
  if phase=="driving" and speed>.5:return
  _door(g,true)
  _state("exiting")
  return
 var end=points.size()-1
 var offset=4.82
 if tailing and not back:
  offset=1.69
 elif not back:
  # A bridge rail or crossing can occupy both verges. Check a few
  # metres beyond the report as well as the approach, including turns.
  var prefer=end
  var final_dir=points[end-1].direction_to(points[end])
  var along=absf(final_dir.x)>absf(final_dir.y)
  var road=0
  var nearest=INF
  for row in 5:
   var r=nav._sample(g,0 if along else 1,row,points[end].x if along else points[end].y)
   if r.distance_to(points[end])<nearest:
    nearest=r.distance_to(points[end])
    road=row
  for j in range(1,7):
   var q=points[prefer]+j*3.*final_dir
   if g.in_region(q.x,q.y,3.):points.append(nav._sample(g,0 if along else 1,road,q.x if along else q.y))
  var score=INF
  for i in range(maxi(2,prefer-14),points.size()):
   var f=points[i-1].direction_to(points[i])
   for width in [4.82,4.31]:
    var stop=points[i]+Vector2(f.y,-f.x)*width
    var dist=stop.distance_to(target)
    var rank=dist+(7. if i>prefer else 0.)+(7. if dist<9.3 else 0.)
    if rank>=score or dist<4. or not _clear(g,stop,f):continue
    score=rank
    end=i
    offset=width
    break
  if score==INF:
   end=maxi(2,prefer-2)
   while end>2 and (g.crossing_at(points[end].x,points[end].y) or g.crossing_at(points[end-1].x,points[end-1].y)):end-=1
   offset=3.24
 _add(g,path,origin)
 if back:
  # Swing round from the shoulder with a continuous heading.
  var right=Vector2(-forward.y,forward.x)
  for j in 9:
   var angle=(j+1)*PI/9.
   _add(g,path,origin+(forward*sin(angle)+right*(1.-cos(angle)))*3.16)
 elif not on_road:
  _add(g,path,origin+Vector2.UP*7.8)
 else:
  # Rejoin from our current wheels and heading, not the station ramp.
  var incoming=points[0].direction_to(points[1])
  if incoming.dot(forward)<-.55:
   if phase=="driving" and speed>.5:return
   var right=Vector2(-forward.y,forward.x)
   var radius=clampf((absf((origin-points[0]).dot(right))+1.69)*.5,1.7,3.2)
   for j in range(1,13):
    var angle=j*PI/12.
    _add(g,path,origin+(forward*sin(angle)+right*(1.-cos(angle)))*radius)
  else:
   _add(g,path,origin+forward*1.45)
 for i in range(2 if on_road and end>2 else 1,end+1):
  var f=points[i-1].direction_to(points[mini(i+1,end)])
  var width=1.69 if back else lerpf(offset,1.69,smoothstep(0.,3.1,end-i))
  var p=points[i]+Vector2(f.y,-f.x)*width
  if back and i>=end-1:continue
  _add(g,path,p)
 if back:
  # Circle in the forecourt so the Jeep parks facing out again.
  _add(g,path,target+Vector2(3.9,-7.46))
  _add(g,path,target+Vector2(4.92,1.25))
  for j in 11:
   var angle=j*PI/10.
   _add(g,path,target+Vector2(2.46+cos(angle)*2.46,1.25+sin(angle)*2.46))
  _add(g,path,target)
 for i in range(1,path.point_count-1):
  var tangent=(path.get_point_position(i+1)-path.get_point_position(i-1))*.14
  path.set_point_in(i,-tangent)
  path.set_point_out(i,tangent)
 car={"body":jeep,"art":art,"path":path,"vel":speed,"d":0.,"lane":5,"loop":false,"model":"jeep","kind":"jeep","half":HALF,"destination":scene}
 g.traffic_brain.reset(car)
 stall=0.
 _state("returning" if back else "driving")

func _drive(g,dt):
 var brain=g.traffic_brain
 var hull=brain.by_body.get(jeep)
 if not hull:hull=brain.add(jeep,HALF,speed,0.,false,true,"police")
 var left=car.path.get_baked_length()-car.d
 var limit=cruise if tailing else 12.
 if phase=="driving" and not tailing and pursuit:
  limit=minf(limit,sqrt(maxf(0.,6.*(jeep.position.distance_to(scene)-5.))))
 var wanted=brain.limit(g,car,minf(limit,sqrt(5.75*left)),dt)
 # A disabled driver can no longer negotiate a retreat. Try the existing
 # clearance-checked passing manoeuvre without forcing a way through.
 pass_retry-=dt
 if stall>2.6 and car.sees and car.reason!="junction" and car.plan.is_empty() and pass_retry<=0. and left>18.:
  var other=brain.by_body.get(car.sees)
  if other and not other.person and other.speed<.15:brain.try_pass(g,car,hull)
  pass_retry=1.2
 car.vel=move_toward(car.vel,wanted,dt*(4.25 if wanted<car.vel else 2.42))
 var before=jeep.basis.z
 var moved=brain.advance(g,car,minf(left,car.vel*dt))
 speed=absf(car.vel)
 collider.global_transform=jeep.global_transform
 spin+=moved/.365
 var steer=clampf(before.signed_angle_to(jeep.basis.z,U)*1.82/maxf(.01,moved),-.45,.45)
 for wheel in wheels:wheel.basis=Basis(U,steer if wheel.position.z>0. else 0.)*Basis(X,spin)
 _ride(g,dt)
 if car.get("accident_until",0.)>0. and car.accident_until>g.game_time:return
 stall=stall+dt if absf(moved)<.002 else 0.
 if not tailing and (left<.02 or (phase=="driving" and stall>4. and jeep.position.distance_to(scene)<15.)):
  speed=0.
  _door(g,true)
  _state("home_exit" if phase=="returning" else "exiting")

func tick(g,dt):
 if dt<=0. or not jeep:return
 if g.get("incidents") and g.incidents.people.active(officer):return
 clock+=dt
 plan_due-=dt
 elapsed+=dt
 var near=officer.position.distance_squared_to(g.actor.position)<80.*80.
 light.visible=near and (g.mins>1060. or g.mins<375.)
 beacon.material_override.emission_energy_multiplier=4.*maxf(0.,sin(clock*12.)) if phase in ["driving","exiting","scene","approach"] else 0.
 match phase:
  "station":
   if near:
    var visitor=officer.position.distance_squared_to(g.actor.position)<5.
    var delta=g.actor.position-officer.position
    officer.rotation.y=rotate_toward(officer.rotation.y,atan2(-delta.x,-delta.z) if visitor else 0.,dt*4.)
    _actor(g,dt,0.,"talk" if visitor else "write")
  "respond","collect":
   if _walk(g,dt):
    _door(g,false)
    _state("reboard" if returning else "boarding")
  "boarding","reboard":_boarding(g,dt,false)
  "exiting","home_exit":_boarding(g,dt,true)
  "driving","returning":_drive(g,dt)
  "approach":
   if _walk(g,dt):
    at_scene=true
    _state("scene")
  "scene":
   var delta=(g.actor.position if pursuit or g.actor.position.distance_to(officer.position)<3. else scene)-officer.position
   officer.rotation.y=rotate_toward(officer.rotation.y,atan2(-delta.x,-delta.z),dt*4.5)
   _actor(g,dt,0.,"talk" if pursuit or elapsed<2.4 else "write")
  "office":
   if _walk(g,dt):
    _state("station")
    returning=false
    if pending!=Vector3.INF:dispatch(g,pending)
