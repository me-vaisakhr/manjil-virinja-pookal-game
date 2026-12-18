extends SceneTree
const Checks=preload("res://sound_checks.gd")
var test=true
var loan={"voice":preload("res://road_voice.gd").new(),"body":null}
var errors=0
func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if not ok:errors+=1
func _init():call_deferred("go")
func go():
 var now=Time.get_ticks_usec()
 Checks.run(self)
 print("Tests ran in ",(Time.get_ticks_usec()-now)*.001)
 var patch=loan.voice
 var ctx={"test":true,"audio":null,"contacts":{"emitters":[]},"actor":Node3D.new(),"traffic":[],"bus":Node3D.new(),"service_model":"bus","bus_speed":0.,"in_house":false}
 root.add_child(ctx.actor)
 root.add_child(ctx.bus)
 ctx.bus.position=Vector3(200,0,0)
 var mock=Node3D.new()
 root.add_child(mock)
 patch.bank.read_bank()
 for i in 5:patch.nearby.append({"p":patch.player(mock,true),"body":null,"key":"","v":0.,"rpm":0.,"gear":1,"load":0.,"gain":0.,"stop":false,"dist":100.})
 for i in 2:patch.tails.append(patch.player(mock,true))
 for i in 7:patch.shots.append(patch.player(mock))
 for i in 4:patch.spatial.append(patch.player(mock,true))
 for i in 10:
  var body=Node3D.new()
  root.add_child(body)
  body.position=Vector3(i+1,0,0)
  ctx.traffic.append({"body":body,"model":"matador","vel":0.})
 var handoffs=0
 var dropped=0
 for step in 120:
  if step%12==11:
   for car in ctx.traffic:car.body.position.x=11.-car.body.position.x
  var state={}
  for s in patch.nearby:
   if s.p.playing and s.p.volume_db>-60.:state[s.p]=s.body
  patch.crowd(ctx,loan,.1)
  for s in patch.nearby:
   if state.has(s.p) and state[s.p]!=s.body and s.body:dropped+=1
   if s.body:patch.mix_loop(s.p,s.gain,1.,.10,10.)
   else:patch.mix_loop(s.p,0.,1.,.10,49.)
  for p in patch.tails:
   if p.playing:
    if state.has(p):handoffs+=1
    patch.mix_loop(p,0.,1.,.10,49.)
  await physics_frame
 check(handoffs>0 and dropped==0,"Live slot handovers "+str(handoffs)+" loud steals "+str(dropped))
 for p in patch.all:p.stop()
 mock.queue_free()
 for i in 15:await physics_frame
 for i in 15:await physics_frame
 quit(errors)
