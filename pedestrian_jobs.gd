extends RefCounted
const Bells=preload("res://school_hours.gd")
const Platforms=preload("res://route12.gd")

# Keep the work stop separate from the small detours taken to reach it.
# Conversations and yielding pause a leg without consuming the errand.

static func _stop(w,p,place,work,seconds,action="look",face=0.,until=-1.):
 w.plan.append({"p":p,"place":place,"work":work,"time":seconds,"act":action,"face":face,"until":until})

static func _west(g,z):
 var width=3.74
 for stop in Platforms.BENCHES:
  width+=1.57*(1.-smoothstep(1.72,3.5,absf(stop-z)))
 # Stay inside the electricity posts, except at the benches.
 if z>=5. and z<=15.:width=3.56
 width=lerpf(4.44,width,smoothstep(.61,1.77,absf(z-16.5)))
 for pole in [-30.,-17.,11.]:
  width=lerpf(3.36,width,smoothstep(.42,1.3,absf(pole-z)))
 # Keep the full swept width of the northbound bus clear even when
 # a neighbour is waiting at the gate on the outside of the bend.
 width=lerpf(4.73,width,smoothstep(2.92,5.33,absf(z+24.)))
 if z>21.:width=maxf(width,4.76-1.02*smoothstep(.94,1.9,absf(25.-z)))
 return Vector3(g.road(z)-width,0,z)

static func _east(g,z):
 var offset=3.74+1.28*(1.-smoothstep(1.28,2.85,absf(z+5.875)))
 return Vector3(g.road(z)+offset,0,z)

static func _child(g,w,t):
 var first=w.who=="Unni"
 var home=_west(g,23. if first else 28.)
 var school=Vector3(-6.51,0,-35.25 if first else -36.61)
 var yard=Vector3(-6.13,0,-32.74 if first else -38.6)
 var stop=_west(g,-8.1 if first else -6.7)
 if not Bells.weekday(g.day):
  _stop(w,home,"Home","Helping at home",9.,"sort",1.57)
  _stop(w,stop,"Junction stop","Meeting a friend",8.,"look",-.7)
  _stop(w,yard,"School yard","Playing tag",12.,"play",PI if first else 0.)
  _stop(w,home,"Home","Reading on the veranda",7.,"look",1.57)
 elif t<Bells.ASSEMBLY:
  _stop(w,home,"Home","Packing a school bag",2.,"sort",1.57)
  _stop(w,stop,"Junction stop","Waiting for a friend",12.,"look",-.7)
  _stop(w,school,"School","Waiting for the bell",5.,"look",1.57,Bells.ASSEMBLY)
 else:
  _stop(w,school,"School","Packing up after class",2.,"sort",1.57)
  _stop(w,yard,"School yard","Playing tag",6.,"play",PI if first else 0.)
  _stop(w,school,"School","Checking the slate",5.,"sort",1.57)
  _stop(w,stop,"Junction stop","Watching for the bus",10.,"look",-.7)
  _stop(w,_west(g,3. if first else 1.5),"Tea shop lane","Waiting for a friend",9.,"look",1.57)
  _stop(w,home,"Home","Resting after school",5.,"look",1.57)

static func setup(g,w,t):
 w.plan=[]
 w.service=""
 w.abode=false
 w.slot_day=g.day
 w.after_school=t>=Bells.DISMISSAL
 w.west=w.who in ["Mary","Suma","Unni","Latha"]
 match w.who:
  "Unni","Latha":_child(g,w,t)
  "Sasi":
   _stop(w,_east(g,Platforms.SOUTH_Z+5.),"South lane","Folding the papers",2.,"sort")
   _stop(w,_east(g,Platforms.SOUTH_Z-2.),"South stop","Counting papers",8.,"sort",1.57)
   _stop(w,_east(g,-3.8),"Junction","Waiting for a customer",11.,"look",-1.5)
   _stop(w,_east(g,-22.),"Store lane","Sorting deliveries",7.,"sort",-1.57)
   _stop(w,_east(g,-34.),"School stop","Watching for the red bus",15.,"look",1.57)
  "Mary":
   _stop(w,_west(g,-24.),"North lane","Checking the shopping list",2.,"sort")
   _stop(w,_west(g,-5.7),"Bus shelter","Waiting for a neighbour",9.,"look",-1.57)
   _stop(w,Vector3(-4.72,0,4.35),"Tea shop","Waiting for tea",19.,"tea",1.78)
   _stop(w,_west(g,16.5),"Palm lane","Calling on a neighbour",12.,"look",1.57)
  "Kannan":
   _stop(w,Vector3(6,0,g.path_z(6)+3.28),"Banyan","Sorting the mail",3.,"sort")
   _stop(w,Vector3(18.4,0,-7.72),"Bridge approach","Checking addresses",9.,"sort")
   _stop(w,Vector3(39,0,-7.72),"East bank","Waiting for a handover",10.,"look",-.77)
   _stop(w,Vector3(41,0,-7.72),"Post road","Counting letters",9.,"sort")
  "Radha":
   for x in [5.,9.,13.,17.,19.6]:
    _stop(w,Vector3(x,0,1.3),"North bund","Inspecting seedlings" if x<19. else "Checking the water level",6. if x<19. else 12.,"inspect",PI)
  "Babu":
   for x in [6.,11.,15.,19.9]:
    _stop(w,Vector3(x,0,22.84),"South bund" if x<19. else "River bend","Looking for egrets" if x<19. else "Watching for a boat",7. if x<19. else 15.,"look",0. if x<19. else -1.57)
  "Suma":
   _stop(w,_west(g,39.),"South lane","Folding a newspaper",3.,"sort")
   _stop(w,_west(g,Platforms.SOUTH_Z),"South stop","Waiting for a neighbour",12.,"look",-1.57)
   _stop(w,Vector3(-5.27,0,14.),"Palm lane","Reading the headlines",8.,"sort",.9)
   _stop(w,Vector3(-4.64,0,5.74),"Tea shop","Waiting for tea",19.,"tea",1.23)
  "Jose":
   _stop(w,Vector3(42.55,0,14.),"East lane","Checking a letter",3.,"sort")
   _stop(w,Vector3(42,0,1.),"Neighbour’s gate","Waiting for a reply",11.,"look",-1.57)
   _stop(w,Vector3(42,0,-6.8),"Post road","Checking the address",8.,"sort")
   _stop(w,Vector3(42,0,-20.),"Post office lane","Sorting letters",6.,"sort")
   _stop(w,Vector3(45,0,-22.37),"Post office","Waiting for the postmaster",12.,"look",0.,540.)
 if not w.m.profile.child:
  # Several calls along one lane; errands change on the way back. At
  # the end the resident goes home until the next scheduled round.
  var start=w.plan[0]
  var mid=w.plan[1].duplicate()
  mid.work={"Sasi":"Counting the takings","Mary":"Looking out for the bus","Kannan":"Checking the next address","Radha":"Inspecting the bund","Babu":"Checking the field edge","Suma":"Waiting for the bus","Jose":"Delivering a reply"}[w.who]
  mid.act="inspect" if w.who in ["Radha","Babu"] else "look"
  w.plan.append(mid)
  _stop(w,start.p,start.place,"Resting between errands",8.,"look",start.face)
 for s in w.plan:s.p.y=g.surface_height(s.p.x,s.p.z)+.018
 w.m.root.position=w.plan[0].p
 w.m.grounded=[null,null]
 w.index=0
 w.reverse=false
 w.route=[w.plan[0].p,w.plan[1].p]
 w.next=1
 w.delay=0.
 w.elapsed=0.
 w.working=false
 w.blocked_by_player=0.

static func aim(g,w):
 var pos=w.m.root.position
 var endpoint=w.route[w.next]
 if w.who=="Kannan":
  var x=move_toward(pos.x,endpoint.x,1.2)
  return Vector3(x,0,g.path_z(x)+3.28)
 if w.west or w.who=="Sasi":
  var z=move_toward(pos.z,endpoint.z,.85)
  var target=_west(g,z) if w.west else _east(g,z)
  if w.west:
   # The children pass behind the roadster and the power pole. Keep
   # opposing foot traffic on the road side of both, clear of the bus.
   if w.m.profile.child or w.who=="Suma":
    # The tea-shop approach passes on the house side of the parked
    # bicycle and the player's initial position, clear of both wheels.
    target.x=lerpf(target.x,-5.27,1.-smoothstep(4.27,6.34,absf(z-10.74)))
   if w.m.profile.child and z< -32.:
    target.x=lerpf(target.x,endpoint.x if endpoint.z< -32. else w.route[1-w.next].x,smoothstep(32.,32.62,-z))
   # Approach the counter only on the last metre, away from the bicycles.
   for p in w.route:
    if p.z>4. and p.z<6.:target.x=lerpf(target.x,p.x,1.-smoothstep(.1,1.38,absf(z-p.z)))
  return target
 return endpoint

static func arrive(w):
 if w.next==0:
  # The player blocked the route. Retain this job and retry it after
  # retreating to the last safe stop, without doing the errand twice.
  w.next=1
  w.reverse=false
  w.delay=1.8
  return
 w.index+=1
 w.elapsed=0.
 w.working=true
 if w.plan[w.index].act=="tea":w.service="CHAYA"

static func hold(g,w,dt):
 if not w.working:return false
 var s=w.plan[w.index]
 w.elapsed+=dt
 # A customer who joined late waits through the actual pour and drink.
 if w.elapsed<s.time or g.mins<s.until or (w.service in ["BREW","DRINK"] and w.elapsed<45.):
  if w.m.get("attention",0.)<.1:
   w.m.root.rotation.y=rotate_toward(w.m.root.rotation.y,s.face,dt*2.48)
  return true
 w.service=""
 if w.index+1>=w.plan.size():
  w.abode=true
  w.resume_at=g.mins+16.+posmod(hash(w.who),12)
  return true
 w.route=[s.p,w.plan[w.index+1].p]
 w.working=false
 w.next=1
 return false

static func pace(g,w):
 var task=w.plan[w.index+1]
 if w.m.profile.child and not g.raining and (task.act=="play" or w.plan[w.index].act=="play"):return 2.58
 return w.speed*(1.26 if w.get("shade") and w.shade.visible else 1.)

static func gesture(w,act,t,remaining):
 var m=w.m
 var u=smoothstep(.0,.68,t)*smoothstep(.0,.51,remaining)
 prop(w,act,u)
 if m.get("attention",0.)>.05:return
 var pulse=sin(t*2.4)
 if act=="look":
  m.head.rotation.y=sin(t*1.23)*.43*u
  return
 if act=="inspect":
  var bend=u*(.24+.08*pulse)
  var hip=m.body.position+m.body.basis*Vector3.UP*.79
  m.body.rotation.x-=bend
  m.body.position=hip-m.body.basis*Vector3.UP*.79
 for i in 2:
  if i==1 and w.get("shade") and w.shade.visible:continue
  var reach=.31
  var lift=.95
  match act:
   "sort":
    reach=.47+.092*pulse*i
    lift=.86+.17*sin(4.*t)*i
   "play":
    reach=.4+.52*pulse*(2*i-1)
    lift=1.1+.24*sin(t*5.)
   "inspect":
    reach=.47 if i==0 else -.18
    lift=.22
   "tea":
    if i==1:continue
    reach=.43
    lift=.45+.27*pulse
  m.arms[i].rotation.x=lerpf(m.arms[i].rotation.x,reach,u)
  m.fore[i].rotation.x=lerpf(m.fore[i].rotation.x,lift,u)

static func describe(g,w):
 if w.get("meal_stage","")!="":
  return {"current":w.meal_action,"next":w.meal_next,"destination":w.meal_place,"point":w.meal_target}
 if w.get("regional",false):return district_status(g,w)
 if not w.has("plan"):return {"current":"Walking","next":"Arrive","destination":"Village","point":w.route[w.next]}
 var n=w.index if w.working else w.index+1
 var s=w.plan[n]
 var going="Running to " if not w.working and pace(g,w)>2. else "Walking to "
 var now=s.work if w.working else going+s.place
 if w.working and s.act=="tea":now={"BREW":"Waiting for Rajan to finish","DRINK":"Drinking tea","DONE":"Returning the empty glass"}.get(w.service,now)
 if s.place=="Post office" and not g.shops.is_open("POST OFFICE",g.mins):now="Waiting for opening" if g.mins<540. and w.working else ("At the closed office" if w.working else now)
 var nxt=s.work if not w.working else ("Walk to "+w.plan[n+1].place if n+1<w.plan.size() else "Rest at home")
 if w.working and s.until==Bells.ASSEMBLY:nxt="Attend class"
 if w.get("hunger",0.)>=60. and s.place in ["Tea shop","Tea shop lane"] and w.service not in ["BREW","DRINK","DONE"]:
  nxt="Order food at the chayakada"
 if w.get("blocked_by_player",0.)>0. or w.next==0:now="Making way"
 return {"current":now,"next":nxt,"destination":s.place,"point":s.p}

# A resident's route is a surveyed strip of safe ground. The shift visits
# different places on that strip in order, including actual frontage gates.
# Time and path distance stay attached to the resident when a body is pooled.
static func district_plan(w,id,a,b):
 var stops=[]
 var origin="Home gate" if a in ["house","hut"] else ("Shopfront" if a=="shop" else "Lane entrance")
 var end="Neighbour’s gate" if b in ["house","hut"] else ("Shopfront" if b=="shop" else "Far bend")
 var mid=.32+.046*(id%8)
 if w.child:
  stops=[[mid,"School lane","Waiting for a friend","look",6.],[1.,end,"Playing tag","play",9.],[.21,"Lane entrance","Checking schoolwork","sort",7.],[0.,origin,"Resting after play","look",18.]]
 elif w.watch:
  stops=[[mid,"Roadside","Checking the verge","inspect",6.],[1.,end,"Keeping watch","look",13.],[.16,"Roadside","Checking the path","inspect",6.],[0.,origin,"Watching the lane","look",16.]]
 else:
  var activity=["Sorting the mail","Inspecting the verge","Waiting for a delivery","Checking the shopping list"][id%4]
  var action=["sort","inspect","look","sort"][id%4]
  stops=[[mid,"Roadside",activity,action,8.],[1.,end,"Collecting provisions" if b=="shop" else ("Calling on a neighbour" if b!="" else "Waiting for a delivery"),"sort" if b=="shop" else "look",14.],[.16,"Near bend","Checking the next address" if id%2==0 else "Looking for fallen coconuts","sort" if id%2==0 else "inspect",8.],[0.,origin,"Checking the shopping list" if a=="shop" else "Resting between errands","sort" if a=="shop" else "look",17.]]
 w.tasks=[]
 var from=0.
 var start=0.
 for item in stops:
  var to=item[0]*w.length
  var arrival=start+absf(to-from)/w.speed
  var finish=arrival+item[4]
  w.tasks.append({"start":start,"from":from,"dist":to,"place":item[1],"work":item[2],"act":item[3],"arrival":arrival,"finish":finish})
  start=finish
  from=to
 w.period=start

static func district_index(w,t):
 for i in w.tasks.size():
  if t<w.tasks[i].finish:return i
 return 0

static func district_status(g,w):
 var i=district_index(w,w.phase)
 var task=w.tasks[i]
 var arrived=w.phase>=task.arrival
 var work=task.work
 if task.place=="Shopfront" and not g.shops.is_open("STORES",g.mins):work="Checking shop hours"
 var current=work if arrived else "Walking to "+task.place
 if w.get("blocked",0.)>.1:current="Waiting for a clear path"
 var nxt="Walk to "+w.tasks[(i+1)%w.tasks.size()].place if arrived else work
 return {"current":current,"next":nxt,"destination":task.place,"point":w.path.sample_baked(task.dist)}

static func district_pose(w):
 var t=w.tasks[district_index(w,w.phase)]
 if w.phase>=t.arrival:gesture(w,t.act,w.phase-t.arrival,t.finish-w.phase)
 elif w.m.has("errand_prop"):w.m.errand_prop.hide()

# Paper, envelopes and slates are attached to the left palm so rain gear
# can use the right. Create once per pooled actor, with no global RNG use.
static func prop(w,act,weight):
 var m=w.m
 var drawing=act=="sort" and weight>.05 and m.get("attention",0.)<.05
 if not drawing:
  if m.has("errand_prop"):m.errand_prop.hide()
  return
 var news=w.get("who","") in ["Sasi","Suma"]
 if not m.has("errand_prop"):
  var pt=Vector3(.098,-.062,.013)
  if news:
   m.errand_prop=preload("res://newspaper.gd").copy(m.hands[0],pt)
  else:
   var c=preload("res://craft.gd").new()
   var paper=Color("e3d6b7")
   var ink=Color("585148")
   var child=m.profile.child
   if child:
    c.box(Vector3.ZERO,Vector3(.196,.258,.014),Color("aa623a"))
    c.box(Vector3.ZERO,Vector3(.17,.234,.016),Color("384342"))
   else:
    c.box(Vector3.ZERO,Vector3(.159,.191,.007),paper)
    c.box(Vector3(.024,.068,0),Vector3(.072,.016,.008),ink)
   for line in 5:
    c.box(Vector3(-.006,.042-.019*line,0),Vector3(.102+.015*sin(5.*line),.003,.017 if child else .008),paper if child else ink)
   m.errand_prop=c.flush(m.hands[0],pt)
  m.errand_prop.rotation.x=-.45
 m.errand_prop.visible=true
 m.errand_prop.scale=Vector3.ONE*smoothstep(.05,.45,weight)*(.49 if news else 1.)

# Steer around a slower neighbour without moving onto a road, shoving
# another villager out of a shop queue or stepping through a gatepost.
static func pass_neighbour(g,w,next):
 var root=w.m.root
 var p=root.position
 for other in g.walker:
  if other.m.root==root:continue
  var q=other.m.root.position
  if next.distance_squared_to(q)>.76*.76 or next.distance_squared_to(q)>=p.distance_squared_to(q):continue
  # On a narrow pavement, the following walker waits in line. Turning
  # sideways here can trap the leader between a bicycle and a follower.
  if w.west and other.get("west",false) and not other.abode and not other.working:
   var direction=signf(w.route[w.next].z-p.z)
   if direction!=0. and direction==signf(other.route[other.next].z-q.z):
    if direction*(q.z-p.z)>.0:
     w.delay=.12
     return p
    if absf(next.z-q.z)>absf(p.z-q.z) and next.distance_squared_to(q)>.54*.54:
     continue
  var h=(next-p).length()
  var side=Vector3.RIGHT if absf(next.z-p.z)>absf(next.x-p.x) else Vector3.BACK
  if (p-q).dot(side)<0. or ((p-q).dot(side)==0. and w.who<other.who):side=-side
  for dir in [side,-side]:
   var step=p+dir*h
   if step.distance_squared_to(q)<p.distance_squared_to(q) or g.road_distance(step.x,step.z)<3.07:continue
   if w.west and step.z>5.6 and step.z<16.1:
    if step.x>g.road(step.z)-3.29:continue
    if step.distance_squared_to(Vector3(g.road(11.)-3.95,0.,11.))<.46*.46:continue
    if absf(step.x+4.43)<.45 and absf(step.z-8.6)<1.26:continue
   if step.x>g.bank_at(step.z,true)-.6 and step.x<g.bank_at(step.z,false)+.6:continue
   var cell=Vector2i(floori(step.x*.125),floori(step.z*.125))
   var safe=true
   var grid=g.walls.get_meta("district_grid",{})
   for b in grid.get(cell,[]):
    var d=(Vector2(step.x,step.z)-b[0]).abs()-b[1]
    if maxf(d.x,d.y)<.31:
     safe=false
     break
   if safe and step.distance_squared_to(g.actor.position)>.69:return step
  w.delay=.25
  return p
 return next
