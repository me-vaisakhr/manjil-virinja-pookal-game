extends RefCounted

# The incident register owns the balance, including partial payments and saves.
# Patrols see only within their search circle, then follow the last sighting.
const U=Vector3.UP
var pursuing=false
var grace=0.
var contact=0.
var search=0.
var refresh=0.
var next_round=0.
var last_seen=Vector3.INF
var vehicle_warning=0.
var moving_hold=0.
var previous=Vector3.INF
var drift=Vector3.ZERO
var fov=60.
var frozen=false

func alert(s):
 var desk=s.station
 var officer=desk.officer.global_position if is_instance_valid(desk.officer) else desk.entry
 var jeep=desk.jeep.global_position if is_instance_valid(desk.jeep) else desk.entry
 var a={"stars":0,"count":0,"fee":0,"station_due":0,"phase":"Reported","officer":officer,"report":desk.entry,"station":desk.entry,"radius":0.,
  "jeep":jeep,"mounted":desk.phase in ["driving","returning"]}
 for c in s.cases.open_cases:
  if not c.driver or not c.reported or c.fee<=0:continue
  a.count+=1
  a.fee+=c.fee
  if c.get("surrendered",false):
   a.station_due+=c.fee
   continue
  a.stars=mini(3,a.stars+1+int(c.kind=="Pedestrian" or c.get("injured",0)>0)+int(c.left))
  a.report=c.at
 if a.stars>0:
  a.radius=18.+13.*a.stars
  if s.custody_time>=0.:a.phase="At station"
  elif pursuing:a.phase="Pursuit"
  elif desk.phase!="station" or search>0.:a.phase="Searching"
 elif a.station_due>0:a.phase="Due at station"
 return a

func _stand_down(desk):
 pursuing=false
 desk.pursuit=false
 desk.tailing=false
 last_seen=Vector3.INF
 previous=Vector3.INF
 drift=Vector3.ZERO
 moving_hold=0.
 next_round=0.
 contact=0.
 search=0.
 refresh=0.
 vehicle_warning=0.

func tick(g,s,dt):
 grace=maxf(0.,grace-dt)
 next_round=maxf(0.,next_round-dt)
 vehicle_warning=maxf(0.,vehicle_warning-dt)
 refresh-=dt
 search=maxf(0.,search-dt)
 pursuing=false
 var desk=s.station
 desk.pursuit=false
 if s.cases.open_cases.is_empty():
  _stand_down(desk)
  grace=0.
  return
 if s.custody_time>=0. or not is_instance_valid(desk.officer):
  contact=0.
  return
 var a=alert(s)
 if a.stars==0:
  _stand_down(desk)
  return
 # An old release is never a grace period for a different offense.
 grace=0.
 var player=g.actor.position
 var gap=player.distance_to(a.officer)
 var motor=g.mode in ["drive","jeep","moto","bike","bus","ride","cart"]
 var delta=player-previous if previous.is_finite() else Vector3.ZERO
 previous=player
 delta.y=0.
 if delta.length()>dt*36.:drift=Vector3.ZERO
 else:drift=drift.lerp(delta/maxf(.001,dt),1.-exp(-dt*5.))
 moving_hold=maxf(0.,moving_hold-dt)
 if motor and (absf(g.speed)>1.15 or drift.length()>1.4):moving_hold=1.15
 var moving=motor and moving_hold>0.
 if desk.returning or s.people.active(desk.officer):
  contact=0.
  return
 # An outstanding complaint stays actionable even after the first patrol
 # has finished its scene inspection and returned to the desk.
 if desk.phase=="station" and s.cases.assigned==-1 and (gap<=a.radius or next_round<=0.):
  for c in s.cases.open_cases:
   if c.driver and c.reported and not c.get("surrendered",false):
    s.cases.assigned=c.id
    s.cases.call_age=0.
    s.cases.scene_age=0.
    var destination=c.at if last_seen==Vector3.INF else last_seen
    desk.dispatch(g,player if gap<=a.radius else destination)
    next_round=95.
    break
 if gap>a.radius:
  desk.tailing=false
  contact=0.
  return
 if desk.phase not in ["scene","approach","driving","exiting","respond","boarding","collect"]:return
 pursuing=true
 search=8.
 last_seen=player
 next_round=95.
 # Stay on a motorist's tail until they actually stop. Route updates
 # target the road ahead, never a new chase waypoint every frame.
 if desk.phase in ["respond","boarding","collect","driving"]:
  desk.pursuit=true
  desk.follow(g,player,drift,moving)
  contact=0.
  return
 if desk.phase not in ["scene","approach"]:return
 if moving or gap>16. or (gap>7. and player.distance_to(a.jeep)>19. and g.road_distance(player.x,player.z)<6.):
  desk.mount_for_pursuit(g,player)
  contact=0.
  return
 if desk.phase=="approach" and desk.waypoints.size()>1:return
 var stop=1.55 if g.mode=="foot" else 3.45
 var flat=player
 flat.y=a.officer.y
 var target=flat.move_toward(a.officer,stop)
 var ray=PhysicsRayQueryParameters3D.create(a.officer+U*.82,target+U*.82,1|2|4)
 var wall=g.get_world_3d().direct_space_state.intersect_ray(ray)
 if wall:
  contact=0.
  return
 desk.pursuit=true
 desk.scene=player
 var distance=flat.distance_to(a.officer)
 if distance<=stop+.08 and desk.phase=="approach":
  desk.waypoints.clear()
  desk.at_scene=true
  desk._state("scene")
 elif distance>stop+(.58 if desk.phase=="scene" else .08):
  if refresh<=0. or desk.waypoints.is_empty():
   if not desk.local_call and desk.trail and desk.trail.back().distance_to(a.officer)>2.5:
    desk.trail.append(a.officer)
   if desk.waypoints.is_empty() or desk.waypoints.back().distance_to(target)>.28:desk.waypoints=[target]
   refresh=.15
   if desk.phase=="scene":
    desk.at_scene=false
    desk._state("approach")
 if g.mode in ["drive","jeep","moto","bike"] and gap<4.3 and absf(g.speed)<.33 and vehicle_warning<=0. and g.board.is_empty():
  g.message("Constable   ·   Park and step out to review the accident.",4.)
  vehicle_warning=9.
 if g.mode!="foot" or gap>2.55 or g.dialogue!="" or not g.board.is_empty() or s.people.active(g.actor):
  contact=0.
  return
 if contact==0. and g.left<=0.:g.message("Constable   ·   E to review the accident or surrender.",4.)
 contact+=dt
 if contact>8.:arrest(g,s)

func arrest(g,s):
 if g.mode!="foot" or s.custody_time>=0. or alert(s).stars==0:return
 # Record the outcome before the menu saves, even if the player reloads
 # before the release shot. The patrol returns after the cutscene.
 s.cases.surrender()
 _stand_down(s.station)
 s.custody_time=0.
 s.caption="Under arrest   ·   Kadavu police"
 fov=g.cam.fov
 frozen=g.jeep.freeze
 g.jeep.freeze=true
 g.actor.velocity=Vector3.ZERO
 g.hero.root.show()
 g.hero.root.position=g.actor.position
 g.dialogue=""
 g.hero.root.reset_physics_interpolation()

func cinematic(g,s,dt):
 s.custody_time+=dt
 var t=s.custody_time
 var desk=s.station
 var hero=g.hero
 var focus=hero.root.position+U*1.22
 if t<2.1:
  var forward=hero.root.position.direction_to(desk.officer.position)
  forward.y=0.
  if forward.length_squared()<.001:forward=Vector3.FORWARD
  hero.root.rotation.y=rotate_toward(hero.root.rotation.y,atan2(-forward.x,-forward.z),dt*5.)
  desk._actor(g,dt,0.,"talk")
  focus+=forward*.76
  g.cam.position=focus+U*.44+forward.cross(U)*(3.45-.23*t)
  g.cam.fov=44.
 elif t<6.1:
  # Look through the barred opening of the actual station.
  var cell=desk.BASE+Vector3(2.41,.035,-1.14)
  if hero.root.position.distance_to(cell)>.1:
   hero.root.position=cell
   hero.root.rotation=Vector3.ZERO
   hero.root.reset_physics_interpolation()
  s.caption="Kadavu lock-up   ·   Compensation remains due"
  focus=cell+U*1.34
  g.cam.position=desk.BASE+Vector3(2.65-.068*(t-2.),1.58,-3.42-.18*(t-2.))
  g.cam.fov=34.
 else:
  for c in s.cases.open_cases:
   if c.driver and c.reported:c.filed=true
  desk.recall(g)
  s.cases.assigned=-1
  grace=60.
  pursuing=false
  desk.pursuit=false
  s.custody_time=-1.
  s.caption=""
  g.jeep.freeze=frozen
  g.cam.fov=fov
  g.leave_vehicle(desk._floor(g,desk.entry+Vector3.FORWARD*.78))
  hero.root.position=g.actor.position
  # Release on the veranda facing the desk. Never inherit the roadside
  # camera bearing, which can place the lens inside a shutter or the cell.
  g.yaw=PI
  g.pitch=.08
  hero.root.rotation=Vector3(0.,g.yaw,0.)
  g.sight.mode=""
  g.update_camera(1.)
  g.cam.reset_physics_interpolation()
  hero.root.reset_physics_interpolation()
  g.finished("Released   ·   Unpaid accident reports remain at the desk.")
  return
 g.pose(hero,dt,0.)
 var lift=smoothstep(.3,1.2,t)*(1.-smoothstep(2.1,3.,t))
 for i in 2:
  hero.arms[i].rotation.x=.21+1.12*lift
  hero.fore[i].rotation.x=.36+.82*lift
 hero.head.rotation.x=-.33*smoothstep(1.1,3.35,t)
 g.finish_clothes(hero)
 g.cam.look_at(focus,U)
