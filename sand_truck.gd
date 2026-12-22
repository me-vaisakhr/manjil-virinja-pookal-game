extends RefCounted
# The two yards share a single physical lorry. The crew controls when the
# driver leaves. Traffic, including other cars' swept hulls, owns each metre.
const Roads=preload("res://circuits.gd")
const RIVER=Vector2(4.6,106.)
# The level stretch north of Kadavu Krishna Temple leaves the full width
# of the residence approach and the temple's side gate open.
const SITE=Vector2(-26.,165.)
# Before the site moved, saves stored metres travelled but no leg length.
const OLD_LENGTH={"site":118.504707,"river":136.776154}
const DRIVER="Sukumaran"
# Pivot locations of the lorry's outer wheels, relative to its chassis.
const FRONT=2.464
const BACK=1.53
const TRACK=.874
# A permanent goods service in the night roster. The shift pauses in either
# yard, so the roster must never retire or respawn this vehicle elsewhere.
const FREIGHT_LANE=19

var car={}
var stop:String:
 get:return car.duty.bay.id if car.duty.state=="handling" else "road"
var active:bool:
 get:return car.duty.active
 set(value):
  car.duty.active=value
  if not value:car.vel=0.

func setup(g):
 var river=_leg(g,false)
 var site=_leg(g,true)
 var state=g.rng.state
 car=g.spawn_traffic(2,FREIGHT_LANE,river.path,river.d)
 g.rng.state=state
 car.driver=DRIVER
 car.manifest="sand"
 car.sand_run=true
 car.region="Kadavu sand works"
 car.target=8.7
 car.finishing=false
 car.duty={"state":"handling","active":true,"stops":[river,site],"bay":river,"done":0,"loaded":false}
 # Keep passenger pickups and unrelated drivers out of both work areas.
 g.traffic_brain.jobs.bays.append_array(car.duty.stops)
 restore(g,{})

# Each leg starts and ends parallel to the working platforms. Between the
# two entrances, use the same left-hand lane normals as district traffic.
# A forward half-circle turns the cab to face out without a pose jump.
static func _leg(g,outbound):
 var path=Curve3D.new()
 path.bake_interval=.28
 var from=RIVER if outbound else SITE
 var to=SITE if outbound else RIVER
 var dir=1. if outbound else -1.
 var turn_z=to.y+(2. if outbound else -10.)
 # At the building site the lorry must wait in its own lane. A fixed
 # radius puts the cab in oncoming traffic before the give-way line.
 var start_x=Roads._lane(g,false,2,turn_z,dir,Roads.OFFSET).x if outbound else to.x-14.
 var radius=absf(start_x-to.x)*.5
 var run=absf(turn_z-from.y)
 for i in roundi(run*2.):
  var d=.5*i
  var lane=Roads._lane(g,false,2,from.y+d*dir,dir,Roads.OFFSET)
  var p=Vector2(from.x,from.y+d*dir).lerp(lane,smoothstep(3.,20. if outbound else 30.,d))
  p=p.lerp(Vector2(start_x,from.y+d*dir),1.-smoothstep(0.,14. if outbound else 19.,run-d))
  Roads._point(g,path,p)
 Roads._point(g,path,Vector2(start_x,turn_z))
 var turn=path.get_baked_length()
 for i in range(1,81):
  var a=i*PI/80.
  Roads._point(g,path,Vector2(start_x,turn_z)+Vector2(cos(a)-1.,sin(a))*radius*dir)
 for i in range(1,roundi(absf(turn_z-to.y)*2.)+1):
  Roads._point(g,path,Vector2(to.x,turn_z-i*dir*.5))
 var d=path.get_baked_length()
 var at=g.traffic_brain.pose({"path":path,"plan":{},"loop":false},d)
 return {"id":"site" if outbound else "river","path":path,"d":d,"turn":turn,
  "title":preload("res://places.gd").nearest(g,to),"pos":ground(g,at).origin}

func set_load(g,level):
 g.traffic_brain.jobs.set_load(car,"sand",clampi(level,0,5))
 car.duty.loaded=car.course>0

func depart():
 if stop=="road" or not active:return false
 var job=car.duty
 job.bay=job.stops[1 if stop=="river" else 0]
 car.path=job.bay.path
 car.d=0.
 car.recorded=0.
 car.next_scan=0.
 job.state="travel"
 return true

# Wait on the shoulder before merging, and again on the near side before
# steering across the opposing lane. A through driver needs time to clear
# the full turning circle, even when only the tail is still on the road.
static func _give_way(g,c,merging):
 var brain=g.traffic_brain
 var me=brain.by_body.get(c.body)
 if not me:return false
 var dir=1. if c.duty.bay.id=="site" else -1.
 for other in brain.neighbours(me,64.):
  if other.person or g.road_distance(other.p.x,other.p.y)>3.35:continue
  var toward=dir*other.x.x*other.speed*(-1. if other.role=="bus" else 1.)
  var gap=dir*(other.p.y-me.p.y)
  if merging:
   if toward>.1 and gap<9. and gap> -other.h.y-toward*3.6:return true
  elif toward<-.1 and gap> -other.h.y-1. and gap<other.h.y+12.-toward*4.7:
   return true
 return false

static func request(g,c,goal):
 var job=c.duty
 if not job.active or job.state=="handling":return 0.
 var remaining=job.bay.d-c.d
 if remaining<=.0001 and absf(c.vel)<.2:
  c.vel=0.
  job.state="handling"
  job.done+=1
  return 0.
 if c.d<.02 and _give_way(g,c,true):return 0.
 var approach=job.bay.turn-c.d
 if approach>0. and approach<18. and _give_way(g,c,false):
  remaining=minf(remaining,maxf(0.,approach-2.))
 var limit=4. if approach<2. or c.d<15. else goal
 return minf(goal,minf(limit,sqrt(3.8*remaining)))

static func describe(c):
 var job=c.duty
 var river=job.bay.id=="river"
 var parked=job.state=="handling"
 var action="Load river sand" if river else "Unload at the building site"
 var drive="Return to the river" if river else "Deliver sand to the building site"
 var onward="Deliver sand to the building site" if river else "Return to the river"
 var current=action if parked else drive
 if not job.active:current="Off duty"
 return {"now":current,"next":onward if parked else action,"destination":job.bay.pos,
  "completed":job.done,"place":job.bay.title,"action":action,"remaining":maxf(0.,job.bay.d-c.d)}

# Fit both axles to the approach slopes. A centreline pitch alone leaves
# the downhill tyres hanging over the verge on the construction entrance.
static func ground(g,t):
 var p=t.origin
 var x=t.basis.x
 var z=Vector3(-x.z,0.,x.x)
 var back=p-z*BACK
 var front=p+z*FRONT
 var a=g.tyre_height(back.x-x.x*TRACK,back.z-x.z*TRACK)
 var b=g.tyre_height(back.x+x.x*TRACK,back.z+x.z*TRACK)
 var u=g.tyre_height(front.x-x.x*TRACK,front.z-x.z*TRACK)
 var v=g.tyre_height(front.x+x.x*TRACK,front.z+x.z*TRACK)
 var rise=(u+v-a-b)*.5/(FRONT+BACK)
 var slope=(b+v-a-u)*.25/TRACK
 t.origin.y=(a+b)*.5+BACK*rise+.49
 t.basis=Basis(x,Vector3.UP,z)*Basis(Vector3.RIGHT,-atan(rise))*Basis(Vector3.BACK,atan(slope))
 return t

func save_data():
 return {"to":car.duty.bay.id,"parked":stop!="road","d":car.d,"length":car.duty.bay.d,"speed":car.vel,"active":active,
  "level":car.course,"done":car.duty.done,"angle":car.angle,"plan":car.plan.duplicate()}

func restore(g,data):
 var job=car.duty
 job.bay=job.stops[1 if data.get("to")=="site" else 0]
 job.state="handling" if data.get("parked",true) else "travel"
 job.done=maxi(0,int(data.get("done",0)))
 active=data.get("active",true)
 car.path=job.bay.path
 var length=float(data.get("length",OLD_LENGTH[job.bay.id]))
 var rerouted=not is_equal_approx(length,job.bay.d)
 var distance=float(data.get("d",0.))
 # Preserve progress on the shorter leg. Old overtaking offsets refer to
 # absolute distances on the previous road and cannot be replayed here.
 if rerouted and length>0.:distance*=job.bay.d/length
 car.d=job.bay.d if stop!="road" else clampf(distance,0.,job.bay.d)
 car.vel=clampf(float(data.get("speed",0.)),0.,car.target) if active and stop=="road" else 0.
 if rerouted:car.vel=minf(car.vel,sqrt(3.8*(job.bay.d-car.d)))
 car.angle=float(data.get("angle",0.))
 car.wheel_pose_valid=false
 g.traffic_brain.reset(car)
 var plan=data.get("plan",{})
 if not rerouted and stop=="road" and plan is Dictionary and plan.has_all(["from","taper","exit","end","shift"]):car.plan=plan.duplicate()
 car.recorded=car.d
 car.body.transform=ground(g,g.traffic_brain.pose(car,car.d))
 car.collider.global_transform=car.body.global_transform
 set_load(g,int(data.get("level",0)))
