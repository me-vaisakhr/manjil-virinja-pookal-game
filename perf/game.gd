extends "res://original_game.gd"

# When the renderer falls behind, the physics step cap discards elapsed time.
# Keep the boarding animation moving without enlarging any collision step.
var boarding_clock=0
var previous_elapsed=-1.
var step_credit=0.
func boarding_pose(dt):
 if distance_lod.web and (distance_lod.phone or distance_lod.safe) and not board.is_empty():
  var now=Time.get_ticks_usec()
  if board.elapsed>0. and board.elapsed==previous_elapsed:
   var gap=(now-boarding_clock)*.000001
   # No time jump when the browser resumes after being backgrounded.
   if gap<.5:
    step_credit=clampf(step_credit+gap-dt,-dt,.15)
    if step_credit>dt*Engine.max_physics_steps_per_frame:
     dt+=step_credit
     step_credit=0.
   else:step_credit=0.
  else:step_credit=0.
  boarding_clock=now
  previous_elapsed=board.elapsed+dt
 super.boarding_pose(dt)
