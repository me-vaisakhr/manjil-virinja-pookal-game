extends SceneTree
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func advance(n):
  for j in n:
   pos=actor.position
   hero.root.position=pos
   pose(hero,1./60.,0.,2 if mode=="sit" else 0)
   commons.tick(self,1./60.)
   finish_clothes(hero)
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  preload("res://village20_checks.gd").run(self)
  for i in 3:
   var seat=preload("res://route12.gd").bench(self,i)
   var before=seat+Vector3(.81,0.,0.)
   before.y=surface_height(before.x,before.z)
   leave_vehicle(before)
   hero.root.position=before
   sit_down(seat)
   check(commons.seated and actor.position==before and not commons.company(self),"bench starts at player "+str(i))
   advance(39)
   check(hero.body.rotation.x<-.55 and commons.blend>.6,"weight forward while lowering")
   advance(23)
   var hip=hero.root.to_local(hero.hips.global_position)
   check(absf(hip.y-.101)<.001 and absf(actor.position.y-seat.y-.57)<.001,"pelvis at seat height")
   check(hero.hands[1].global_position.distance_to(hero.knees[1].global_position)<.29,"hand at knee")
   interact()
   advance(21)
   check(commons.getting_up and hero.body.rotation.x<-.76,"weight over feet to rise")
   advance(41)
   check(mode=="foot" and not resting and not commons.seated and not commons.bench and actor.position.distance_to(before)<.001,"return to walk")
   sit_down(seat)
   advance(17)
   interact()
   advance(18)
   check(mode=="foot" and not commons.seated and actor.position.distance_to(before)<.001,"reverse during approach")
  sit_tea()
  interact()
  check(mode=="foot" and not commons.seated,"cancel before first tick")
  preload("res://cafe_checks.gd").new().run(self)
  print("H6 village seating failures ",failures)
  get_tree().quit(int(failures>0))
func _initialize():
 if not OS.get_cmdline_user_args().has("--test"):quit(2);return
 call_deferred("run")
func run():root.add_child(Trial.new())
