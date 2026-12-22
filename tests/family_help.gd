extends SceneTree
const Talk=preload("res://family_talk.gd")
const Save="user://test_rice_help.json"
var failures=0

func _initialize():run.call_deferred()

func check(ok,text):
 if not ok:
  printerr("FAIL ",text)
  failures+=1

func visit(g,p):
 g.leave_vehicle(p)
 for i in 3:g.households.tick(g,.07)
 await physics_frame
 g.update_prompt()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.mins=775.
 g.raining=false
 g.weather_amount=0.
 g.flags.rice=false
 var k=g.households
 var h=k.families[0]
 var a=h.family[0]
 var table=h.frame*Vector3(-.68,.39,-1.02)
 await visit(g,table)
 var b=k.budget.review(h,g.day,g.mins)
 check(b.short and g.active=="Household" and a.who in g.prompt,"Adult available at lunch "+g.prompt)
 check(g.trails._rice_home(g)==h,"Nearest family shown before meeting")
 check(not Talk._rice_offer(g,h,h.family[2]),"Do not ask a child to accept groceries")
 g.interact()
 check(g.actions.size()==2 and "grocer" in g.actions[0][0],"Directions offered without rice "+g.dialogue)
 g.choose(1)
 check(b.short and not g.flags.rice and g.social.trust(a.id)==0,"Declining has no effect")
 g.interact()
 g.choose(0)
 check(g.hud.atlas.pin_name==g.bazaar.title("grocery"),"Grocer marked")
 await visit(g,g.bazaar.sites.grocery.point)
 var cash=g.cash
 g.interact()
 g.choose(3)
 g.choose(0)
 g.choose(0)
 check(g.flags.rice and g.cash==cash-k.budget.RICE,"Buy rice at West Bazaar")
 g.dialogue=""
 g.actions=[]
 g.trails.start(g,"Village life")
 check(h.who in g.dialogue,"Same family in notebook from shop")
 g.choose(0)
 check(g.hud.atlas.pin_name==h.who+"’s home","Mark return trip")
 await visit(g,table)
 g.interact()
 check(g.actions.size()==2 and "Give" in g.actions[0][0],"In-person offer")
 if g.actions.size()==2:
  var gift=g.actions[0][1]
  g.flags.rice=false
  gift.call()
  check(b.short and g.social.trust(a.id)==0,"Recheck contents of bag")
  g.flags.rice=true
  g.leave_vehicle(g.bazaar.sites.grocery.point)
  gift.call()
  check(b.short and g.flags.rice,"No giving from a distance")
  g.leave_vehicle(table)
  g.choose(0)
  check(not g.flags.rice and b.rice==1 and not b.short and b.gift==1,"One measure delivered")
  check(g.social.trust(a.id)==2 and a.mood=="grateful","Trust earned")
  g.save_game(Save)
  g.load_game(Save)
  await visit(g,table)
  b=k.budget.review(h,g.day,g.mins)
  check(not g.flags.rice and b.gift==1 and g.social.trust(a.id)==2,"Gift survived reload")
  g.flags.rice=true
  gift.call()
  check(g.flags.rice and b.rice==1 and g.social.trust(a.id)==2,"No repeat transfer")
  DirAccess.remove_absolute(ProjectSettings.globalize_path(Save))

 var kid=h.family[2]
 g.social.remember(kid.id,"disrupted",1,579.)
 check(g.social.news(a.id,1).is_empty(),"No remote school news")
 g.social.contact(kid.id,a.id,1,774.,"meal")
 Talk.speak(g,h,a)
 check(kid.who in g.notice and "Teacher" in g.notice and a.mood=="worried","Adult recalls a child's report "+g.notice)
 check(g.social.trust(a.id)==2,"No player trust from hearsay")
 var other=k.families[3]
 var adult=other.family[0].duplicate()
 adult.task="Resting"
 adult.needs={}
 adult.walking=false
 adult.outdoors=false
 var account=k.budget.review(other,g.day,g.mins)
 check(account.goal.to_lower() in Talk._line(g,other,adult,true),"Adult discusses real savings goal")
 adult.needs={"reason":"Rain"}
 check("shower" in Talk._line(g,other,adult,true),"Concern about rain takes priority")
 print("Family help, shop, directions, gift and news failures ",failures)
 quit(int(failures>0))
