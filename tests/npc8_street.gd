extends SceneTree
# Run with --test. An isolated pair uses the real street conversation
# selector, greeting controller, gaze solver and final clothing pass.
class Trial extends "res://game.gd":
 const STEP=1./60.
 const Canopy=preload("res://umbrella.gd")
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass

 func setup_pair():
  chatter.stop()
  households.encounters.stop()
  game_time=100.
  mins=600.
  day=1
  raining=false
  var x=CHANNEL_X+DECK_HALF+3.5
  var start=Vector3(x,surface_height(x,-14.37),-14.37)
  leave_vehicle(start+Vector3.RIGHT*3.8)
  hero.root.position=actor.position
  for m in cast:
   if not is_same(m,hero):m.root.hide()
  walker.clear()
  for i in 2:
   var p=Looks.preset(7 if i==0 else 2)
   var spot=start+Vector3.FORWARD*1.72*i
   spot.y=surface_height(spot.x,spot.z)
   var m=person(spot,p.shirt,p.cloth,p.hair,p.female,i*PI,p)
   m.pedestrian=true
   m.regular_walker=true
   m.phase=.36
   var w={"m":m,"active":true,"delay":0.,"who":["Ravi","Mini"][i],"social_id":"test/street/"+str(i)}
   umbrellas.prepare(w)
   walker.append(w)
   pose(m,STEP,0.)
  chatter.wait=0.
  chatter.cooldown=0.

 func frame():
  game_time+=STEP
  for w in walker:
   pose(w.m,STEP,0.)
   greetings.pass_by(self,w,STEP)
  chatter.tick(self,STEP)
  finish_people(STEP)

 func speaking_height(m):
  var high=-INF
  for hand in m.hands:high=maxf(high,m.root.to_local(hand.global_position).y)
  return high

 func street_dialogue():
  var peaks=[0.,0.]
  var silent=[0.,0.]
  var tilt_min=[INF,INF]
  var tilt_max=[-INF,-INF]
  var gaze=[0,0]
  var vocal=[0,0]
  var overlaps=0
  var roots=walker.map(func(w):return w.m.root.position)
  var drift=0.
  for n in 412:
   frame()
   if n==0:
    check(chatter.pair.size()==2,"two walkers at the bridge begin a conversation")
    if chatter.pair.size()!=2:return
   if chatter.pair.is_empty():continue
   var t=chatter.time
   if walker[0].m.chat_speaking and walker[1].m.chat_speaking:overlaps+=1
   for i in 2:
    var m=walker[i].m
    var peer=walker[1-i].m
    var height=speaking_height(m)
    drift=maxf(drift,m.root.position.distance_to(roots[i]))
    var forward=-m.head.global_basis.z.normalized()
    var facing=m.head.global_position.direction_to(peer.head.global_position)
    if m.get("chat_speaking",false):
     vocal[i]+=1
     peaks[i]=maxf(peaks[i],height)
    elif (i==1 and t>.5 and t<3.12) or (i==0 and t>3.5 and t<6.27):
     silent[i]=maxf(silent[i],height)
     tilt_min[i]=minf(tilt_min[i],m.head.rotation.x)
     tilt_max[i]=maxf(tilt_max[i],m.head.rotation.x)
     if forward.dot(facing)>.85 and m.has("gaze_target") and m.gaze_target.distance_to(peer.head.global_position)<.08:gaze[i]+=1
  print("Street measurements ",peaks," listening ",silent," tilt ",tilt_min," to ",tilt_max," gaze ",gaze," drift ",drift)
  check(overlaps==0 and mini(vocal[0],vocal[1])>130,"both speakers get a separate turn")
  check(drift<.0001,"conversation preserves actor positions")
  for i in 2:
   check(peaks[i]>1. and peaks[i]>silent[i]+.08,"speaker lifts the wrist on turn "+str(i))
   check(tilt_max[i]-tilt_min[i]>.062 and gaze[i]>110,"listener acknowledges and faces speaker "+str(i))
   var w=walker[i]
   check(not w.has("chatting") and not w.m.has("chat_point") and not w.m.has("chat_speaking") and not w.m.has("street_exchange"),"release conversation ownership "+str(i))
  check(chatter.pair.is_empty() and social.affinity(walker[0].social_id,walker[1].social_id)==1,"one completed social contact")
  # A new global selection round must still respect the per-person delay.
  chatter.cooldown=0.
  chatter.wait=0.
  frame()
  check(chatter.pair.is_empty(),"no same-pair replay during cooldown")

 func interruption():
  for w in walker:w.next_chat=0.
  chatter.wait=0.
  walker[0].m.holding_cup=true
  frame()
  check(chatter.pair.is_empty(),"tea drinker keeps the cup hand")
  walker[0].m.holding_cup=false
  chatter.wait=0.
  day+=1
  for n in 72:frame()
  check(chatter.pair.size()==2,"pair can meet again after a genuine reset")
  var affinity=social.affinity(walker[0].social_id,walker[1].social_id)
  chatter.interrupt(walker[0])
  for n in 48:frame()
  check(chatter.pair.is_empty() and affinity==social.affinity(walker[0].social_id,walker[1].social_id),"interruption earns no relationship credit")
  for w in walker:
   check(not w.has("chatting") and not w.m.has("chat_point") and not w.m.has("gaze_target") and not w.m.has("street_exchange"),"both walkers release the old gaze")

 func rain_hands():
  # Let the same two actors talk with open umbrellas. Each replacement
  # hand must stay on the handle even at the apex of a speaking gesture.
  raining=true
  for w in walker:
   w.next_chat=0.
   umbrellas._step(w.m,1.,true,false)
  chatter.wait=0.
  chatter.cooldown=0.
  var loss=false
  var turns=0
  var error=0.
  for n in 350:
   frame()
   if not chatter.pair.is_empty():turns+=1
   for w in walker:
    var m=w.m
    var shade=m.umbrella
    if not shade.owned or m.hands[1].visible:loss=true
    error=maxf(error,shade.node.to_global(Canopy.WRIST).distance_to(m.hands[1].global_position))
  check(turns>330 and not loss and error<.0001,"both umbrellas retain grip through the speaking turns")
  chatter.stop()

 func familiar_pass():
  # A known pedestrian who does not choose a wave gets one low signal.
  # Keep the player close well after the initial gesture has finished.
  var w=walker[0]
  var m=w.m
  var start=m.root.position
  raining=false
  umbrellas._step(m,1.,false,true)
  # A reloaded walker only has the persisted social record. The 58–85
  # encounter below is above the stranger and wave thresholds.
  social.remember(w.social_id,"met",day-1,mins)
  social.restore(social.snapshot())
  w.erase("met")
  check(social.recalled(w.social_id,"met",day,7),"restored pedestrian remembers meeting the player yesterday")
  w.close_by=false
  w.last_range=INF
  w.hello_until=0.
  w.answered=0.
  greetings.next_notice=0.
  for n in 100:
   var ticket=posmod(hash([w.who,m.profile.seed,n+1,day,0]),100)
   if ticket>=58 and ticket<86:
    w.visits=n
    break
  leave_vehicle(start+Vector3.FORWARD*1.46)
  hero.root.position=actor.position
  hero.root.rotation.y=PI
  var high=false
  var peaks=0
  var apex=0.
  var stale=false
  for n in 205:
   game_time+=STEP
   pose(m,STEP,0.)
   greetings.pass_by(self,w,STEP)
   finish_people(STEP)
   var y=m.root.to_local(m.hands[0].global_position).y
   if y>1.03 and not high:peaks+=1
   high=y>1.03
   apex=maxf(apex,y)
   if n>98 and (high or m.has("passing_ack")):stale=true
  print("Passing greeting ",peaks," peaks, wrist ",apex)
  check(not w.get("raise_hand",false) and peaks==1 and apex>1.1 and apex<1.28 and not stale,"restored acquaintance gives one low acknowledgment, then disengages")

 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  preload("res://greetings_checks.gd").run(self)
  setup_pair()
  street_dialogue()
  interruption()
  rain_hands()
  familiar_pass()
  print("H8 street failures ",failures)
  get_tree().quit(int(failures>0))

func _initialize():run.call_deferred()
func run():root.add_child(Trial.new())
