extends SceneTree
const Work=preload("res://family_work.gd")
const U=Vector3.UP
const DT=1./60.
var failures=0

func _initialize():run.call_deferred()

func check(ok,msg):
 if not ok:
  if failures<12:printerr("FAIL ",msg)
  failures+=1

func measure(g,h,a):
 var m=a.m
 var previous
 var feet=[]
 var low=[2.,2.]
 var high=[0.,0.]
 var step=0.
 var error=0.
 var grounded=0
 var depth=-5.
 var heights=[]
 var rest
 var after=false
 var lowest=INF
 var highest=-INF
 var butt_clearance=INF
 var draw=0.
 var first_cut
 var moved_soil=false
 for i in 550:
  if i==210:
   if a.who=="Rosamma":
    g.leave_vehicle(a.world+Vector3.FORWARD*.91)
    g.update_prompt()
    check(g.active=="Household" and g.prompt.contains(a.who),"talk prompt "+g.prompt)
    g.interact()
    check(a.greet>0. and g.notice.contains("Rosamma"),"talk to Rosamma")
   else:
    a.greet=3.4
    a.mood="warm"
  g.households.clock=DT*i
  g.households._pose(g,h,a,DT)
  var tool=m.work_props[0]
  if i==0:feet=m.feet.map(func(f):return f.global_position)
  var hip=m.root.to_local(m.hips.global_position)
  lowest=minf(lowest,hip.y)
  highest=maxf(highest,hip.y)
  var butt=m.body.to_local(tool.to_global(U*Work.BUTT))
  check(butt.distance_to(Vector3(0.,1.49,-.052))>.187,"handle near the face")
  butt_clearance=minf(butt_clearance,-butt.z)
  for j in 2:
   var hand=m.hands[j].to_global(Work.PALM)
   var grip=tool.to_global(-U*j*Work.GRIP)
   error=maxf(error,hand.distance_to(grip))
   low[j]=minf(low[j],hand.y)
   high[j]=maxf(high[j],hand.y)
   check(feet[j].distance_to(m.feet[j].global_position)<.009,"foot slide")
  var tip=tool.to_global(Work.HOE_EDGE)
  var gap=tip.y-g.surface_height(tip.x,tip.z)
  if m.work_count==2:
   var earth=m.work_props[1]
   check(earth.name=="Wet earth" and gap<.12,"soil carried into air")
   moved_soil=moved_soil or (earth.visible and earth.global_position.y>.119 and earth.global_position.distance_to(tip)<.065)
  depth=maxf(depth,-gap)
  if previous!=null:step=maxf(step,tip.distance_to(previous))
  previous=tip
  if i<210:
   heights.append(tip.y)
   if absf(gap)<.005:
    grounded+=1
    check(absf(tip.y-preload("res://paddy_beds.gd").RIDGE)<.01,"blade misses bund crown")
    if first_cut==null:first_cut=tip
    draw=maxf(draw,first_cut.distance_to(tip))
   else:first_cut=null
  if i>250 and i<373:
   if not rest:rest=tip
   check(rest.distance_to(tip)<.001 and absf(gap)<.005,"tool swings while speaking")
  if i>435 and gap>.3:after=true
 check(high[0]-low[0]>.14 and high[1]-low[1]>.25,"arms not bending")
 var stance=m.root.to_local(feet[0])-m.root.to_local(feet[1])
 check(stance.z>.21 and absf(stance.x)>.30,"feet together while swinging")
 check(highest-lowest>.09 and lowest<.65,"no weight transfer")
 check(butt_clearance>.14,"handle passes through shoulder "+str(butt_clearance))
 check(draw>.17 and moved_soil,"blade never draws soil "+str(draw))
 check(step<.098 and grounded>34 and depth<.009 and after,"contact or recovery")
 check(error<.001,"grip error "+str(error))
 print(a.who," ",a.world," grip ",error," travel ",high[0]-low[0]," ",high[1]-low[1]," ground ",grounded," depth ",depth," max step ",step)
 var initial=m.free_hands
 a.task="Lunch break"
 g.households._pose(g,h,a,DT)
 check(m.work_props[0].name=="Tiffin" and not m.has("free_hands"),"open hands at lunch")
 for j in 2:check(m.hands[j].mesh==initial[j],"restore fingers after work")
 a.task="Walking home"
 a.walking=true
 g.households._pose(g,h,a,DT)
 check(not m.work_props[0].visible,"hide tool on walk")
 return heights

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=5
 g.mins=517.
 g.leave_vehicle(Vector3(11.,0.,.15))
 var houses=g.households
 for h in houses.families.slice(0,13):houses._prepare(g,h)
 houses.encounters.wait=100.
 for i in 14:houses.tick(g,.05)
 var morning=[]
 for a in houses.visible:
  if a.trip.job!="Field worker" or a.task!="Working":continue
  morning.append(a.who)
  measure(g,houses.families[a.family],a)
 print("08:37 ",morning)
 check(morning.size()>=2 and "Indira" in morning,"morning pair missing")
 g.day=1
 g.mins=823.
 for i in 3:houses.tick(g,.05)
 var traces=[]
 var found=false
 for a in houses.visible:
  if a.trip.job!="Field worker" or a.task!="Working":continue
  found=found or a.who=="Rosamma"
  var trace=measure(g,houses.families[a.family],a)
  if a.trip.place=="Kadavu north paddy":traces.append(trace)
 check(found and traces.size()>=3,"workers missing at 13:43")
 for i in traces.size():
  for j in i:
   var offbeat=0
   for k in traces[i].size():
    if absf(traces[i][k]-traces[j][k])>.24:offbeat+=1
   check(offbeat>38,"synchronised strokes")
 print("Paddy failures ",failures)
 quit(int(failures>0))
