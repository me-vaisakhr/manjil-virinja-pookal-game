extends RefCounted
const UP=Vector3.UP
const Hull=preload("res://separation.gd")

# Snapshot the streamed characters once for all traffic probes and wheel
# substeps. Refresh after the various schedule controllers have placed them.
var registry=preload("res://foot_traffic.gd").new()
var people=[]
var positions=[]
var rows=[]
var sampled=-1
var space=preload("res://walker_space.gd").new()

func resolve(g,dt):
 _collect(g)
 space.resolve(g,rows,dt)
 for i in rows.size():positions[i]=people[i].global_position

func _collect(g):
 sampled=Engine.get_physics_frames()
 rows=registry.collect(g)
 people.clear()
 positions.clear()
 for row in rows:
  people.append(row.root)
  positions.append(row.root.global_position)

func pedestrians(g):
 if sampled!=Engine.get_physics_frames():_collect(g)
 return positions

# Keep room for the other person's shoulder. Slide along contact rather
# than freezing lateral input, and always allow escape from a bad spawn.
static func slide(origin:Vector3,velocity:Vector3,centre:Vector3,radius:float,dt:float)->Vector3:
 if absf(origin.y-centre.y)>1.43:return velocity
 var delta=Vector2(origin.x-centre.x,origin.z-centre.z)
 var v=Vector2(velocity.x,velocity.z)
 var reach=radius+dt*v.length()
 if delta.length_squared()>reach*reach or delta.length_squared()<.000001:return velocity
 var n=delta.normalized()
 var inward=v.dot(n)
 if inward>=0.:return velocity
 var normal_room=maxf(0.,delta.length()-radius)/maxf(.0001,dt)
 if inward< -normal_room:
  v-=n*(inward+normal_room)
  velocity.x=v.x
  velocity.z=v.y
 return velocity

func walk(g,velocity:Vector3,dt:float)->Vector3:
 if velocity.x==0. and velocity.z==0.:return velocity
 var p=g.actor.position
 var own=.265 if g.hero.profile.child else .303
 for i in range(1,g.cast.size()):
  var who=g.cast[i]
  if not who.root.visible:continue
  var other=who.root.global_position
  if p.distance_squared_to(other)>3.6:continue
  var r=.245 if who.profile.child else .304
  velocity=slide(p,velocity,other,own+r,dt)
 var nearby=pedestrians(g)
 for i in nearby.size():
  if p.distance_squared_to(nearby[i])<3.6:
   velocity=slide(p,velocity,nearby[i],own+(.245 if rows[i].child else .304),dt)
 if "fauna" in g:velocity=g.fauna.slide(p,velocity,own,dt)
 if p.distance_squared_to(g.bicycle.position)<4.6:
  var local=g.bicycle.to_local(p)
  var closest=g.bicycle.to_global(Vector3(0.,0.,clampf(local.z,-.83,.83)))
  velocity=slide(p,velocity,closest,.488,dt)
 return velocity

func stop_jeep(g,dt):
 var j=g.jeep
 var current=Hull.flat(j.position)
 var course=atan2(j.basis.z.x,j.basis.z.z)
 var last=Hull.axis(course)
 var axis=Hull.axis(course+j.angular_velocity.y*dt)
 var next=Hull.flat(j.position+j.linear_velocity*dt)
 if current.distance_squared_to(next)<.000001:
  if absf(j.engine_force)<.1:return
  next=current+Hull.flat(j.basis.z)*signf(j.engine_force)*.026
 var obstacles=[]
 for i in range(1,g.cast.size()):
  var person=g.cast[i]
  if g.passengers.chosen and g.passengers.chosen.kind=="jeep" and g.passengers.chosen.m.root==person.root:continue
  if person.root.visible and not person.get("ride_active",false) and person.root.global_position.distance_squared_to(j.position)<14.:
   obstacles.append(person.root.global_position)
 for animal in g.paws:
  if animal.collision_layer!=0 and animal.position.distance_squared_to(j.position)<13.:obstacles.append(animal.position)
 if g.yard_dog.position.distance_squared_to(j.position)<14.:obstacles.append(g.yard_dog.position)
 var blocked="fauna" in g and g.fauna.blocks(next,axis,Vector2(.905,1.92),current,last)
 for at in pedestrians(g):
  if at.distance_squared_to(j.position)<14.:obstacles.append(at)
 for at in obstacles:
  if Hull.blocks(next,axis,Vector2(.905,1.92),Hull.flat(at),Vector2.RIGHT,Vector2(.33,.33),current,last,.05):
   blocked=true
   break
 if blocked:
  if g.get("incidents") and g.incidents.jeep_walker(g,current,last,next,axis):return
  j.linear_velocity=UP*j.linear_velocity.y
  j.angular_velocity.y=0.
  j.engine_force=0.
  j.brake=49.
  g.car_velocity=0.
  if g.left<=0.:g.message("Give way   ·   Path occupied",1.35)
