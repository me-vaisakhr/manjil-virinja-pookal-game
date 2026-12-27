extends RefCounted
# A resident keeps a timetable, route, identity and conversation history.
# Beyond the fog a clock advances the journey. We only need a detailed
# articulated body, character contacts and foot IK in the player's vicinity.
const Detour=preload("res://foot_detour.gd")
const FootJobs=preload("res://pedestrian_jobs.gd")
const Areas=preload("res://scenery.gd")
const Looks=preload("res://identity.gd")
const Contact=preload("res://wheel_contact.gd")
const MEN=["Unnikrishnan","Kochu","Venu","Ouseph","Madhavan","Mani","Shaji","Gopi","Sunny","Ibrahim","Kunjappan","Damodaran","Sethu","Vijayan","Antony","Bhaskaran","Thomas","Kareem","Balan","Kumaran","Devassy","Usman","Prakash","Sreedharan","Anil","Nazeer","Kannan Kutty","Rajendran"]
const WOMEN=["Ammu","Shobha","Saraswati","Ambika","Aleyamma","Sheela","Rosamma","Safiya","Kalyani","Kochurani","Rukmini","Amina","Omana","Vimala","Beena","Sumathi","Sindhu","Yasmin","Sreedevi","Molly","Thankam","Jameela","Lalitha","Geetha","Mini","Marykutty","Khadeeja","Indira"]
const VOICES=[
 ["", ""],
 ["I’ve brought pepper down from the hill. It needs another day in the sun.","The sacks go to Hill Produce. Help me keep an eye out for the lorry."],
 ["I saved the best plantains for my sister. The rest are for the market.","The first basket of mangoes sold before I even opened the stall."],
 ["We’re twisting coir rope down by the yard. The fibre’s still damp.","I’ve got a bundle of rope to collect for the boat."],
 ["The new rice has come in. We’ve been waiting at the mill since morning.","I’m going to fetch the bran. The cows like it mixed with water."],
 ["The estate clerk has the wages ready. I’m taking the pay book over.","If you pass the estate, tell them the van will be late."],
 ["I’m after lamp oil and a fresh wick from the parish stores.","I’ve promised to carry the shopping home for my mother."],
 ["We’ve got a drama rehearsal at the hall this evening.","Someone left a harmonium at the hall. We’ll need it tonight."]]
const ERRANDS=["I’m walking home with the day’s paper.","I left a tin with the milkman. He’ll be along soon.","I’ve promised to meet my cousin at the crossing.","I’m off to borrow a tool from my neighbour.","The bus is running late again. I’ll walk as far as the next bend.","A letter came for my brother. I’m taking it to him.","I’m checking on the coconuts. Last night’s wind brought a few down.","I need a little ginger for the evening tea."]
const SCHOOL=["Our teacher wants a drawing of the river tomorrow.","I’m trying to remember my multiplication tables.","I’m walking home with my friend after class.","The paper boat I made got caught in the reeds."]
const ADULTS=[1,2,3,5,7,10,11,12,4,6,9,8,15,17,18,19]
const DAY=[[9,6,2,1,12,15,13,14],[3,17,10,7,5,11,13,14],[19,18,8,4,6,9,13,14]]
const ACTORS=[1,2,3,5,7,10,11,12,4,6,9,8,15,17,18,19,13,14,0,16]
const APPEAR=116.
const LEAVE=146.
var records=[]
var present=[]
var cells={}
var pool={}
var todo=[]
var last=Vector3(1e4,0.,0.)
var timer=0.
var seed=RandomNumberGenerator.new()
var grid={}
var visits={}
var now=0.
# Regional residents have schedules even without a body. Mobile and
# compatibility builds keep room for five adults of each group and both
# schoolchildren. A rig is never shared by two visible residents.
const ADULT_LIMIT=5
var deferred_bodies=false
var body_frame=-1
var body_rng=0

func build(g,report=Callable()):
 seed.seed=22061984
 var probe=Contact.new()
 probe.g=g
 probe._map()
 grid=probe.districts
 probe.g=null
 # Four street arms with both verges at each named market. The road
 # shoulders stay clear of compounds and are sampled along each bend.
 var index={}
 for town in range(1,g.districts.size()):
  var a=Areas.CENTRES[town]
  index[Vector2i(a[0],a[1])]=town
 for i in 5:
  for j in 5:
   if i==2 and j==2:continue
   var q=g.junction(i,j)
   var town=index.get(Vector2i(i,j),0)
   var arms=8 if town else 2
   for k in arms:
    var across=k%2==0
    var dir=1. if (k%4)<2 else -1.
    var side=1. if k<4 else -1.
    if not town:
     dir*=(-1. if (i+j)%2 else 1.)
     side=(-1. if (i+k)%2 else 1.)
    var t=q.x if across else q.y
    var role=DAY[town%3][k] if town else ADULTS[(i*6+j*5+k)%16]
    _route(g,across,j if across else i,t+dir*10.,t+dir*(46.+k*2.),side,town,role,k)
 # Farm lanes between markets and the outer ends of the district also
 # have residents. Keep a gap around each junction and every bridge rail.
 for across in [false,true]:
  for n in 5:
   var stops=[-884. if across else -946.]
   for k in 5:
    var p=g.junction(k,n) if across else g.junction(n,k)
    stops.append(p.x if across else p.y)
   stops.append(884. if across else 946.)
   for segment in 6:
    var a=stops[segment]+(7. if segment==0 else 74.)
    var b=stops[segment+1]-(7. if segment==5 else 74.)
    if b-a<22.:continue
    var count=maxi(1,roundi((b-a)/131.))
    for h in count:
     var u=lerpf(a,b,h/float(count))+3.
     var v=lerpf(a,b,(h+1.)/count)-3.
     var side=1. if (n+h+segment)%2==0 else -1.
     _route(g,across,n,u,v,side,0,ADULTS[seed.randi_range(0,15)],h+2)
 grid={}
 # Build the records above on every platform. Keep the desktop pool eager.
 var args=OS.get_cmdline_user_args()
 deferred_bodies=args.has("--phone") or args.has("--safe-gpu")
 body_rng=g.rng.state
 if deferred_bodies:return
 for style in ACTORS:
  if report.is_valid() and pool.size()%3==0:
   await report.call("Waking up the neighbourhood",.85+.11*pool.size()/ACTORS.size())
  _make_body(g,style)

func _make_body(g,style):
 # The order in which districts come into view must not affect other jobs.
 var state=g.rng.state
 g.rng.state=body_rng
 var p=Looks.preset(style)
 # Regional variants keep the established garment and stature while
 # differentiating them from principal characters back at the shop.
 p.seed+=4127
 p.face=(p.face+1)%6
 p.eyes=(p.eyes+2)%5
 if not p.child:
  p.shirt=Color(Looks.CLOTH[(style+3)%9])
  if p.bottom not in [0,1,4]:p.cloth=Color(Looks.CLOTH[(style+5)%10])
  p.hair=[5,6,7,8][style%4] if p.female else [0,1,2,3,4,8][(style+2)%6]
  if not p.female:p.beard=[0,1,2,5,7][style%5]
 var m=g.person(Vector3.ZERO,p.shirt,p.cloth,0,p.female,0.,Looks.derive(p))
 g.cast.pop_back()
 m.root.hide()
 var w={"m":m}
 g.umbrellas.prepare(w)
 pool[style]=w
 body_rng=g.rng.state
 g.rng.state=state

func _allowed(g,point:Vector2)->bool:
 if not g.in_region(point.x,point.y,3.):return false
 if g.road_distance(point.x,point.y)<3.75:return false
 if absf(point.x)<96. and absf(point.y)<101.:return false
 if absf(point.x-28.75)<56. and point.x>g.bank_at(point.y,true)-1.4 and point.x<g.bank_at(point.y,false)+1.4:return false
 var cell=Vector2i(floori(point.x*.125),floori(point.y*.125))
 for b in grid.get(cell,[]):
  var d=(point-b[0]).abs()-b[1]
  if maxf(d.x,d.y)<.52:return false
 return true

# Extend each end toward a real opening on its own side of the road.
# Every metre of the walk and every 25 cm near a post must be clear.
func _gate(g,points,ends,side):
 var choose=null
 var reach=1.e6
 var join=0
 var total=points.size()
 for lot in g.frontages:
  var gate=lot.entry
  if gate.distance_squared_to(points[0])>400. or visits.has(gate):continue
  for i in range(mini(13,total/3)):
   var v=points[i]-gate
   if v.dot(lot.forward)<.16 or absf(v.cross(lot.forward).y)>1.9:continue
   var cost=v.length()+i*.23-(2. if lot.kind=="shop" else 0.)
   if cost>=reach:continue
   var fine=true
   var n=maxi(1,ceili(v.length()*4.))
   for j in n:
    var q=gate+v*(float(j)/n)
    if not _allowed(g,Vector2(q.x,q.z)):
     fine=false
     break
   if fine:
    choose=lot
    reach=cost
    join=i
 if not choose:return points
 ends[side]=choose.kind
 visits[choose.entry]=choose.kind
 var result=PackedVector3Array()
 var entry=choose.entry
 var steps=maxi(1,ceili(entry.distance_to(points[join])/.6))
 for j in steps:
  var point=entry.lerp(points[join],float(j)/steps)
  point.y=g.surface_height(point.x,point.z)+.018
  result.append(point)
 result.append_array(points.slice(join))
 return result

func _route(g,across,lane,a,b,side,town,style,k):
 var path=Curve3D.new()
 var n=ceili(absf(a-b))
 var offset=side*seed.randf_range(4.34,4.83)
 var chunk=PackedVector3Array()
 var best=PackedVector3Array()
 for i in n+1:
  var u=lerpf(a,b,float(i)/n)
  var x=u if across else g.road_x(lane,u)+offset
  var z=g.road_z(lane,u)+offset if across else u
  if not _allowed(g,Vector2(x,z)):
   if chunk.size()>best.size():best=chunk
   chunk=PackedVector3Array()
  else:chunk.append(Vector3(x,g.surface_height(x,z)+.018,z))
 if chunk.size()>best.size():best=chunk
 if best.size()<9:return
 var ends=["",""]
 best=_gate(g,best,ends,0)
 best.reverse()
 best=_gate(g,best,ends,1)
 best.reverse()
 for q in best:path.add_point(q)
 var length=path.get_baked_length()
 var id=records.size()
 var child=style in [13,14]
 var female=Looks.CAST[style][2]==1
 var names=WOMEN if female else MEN
 var name0=names[(id+town*3)%names.size()]
 var story=ERRANDS[seed.randi_range(0,ERRANDS.size()-1)]
 if town and k in [0,2,3,5]:story=VOICES[town][k%2]
 if child:story=SCHOOL[(town+k)%4]
 # The night watch stays out. School children have morning and afternoon
 # walks. Workers and household errands thin out gradually after the shops close.
 var duty=(town and k in [0,3]) or (not town and id%6==0)
 var speed=seed.randf_range(.89,1.43)
 var delay=seed.randf_range(3.,12.)
 var travel=length/speed
 var period=(travel+delay)*2.
 var mid=path.sample_baked(length*.5)
 var a0={"social_id":"district/%d"%id,"path":path,"length":length,"mid":mid,"town":town,"style":style,"who":name0,"story":story,
  "start":seed.randf_range(319.,416.),"end":seed.randf_range(1070.,1245.),"child":child,"watch":duty,
  "speed":speed,"travel":travel,"period":period,"phase":seed.randf_range(0.,period),
  "stamp":0.,"delay":0.,"regional":true,"active":false,"met":-1}
 FootJobs.district_plan(a0,id,ends[0],ends[1])
 a0.phase=a0.phase/period*a0.period
 var cell=Vector2i(floori(mid.x/144.),floori(mid.z/144.))
 if not cells.has(cell):cells[cell]=[]
 cells[cell].append(a0)
 records.append(a0)

static func on_duty(w,minutes):
 if w.watch:return true
 if w.child:return (minutes>=415. and minutes<562.) or (minutes>=875. and minutes<1060.)
 return minutes>=w.start and minutes<=w.end

static func progress(w,t):
 var u=fposmod(t,w.period)
 var task=w.tasks[FootJobs.district_index(w,u)]
 return move_toward(task.from,task.dist,(u-task.start)*w.speed)

func _scan(g,p):
 last=p
 timer=.24
 todo.clear()
 for w in present.duplicate():
  # When a shift ends in view, finish the current leg of the walk.
  # Farther away the resident can leave immediately.
  var d2=w.m.root.position.distance_squared_to(p)
  var tracked=g.journal.target.get("node")==w.m.root
  if d2>LEAVE*LEAVE and not tracked:
   _retire(g,w)
  elif not on_duty(w,g.mins):
   var at_end=w.phase>=w.tasks[FootJobs.district_index(w,w.phase)].arrival
   var closing=562. if w.child and g.mins<875. else (1060. if w.child else w.end)
   var late=fposmod(g.mins-closing,1440.)
   if not tracked and (d2>52.*52. or (at_end and d2>6.*6.) or late>24.) and not preload("res://routines.gd").in_view(g,w.m.root):_retire(g,w)
 var here=Vector2i(floori(p.x/144.),floori(p.z/144.))
 for ix in range(here.x-2,here.x+3):
  for iz in range(here.y-2,here.y+3):
   for w in cells.get(Vector2i(ix,iz),[]):
    if w.active or w.mid.distance_to(p)>APPEAR+w.length*.5 or not on_duty(w,g.mins):continue
    var phase=w.phase+now-w.stamp
    var point=w.path.sample_baked(progress(w,phase))
    if point.distance_squared_to(p)>APPEAR*APPEAR:continue
    if point.distance_squared_to(p)<3. or not g.traffic_brain.cross_safe(point,point):continue
    w.priority=point.distance_squared_to(p)
    todo.append(w)
 todo.sort_custom(func(a,b):return a.priority>b.priority)

# Prefer an exact slot, then a compatible idle performer. If the requested
# style is already in use, find another unused style in the same group.
func _slot(g,w):
 if pool.has(w.style):return w.style
 var female=Looks.CAST[w.style][2]
 for choice in ACTORS:
  if pool.has(choice) and (choice in [13,14])==w.child and Looks.CAST[choice][2]==female:
   return choice
 if not deferred_bodies:return -1
 var used=[]
 for active in present:
  if active.child==w.child and Looks.CAST[active.slot][2]==female:used.append(active.slot)
 if not w.child and used.size()>=ADULT_LIMIT:return -1
 var style=w.style
 if style in used:
  style=-1
  for choice in ACTORS:
   if (choice in [13,14])==w.child and Looks.CAST[choice][2]==female and choice not in used:
    style=choice
    break
  if style<0:return -1
 # Multiple catch-up physics steps can run before a single drawn frame.
 var frame=Engine.get_process_frames()
 if body_frame==frame:return -2
 body_frame=frame
 _make_body(g,style)
 return style

func _arrive(g,w,style):
 w.phase=fposmod(w.phase+now-w.stamp,w.period)
 w.stamp=now
 var point=w.path.sample_baked(progress(w,w.phase))
 var old=pool[style]
 pool.erase(style)
 w.slot=style
 w.m=old.m
 w.shade=old.shade
 g.cast.append(w.m)
 w.m.pedestrian=true
 w.m.grounded=[null,null]
 w.m.root.position=point
 w.m.root.visible=true
 w.active=true
 w.blocked=0.
 var dir=w.path.sample_baked(progress(w,w.phase+.5))-point
 if dir.length_squared()>.01:w.m.root.rotation.y=atan2(-dir.x,-dir.z)
 g.pose(w.m,.016,0.)
 g.walker.append(w)
 present.append(w)

func _retire(g,w):
 var old={"m":w.m}
 if w.has("shade"):old.shade=w.shade
 pool[w.slot]=old
 w.m.root.visible=false
 g.cast.erase(w.m)
 g.walker.erase(w)
 present.erase(w)
 w.stamp=now
 w.active=false
 w.erase("m")
 w.erase("shade")
 w.erase("bypass")
 w.erase("bypass_retry")

func tick(g,dt):
 now+=dt
 timer-=dt
 var player=g.actor.position
 var entered=last.distance_squared_to(player)>LEAVE*LEAVE
 if timer<=0. or last.distance_squared_to(player)>144.:_scan(g,player)
 # The nearest residents have priority if the player jumps across the map.
 # Bound the cost of pose setup on entering a dense settlement.
 for i in mini(todo.size(),ACTORS.size() if entered else 3):
  var style=_slot(g,todo.back())
  if style==-2:break # Keep the nearest pending resident for the next frame.
  var newcomer=todo.pop_back()
  if style>=0:_arrive(g,newcomer,style)
 for w in present:
  var root=w.m.root
  var speed=0.
  if w.delay>0.:w.delay-=dt
  elif w.has("bypass"):
   speed=Detour.advance(g,w,dt,w.speed*(1.18 if g.raining else 1.))
  else:
   var phase=fposmod(w.phase+dt*(1.18 if g.raining else 1.),w.period)
   var next=w.path.sample_baked(progress(w,phase))
   # A moving vehicle or neighbour may have interrupted a detour.
   # Walk back to the scheduled line at normal speed, never snap to it.
   var stride=w.speed*dt*(1.18 if g.raining else 1.)
   if Detour.flat(next-root.position).length()>stride+.002:
    phase=w.phase
    next=root.position.move_toward(next,stride)
   var delta=next-root.position
   if absf(delta.x)+absf(delta.z)<.00001:
    w.phase=phase
   elif next.distance_squared_to(player)>.82*.82 and _uncrowded(w,next) and g.traffic_brain.cross_safe(root.position,next):
    w.phase=phase
    root.rotation.y=lerp_angle(root.rotation.y,atan2(-delta.x,-delta.z),minf(1.,dt*5.))
    speed=delta.length()/maxf(.001,dt)
    root.position=next
    root.position.y=g.surface_height(next.x,next.z)+.018
    w.blocked=0.
    w.erase("bypass_retry")
   else:
    w.blocked+=dt
    # A detour must rejoin the same leg before its scheduled arrival.
    if w.blocked>.14 and Detour.begin(g,w,dt):
     w.blocked=0.
    elif w.blocked>2.6:
     # Hold the same task and phase until the route clears.
     w.blocked=0.
     w.delay=.42
  w.pose_dt=w.get("pose_dt",0.)+dt
  var d2=player.distance_squared_to(root.position)
  var interval=.10 if d2>1444. else (.05 if d2>400. else 0.)
  # Keep walking and job timers running. Only defer distant limb poses.
  if OS.has_feature("web") and d2>100. and not g.cam.is_position_in_frustum(root.global_position+Vector3.UP):
   interval=.2
  if w.pose_dt>=interval:
   g.pose(w.m,w.pose_dt,speed)
   w.pose_dt=0.
   FootJobs.district_pose(w)


func _uncrowded(w,point):
 for other in present:
  if other==w:continue
  var p=other.m.root.position
  if p.distance_squared_to(point)<.8 and p.distance_squared_to(point)<p.distance_squared_to(w.m.root.position):return false
 return true
