extends SceneTree

var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)

func _initialize():run.call_deferred()

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.set_process(false)
 g.arrival.active=false
 g.mode="foot"
 g.board.clear()
 g.day=4
 g.mins=600.
 g.cash=17
 var h=g.health
 var rec=g.incidents.recovery
 rec.restore({})
 h.until=0.
 g.pos=h.DOOR
 g.actor.position=g.pos
 check(h.prompt(g) and g.active=="Hospital","dispensary at the entrance")
 h.use(g)
 check(g.dialogue=="","healthy visitor has no treatment menu")
 rec.hit_walker(g,g.actor,13.)
 rec._record(g,"market/porter",7.,true)
 var witness=rec.records["market/porter"].duplicate()
 g.mins+=60.
 check(rec.player(g).hours==71,"one village hour after heavy bruising")
 var original=rec.records[rec.PLAYER].end
 g.pos=h.DOOR+Vector3.RIGHT*4.
 check(not h.prompt(g),"out of reach")
 h.use(g)
 check(g.dialogue=="" and rec.records[rec.PLAYER].end==original,"no remote first aid")
 g.pos=h.DOOR
 h.use(g)
 check(g.dialogue!="" and g.actions.size()>=2,"injury alone offers treatment")
 g.pos+=Vector3.RIGHT*4.
 g.choose(0)
 check(rec.records[rec.PLAYER].end==original and not rec.records[rec.PLAYER].aided,"stale choice after leaving")
 g.pos=h.DOOR
 h.use(g)
 g.choose(0)
 var deadline=rec.records[rec.PLAYER].end
 check(rec.player(g).hours==36 and deadline==g.day*1440.+g.mins+71.*30.,"half the remaining time, rounded up on display")
 check(rec.records[rec.PLAYER].aided and rec.records["market/porter"]==witness,"only the player gets first aid")
 h.use(g)
 check(g.dialogue=="" and rec.records[rec.PLAYER].end==deadline,"no repeat treatment")
 rec.restore(JSON.parse_string(JSON.stringify(rec.snapshot())))
 h.use(g)
 check(g.dialogue=="" and rec.records[rec.PLAYER].aided and rec.records[rec.PLAYER].end==deadline,"first aid survives restore")
 rec.hit_walker(g,g.actor,13.)
 check(rec.player(g).hours==72 and not rec.records[rec.PLAYER].aided,"new injury eligible")
 h.until=g.day*1440.+g.mins+2880.
 h.sneeze=1.
 h.use(g)
 check(g.dialogue!="","combined treatment offered")
 g.choose(0)
 check(h.until==0. and h.sneeze==0. and rec.player(g).hours==36 and rec.records[rec.PLAYER].aided,"one visit treats both")
 rec.restore({})
 h.until=g.day*1440.+g.mins+2880.
 h.sneeze=1.
 h.use(g)
 check(g.dialogue!="","cold alone offers medicine")
 g.choose(0)
 check(h.until==0. and h.sneeze==0. and rec.records.is_empty(),"medicine without injury")
 check(g.cash==17,"all treatment is free")
 print("Dispensary ",checks-errors," passed, ",errors," failed")
 quit(int(errors>0))
