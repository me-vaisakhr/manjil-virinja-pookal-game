extends SceneTree
# Drive the full input handler using only game controls and time steps.
class Review extends "res://game.gd":
 func key(code):
  var e=InputEventKey.new()
  e.keycode=code
  e.pressed=true
  _unhandled_input(e)
 func step():
  game_time+=1./60.
  groves.tick(self,1./60.)
  pose(hero,1./60.,0.)
  groves.animate(self,1./60.)
  update_camera(1./60.)
  update_prompt()
 func draw_frame():
  hud.queue_redraw()
  await get_tree().process_frame
  RenderingServer.force_draw()
 func run_checks():
  set_physics_process(false)
  await get_tree().physics_frame
  await get_tree().physics_frame
  mins=571.
  var tree=groves.orchards[0]
  groves.fall_timer=5000.
  var p=tree.center+Vector3(0.,0.,2.65)
  p.y=surface_height(p.x,p.z)+.03
  leave_vehicle(p)
  hero.root.position=pos
  yaw=0.
  pitch=.16
  update_sky()
  update_camera(1.)
  update_prompt()
  check(active=="Grove","Grove prompt in village")
  key(KEY_T)
  var game_round=groves.contest
  check(game_round.active,"T enters challenge through village key handler")
  for shot in 5:
   for i in 330:
    step()
    if groves.phase=="aim":break
   if not game_round.active or groves.phase!="aim":break
   var goal=game_round.bonus
   for n in groves.choices.size():
    if is_same(groves.target,goal):break
    key(KEY_TAB)
   check(is_same(groves.target,goal),"Tab finds bonus mango %d"%(shot+1))
   if shot==4:key(KEY_SPACE)
   for i in 90:
    step()
    if groves.power>=.493:break
   await draw_frame()
   if shot==4:groves.trim=-groves.crosswind
   key(KEY_E)
   for i in 260:
    step()
    if groves.phase=="bounce":break
   print("Shot ",shot+1," ",game_round.feedback)
   check(game_round.spent==shot+1,"Shot resolved once through village controls")
  check(not game_round.active and game_round.hits>=1,"Round awards points after five throws")
  await draw_frame()
  for i in 135:step()
  key(KEY_T)
  check(game_round.active,"T starts a second round")
  key(KEY_ESCAPE)
  check(not game_round.active and not groves.busy() and not frozen,"Esc returns to the village")
  var point=Vector3(-59.,0.,path_z(-59.)-1.3)
  var a=atan2(1.,path_z(-58.)-path_z(-59.))
  point.y=surface_height(point.x,point.z)+.66
  jeep.global_transform=Transform3D(Basis(UP,a),point)
  passengers.restore_school({"active":true})
  mode="jeep"
  actor.position=point
  hero.root.global_transform=seat_frame()
  pos=point
  yaw=PI+a
  pitch=.23
  update_goal()
  update_prompt()
  update_camera(1.)
  hud.atlas.navigator.tick(hud.atlas,.15)
  check(hud.atlas.navigator.visible_hint and hud.atlas.navigator.label=="School gate" and hud.atlas.navigator.signs.visible,"Balan route arrows and HUD active in jeep")
  await draw_frame()
  get_tree().quit(1 if failures else 0)
func _init():
 if not OS.get_cmdline_user_args().has("--test"):quit(3);return
 root.add_child.call_deferred(Review.new())
