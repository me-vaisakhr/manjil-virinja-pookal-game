extends SceneTree

var g
var checks=0
var errors=0
func _initialize():run.call_deferred()

func check(ok,msg):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",msg," active ",g.active," menu ",g.dialogue)

func visit(point,kind):
 g.leave_vehicle(point)
 g.hero.root.position=point
 g.update_prompt()
 check(g.active==kind,"expected "+kind)
 g.interact()
 check(g.dialogue.contains("Kadavu"),"mail menu")

func result():
 print("Post office player checks ",checks,", failures ",errors)
 quit(int(errors>0))

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.mins=575.
 g.cash=3
 g.flags={}
 g.shops.tick(g)
 g.routines.tick(g)
 var p=g.post
 p.restore({})
 p.tick(g,.016)
 var stop=p.rounds.addresses[0]
 check(p.rounds.addresses.size()==5,"address book")
 visit(Vector3(44.95,1.57,-26.91),"Mail")
 if errors:return result()
 g.choose(0)
 check(g.dialogue.contains("Address book"),"select address")
 g.choose(0)
 if not g.slate_editor:
  check(false,"letter editor missing")
  return result()
 g.slate_editor.finish(false,"")
 check(g.cash==3 and p.ledger.letters.is_empty() and not g.slate_editor,"cancel")
 g.choose(0)
 g.slate_editor.finish(true,"   ")
 check(g.dialogue.contains("Address book") and g.cash==3,"blank ignored")
 g.choose(0)
 g.slate_editor.finish(true,"Test")
 check(g.dialogue.contains("Expected delivery") and g.cash==3,"review")
 g.choose(1)
 var message="നമസ്കാരം! Come for tea by the river?"
 g.slate_editor.finish(true," "+message+" ")
 var send=g.actions[0][1]
 g.cash=0
 g.choose(0)
 check(g.dialogue.contains("Postage due") and not p.ledger.letters,"funds required")
 g.choose(0)
 g.cash=3
 g.choose(0)
 send.call()
 check(g.cash==2 and p.ledger.letters.size()==1,"charge once")
 if not p.ledger.letters:return result()
 var item=p.ledger.letters[0]
 check(not item.received and item.text==message and item.due==1440+605,"morning receipt")
 g.choose(0)
 g.choose(0)
 check(g.mins==600. and p.rounds.out and p.tracking==1 and g.hud.atlas.pin_name=="Postman","wait and track")
 g.mins=604.95
 p.tick(g,.016)
 check(not item.received and p.rounds.m.root.visible and not p.rounds.walking,"gate handover")
 g.mins=605.
 p.tick(g,.016)
 check(item.received and p.tracking==0 and g.hud.atlas.pin_name!="Postman","complete at slot")
 check(p.ledger.thanks(stop.id)!="" and p.ledger.thanks(stop.id)=="","one acknowledgement")
 g.mins=730.
 g.shops.tick(g)
 visit(Vector3(48.65,1.57,-27.97),"Postbox")
 if errors:return result()
 g.choose(0)
 g.choose(0)
 g.slate_editor.finish(true,"Second delivery")
 g.choose(0)
 check(p.ledger.letters.front().due==1440+935 and g.cash==1,"afternoon slot")
 g.choose(g.actions.size()-1)
 g.mins=1100.
 g.shops.tick(g)
 p.tick(g,.016)
 check(p.ledger.letters.front().received,"afternoon catch-up")
 var box=Vector3(43.22,1.57,-23.35)
 visit(box,"Pillar box")
 if errors:return result()
 g.choose(0)
 g.choose(3)
 g.choose(1)
 g.slate_editor.finish(true,"x".repeat(164))
 g.choose(0)
 check(g.cash==0 and p.ledger.letters.front().text.length()==160 and p.ledger.letters.front().due==2880+627,"next morning")
 g.choose(g.actions.size()-1)
 visit(box,"Pillar box")
 g.choose(0)
 g.choose(3)
 g.choose(1)
 check(g.dialogue.contains("In transit") and not g.slate_editor,"one pending per address")
 g.choose(0)
 check(g.dialogue.contains("Letter register"),"register access")
 g.choose(g.actions.size()-1)
 var path="user://post-test-%d.json"%OS.get_process_id()
 g.save_game(path)
 p.restore({})
 g.load_game(path)
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 check(p.ledger.letters.size()==3 and p.ledger.letters[2].text==message and p.ledger.letters[2].thanks,"save round trip")
 g.day=2
 g.mins=660.
 p.tick(g,.016)
 check(p.ledger.letters.front().received and g.cash==0,"overnight delivery")
 g.flags.reply=true
 visit_reply(box)
 result()

func visit_reply(box):
 g.leave_vehicle(box)
 g.update_prompt()
 g.interact()
 check(g.flags.get("mailed",false) and g.cash==3,"school quest intact")
