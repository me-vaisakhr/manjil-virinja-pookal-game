extends RefCounted
const Social=preload("res://greetings.gd")

static func run(g):
 var old=[g.game_time,g.actor.position,g.hero.root.transform,g.mode,g.in_house,g.board,g.raining]
 var m=g.walker[7].m
 var restore=m.root.transform
 var shade=m.umbrella.node.visible
 # Sample the open approach. The extended railing now crosses the old sightline.
 var x=g.CHANNEL_X+g.DECK_HALF+3.5
 var at=Vector3(x,g.surface_height(x,-14.37),-14.37)
 var w={"m":m,"who":"Latha","delay":0.,"shade":m.umbrella.node}
 m.root.position=at
 m.root.rotation.y=0.
 w.shade.visible=false
 g.mode="foot"
 g.board={}
 g.in_house=false
 g.raining=false
 g.hero.root.rotation.y=PI
 g.game_time=10.
 var s=Social.new()
 var glances=0
 var raised=0
 for i in 100:
  var stranger={"m":m,"who":"Guest "+str(i),"shade":w.shade}
  _at(g,at,2.6)
  s.pass_by(g,stranger,.016)
  if stranger.has("recognized"):glances+=1
  if stranger.get("raise_hand",false):raised+=1
  g.game_time+=5.
 g.check(glances>0 and glances<40 and raised==0,"most strangers keep walking and none initiate a wave")
 _at(g,at,2.)
 g.hero.root.rotation.y=0.
 s.pass_by(g,w,.016)
 g.check(not w.has("recognized"),"no automatic greeting to a turned back")
 g.hero.root.rotation.y=PI
 w.met=g.day
 # Find a familiar encounter that chooses a hand gesture.
 for i in 45:
  _at(g,at,7.)
  s.pass_by(g,w,.016)
  _at(g,at,2.6)
  s.pass_by(g,w,.016)
  if w.get("raise_hand",false):break
  g.game_time+=90.
 var other={"m":m,"met":g.day,"who":"Latha","shade":w.shade,"visits":w.get("visits",1)-1}
 s.pass_by(g,other,.016)
 g.check(w.get("raise_hand",false) and not other.has("recognized"),"a familiar neighbour can signal once without the crowd waving together")
 var count=0
 var high=false
 var level=0.
 var start=g.game_time
 var quiet=true
 for i in 301:
  g.game_time=start+i/60.
  _at(g,at,1.2)
  g.pose(m,1./60.,0.)
  s.pass_by(g,w,1./60.)
  var hand=m.root.to_local(m.hands[0].global_position).y
  level=maxf(level,hand)
  if hand>1.18 and not high:count+=1
  high=hand>1.18
  if i>90 and (hand>.9 or m.attention>0. or w.delay>0.):quiet=false
 g.check(quiet and count==1 and level>1.28,"Latha lifts and lowers her hand once, then disengages even with the player still 1.2 m away")
 var visits=w.get("visits",0)
 _at(g,at,7.)
 s.pass_by(g,w,.016)
 _at(g,at,2.)
 s.pass_by(g,w,.016)
 g.check(w.get("visits",0)==visits,"immediate return cannot trigger fresh recognition")
 g.game_time+=100.
 for d in [1.24,3.41,3.2,2.8,1.27]:
  _at(g,at,d)
  s.pass_by(g,w,.016)
 g.check(w.get("visits",0)==visits and m.attention==0.,"waiting out the cooldown and hovering near the greeting radius do not rearm a wave")
 _at(g,at,7.)
 s.pass_by(g,w,.016)
 _at(g,at,2.)
 s.pass_by(g,w,.016)
 g.check(w.get("visits",0)==visits+1,"leaving the encounter and returning after cooldown allows a new decision")
 s.reply(g,w)
 s.pass_by(g,w,.016)
 var answer=m.replying
 g.game_time+=5.
 s.pass_by(g,w,.016)
 g.check(answer and not m.replying and m.attention==0.,"a requested conversation gets a finite attentive response")
 w.route=[at+Vector3.BACK,at+Vector3.FORWARD*4.]
 w.next=1
 for i in 100:Social.yields(w,at+Vector3.FORWARD*.04,at+Vector3.FORWARD*.81,.016)
 g.check(w.next==1 and not Social.yields(w,at+Vector3.BACK*.04,at+Vector3.FORWARD*.81,.016),"a blocked pedestrian keeps the errand without walking through the player")
 var staff={"root":m.root,"head":m.head}
 _at(g,at,2.)
 s.patron(g,staff,.016,true)
 g.game_time+=.6
 s.patron(g,staff,.016,true)
 var looked=staff.attention>.9
 g.game_time+=26.
 s.patron(g,staff,.016,true)
 g.check(looked and staff.attention==0. and staff.look_time<g.game_time-25.,"a customer waiting at the counter does not keep the shopkeeper staring")
 m.root.transform=restore
 w.shade.visible=shade
 g.game_time=old[0]
 g.actor.position=old[1]
 g.hero.root.transform=old[2]
 g.mode=old[3]
 g.in_house=old[4]
 g.board=old[5]
 g.raining=old[6]
 print("GREETINGS sampled 100 strangers, ",glances," glances, ",raised," waves. Familiar encounter ",count," peak, wrist ",level)

static func _at(g,point,d):
 g.actor.position=point+Vector3.FORWARD*d
 g.hero.root.position=g.actor.position
