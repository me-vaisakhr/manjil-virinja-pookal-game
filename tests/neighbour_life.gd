extends SceneTree
const Save="user://test_neighbour_life.json"
var errors=[]
var g
var k
func _initialize():run.call_deferred()
func check(ok,label):
 if not ok:
  errors.append(label)
  printerr("FAIL ",label)
func advance(frames):
 for i in frames:
  g.mins+=.05*g.atmosphere.STEP
  k.tick(g,.05)

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.mins=1100.
 g.raining=false
 g.weather_amount=0.
 k=g.households
 var h=k.families[0]
 var table=h.frame*Vector3(-.68,.39,-1.02)
 g.leave_vehicle(table)
 advance(3)
 var kid=h.family[2]
 var e=k.encounters
 g.social.remember(kid.id,"tutored",g.day,g.mins)
 g.mins=kid.times[kid.tasks.rfind("Eating")]+5.
 advance(38)
 check(e.pair.size()==2 and e.pair[0].id==kid.id,"tutored child leads the conversation at supper")
 if not e.pair.is_empty():
  var adult=e.pair[1]
  check(not adult.child and kid.exchange.speaking and not adult.exchange.speaking,"listener and speaker")
  check(e.subtitle().contains("mango"),"supper about the lesson")
  check(g.journal.describe(g,{"kind":"resident","subject":kid}).current.contains(adult.who),"follow card")
  g.leave_vehicle(h.frame.origin+Vector3.RIGHT*29.)
  advance(2)
  check(e.pair.is_empty() and not adult.has("exchange") and not kid.has("exchange"),"no stale conversation after streaming")
  check(g.social.affinity(kid.id,adult.id)==0 and g.social.news(adult.id,g.day).is_empty(),"interruption cannot carry news")
  g.leave_vehicle(table)
  advance(100)
  check(not e.pair.is_empty() and e.pair[1].exchange.speaking and not kid.exchange.speaking,"adult replies")
  advance(61)
  check(e.pair.is_empty() and g.social.affinity(kid.id,adult.id)==1,"one completed contact")
  check(g.social.news(adult.id,1).get("source","")==kid.id and g.social.trust(adult.id)==0,"news records its source without automatic trust")
  g.save_game(Save)
  g.social.restore({})
  g.load_game(Save)
  check(g.social.affinity(kid.id,adult.id)==1 and g.social.news(adult.id,1).get("source","")==kid.id,"save and reload")
  DirAccess.remove_absolute(ProjectSettings.globalize_path(Save))
 # A concrete break between friends. Use the same mouths, needs, menus and
 # accounts as a working pair, with adjacent marks on an open patch.
 e.stop()
 g.mins=775.
 k.budget.restore({})
 var donor=k.families[4]
 var p=g.sand.sites.registration
 g.leave_vehicle(p)
 advance(3)
 var one=h.family[1]
 var two=donor.family[1]
 var people=[one,two]
 for i in 2:
  var a=people[i]
  k._prepare(g,k.families[a.family])
  if not a.m:k.cast.build(g,a)
  a.world=p+Vector3.RIGHT*(i*1.45-.72)
  a.m.root.position=a.world
  a.task="Lunch break"
  a.outdoors=true
  a.walking=false
  a.greet=0.
  a.queue.clear()
  a.chat_after=0.
 k.visible=people
 g.social.contact(one.id,two.id,1,600.,"work")
 var from=k.budget.review(donor,1,g.mins)
 var to=k.budget.review(h,1,g.mins)
 var before=from.rice
 g.dialogue=""
 for i in 66:e.tick(g,k,.05,false)
 check(e.topic.get("share",false) and from.rice==before and to.short,"offer before handover")
 e.interrupt(one)
 check(from.rice==before and to.short,"cancelled offer")
 for i in 170:e.tick(g,k,.05,false)
 check(from.rice==before-1 and to.rice==1 and not to.short,"one measure moves on completed reply")
 print("Neighbour conversations, interruption, news, save and sharing failures ",errors.size())
 quit(0 if errors.is_empty() else 1)
