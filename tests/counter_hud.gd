extends SceneTree
# Run in a clean profile against the packed village. Use the real station
# interaction, keyboard choices, wallet and save file, not a mock ledger.
const FILE="user://station-payment-test.json"
var g
var failures=0

func _initialize():run.call_deferred()

func check(condition,label):
 if not condition:
  failures+=1
  printerr("FAIL ",label)

func desk():
 g.leave_vehicle(g.incidents.station.desk-Vector3.BACK*.89)
 g.yaw=PI
 g.pitch=.12
 g.update_camera(1.)
 g.update_prompt()
 g.interact()
 check(g.dialogue!="","station prompt opens a dialogue")

func press(key):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 g._unhandled_input(e)

func reload_wallet():
 g.save_game(FILE)
 g.cash=0
 g.incidents.restore({})
 g.load_game(FILE)

func run():
 root.disable_3d=true
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 g.test=true
 g.arrival.cancel(g)
 g.day=1
 g.mins=1010.
 g.cash=55
 await physics_frame
 var s=g.incidents
 var reports=[{"kind":"Pedestrian","x":-86.,"z":-9.4,"fee":12,"filed":true,"surrendered":true,"day":1,"id":7},
  {"kind":"Vehicle damage","x":-86.,"z":-34.,"fee":20,"left":true,"filed":true,"surrendered":true,"day":1,"id":8}]
 s.restore({"cases":reports})
 desk()
 check(s.alert().fee==32 and s.alert().count==2 and g.dialogue.contains("#7") and g.dialogue.contains("Also open  #8"),"two reports at the register")
 var h=g.hud
 var view=h.size
 for size in [Vector2(1440,1899),Vector2(1440,900),Vector2(1792,810)]:
  h.size=size
  var previous=Rect2()
  for i in 3:
   var r=h.action_area(i)
   check(r.has_area() and Rect2(Vector2.ZERO,size).encloses(r) and not previous.intersects(r),"visible separate payment choices")
   previous=r
 h.size=view
 press(KEY_1)
 check(g.notice.contains("#7 closed") and g.notice.contains("₹20"),"receipt names the report and remaining balance")
 reload_wallet()
 check(g.cash==43 and s.alert().fee==20 and s.alert().count==1,"first payment survives reload")
 desk()
 check(g.dialogue.begins_with("Accident report  #8") and g.dialogue.contains("Last payment ₹12  ·  #7 closed"),"next charge belongs to a different report")
 press(KEY_1)
 reload_wallet()
 desk()
 check(g.cash==23 and s.alert().fee==0 and g.dialogue.contains("No outstanding cases") and g.dialogue.contains("Last payment ₹20  ·  #8 closed") and g.actions.size()==1,"no payment option after clearing reports and reloading")
 press(KEY_ESCAPE)
 g.cash=55
 s.restore({"cases":reports})
 desk()
 press(KEY_2)
 reload_wallet()
 check(g.cash==23 and s.alert().fee==0 and s.cases.paid_total==32,"pay all clears both in one transaction")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
 print("Station payments, layout and save/load checks, failures = ",failures)
 quit(1 if failures else 0)
