extends SceneTree

# Run in a disposable HOME with -- --stream-terrain --phone. The village,
# cast, passenger solver, traffic brain and station are the real game systems.
var failures=0
const DT=1./30.
func _initialize():call_deferred("run")
func check(ok,label):
 if ok:return
 failures+=1
 printerr("FAIL ",label)

func strike(g,node,reason):
 # Replay a single contact plane from the motion sweep or physics solver.
 var raw={"velocity":Vector3.RIGHT*9.,"normal":Vector3.LEFT,
  "point":g.jeep_art.global_position+Vector3.RIGHT*.9,"other":node}
 g.incidents.committed(g,"jeep","jeep",g.jeep_art,reason,raw)

func collision_cases(g,car):
 var s=g.incidents
 var rows=s.cases.open_cases
 var before=rows.size()
 car.vel=0.
 strike(g,car.body,car.label)
 strike(g,car.collider,"Chassis")
 check(rows.size()==before+1 and rows.back().driver and rows.back().fee==6,
  "one taxi impact through body and collider creates one Rs 6 case (got %d)"%(rows.size()-before))
 # A different vehicle struck immediately is still a separate accident.
 # On approach the constable is out of the jeep, but responsible for it.
 before=rows.size()
 s.station.phase="approach"
 s.station.speed=0.
 strike(g,s.station.collider,"Chassis")
 check(rows.size()==before+1 and rows.back().occupied,"police collider retains the attended vehicle claim")
 before=rows.size()
 strike(g,s.station.jeep,"Police Jeep")
 check(rows.size()==before,"a solver contact followed by a sweep also counts once")
 before=rows.size()
 s.clock+=.8
 strike(g,car.collider,"Chassis")
 check(rows.size()==before+1,"a new impact after the contact window still counts")

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await physics_frame
 g.test=true
 var s=g.incidents
 s.restore({})
 var desk=s.station
 var brain=g.traffic_brain
 g.mode="foot"
 g.actor.position=Vector3(-20.,0.,-8.)
 g.hero.root.position=g.actor.position
 var cast=[]
 for w in g.walker:
  if not w.m.profile.child and cast.size()<3:
   w.m.root.show()
   w.abode=false
   cast.append(w.m)
  else:w.m.root.hide()
 check(cast.size()==3,"available pedestrians")
 var patient=cast[0].root
 patient.position=Vector3(-52.,.08,-7.3)
 cast[1].root.position=patient.position+Vector3(2.,0.,1.)
 cast[2].root.position=patient.position+Vector3(2.,0.,3.)
 var car=null
 for v in g.traffic:
  if car==null and v.kind=="taxi":
   car=v
   v.body.show()
  else:v.body.hide()
 car.body.position=Vector3(-52.,.49,-9.37)
 car.body.rotation=Vector3(0.,-PI*.5,0.)
 car.path=Curve3D.new()
 car.path.add_point(car.body.position)
 car.path.add_point(car.body.position+Vector3.LEFT*40.)
 car.d=0.
 car.vel=0.
 car.hold=0.
 car.called=false
 car.loop=false
 car.borrowed=false
 brain.reset(car)
 g.presence._collect(g)
 check(s.people.hit(g,patient,Vector3.LEFT*7.,7.),"registered impact")
 s.cases.open(g,s,"Pedestrian",patient.position,7.,patient,g.jeep_art,true)
 var report=s.cases.open_cases[0]
 var repeated={"velocity":Vector3.LEFT*7.,"other":patient}
 s.committed(g,"jeep","jeep",g.jeep_art,"Pedestrian",repeated)
 check(repeated.get("walker_hit",false) and s.cases.open_cases.size()==1,"one impulse on repeat contact")
 check(s.aid.runs.size()==1 and s.aid.helpers.size()==1,"bystander and witness")
 var phases={}
 var last=""
 var previous=car.body.position
 var closest=INF
 for frame in 1800:
  s.people.clear_pose()
  g.game_time+=DT
  g.presence._collect(g)
  brain.observe(g,g.actor.position,false)
  s.aid.tick(g,s,DT)
  s.people.tick(g,DT)
  var state=s.aid.runs.front() if s.aid.runs else (s.aid.trips.front() if s.aid.trips else {})
  var phase=state.get("phase","done")
  if phase!=last:
   print("Aid ",frame*DT,"s ",phase," patient ",patient.position," vehicle ",car.body.position)
   last=phase
  phases[phase]=true
  if phase=="help":
   var helper=state.helper.m
   for arm in state.patient.m.fore:
    closest=minf(closest,arm.global_position.distance_to(helper.hands[1].global_position))
  if previous.distance_to(car.body.position)>.47:
   check(false,"no teleporting the driver")
   break
  previous=car.body.position
  if frame>20 and s.aid.runs.is_empty() and s.aid.trips.is_empty() and s.aid.helpers.is_empty():break
 for phase in ["help","signal","brake","rise","walk","board","hospital","exit","intake","return","done"]:
  check(phases.has(phase),"missing "+phase)
 print("Closest forearm reach ",closest)
 check(closest<.32,"bystander reaches the patient")
 check(report.get("statement",false),"statement taken at station")
 check(report.get("bystander",false),"witness assisted")
 check(not car.borrowed and not patient.has_meta(&"road_patient_seated"),"released car and discharged passenger")
 check(s.alert().stars==2,"pedestrian report")
 report.left=true
 check(s.alert().stars==3,"fleeing the scene")
 var copy=preload("res://road_incidents.gd").new()
 copy.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
 check(copy.alert().stars==3 and copy.alert().fee==s.alert().fee,"persistent wanted state")
 report.at=Vector3(-86.,0.,-9.)
 report.filed=true
 g.actor.position=report.at
 g.hero.root.position=g.actor.position
 var chase=false
 for frame in 600:
  s.people.clear_pose()
  s.tick(g,DT)
  if frame==90:g.actor.position.x+=4.
  if s.warrant.pursuing:chase=true
  if s.custody_time>=0.:break
 check(chase and desk.officer.position.distance_to(g.actor.position)<2.6,"constable followed moving suspect")
 check(s.custody_time>=0.,"arrest after ignoring warning")
 var jail=false
 if s.custody_time>=0.:
  for frame in 220:
   s.cinematic(g,DT)
   if s.caption.contains("lock-up") and g.hero.root.position.distance_to(desk.BASE)<3.2:jail=true
   if s.custody_time<0.:break
 check(jail and s.custody_time<0. and s.warrant.grace>0. and s.alert().fee>0,"custody, release and compensation balance")
 var due=s.alert().fee
 check(s.alert().stars==0 and s.alert().station_due==due and s.alert().phase=="Due at station","custody ends the pursuit")
 # Return to the road past the former one-minute release window.
 g.actor.position=Vector3(-86.,0.,-9.)
 for frame in 400:
  s.people.clear_pose()
  s.tick(g,DT)
 check(desk.phase=="station","officer returned to the desk")
 for frame in 150:
  s.cases.tick(g,s,1.)
  s.warrant.tick(g,s,1.)
 check(s.warrant.grace==0. and not s.warrant.pursuing and s.cases.assigned==-1 and desk.phase=="station","no renewed dispatch after release expires")
 s.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
 check(s.alert().fee==due and s.alert().stars==0 and s.alert().radius==0.,"station balance survives reload without a warrant")
 g.actor.position=desk.desk
 g.cash=1
 s.use(g)
 g.choose(0)
 check(g.cash==0 and s.alert().stars==0 and s.alert().station_due==due-1,"partial compensation does not reopen a warrant")
 # A fresh complaint is actionable, with no escalation from old debts.
 g.actor.position=Vector3(-86.,0.,-9.)
 s.cases.open(g,s,"Cart damage",g.actor.position,7.,null,g.jeep_art,true,false)
 var fresh=s.cases.open_cases.back()
 s.cases.tick(g,s,3.1)
 s.warrant.tick(g,s,DT)
 check(s.alert().stars==1 and s.cases.assigned==fresh.id and s.warrant.pursuing,"new complaint restarts the patrol")
 for frame in 350:
  s.people.clear_pose()
  s.tick(g,DT)
  if s.prompt(g) and s.cases.option=="officer":break
 s.use(g)
 check(g.actions.size()>=2 and g.actions[1][0].contains("Surrender"),"voluntary surrender option")
 if g.actions.size()>=2:g.choose(1)
 check(s.custody_time>=0. and s.alert().stars==0,"voluntary surrender ends active warrant immediately")
 for frame in 220:
  if s.custody_time<0.:break
  s.cinematic(g,DT)
 check(s.alert().station_due==due-1+fresh.fee and s.alert().stars==0,"second release preserves both balances")
 g.actor.position=desk.desk
 g.cash=80
 for i in 2:
  s.use(g)
  g.choose(0)
 check(s.alert().stars==0 and s.alert().fee==0,"paid in full")
 collision_cases(g,car)
 print("Village incident checks ",failures," failures.")
 quit(1 if failures else 0)
