extends SceneTree
class Trial extends "res://game.gd":
 func save_game(_path=SAVE):pass
 func load_game(_path=SAVE):pass
 func cue(name):
  check(hero.get("face_cue",{}).get("mood","")==name,"trigger "+name)
  for j in 12:
   pose(hero,1./60.,0.)
   small_motion(hero,1./60.)
   finish_clothes(hero)
  check(hero.nuance.expression.get(name,0.)>.50,"active expression "+name)
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  preload("res://catches_checks.gd").run(self)
  leave_vehicle(Vector3(bank_at(92.,false)+.65,.04,92.))
  stock={"rod":1}
  catches.cast(self)
  catches.tick(self,catches.FLIGHT+.05)
  cue("peace")
  catches.tick(self,cast_time+.02)
  cue("wonder")
  catches.press(self,KEY_E)
  cue("resolve")
  for j in 280:
   catches.pulling=catches.tension<.5
   catches.tick(self,1./60.)
   if catches.stage=="land":break
  cue("joy")
  catches.tick(self,catches.LAND_TIME+.05)
  catches.cast(self)
  catches.press(self,KEY_E)
  cue("sorrow")
  leave_vehicle(yard_dog.position+Vector3(.91,0,0))
  hero.root.position=actor.position
  fish=1
  check(care_for_dog(true) and fish==0,"dog accepts fish")
  cue("love")
  check(not care_for_dog(true),"dog blocks second interaction")
  village_dog.finish()
  leave_vehicle(Vector3(bank_at(92.,false)+.65,.04,92.))
  hero.root.position=actor.position
  var earlier=hero.face_cue.mood
  monsoon.hit(hero,hero.root.global_position-Vector3.RIGHT,Vector3.RIGHT,Vector3.FORWARD,3.,5.)
  monsoon.react(self,.1)
  check(earlier==hero.face_cue.mood,"tyre spray awaits contact")
  monsoon.react(self,.17)
  for j in 8:
   pose(hero,1./60.,0.)
   small_motion(hero,1./60.)
  var remaining=hero.face_cue.left
  for j in 30:monsoon.react(self,1./60.)
  check(remaining==hero.face_cue.left,"one grimace per splash")
  cue("disgust")
  var road=preload("res://pedestrian_response.gd").new()
  check(road.startle(self,hero.root,hero.root.position+Vector3.RIGHT),"witness responds")
  cue("fear")
  check(not road.startle(self,hero.root,hero.root.position+Vector3.RIGHT),"cannot repeat startle")
  for j in 180:
   pose(hero,1./60.,0.)
   small_motion(hero,1./60.)
  check(not hero.has("face_cue") and hero.nuance.expression.is_empty(),"reaction settles after witness")
  var scene=households.encounters
  scene.topic={"place":"play"}
  var pair=households.families[0].family
  var first=pair[2].duplicate()
  first.seed=8-day
  scene._lines(self,households,first,pair[1])
  check(scene.topic.kind=="disagreement" and scene.topic.tone==["anger","worried"],"dispute")
  var row={"m":hero,"task":"Playing","exchange":{"point":hero.head.global_position+Vector3.FORWARD,"seconds":4.,"speaking":true,"mood":scene.topic.tone[0]}}
  for j in 20:
   pose(hero,1./60.,0.)
   small_motion(hero,1./60.)
   households.cast.react(self,row,j/60.,1./60.)
  check(hero.nuance.expression.get("anger",0.)>.8,"active exchange anger")
  print("H7 event failures ",failures)
  get_tree().quit(int(failures>0))
func _initialize():run.call_deferred()
func run():root.add_child(Trial.new())
