extends RefCounted
const Rooms=preload("res://house_rooms.gd")
const Talk=preload("res://family_talk.gd")
const Needs=preload("res://family_needs.gd")
const Day=preload("res://family_day.gd")
const Home=preload("res://family_home.gd")
const Cast=preload("res://family_cast.gd")
const Paths=preload("res://family_paths.gd")
const Work=preload("res://family_work.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const CENTRE=Vector3(0,.354,-.34)
const PEOPLE=[
 ["Thankamma",8],["Kesavan",4],["Khadeeja",12],["Varghese",1],
 ["Mariyamma",18],["Narayanan",16],["Rukmini",2],["Devassy",15],
 ["Amina",5],["Balakrishnan",11],["Vimala",17],["Mustafa",3],["Elsy",6]]
# Abbreviate the family house name as on a local name board.
const INITIALS=["A","B","C","D","E","G","I","J","K","M","N","P","R","S","T","V"]
var encounters=preload("res://neighbour_life.gd").new()
var commutes=preload("res://commutes.gd").new()
var travel=preload("res://market_travel.gd").new()
var budget=preload("res://household_budget.gd").new()
var families=[]
var pupils={}
var home=Home.new()
var cast=Cast.new()
var paths=Paths.new()
var work=Work.new()
var prepared=0
var streets={}
var watching=[]
var visible=[]
var visiting=[]
var scan_streets=true
var last_day=-1
var warmed=-1
const PORCH=Vector3(0.,.35,2.565)
var houses=[]
var map={}
var district={}
var changes={}
var loaded={}
var world
var near=[]
const Windows=preload("res://house_windows.gd")
var rooms=Rooms.new()
var kitchen=preload("res://domestic_kitchen.gd").new()
var focus
var clock=0.
var scan=Vector3.INF
var last_minute=-1.
var steam:Node3D
var fire:MeshInstance3D

# Only the nearest occupied kitchen needs a hearth effect. Reuse the
# existing textures and geometry, including when crossing between plots.
func _hearth(g,h):
 if h==null:
  if fire:
   fire.hide()
   steam.hide()
  return
 if not fire:
  fire=g.stove_flame.duplicate(0)
  g.add_child(fire)
  steam=g.waiter.kitchen.steam[0].duplicate(0)
  g.add_child(steam)
 fire.show()
 fire.transform=h.frame*Transform3D(Basis(U,-h.k*PI*.5),Vector3(h.k*3.032,.593,-1.102))
 fire.scale=Vector3(.76,.79+.088*sin(12.*clock),.88)
 preload("res://kitchen.gd").vapour_at(steam,h.frame*Vector3(h.k*3.51,1.334,-1.102),.88,clock)

func setup(g):
 world=g
 var serial=0
 for i in g.house_sites.size():
  var plan=g.VILLAGE_PLAN[i]
  var player=i==1
  if not player and plan.size()>4:continue
  var frame=Transform3D(Basis(U,plan[2]*PI*.5),g.house_sites[i])
  var h=_house(i,frame,player,serial)
  if not player:serial+=1
  rooms.furnish(g,h)
  houses.append(h)
 # Regional homes share the three exterior meshes in scenery. Keep only
 # a distant leaf on the facade until a player approaches its grid cell.
 for j in g.frontages.size():
  var f=g.frontages[j]
  if not f.get("regional",false) or f.kind!="house":continue
  var rot=Basis(U,atan2(f.forward.x,f.forward.z))
  var frame=Transform3D(rot,f.center+U*.245)
  var h=_house(1000+j,frame,false,serial%PEOPLE.size())
  h.who=INITIALS[(serial/PEOPLE.size()+(serial%PEOPLE.size())*5)%INITIALS.size()]+". "+h.who
  serial+=1
  h.proxy=rooms.distant_door(g,frame)
  h.key="%d,%d"%[roundi(f.center.x*10.),roundi(f.center.z*10.)]
  var cell=_cell(f.center)
  if not map.has(cell):map[cell]=[]
  map[cell].append(h)
  district[h.key]=h
 for h in houses:
  if not h.player:families.append(h)
 var regional=district.values()
 regional.sort_custom(func(a,b):return a.frame.origin.distance_squared_to(g.school.ENTRANCE)<b.frame.origin.distance_squared_to(g.school.ENTRANCE))
 families.append_array(regional)
 var teak=Windows.timber(g,Windows.TEAK)
 for j in families.size():
  var h=families[j]
  h.windows=Windows.new()
  h.windows.mount(g,h.frame,g.home_windows.batch.mesh if h.index%3==1 else teak)
  Day.assign(h,j)
  h.inside=false
  h.prepared=false
  h.active=false
  for a in h.family:
   a.id=g.social.id_for_member(h,a)
   a.trait=g.social.personality(a.id)
   a.mood="neutral"
   if a.pupil>=0:pupils[a.pupil]=a

 budget.setup(families)

func start(g):
 paths.setup(g)
 travel.setup(g)
 commutes.setup(g)

# Bucket the roads as well as the houses. A walker remains visible when
# followed around a bend after their home has streamed out of view.
func _prepare(g,h):
 if h.prepared:return
 h.prepared=true
 var cells={}
 for a in h.family:
  if a.elder:continue
  var kind="school" if a.pupil>=0 else ("bus" if a.child else "work")
  a.trip=paths.route(g,h,kind,a.slot)
  for p in a.trip.points:cells[_cell(p)]=true
 h.gate=h.family[0].trip.gate
 for cell in cells:
  if not streets.has(cell):streets[cell]=[]
  streets[cell].append(h)
  var d=cell-_cell(g.actor.position)
  if absi(d.x)<=1 and absi(d.y)<=1:scan_streets=true

func _release(a):
 if not a.m:return
 encounters.interrupt(a)
 a.m.root.hide()
 a.m.root.queue_free()
 a.m=null
 a.tool=null
 a.tool_kind=""
 a.last=-1.
 a.greet=0.
 a.queue.clear()

func _watch(g):
 scan_streets=false
 var next=[]
 for h in watching:h.active=false
 var cell=_cell(g.actor.position)
 for x in [-1,0,1]:
  for z in [-1,0,1]:
   for h in streets.get(cell+Vector2i(x,z),[]):
    if h.active:continue
    next.append(h)
    h.active=true
 for h in watching:
  if not h.active:
   for a in h.family:
    if not a.has("errand") and not a.has("commuting") and not a.has("event_guest"):_release(a)
 watching=next

static func _cell(pos):
 return Vector2i(floori(pos.x/32.),floori(pos.z/32.))

static func _house(i,frame,player,serial):
 var h={"index":i,"frame":frame,"k":1. if i%2 else -1.,"player":player,"doors":[],
  "trim":[Color("91634a"),Color("39706a"),Color("985340")][i%3],"light":-1,"auto_close":false}
 if not player:
  h.who=PEOPLE[serial][0]
  h.preset=PEOPLE[serial][1]
 return h

func _load(h):
 var interior=StaticBody3D.new()
 interior.name="Neighbour • "+h.who
 world.add_child(interior)
 Rooms.walls(interior,h.frame)
 rooms.furnish(interior,h)
 h.proxy.hide()
 loaded[h.key]=interior
 _apply(world,h,changes.get(h.key,{}))

func _unload(h):
 h.proxy.transform=h.doors[2].leaf.transform
 h.proxy.show()
 _remember(h)
 loaded[h.key].queue_free()
 loaded.erase(h.key)
 h.doors.clear()
 h.lamp=null

func _scan(p):
 if scan.distance_squared_to(p)<2.25:return
 if _cell(scan if scan.is_finite() else p)!=_cell(p):scan_streets=true
 scan=p
 for h in near:
  if p.distance_squared_to(h.frame.origin)<22.*22. or h.player:continue
  h.lamp.hide()
  home.clear(h)
  h.inside=false
  if h.prepared:
   h.gate.family_crossing=false
   if h.gate.get("auto_close",false):
    h.gate.auto_close=false
    h.gate.open=false
    if not world.gates.moving.has(h.gate):world.gates.moving.append(h.gate)
  if h.has("proxy"):_unload(h)
 near.clear()
 for h in houses:
  if p.distance_squared_to(h.frame.origin)<22.*22.:near.append(h)
 var cell=_cell(p)
 for x in [-1,0,1]:
  for z in [-1,0,1]:
   for h in map.get(cell+Vector2i(x,z),[]):
    if p.distance_squared_to(h.frame.origin)>=22.*22.:continue
    if not loaded.has(h.key):_load(h)
    near.append(h)

 for h in near:
  if not h.player:h.inside=true

static func _in_door(d,pos):
 var q=d.frame.affine_inverse()*pos
 return absf(q.z)<.43 and absf(q.x)<.94 and absf(q.y)<1.7

func _remember(h):
 var key=h.get("key",str(h.index))
 var doors=h.doors.map(func(d):return d.open)
 if h.auto_close and doors.size()>2:doors[2]=false
 var panes=[] if h.player else h.windows.snapshot()
 if h.light<0 and doors==[true,true,false] and not panes.has(false):changes.erase(key)
 else:changes[key]={"doors":doors,"light":h.light,"shutters":panes}

func snapshot():
 for h in houses:_remember(h)
 for key in loaded:_remember(district[key])
 return changes.duplicate(true)

func _apply(g,h,row):
 if not row is Dictionary:return
 var doors=row.get("doors",[])
 if not h.player:h.windows.restore(row.get("shutters",[]))
 h.auto_close=false
 h.light=clampi(int(row.get("light",-1)),-1,1)
 for i in h.doors.size():
  var d=h.doors[i]
  d.open=bool(doors[i]) if doors is Array and i<doors.size() else d.name!="front"
  if _in_door(d,g.actor.position):d.open=true
  d.fraction=float(d.open)
  Rooms.place(d)

func restore(g,data):
 if not data is Dictionary:return
 changes=data.duplicate(true)
 for h in houses:_apply(g,h,data.get(str(h.index),{}))
 for key in loaded:_apply(g,district[key],data.get(key,{}))
 _scan(g.actor.position)

static func _toggle(g,h,d,opened,automatic=false):
 d.open=opened
 if d.name=="front":h.auto_close=automatic and opened
 g.contacts.emit(g,"latch",d.frame.origin+U,-11.)

static func _occupied(g,h,d):
 if _in_door(d,g.actor.position):return true
 for a in h.get("family",[]):
  if a.m and _in_door(d,a.world):return true
 return false

# A nearby chore on the veranda or in the hall is not a door crossing.
# Only the next leg of the indoor route can request a leaf to open.
static func _crosses(a,d,reach):
 if a.queue.is_empty():return false
 var axis=Z if d.name=="front" else X
 var from_wall=axis.dot(a.p-d.local)
 var to_wall=axis.dot(a.queue[0]-d.local)
 if absf(from_wall)>reach or from_wall*to_wall>0. or is_equal_approx(from_wall,to_wall):return false
 var crossing=a.p.lerp(a.queue[0],from_wall/(from_wall-to_wall))-d.local
 return absf(crossing.dot(X if d.name=="front" else Z))<Rooms.WIDTH*.5

static func _approaching(h,d):
 for a in h.get("family",[]):
  if a.m and not a.outdoors and _crosses(a,d,1.18):return true
 return false

func _doors(g,h,dt):
 for d in h.doors:
  var front=d.name=="front"
  var needed=_approaching(h,d)
  if needed and not d.open:_toggle(g,h,d,true,true)
  if front and h.auto_close and not needed and not _occupied(g,h,d):_toggle(g,h,d,false)
  if d.fraction==float(d.open):continue
  if not d.open and _occupied(g,h,d):d.open=true
  d.fraction=move_toward(d.fraction,float(d.open),dt*2.04)
  Rooms.place(d)

func _gate(g,h):
 var row=h.gate
 var crossing=false
 for a in h.family:
  if a.outdoors and a.walking and a.world.distance_squared_to(row.plot.gate)<1.83*1.83:
   crossing=true
   break
 row.family_crossing=crossing
 if crossing and not row.open:
  row.open=true
  row.auto_close=true
  if not g.gates.moving.has(row):g.gates.moving.append(row)
 elif not crossing and row.get("auto_close",false) and not g.gates._occupied(g,row):
  row.auto_close=false
  row.open=false
  if not g.gates.moving.has(row):g.gates.moving.append(row)

static func _station(h,a,task):
 match task:
  "Cooking":return Vector3(2.54*h.k,.35,-1.11)
  "Getting ready":return PORCH
  "Winnowing","Sorting vegetables":
   if a.elder:return Vector3(-h.k*2.12,.35,.85)
   return Vector3(h.k*2.39,.35,-2.12 if a.slot==1 else .78)
  "Sweeping","Playing":
   return PORCH+X*[-2.68,2.68,-1.22,1.22][a.slot]-Z*(.475 if task=="Sweeping" else 0.)
  _:return Home.station(h,a.slot,task)

static func _route(h,a,task,snap):
 a.queue.clear()
 var end=_station(h,a,task)
 if snap:
  a.p=end
  return
 if a.outdoors:a.p=PORCH
 if a.p.is_equal_approx(end):return
 # Return via the centre of each doorway before turning into another room.
 if absf(a.p.x)>1.6 and a.p.z<1.5:
  a.queue.append(Vector3(a.p.x,.35,CENTRE.z))
 elif a.p.z>1.5:
  a.queue.append(PORCH)
 if a.p.z<=1.5 or end.z<=1.5:
  a.queue.append(CENTRE)
  if end.z>1.5:a.queue.append(PORCH)
  elif absf(end.x)>1.6:a.queue.append(Vector3(end.x,.35,CENTRE.z))
 a.queue.append(end)

static func _walk(h,a,dt):
 for d in h.doors:
  if d.fraction<.94 and _crosses(a,d,.55):return 0.
 var remain=dt*1.18
 while remain>0. and not a.queue.is_empty():
  var delta=a.queue[0]-a.p
  var gap=delta.length()
  if gap>.001:a.yaw=h.frame.basis.get_euler().y+atan2(-delta.x,-delta.z)
  a.p=a.p.move_toward(a.queue[0],remain)
  if gap<=remain:a.queue.pop_front()
  remain-=gap
 return 1.18

func _pose(g,h,a,dt):
 var m=a.m
 a.greet=maxf(0.,a.greet-dt)
 if a.greet<=0.:a.mood="neutral"
 var working=a.task in ["Working","Lunch break"]
 if not working:work.hide_tools(a)
 if a.child:m.bag.visible=a.outdoors or a.task=="Getting ready"
 if not a.walking and a.task in Day.HOME_POSES:
  cast.show_tool(g,a,"")
  home.pose(g,h,a,dt,clock)
 else:
  var yaw=a.yaw
  if not a.outdoors and not a.walking:
   yaw=h.frame.basis.get_euler().y
   match a.task:
    "Cooking","Winnowing","Sorting vegetables":yaw+=h.k*PI*(.5 if a.elder else -.5)
    _:yaw+=PI
  var to=g.actor.position-a.world
  if a.has("exchange") and a.task in ["Playing","Waiting for the bus"]:
   var facing=a.exchange.point-a.world
   yaw=atan2(-facing.x,-facing.z)
  if a.greet>0. and not a.walking and not working and a.task not in ["Cooking","Sweeping"]:yaw=atan2(-to.x,-to.z)
  if a.last>=0. and absf(m.root.rotation.x)<.15:yaw=lerp_angle(m.root.rotation.y,yaw,1.-exp(-dt*11.))
  m.root.position=a.world
  m.root.rotation=Vector3(0.,yaw,0.)
  m.pedestrian=true
  m.head.rotation=Vector3.ZERO
  g.pose(m,dt,a.speed)
  if working:
   cast.show_tool(g,a,"")
   if a.has("post_run"):g.post.visitors.pose(g,a,dt)
   else:work.pose(g,a,dt,clock)
  else:cast.animate(g,h,a,clock,dt)
  g.finish_clothes(m)
 cast.react(g,a,clock,dt)
 a.last=clock

func _update(g,h,a,jump):
 if a.has("errand") or a.has("commuting") or a.has("event_guest"):return
 var task=Needs.choose(g,h,a,Day.update(h,a,g.day,g.mins))
 if a.get("leave_for_market",false) or a.get("leaving_bus",false) or a.get("leaving_event",false):task="Getting ready"
 if a.has("early_home") and a.early_home[0]==g.day and g.mins<a.early_home[1] and task=="Walking home":task="Resting"
 var on_shift=task=="Working" and a.has("sand_role")
 if on_shift:g.sand.locate(g,a)
 if a.has("post_station") and g.get("post"):g.post.visitors.locate(g,a,task)
 var outside=task in Day.OUT or task in Day.AWAY
 if task=="At school" or (a.pupil>=0 and g.school.on_campus(a.pupil)):
  _release(a)
  a.task=task
  a.outdoors=true
  a.walking=false
  return
 var distance=(a.world if outside else h.frame.origin).distance_squared_to(g.actor.position)
 var radius=23. if outside else (19. if a.m else 15.5)
 if distance>radius*radius or (not outside and not h.inside):
  _release(a)
  a.walking=false
  a.task=task
  a.outdoors=outside
  return
 if not a.m:
  # One newly animated rig per draw, including when turning into a busy lane.
  if warmed==Engine.get_process_frames() and not g.test:return
  warmed=Engine.get_process_frames()
  cast.build(g,a)
 var snap=jump or a.last<0.
 var changed=a.task!=task or snap
 if changed:
  if outside:a.queue.clear()
  else:_route(h,a,task,snap)
  if snap:
   a.m.grounded=[null,null]
   a.last=-1.
  a.task=task
  a.outdoors=outside
 a.walking=task in Day.OUT if outside else not a.queue.is_empty()
 if a.has("post_run"):a.walking=a.post_run.walking
 var dt=minf(.14,clock-a.last)
 if not outside:
  a.speed=_walk(h,a,dt) if a.walking else 0.
  a.world=h.frame*a.p
 else:a.speed=(1.23 if a.has("post_run") else a.pace) if a.walking else 0.
 visible.append(a)
 if on_shift:
  cast.show_tool(g,a,"")
  work.hide_tools(a)
  a.greet=maxf(0.,a.greet-dt)
  g.sand.animate(g,a)
  if a.greet<=0.:a.mood="neutral"
  if a.sand_action in ["sort","screen","record","level","dredge","carry","wet_return","wet_lift","dump"]:
   cast.react(g,a,clock,dt)
  a.last=clock
  return
 if a.m.has("sand_work"):preload("res://sand_motion.gd").clear(a.m)
 if not changed and not a.walking and a.greet<=0. and distance>100. and dt<.12:return
 _pose(g,h,a,dt)

func tick(g,dt):
 clock+=dt
 _scan(g.actor.position)
 rooms.home_time.tick(g,near,clock)
 var jump=last_day!=g.day or absf(g.mins-last_minute)>5.
 last_minute=g.mins
 last_day=g.day
 # Survey the rest of the district gradually. Only plots being visited
 # need routes immediately. All other schedules are derived on demand.
 for h in near:
  if not h.player and not h.prepared:_prepare(g,h)
 if prepared<families.size():
  _prepare(g,families[prepared])
  prepared+=1
 if scan_streets:_watch(g)
 visible.clear()
 visible.append_array(visiting)
 travel.draw(g,dt)
 commutes.draw(g,dt)
 var cooking
 var closest=7.*7.
 for h in watching:
  budget.review(h,g.day,g.mins)
  var meal=false
  var sleeping=false
  var awake=false
  for a in h.family:
   _update(g,h,a,jump)
   if not a.m or a.outdoors:continue
   if a.task!="Sleeping":awake=true
   else:sleeping=true
   if a.task=="Eating":meal=true
   if a.task=="Cooking" and a.queue.is_empty():
    var dist=g.actor.position.distance_squared_to(h.frame.origin)
    if dist<closest:
     closest=dist
     cooking=h
  if h.inside:
   _gate(g,h)
   home.props(g,h,meal,sleeping)
   var night=g.mins<391. or g.mins>1082.
   h.lamp.visible=(night and awake) if h.light<0 else h.light==1
 for h in near:
  _doors(g,h,dt)
  if not h.player:h.windows.tick(dt)
 g.switches.homes.tick(g,near,dt)
 kitchen.tick(g,dt,cooking)
 _hearth(g,kitchen.lit)
 encounters.tick(g,self,dt,jump)

func personal_space(g,velocity,dt):
 for a in visible:
  if a.m and not a.get("on_bus",false) and a.task!="Sleeping" and not a.walking and g.actor.position.distance_squared_to(a.m.root.position)<2.25:
   velocity=g.presence.slide(g.actor.position,velocity,a.m.root.position,.48 if a.child else .54,dt)
 return velocity

func prompt(g):
 focus=null
 if g.mode!="foot" or not g.board.is_empty() or g.groves.holding or g.groves.busy():return false
 _scan(g.pos)
 var best=1.58
 for h in near:
  var q=h.frame.affine_inverse()*g.pos
  if not h.player:
   var id=h.windows.nearest(g.pos,1.18)
   if id>=0:
    focus=[h,"window",id]
    g.active="Household"
    g.prompt=("Close" if h.windows.is_open(id) else "Open")+" window shutters"
    return true
  if absf(q.x)>4.1 or q.z< -3.1 or q.z>3.28 or absf(q.y-.35)>.68:continue
  if kitchen.prompt(g,h,q):
   focus=[h,"kitchen"]
   g.active="Household"
   return true
  for d in h.doors:
   var diff=q-d.local
   var dist=Vector2(diff.x,diff.z).length()
   if d.name!="front" and q.z>1.32:continue
   if d.name=="front" and (absf(q.x)>1.31 or q.z<0.):continue
   if d.open:
    var handle=d.leaf.transform*(X*(Rooms.WIDTH-.15))-g.pos
    dist=minf(dist,Vector2(handle.x,handle.z).length())
   if dist>=best:continue
   if h.player and (absf(q.x)>1.65 or absf(q.x)<.45) and dist>.82:continue
   best=dist
   focus=[h,d]
   g.prompt=("Close " if d.open else "Open ")+d.name+" door"+("  ·  "+h.who if d.name=="front" else "")
  if not focus and rooms.home_time.prompt(g,h,q):focus=[h,"time"]
  if h.player:continue
  var sw=q.distance_to(Vector3(1.08,.35,1.32))
  if q.z<=1.4 and q.x<1.47 and sw<minf(best,.9):
   focus=[h,"light"]
   best=sw
   g.prompt="Turn light off" if h.lamp.visible else "Turn light on"
   if not g.switches.homes.powered(g,h):g.prompt="Lights   ·   Main switch off"
 if focus and (not focus[1] is Dictionary or focus[1].name=="front"):
  g.active="Household"
  return true
 return greeting(g,true,best if focus else 1.83)

func greeting(g,inside=false,best=1.94):
 if g.mode!="foot" or not g.board.is_empty() or g.groves.holding or g.groves.busy():return false
 if not inside:focus=null
 for a in visible:
  if not a.m or a.get("on_bus",false) or a.task=="Sleeping" or (inside and a.outdoors):continue
  var p=a.m.root.position
  var dist=p.distance_to(g.pos)
  if dist>=best:continue
  var ray=PhysicsRayQueryParameters3D.create(g.pos+U*1.15,p+U*.91,1)
  if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
  focus=[a,"greet"]
  best=dist
  g.prompt="Help "+a.who+" with homework" if Talk.can_help(g,a) else "Talk to "+a.who
 if focus==null:return false
 g.active="Household"
 return true

func use(g):
 if not prompt(g) and not greeting(g):return
 var h=focus[0]
 var what=focus[1]
 if what is Dictionary:
  if what.open and (_occupied(g,h,what) or _approaching(h,what)):
   g.message("Step clear of the doorway to close it." if _in_door(what,g.actor.position) else "Let them pass first.",1.7)
   return
  _toggle(g,h,what,not what.open)
  g.hand_anim=1.
 elif what=="window":
  h.windows.toggle(g,focus[2])
  g.hand_anim=1.
 elif what=="kitchen":kitchen.use(g,h);return
 elif what=="time":rooms.home_time.inspect(g,h);return
 elif what=="light":
  if not g.switches.homes.powered(g,h):g.message("The main switch on the porch is off.");return
  h.light=0 if h.lamp.visible else 1
  h.lamp.visible=h.light==1
  g.contacts.emit(g,"latch",h.frame.origin+U,-13.)
 else:
  encounters.interrupt(h)
  Talk.speak(g,families[h.family],h)
  return
 g.save_game()
 prompt(g)
