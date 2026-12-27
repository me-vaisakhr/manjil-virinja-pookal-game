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
 w.erase("post_ticket")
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
   # Pass behind the row of hoe workers and look between them at the
   # seedlings. Step a little closer to the water at the end of the row.
   w.field_row=preload("res://paddy_beds.gd").work_z(true)
   for x in [5.,10.5,13.5,16.5,19.6]:
    var z=w.field_row-(1.02 if x<19. else .84)
    _stop(w,Vector3(x,0,z),"North bund","Inspecting seedlings" if x<19. else "Checking the water level",6. if x<19. else 12.,"field",PI)
  "Babu":
   # Start beyond the pole at (8, 25) and pass the palm at (18, 24).
   w.field_row=preload("res://paddy_beds.gd").work_z(false)
   for x in [9.5,11.5,16.5,19.9]:
    _stop(w,Vector3(x,0,w.field_row+2.02),"South bund" if x<19. else "River bend","Looking for egrets" if x<19. else "Watching for a boat",7. if x<19. else 15.,"look",0. if x<19. else -1.57)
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
   _stop(w,Vector3(45.7,0,-22.37),"Post office","Checking opening hours",1.5,"mail")
 if not w.m.profile.child:
  # Several calls along one lane; errands change on the way back. At
  # the end the resident goes home until the next scheduled round.
  var start=w.plan[0]
  var mid=w.plan[1].duplicate()
  mid.work={"Sasi":"Counting the takings","Mary":"Looking out for the bus","Kannan":"Checking the next address","Radha":"Inspecting the bund","Babu":"Checking the field edge","Suma":"Waiting for the bus","Jose":"Delivering a reply"}[w.who]
  if mid.act!="field":mid.act="inspect" if w.who=="Babu" else "look"
  w.plan.append(mid)
  _stop(w,start.p,start.place,"Resting between errands",8.,"look",start.face)
 for s in w.plan:s.p.y=g.surface_height(s.p.x,s.p.z)+.018
 w.m.root.position=w.plan[0].p
 w.erase("field_turn")
 if w.plan[0].act=="field":
  var to=w.plan[1].p-w.plan[0].p
  w.m.root.rotation.y=atan2(-to.x,-to.z)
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

# Decide at the doorstep. An early walker can queue until opening and a
# late arrival goes home without walking through the closed shutters.
static func _post(g,w):
 var extra={"plan":[]}
 var entry=Vector3(45.7,0.,-24.58)
 var door=Vector3(45.7,0.,-26.33)
 var counter=Vector3(43.98,0.,-26.92)
 _stop(extra,entry,"Post office","Waiting in line",.6,"queue")
 _stop(extra,door,"Post office","Going to the postmaster",0.)
 _stop(extra,counter,"Post office","Posting a reply",7.,"post",-.21)
 _stop(extra,Vector3(46.29,0.,-26.32),"Post office","Leaving the counter",0.)
 _stop(extra,Vector3(46.29,0.,-24.42),"Post office","Putting away the receipt",.6,"receipt",PI)
 _stop(extra,Vector3(46.29,0.,-22.25),"Post office lane","Heading home",0.)
 for i in extra.plan.size():
  var row=extra.plan[i]
  row.p.y=g.surface_height(row.p.x,row.p.z)+.018
  w.plan.insert(w.index+1+i,row)

static func hold(g,w,dt):
 if not w.working:return false
 var s=w.plan[w.index]
 w.elapsed+=dt
 if s.act=="field" and _field_turn(w,s,dt):return true
 # A customer who joined late waits through the actual pour and drink.
 # A return visit is preferable to waiting on the street for an hour.
 var opening_soon=s.act=="mail" and g.mins>=536. and g.mins<540.
 if w.elapsed<s.time or opening_soon or g.mins<s.until or (w.service in ["BREW","DRINK"] and w.elapsed<45.):
  if s.act!="field" and w.m.get("attention",0.)<.1:
   w.m.root.rotation.y=rotate_toward(w.m.root.rotation.y,s.face,dt*2.48)
  return true
 if s.act=="mail" and g.get("post") and g.shops.is_open("POST OFFICE",g.mins) and g.mins<1014.:
  _post(g,w)
 elif s.act=="queue":
  if g.post.visitors.occupied:return true
  w.post_ticket=true
 elif s.act=="receipt":w.erase("post_ticket")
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
 if w.m.has("recovery_pace"):return w.speed*w.m.recovery_pace
 if w.m.profile.child and not g.raining and (task.act=="play" or w.plan[w.index].act=="play"):return 2.58
 return w.speed*(1.26 if w.get("shade") and w.shade.visible else 1.)

static func _field_turn(w,s,dt):
 # Settle the last stride before turning in. Face along the bund again
 # before taking a step, including when the next stop is back upstream.
 if w.elapsed<.18 or w.m.get("attention",0.)>.05:
  w.erase("field_turn")
  return true
 var root=w.m.root
 var face=s.face
 if s.time-w.elapsed<.82:
  var to=w.plan[w.index+1].p-root.position
  face=atan2(-to.x,-to.z)
 var angle=angle_difference(root.rotation.y,face)
 if absf(angle)<.001:
  w.erase("field_turn")
  return false
 if not w.has("field_turn") or w.field_turn.face!=face:
  w.field_turn={"start":root.rotation.y,"face":face,"angle":angle,"phase":0.}
 var turn=w.field_turn
 turn.phase=minf(1.,turn.phase+dt/.72)
 root.rotation.y=turn.start+turn.angle*smoothstep(0.,1.,turn.phase)
 return true

static func _field_pose(g,w,t,remaining):
 var m=w.m
 m.field_inspection=true
 if w.has("field_turn"):
  # The inside foot steps first. Keep the other shoe planted until
  # weight transfers, then bring it around to meet the new heading.
  var turn=w.field_turn
  var scale0=m.root.global_basis.x.length()
  m.body.position.y-=.019*sin(PI*turn.phase)
  for i in 2:
   var lead=i==(1 if turn.angle<0. else 0)
   var phase=clampf(turn.phase*2.-(0. if lead else 1.),0.,1.)
   var axis=Basis(Vector3.UP,turn.start+turn.angle*smoothstep(0.,1.,phase))
   var ankle=m.root.global_position+axis.x*(2*i-1)*.112*scale0
   ankle.y=g.surface_height(ankle.x,ankle.z)+scale0*(.061+.054*sin(PI*phase))
   g.plant(m,i,ankle,-axis.z)
  return
 # Look along the row, then closer at the waterline. Pivot the torso
 # around the pelvis and cancel the bend on both planted leg chains.
 var focus=smoothstep(.89,1.61,t)*smoothstep(1.,1.89,remaining)
 var near=smoothstep(1.23,2.44,t)-smoothstep(3.07,4.46,t)
 var second=smoothstep(5.69,6.91,t)-smoothstep(8.52,9.6,t)
 var bend=focus*(.18+.22*near+.17*second)
 var pivot=m.hips.position
 var basis=Basis(Vector3.RIGHT,-bend)
 var shift=Transform3D(basis,pivot-basis*pivot)
 m.body.transform*=shift
 var counter=shift.inverse()
 for leg in m.legs:leg.transform=counter*leg.transform
 var scan=.24-.48*smoothstep(1.69,3.87,t)+.39*smoothstep(5.9,8.54,t)
 m.head.rotation=Vector3(-.4-.086*(near+second),scan,.012)*focus
 # Keep the free hand low beside the shoots. Rain gear owns the right.
 m.arms[0].rotation.x=lerpf(m.arms[0].rotation.x,bend+.05,focus)
 m.fore[0].rotation.x=lerpf(m.fore[0].rotation.x,.23,focus)
 if not w.get("shade") or not w.shade.visible:
  m.arms[1].rotation.x=lerpf(m.arms[1].rotation.x,-.21,focus)
  m.fore[1].rotation.x=lerpf(m.fore[1].rotation.x,.5+bend*.48,focus)

static func gesture(w,act,t,remaining,g=null):
 var m=w.m
 var u=smoothstep(.0,.68,t)*smoothstep(.0,.51,remaining)
 prop(w,act,u)
 if m.get("attention",0.)>.05:return
 if act=="field":
  _field_pose(g,w,t,remaining)
  return
 var pulse=sin(t*2.4)
 if act=="look":
  m.head.rotation.y=sin(t*1.23)*.43*u
  preload("res://sun_watch.gd").request(g,w,t,remaining)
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

# Use the very same verge, riverbank and gate checks for an early arc
# and the last-resort sidestep. The route controller still checks traffic.
static func _safe_step(g,w,step):
 if w.west and step.z>5.6 and step.z<16.1:
  if step.x>g.road(step.z)-3.29:return false
  if step.distance_squared_to(Vector3(g.road(11.)-3.95,0.,11.))<.46*.46:return false
  if absf(step.x+4.43)<.45 and absf(step.z-8.6)<1.26:return false
 if step.x>g.bank_at(step.z,true)-.6 and step.x<g.bank_at(step.z,false)+.6:return false
 var cell=Vector2i(floori(step.x*.125),floori(step.z*.125))
 var grid=g.walls.get_meta("district_grid",{})
 for b in grid.get(cell,[]):
  var d=(Vector2(step.x,step.z)-b[0]).abs()-b[1]
  if maxf(d.x,d.y)<.31:
   return false
 return step.distance_squared_to(g.actor.position)>.69

# Steer around a slower neighbour without moving onto a road, shoving
# another villager out of a shop queue or stepping through a gatepost.
static func pass_neighbour(g,w,next):
 var root=w.m.root
 var p=root.position
 for other in g.walker:
  if other.m.root==root:continue
  var q=other.m.root.position
  var distance=p.distance_squared_to(q)
  if distance>3.15*3.15 or next.distance_squared_to(q)>=distance:continue
  if next.distance_squared_to(q)>.76*.76:
   # Reciprocal traffic shares the width. Begin the bend while there is
   # still time for two strides, rather than shuffling at shoulder contact.
   if absf(p.y-q.y)>.32 or not other.m.root.visible or other.get("working",false) or other.get("abode",false):continue
   var forward=(next-p).normalized()
   if forward.dot(other.m.root.basis.z.normalized())<.87:continue
   var normal=Vector3(forward.z,0.,-forward.x)
   var cross_track=(q-p).dot(normal)
   if absf(cross_track)>=1.19:continue
   if cross_track>.04:normal=-normal
   var arc=.65*(1.-smoothstep(.42,1.19,absf(cross_track)))*(1.-smoothstep(1.61,3.15,sqrt(distance)))
   var bend=p+(forward+normal*arc).normalized()*p.distance_to(next)
   if g.road_distance(bend.x,bend.z)>=3.12 and _safe_step(g,w,bend):next=bend
   continue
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
   if _safe_step(g,w,step):return step
  w.delay=.25
  return p
 return next
