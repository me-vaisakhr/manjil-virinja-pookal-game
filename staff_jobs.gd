extends RefCounted
# Persistent task queues for the named villagers. Each entry specifies
# an action, its duration after arrival, a stance on the bund and facing.
# Movement and arm poses consume the very same state as the inspector.
const Craft=preload("res://craft.gd")
const Portrait=preload("res://portrait.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TASKS={
 2:[["Gather rice stalks",6.,.72,0.],["Tie a sheaf",4.3,.72,0.],["Check the water level",6.2,-.59,0.],["Gather rice stalks",6.,1.54,0.],["Tie a sheaf",4.3,1.54,0.]],
 3:[["Watch the float",13.,.88,-2.07],["Check the hook",4.6,.88,-2.07],["Prepare fresh bait",7.,-.44,-.7],["Watch the float",19.,.88,-2.07],["Check the hook",4.6,.88,-2.07]],
 4:[["Read the newspaper",16.,-.57,1.46],["Rest under the banyan",12.,-.57,1.46],["Watch the road",10.,.81,1.89],["Read the newspaper",20.,.81,1.89]],
 5:[["Wrap groceries",5.4],["Wait for customers",10.],["Count the takings",5.],["Wait for customers",7.]],
 6:[["Sort the mail",6.],["Check the addresses",5.5],["Sort the mail",6.],["Wait at the counter",9.]]}
const GOALS={2:"Walk to the next row",3:"Walk to the landing",4:"Walk around the banyan"}
var workers={}

func setup(g):
 for i in range(2,7):
  var m=g.cast[i]
  var s={"step":0,"elapsed":0.,"walking":false,"tea":0.,"given":false,"props":[],"ready":false,"round":0}
  workers[i]=s
  if i<5:
   s.given=g.jobs.has(g.jobs_done[i-2])
   var cup=g.chaya.vessel(1,m.profile.skin,m.root)
   cup.node.hide()
   s.cup=cup
   g.tea_cups.append(cup.node)
  else:
   # Counter surfaces are measured from the building's slab, not sea level.
   var base=g.building_y(8.,g.STORE_Z) if i==5 else g.building_y(46.,-27.)
   var surface=base+(1.2 if i==5 else 1.29)
   if i==6:m.root.position.z=-28.76
   m.root.position.y=base+.345
   s.surface=(surface-m.root.position.y)/m.root.scale.x
  _tools(m,s,i)

func _prop(b,m,s):
 var n=b.flush(m.root)
 n.hide()
 n.visibility_range_end=39.
 s.props.append(n)
 return n

func _tools(m,s,i):
 var b=Craft.new()
 var cream=Color("f4e0b8")
 var ink=Color("393334")
 var rust=Color("ad4431")
 match i:
  2:
   for j in 9:
    var d=Vector3(cos(j*2.4),0.,sin(j*2.4))
    var tip=d*.077+U*(.15+.036*cos(j*1.5))
    b.rod(d*.025-U*.105,tip,.008,Color("9bca38"),.002,5)
    b.rod(d*.025-U*.105,d*.047-U*.136,.003,Color("8d5c2b"),.001,5)
   s.seedlings=_prop(b,m,s)
   # Seed heads, stalks, twisted straw binding.
   for j in 15:
    var d=Vector3(cos(j*2.4),0.,sin(j*2.4))
    var end=d*.095+U*(.25+.045*sin(j*4.35))
    b.rod(d*.046-U*.14,end,.006,Color("86903d"),.003,5)
    b.rod(end,end+d*.047-U*.025,.012,Color("c8953a"),.004,6)
   for j in 3:b.ring(U*(j*.007-.037),X,Z,.065,.005,Color("8e5c31"),12)
  3:
   var tip=Vector3.ZERO
   for j in 10:
    var end=Vector3(0.,-.002*j*j,-.31*(j+1))
    b.rod(tip,end,.016-j*.001,Color("be883e"),.015-j*.001)
    b.rod(tip,tip-Z*.021,.018-j*.001,Color("674327"))
    tip=end
   s.tip=tip
   b.rod(Z*.21,-Z*.08,.022,Color("64432d"))
   s.pole=_prop(b,m,s)
   b.rod(Vector3.ZERO,U,.0022,cream)
   s.line=_prop(b,m,s)
   b.egg(Vector3.ZERO,Vector3(.033,.054,.033),rust)
   b.rod(U*.018,U*.09,.009,cream)
  4:
   s.item=preload("res://newspaper.gd").copy(m.root)
   s.item.hide()
   s.props.append(s.item)
   return
  5:
   b.box(Vector3.ZERO,Vector3(.172,.108,.143),Color("ce9c5b"))
   for k in [-1,1]:b.box(X*.052*k,Vector3(.006,.113,.148),cream)
   b.box(Vector3.ZERO,Vector3(.177,.115,.006),cream)
   b.egg(U*.062,Vector3(.022,.009,.01),cream)
   s.parcel=_prop(b,m,s)
   # A folded stack of rupee notes for closing the till.
   for j in 5:
    var p=U*(.003*j)
    b.box(p,Vector3(.144,.002,.073),Color("afd1a2") if j%2==0 else cream)
   b.box(U*.014,Vector3(.116,.002,.053),Color("547559"))
   b.rod(U*.015,U*.016,.016,cream,-1,12)
  6:
   b.box(Vector3.ZERO,Vector3(.21,.007,.136),cream)
   b.box(Vector3(.076,.005,-.041),Vector3(.039,.002,.035),rust)
   for j in 3:b.box(Vector3(0.,.005,.012*j),Vector3(.085-.016*j,.002,.004),ink)
 s.item=_prop(b,m,s)

func _task(i,s,offset=0):
 return TASKS[i][(s.step+offset)%TASKS[i].size()]

func _field_plan(g,step):
 if step==2:return "Water"
 if g.get("paddy")==null:return "Harvest"
 var verb=g.paddy.staff_plan(0 if step<2 else 1)
 return "Water" if verb=="Transplant" and g.farm_level>.078 else verb

func _field_name(g,s,offset):
 var step=(s.step+offset)%5
 var todo=_field_plan(g,step)
 if (s.step<2 and step<2) or (s.step>=3 and step>=3):todo=s.get("chore",todo)
 var pair={"Harvest":["Gather rice stalks","Tie a sheaf"],"Transplant":["Transplant seedlings","Check seedling spacing"],
  "Weed":["Pull weeds","Check roots"],"Inspect":["Inspect leaf tips","Look over the field"],
  "Water":["Check the water level","Wait for the water to recede"]}
 return pair[todo][1 if step in [1,4] else 0]

func describe(g,i):
 var s=workers[i]
 var now=_field_name(g,s,0) if i==2 else _task(i,s)[0]
 var later=_field_name(g,s,1) if i==2 else _task(i,s,1)[0]
 if not g.cast[i].root.visible:return {"current":"At home","next":now}
 if s.tea>0.:return {"current":"Tea break","next":now}
 if i<=4 and g.raining:return {"current":"Wait out the rain","next":now}
 if s.get("blocked",false):return {"current":"Wait for a clear path","next":now}
 if s.walking:return {"current":"Walk back to the bait" if i==3 and s.step==2 else GOALS[i],"next":now}
 if i>=5 and g.cast[i].get("attention",0.)>.2:return {"current":"Attend to a customer","next":now}
 if i<5 and _task(i,s)[2]!=_task(i,s,1)[2]:
  later="Walk back to the bait" if i==3 and s.step==1 else GOALS[i]
 return {"current":now,"next":later}

func move_worker(g,i,dt,near):
 var m=g.cast[i]
 var s=workers[i]
 var task=_task(i,s)
 var pace=0.
 s.blocked=false
 s.walking=false
 s.ready=true
 if i<=4:
  var name0=g.jobs_done[i-2]
  var given=g.jobs.has(name0)
  if given and not s.given:s.tea=10.5
  s.given=given
  s.tea=maxf(0.,s.tea-dt) if given else 0.
  m.holding_cup=s.tea>0.
  var target=g.villagers_home[i-1]+(Z if i==4 else X)*task[2]
  if i==2 and s.step!=2:target.z-=.45
  var d=target-m.root.position
  d.y=0.
  s.walking=d.length_squared()>.0002
  var yaw=atan2(-d.x,-d.z) if s.walking else task[3]
  var pause=m.holding_cup or g.raining or m.get("attention",0.)>.01
  if not pause:
   m.root.rotation.y=rotate_toward(m.root.rotation.y,yaw,dt*(2.4 if i==4 else 3.8))
   if s.walking and absf(angle_difference(m.root.rotation.y,yaw))<.36:
    var old=m.root.position
    var step=old.move_toward(old+d,dt*(.69 if i==4 else .89))
    var actor=g.actor.position
    var closer=step.distance_squared_to(actor)<old.distance_squared_to(actor)
    s.blocked=(near and closer and step.distance_squared_to(actor)<.77*.77) or not g.traffic_brain.cross_safe(old,step)
    if not s.blocked:m.root.position=step
    pace=m.root.position.distance_to(old)/maxf(dt,.001)
  s.ready=not s.walking and not g.raining and not m.holding_cup and absf(angle_difference(m.root.rotation.y,yaw))<.24 and m.get("attention",0.)<.05
  m.root.position.y=g.surface_height(m.root.position.x,m.root.position.z)+.005
  m.pedestrian=true
  g.pose(m,dt,pace)
  g.markers[name0]=m.root.position
 else:
  s.ready=m.get("attention",0.)<.15
 if s.ready:
  if i==2:
   if s.step in [0,3] and s.elapsed==0.:s.chore=_field_plan(g,s.step)
   var touch=task[1]*.43
   if s.step in [0,3] and s.elapsed<touch and s.elapsed+dt>=touch and g.get("paddy")!=null:
    g.paddy.staff_work(0 if s.step==0 else 1,s.chore,g.farm_level)
  s.elapsed+=dt
  if s.elapsed>=task[1]:
   s.elapsed=0.
   s.step=(s.step+1)%TASKS[i].size()
   if i==2 and s.step in [0,2,3]:s.erase("chore")
   if s.step==0:s.round+=1
   s.ready=false

func _pulse(t,a,b,c,d):
 return smoothstep(a,b,t)-smoothstep(c,d,t)

func _hand(g,m,j,point,weight):
 g.grasp(m,j,m.root.to_global(point),weight)

func _drink(g,m,s):
 var t=10.5-s.tea
 var cup=s.cup
 var amount=150.
 var raise=0.
 var tilt=0.
 for j in 3:
  var u=t-3.15*j
  var take=smoothstep(1.05,2.18,u)
  var contact=_pulse(u,.96,1.08,2.18,2.39)
  raise+=_pulse(u,.24,1.,2.39,3.08)
  amount-=50.*take
  if contact>0.:tilt=contact*g.chaya.tilt_for(1,maxf(1.,amount))
 # As the glass rotates its near rim stays at the portrait's actual lips.
 var face=m.head.get_node("Portrait")
 m.head.rotation.x=lerpf(m.head.rotation.x,.19*tilt,raise)
 var mouth=m.root.to_local(face.to_global(Portrait._front(m.profile,0.,.064,.005)))
 var basis=Basis(U,PI*.5*raise)*Basis(Z,tilt)
 var goal=mouth-basis*Vector3(-.026,.102,0.)
 cup.node.position=Vector3(.13,.99,-.319).lerp(goal,raise)
 cup.node.basis=basis
 var wrist=cup.node.to_global(cup.wrist)
 var size0=m.root.global_basis.get_scale().x
 var arm=m.arms[1]
 var pole=m.root.global_basis*Vector3(1.19,-1.,.63)
 var elbow=g.limb_joint(arm.global_position,wrist,pole,.284*size0,.23*size0)
 g.aim_down(arm,elbow-arm.global_position,size0)
 g.aim_down(m.fore[1],wrist-elbow,size0)
 cup.node.show()
 cup.grip.show()
 m.hands[1].hide()
 if s.get("last_volume",-1.)!=amount or s.get("last_tilt",-1.)!=tilt:
  g.chaya.serve_glass(cup,amount,tilt)
  s.last_volume=amount
  s.last_tilt=tilt

func _harvest(g,m,s,t,w):
 var gather=s.step not in [1,4]
 var chore=s.get("chore","Water")
 if not gather and chore!="Harvest":
  m.head.rotation.y=lerpf(m.head.rotation.y,.37*sin(t*TAU),w)
  m.head.rotation.x=lerpf(m.head.rotation.x,-.3,w)
  return
 var dip=_pulse(t,.05,.31,.48,.78) if gather else 0.
 var bend=(.16+1.12*dip)*w
 var ankles=[m.feet[0].global_position,m.feet[1].global_position]
 var pivot=m.hips.position
 var r=Basis(X,-bend)
 m.body.transform*=Transform3D(r,pivot-r*pivot)
 m.body.position-=U*.14*dip
 for j in 2:g.plant(m,j,ankles[j],-m.root.global_basis.z)
 g.finish_clothes(m)
 m.head.rotation.x=lerpf(m.head.rotation.x,-.29+.62*dip,w)
 var middle=Vector3(.02,.95,-.37).lerp(Vector3(-.014,.302,-.692),dip)
 var wrap=sin(t*TAU*2.) if not gather else 0.
 _hand(g,m,0,middle-X*.076,w)
 _hand(g,m,1,middle+Vector3(.088,.08*wrap,.037*wrap),w)
 var tool=null
 if chore=="Harvest" and (not gather or t>.35):tool=s.item
 if (chore=="Transplant" and t<.46) or (chore=="Weed" and t>.45):tool=s.seedlings
 if tool!=null and w>.8:
  tool.show()
  tool.position=m.root.to_local((m.hands[0].global_position+m.hands[1].global_position)*.5)-U*.052
  tool.rotation=Vector3(-.32+.22*dip,0.,.21*wrap)

func _fish(g,m,s,t,w):
 if s.step==2:
  var q=Vector3(0.,1.03,-.32)
  _hand(g,m,0,q-X*.046,w)
  _hand(g,m,1,q+X*.053+U*.04*sin(t*TAU*4.),w)
  return
 var lift=_pulse(t,.02,.38,.59,.96) if s.step in [1,4] else 0.
 var grip=Vector3(.155,1.02+.16*lift,-.351)
 var angle=.083+.357*lift+.014*sin(s.elapsed*2.4)
 s.pole.transform=Transform3D(Basis(X,angle),grip)
 _hand(g,m,1,grip,w)
 _hand(g,m,0,grip+Vector3(-.165,-.025,-.076),w*.73)
 if w<.93:return
 s.pole.show()
 var tip=s.pole.to_global(s.tip)
 var end=Vector3(tip.x+.28,-.20+.025*sin(s.elapsed*4.1),tip.z+.22)
 end.y+=lift*1.12
 s.item.show()
 s.item.global_position=end
 s.line.show()
 var d=tip-end
 s.line.global_transform=Transform3D(Basis(Quaternion(U,d.normalized())).scaled_local(Vector3(1.,d.length(),1.)),end)

func _paper(g,m,s,t,w):
 if s.step not in [0,3]:return
 var h=_pulse(t,.12,.21,.81,.95)
 s.item.position=Vector3(0.,.918+.21*h,-.373)
 s.item.rotation=Vector3(-.62+.29*h,0.,.036*sin(14.*t))
 m.head.rotation.x=lerpf(m.head.rotation.x,-.38+.14*h,w)
 m.head.rotation.y=lerpf(m.head.rotation.y,.125*sin(18.*t),w)
 for j in 2:
  _hand(g,m,j,s.item.transform*Vector3((2*j-1)*.226,-.066,.016),w)
 s.item.visible=w>.93

func _counter(g,m,s,t,w,i):
 var letter=i==6
 var wait=s.step==3 or (i==5 and s.step==1)
 var lift=_pulse(t,.21,.42,.64,.84) if not wait else 0.
 var shift=smoothstep(.24,.78,t)
 var notes=i==5 and s.step==2
 var prop=s.parcel if i==5 and not notes else s.item
 var height=.007 if letter or notes else .055
 var p=Vector3(0.,s.surface+height,-.354)
 if letter:
  p.z=-.487+.145*lift
  p.x=.087*(1.-2.*shift)
  p.y+=.189*lift
 else:
  p.y+=(.193 if notes else .048)*lift
  p.z+=.042*lift
 var tilt=-.56*lift if letter or notes else 0.
 prop.transform=Transform3D(Basis(X,tilt),p)
 prop.visible=not wait and w>.92
 var tie=sin(t*TAU*4.)*lift
 for j in 2:
  var hand=Vector3((2*j-1)*.185,s.surface+.057,-.34)
  if letter:hand=Vector3((2*j-1)*.16,s.surface+.12,-.313)
  if not wait:
   hand=prop.transform*Vector3((2*j-1)*(.103 if letter else (.07 if notes else .098)),.031+.027*tie*j,0.)
  _hand(g,m,j,hand,w)
 if not wait:m.head.rotation.x=lerpf(m.head.rotation.x,-.39+.148*lift,w)

func tick(g,_dt):
 for i in workers:
  var s=workers[i]
  var m=g.cast[i]
  for prop in s.props:prop.hide()
  if i<=4:
   if s.get("drinking",false):
    s.cup.node.hide()
    m.hands[1].show()
    s.drinking=false
  if not m.root.visible or m.root.position.distance_squared_to(g.actor.position)>40.*40.:continue
  if i<=4 and s.tea>0.:
   s.drinking=true
   _drink(g,m,s)
   continue
  if not s.ready or (m.has("umbrella") and m.umbrella.lift>0.):continue
  var task=_task(i,s)
  var t=s.elapsed/task[1]
  var w=_pulse(s.elapsed,0.,.42,task[1]-.51,task[1])
  match i:
   2:_harvest(g,m,s,t,w)
   3:_fish(g,m,s,t,w)
   4:_paper(g,m,s,t,w)
   5,6:_counter(g,m,s,t,w,i)
