extends SceneTree
func _initialize():run.call_deferred()
func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 var birds=g.wildlife.village
 birds.rng.seed=2634
 g.mins=700.
 var initial=0
 var visits=0
 var kinds={}
 var departures=0
 var bad=0
 for frame in 2100:
  birds.tick(g,.05,Vector3.ZERO,frame*.05)
  var positions=[]
  for r in birds.flock:
   if r.flight>0.:
    if r.get("was_on_wire",false):departures+=1
    r.was_on_wire=false
    continue
   if not r.get("wire",false):continue
   if frame==0:initial+=1
   elif not r.get("was_on_wire",false):visits+=1
   r.was_on_wire=true
   kinds[r.kind]=true
   var feet=r.body.position-Vector3.UP*(r.feet+.01)
   var on_line=false
   for s in g.service_lines.perches:
    if feet.distance_to(s.point)<.001:on_line=true
   if not on_line or feet in positions or r.kind==2 or r.wings[0].visible:
    if bad<3:print(frame," err ",r.kind," foot ",feet," wire ",on_line," duplicate ",feet in positions," wings ",r.wings[0].visible, " destination ",r.perch)
    bad+=1
   positions.append(feet)
 g.mins=1220.
 birds.tick(g,.04,Vector3.ZERO,110.)
 for r in birds.flock:
  if r.body.visible:bad+=1
 print("Wire perches: ",initial," resting, ",visits," arrivals, ",departures," takeoffs, species ",kinds.keys()," contact errors ",bad)
 quit(0 if initial>=2 and visits>0 and departures>0 and kinds.size()==3 and bad==0 else 1)
