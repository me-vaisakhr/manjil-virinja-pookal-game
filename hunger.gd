extends RefCounted
# The shop has a single bench set aside for people on errands. A reservation
# interrupts an existing journey. Rejoin at the same point when finished.
const Food=preload("res://refreshments.gd")
const Dining=preload("res://dining.gd")
const Jobs=preload("res://pedestrian_jobs.gd")
const CRAFT=preload("res://craft.gd")
const U=Vector3.UP
const FULL={"puttu":235.,"appam":204.,"meals":250.,"dosa":215.,"idli":194.,"pazhampori":134.,"banana":113.,"biscuit":90.,"murukku":103.,"unda":111.}
const NAMES={"puttu":"puttu and kadala","appam":"appam and stew","meals":"rice and sambar","dosa":"dosa","idli":"idli","pazhampori":"pazhampori","banana":"a banana","biscuit":"a biscuit","murukku":"murukku","unda":"an unda"}
var guest={}
var aisle_busy=false
var queue=[]
var lunches=[]
var food=Food.new()
var seat={}
var approach=[]
var path=[]
var route_index=0
var pause=0.
var stage_time=0.
var booster
var age=0.
var last_request=0.
var prior_time=-1.

func setup(g):
 seat=g.cafe_layout.seats[1]
 approach=g.cafe_layout.customer_route.duplicate()
 approach.append(seat.side)
 # A folded coir cushion keeps shorter children level with the table.
 var c=CRAFT.new()
 for i in 4:c.box(U*(i*.25+.125),Vector3(.335,.244,.28),Color("92603c") if i%2 else Color("c89454"))
 booster=c.flush(g)
 booster.hide()
 booster.rotation.y=seat.yaw
 booster.position=seat.seatTop
 prior_time=_clock(g)
 for w in g.routines.regulars:_need(g,w)

func _clock(g):
 return g.day*1440.+g.mins

func _need(g,w):
 # A meal buys minutes of satiety; short breaks keep a household visitor
 # going less long than a full plate. Repeating errands never reset this.
 var regional=w.get("regional",false)
 if w.get("meal_day",-1)!=g.day:
  w.meal_day=g.day
  var initial=0.
  if not regional and g.flags.get("last_meals") is Dictionary:
   var stamp=g.flags.last_meals.get(w.who,0.)
   if stamp is float or stamp is int:initial=stamp
  var seed0=posmod(hash([w.who,w.get("town",0),g.day]),141)
  # People living away from Kadavu have distributed mealtimes and carry
  # food. The first round of the two regulars is their breakfast stop.
  var first=g.mins+(seed0-42.) if regional else 321.+seed0
  if not regional and w.who=="Suma":first=317.
  if not regional and w.who=="Mary":first=395.
  if w.m.profile.child:first=871.+fmod(seed0,34.)
  w.next_meal=initial if initial>0. and initial>=_clock(g)-720. else g.day*1440.+first
  w.ate=""
  w.meal_cooldown=0.
 w.hunger=clampf(60.+(_clock(g)-w.next_meal)*.29,0.,100.)
 return w.hunger>=60. and w.meal_cooldown<=age

func _fed(g,w,id):
 w.ate=id
 w.next_meal=_clock(g)+FULL.get(id,93.)+posmod(hash([w.who,g.day,id]),25)
 w.hunger=clampf(60.+(_clock(g)-w.next_meal)*.29,0.,100.)
 if not w.get("regional",false):
  if not g.flags.get("last_meals") is Dictionary:g.flags.last_meals={}
  g.flags.last_meals[w.who]=w.next_meal

func _choose(g,w):
 var items=["meals"]
 if g.mins<660.:
  if int(g.day)%3==2:items.append("puttu" if w.who=="Mary" else "appam")
  items.append_array(["idli" if w.who=="Suma" else "dosa","dosa","idli"])
 if w.m.profile.child:items.append_array(["banana","pazhampori","biscuit"])
 elif w.who=="Mary":items.append_array(["pazhampori","murukku"])
 else:items.append_array(["unda","banana"])
 items.append_array(["biscuit","banana","pazhampori","murukku","unda"])
 for id in items:
  if g.cafe.available(g,id):return id
 return ""

func _jobs(w,stage,action,after):
 if stage!="queue" and stage!=w.get("meal_stage",""):stage_time=0.
 w.meal_stage=stage
 w.meal_action=action
 w.meal_next=after

func _resume(w):
 if not w.get("regional",false) and w.index+1<w.plan.size():return "Walk to "+w.plan[w.index+1].place
 return "Continue the errand"

func _active(w):
 return w.has("m") and w.m.root.visible and not w.get("abode",false)

func _clear(w):
 w.meal_stage=""
 w.meal_cooldown=age+20.
 if w.has("m"):
  w.m.head.rotation=Vector3.ZERO
  w.m.holding_cup=false
  w.m.grounded=[null,null]
 if w.get("regional",false):return
 w.service=""
 if w.get("working",false) and w.plan[w.index].act!="field":w.elapsed=maxf(w.elapsed,w.plan[w.index].time)

func _finish(g,cancel=false):
 if guest.is_empty():return
 if cancel and g.cafe.npc_busy(guest.m):g.cafe.cancel_npc(g,guest.m)
 _clear(guest)
 guest={}
 aisle_busy=false
 path=[]
 pause=0.
 if is_instance_valid(booster):booster.hide()

func eating(m):
 if guest.is_empty() or guest.m.root!=m.root:return
 _jobs(guest,"eat","Eating "+NAMES[guest.dish],"Return the plate")

func served(g,m,id):
 if guest.is_empty() or guest.m.root!=m.root or guest.get("meal_stage","") not in ["order","eat"]:return
 _fed(g,guest,id)
 _jobs(guest,"rest","Finishing "+NAMES.get(id,id),_resume(guest))

func _queue(g,w):
 var dish=_choose(g,w)
 if dish=="":return
 w.dish=dish
 w.joined=age
 w.meal_target=seat.pos
 w.meal_place="Tea shop"
 w.service="DONE" # Fold an open umbrella before entering.
 _jobs(w,"queue","Waiting for the bench","Order "+NAMES[dish])
 queue.append(w)

func _start(g,w):
 guest=w
 w.prev_point=w.m.root.position
 path=[w.prev_point]
 # Walk along the outer edge of the veranda, past the two pillars and
 # the open counter. Only cross the step profile at the actual entrance.
 var edge=approach[0]
 if absf(edge.z-w.prev_point.z)>.1:
  path.append(Vector3(edge.x+.06,g.surface_height(edge.x+.06,w.prev_point.z)+.018,w.prev_point.z))
 path.append_array(approach)
 route_index=1
 pause=0.
 aisle_busy=true
 _jobs(w,"enter","Walking to the bench","Order "+NAMES[w.dish])

func _return(w):
 path.reverse()
 route_index=1
 w.meal_target=w.prev_point
 pause=0.
 _jobs(w,"exit","Leaving the chayakada",_resume(w))

func _clear_route(g):
 # A stationary player standing between a wall and a bench has priority.
 # Never reserve the shared aisle while its doorway or passage is blocked.
 var p=g.actor.global_position
 for i in range(1,approach.size()):
  var q=Geometry3D.get_closest_point_to_segment(p,approach[i-1],approach[i])
  if Vector2(p.x-q.x,p.z-q.z).length_squared()<.58*.58:return false
 return true

func _blocking(g,m,p,q):
 var people=[g.actor.global_position,g.cast[1].root.global_position]
 for other in g.walker:
  if other.m.root!=m.root and other.m.root.visible:people.append(other.m.root.global_position)
 var from=Vector2(p.x,p.z)
 var to=Vector2(q.x,q.z)
 for point in people:
  var at=Vector2(point.x,point.z)
  if to.distance_squared_to(at)<.565*.565 and to.distance_squared_to(at)<from.distance_squared_to(at):return true
 return not g.traffic_brain.cross_safe(p,q)

func _walk(g,w,dt):
 var m=w.m
 var root=m.root
 var p=root.global_position
 var v=path[route_index]-p
 var a=atan2(-v.x,-v.z)
 root.rotation.y=rotate_toward(root.rotation.y,a,dt*5.4)
 var turn=absf(angle_difference(root.rotation.y,a))
 var rate=clampf(w.speed*1.2,1.05,1.41)*(1.-smoothstep(.32,1.31,turn))
 var step=p.move_toward(path[route_index],dt*rate)
 if _blocking(g,m,p,step):
  pause+=dt
  if pause>1.6:w.meal_action="Waiting for room to pass"
  if pause>3.25 and w.meal_stage=="enter":
   path.resize(route_index)
   path.append(p)
   _return(w)
  elif pause>3.25 and w.meal_stage=="exit":
   # A door can remain occupied indefinitely. Release the reservation
   # while waiting, and reacquire once the waiter is clear.
   aisle_busy=false
  g.pose(m,dt,0.)
  return
 if not aisle_busy and g.waiter.state!="idle":
  g.pose(m,dt,0.)
  return
 aisle_busy=true
 pause=0.
 w.meal_action="Walking to the bench" if w.meal_stage=="enter" else "Leaving the chayakada"
 root.global_position=step
 g.pose(m,dt,step.distance_to(p)/maxf(dt,.0001))
 if step.distance_squared_to(path[route_index])>.00004:return
 route_index+=1
 if route_index<path.size():return
 if w.meal_stage=="exit":_finish(g)
 else:
  _jobs(w,"sit","Sitting down","Order "+NAMES[w.dish])
  aisle_busy=false

func _seated(g,w,dt,t):
 var m=w.m
 var s=m.root.scale.y
 var rise=maxf(0.,.315-.35*s)
 if rise<.012:rise=0.
 var top=seat.seatTop+U*rise
 booster.visible=rise>.002
 booster.scale.y=maxf(.001,rise)
 var lower=smoothstep(.13,.95,t)
 var across=smoothstep(.14,.86,t)
 m.root.global_position=seat.side.lerp(seat.pos,across)+U*(top.y-seat.pos.y)*lower
 m.root.rotation.y=seat.yaw
 g.pose(m,dt,0.,2)
 if t<1.:
  var angle=-.21*sin(lower*PI)
  m.body.rotation.x+=angle
  m.body.position=U*lerpf(.75,.101,lower)-m.body.basis*U*.79
  for i in 2:
   var local=Vector3((2*i-1)*.105*s,.057*s,-.343*s*lower)
   var ankle=seat.side.lerp(seat.pos,across)+Basis(U,seat.yaw)*local
   ankle.y+=lower*maxf(0.,top.y-seat.pos.y-.342*s)
   g.plant(m,i,ankle,-m.root.global_basis.z)
 # Blend to the table rest without snapping the fingers from the lap.
 if lower>=.95:Dining.rest_table(g,m,seat.plate)
 elif lower>.17:
  var bones=m.arms+m.fore+m.hands
  var old=[]
  for bone in bones:old.append(bone.basis)
  Dining.rest_table(g,m,seat.plate)
  for i in bones.size():bones[i].basis=old[i].slerp(bones[i].basis,smoothstep(.17,.95,lower))
 g.finish_clothes(m)
 if w.meal_stage not in ["eat","rise"]:
  var v=g.cast[1].root.global_position-m.root.global_position
  m.head.rotation=Vector3(-.12,clampf(angle_difference(seat.yaw,atan2(-v.x,-v.z)),-.58,.58),0.)

func _dine(g,dt):
 var w=guest
 if not _active(w) or w.get("meal_stage","")=="":
  _finish(g,true)
  return
 stage_time+=dt
 match w.meal_stage:
  "enter","exit":
   _walk(g,w,dt)
  "sit":
   _seated(g,w,dt,minf(1.,stage_time/.96))
   if stage_time>=.96:_jobs(w,"waiting","Waiting for Rajan","Order "+NAMES[w.dish])
  "waiting":
   _seated(g,w,dt,1.)
   w.dish=_choose(g,w)
   if w.dish=="" or stage_time>80.:
    _jobs(w,"rest","The kitchen is busy",_resume(w))
   elif g.cafe.request_npc(g,w.m,w.dish):
    _jobs(w,"order","Ordering "+NAMES[w.dish],"Wait for Rajan to serve")
    last_request=age
  "order","eat":
   _seated(g,w,dt,1.)
   if not g.cafe.npc_busy(w.m) or age-last_request>108.:
    if g.cafe.npc_busy(w.m):g.cafe.cancel_npc(g,w.m)
    _jobs(w,"rest","Waiting for room to leave",_resume(w))
   elif w.meal_stage=="order" and g.waiter.state in ["kitchen","carry","picking","placing","prep_walk"]:
    w.meal_action="Waiting for "+NAMES[w.dish]
    w.meal_next="Eat "+NAMES[w.dish]
  "rest":
   _seated(g,w,dt,1.)
   if stage_time>1.85 and g.waiter.state=="idle" and _clear_route(g):
    aisle_busy=true
    _jobs(w,"rise","Getting up",_resume(w))
  "rise":
   _seated(g,w,dt,1.-minf(1.,stage_time/.92))
   if stage_time>=.92:
    booster.hide()
    _return(w)

func _packed(g,w,room):
 var id="banana" if g.mins<900. or posmod(hash([w.who,g.day,w.get("town",0)]),2)==0 else "pazhampori"
 var model=food.make(w.m.root,id)
 var diner=Dining.new()
 if not diner.begin(g,w.m,model,id,false,true):
  model.queue_free()
  return
 w.meal_place=room
 w.meal_target=w.m.root.global_position
 w.meal_action="Eating "+NAMES[id]+" from home"
 w.meal_next=_resume(w)
 w.meal_stage="packed"
 lunches.append({"w":w,"m":w.m,"id":id,"diner":diner,"model":model,"at":w.meal_target})

func _breaks(g,dt):
 for item in lunches.duplicate():
  var w=item.w
  var m=item.m
  var interrupted=g.raining or not _active(w) or w.get("meal_stage","")!="packed" or m.root.global_position.distance_squared_to(item.at)>.018
  if interrupted:
   item.diner.cancel()
  else:
   if not w.get("regional",false):g.pose(m,dt,0.)
   if m.has("errand_prop"):m.errand_prop.hide()
   item.diner.tick(g,dt)
   if item.diner.active:continue
   _fed(g,w,item.id)
  item.model.hide()
  item.model.queue_free()
  _clear(w)
  lunches.erase(item)

func tick(g,dt):
 age+=dt
 var jump=_clock(g)<prior_time or _clock(g)-prior_time>10.
 prior_time=_clock(g)
 _breaks(g,dt)
 if jump and not guest.is_empty():_finish(g,true)
 if not guest.is_empty():_dine(g,dt)
 for w in queue.duplicate():
  if jump or not _active(w) or w.get("meal_stage","")!="queue" or age-w.joined>200. or not g.shops.is_open("CHAYA",g.mins):
   _clear(w)
   queue.erase(w)
   continue
  var v=approach[0]-w.m.root.global_position
  w.m.root.rotation.y=rotate_toward(w.m.root.rotation.y,atan2(-v.x,-v.z),dt*2.6)
  g.pose(w.m,dt,0.)
 if guest.is_empty() and queue and g.waiter.state=="idle" and _clear_route(g) and g.cafe.can_share():
  _start(g,queue.pop_front())
 for w in g.walker:
  if w.get("meal_stage","")!="" or not _active(w) or not _need(g,w):continue
  if w.get("regional",false):
   var task=w.tasks[Jobs.district_index(w,w.phase)]
   if w.phase>=task.arrival and task.finish-w.phase>9.9 and not g.raining and w.m.root.global_position.distance_to(g.actor.global_position)<43.:
    _packed(g,w,task.place)
   continue
  if not w.get("working",false):continue
  var s=w.plan[w.index]
  if s.place in ["Tea shop","Tea shop lane"] and w.service not in ["BREW","DRINK"] and g.shops.is_open("CHAYA",g.mins):
   _queue(g,w)
  elif not w.west and not g.raining and w.elapsed>1. and s.time>=7. and s.until<0. and not w.m.get("holding_cup",false):
   # Finish surveying the field and stand upright before taking food
   # out. Pause the clock here so the departure turn still follows.
   if s.act=="field" and (s.time-w.elapsed>1. or w.has("field_turn") or w.m.get("attention",0.)>.05):continue
   _packed(g,w,s.place)
