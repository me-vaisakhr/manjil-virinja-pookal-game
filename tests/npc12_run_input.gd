extends SceneTree
# Feed movement through on_foot and the normal detail pass in a loaded
# village. Check measured travel, idle recovery and the first new step.
var g
const DT=1./60.
func _initialize():run.call_deferred()
func move(direction,fast):
 g.on_foot(DT,direction,fast)
 g.pos=g.actor.position
 g.hero.root.position=g.pos
 g.pose(g.hero,DT,g.speed)
 g.finish_people(DT)

func key(code,down,repeat=false):
 var event=InputEventKey.new()
 event.keycode=code
 event.physical_keycode=code
 event.pressed=down
 event.echo=repeat
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func controls():
 move(g._movement(),g._moving(KEY_SHIFT))

func check_releases():
 # Releasing Shift alone should walk. Releasing W must stop even when
 # exhausted, with Shift still down, or after losing the window mid-run.
 for tired in [false,true]:
  g.stamina=2. if tired else 95.
  key(KEY_SHIFT,true)
  key(KEY_W,true)
  for n in 18:controls()
  if not (g.speed>1. and (g.speed<2.6)==tired):return false
  if not tired:
   key(KEY_SHIFT,false)
   for n in 12:controls()
   if not (g.speed>1. and g.speed<2.6):return false
   key(KEY_SHIFT,true)
   for n in 12:controls()
  key(KEY_W,false)
  var stop=g.pos
  for n in 50:controls()
  key(KEY_SHIFT,false)
  if g.speed>.01 or Vector2(stop.x,stop.z).distance_to(Vector2(g.pos.x,g.pos.z))>.03:return false
 key(KEY_W,true)
 if g._movement().is_zero_approx():return false
 g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 key(KEY_W,true,true)
 if not g._movement().is_zero_approx():return false
 key(KEY_W,false)
 key(KEY_W,true)
 var fresh=g._movement()==Vector2.DOWN
 key(KEY_W,false)
 return fresh and g._movement()==Vector2.ZERO

func run():
 seed(4866)
 Engine.physics_ticks_per_second=60
 g=load("res://village.tscn").instantiate()
 g.distance_lod.web=true
 g.distance_lod.phone=true
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.test=true
 await physics_frame
 Engine.physics_ticks_per_second=60
 g.raining=false
 g.day=1
 g.mins=568.
 g.yaw=-PI*.5
 var start=Vector3(-30.,0.,-11.)
 start.y=g.surface_height(start.x,start.z)+.03
 g.leave_vehicle(start)
 g.cast=[g.hero]
 g.stamina=100.
 for n in 240:
  move(Vector2.DOWN,true)
  if n%30==0:print("At ",g.pos," speed ",g.speed," sprint ",g.winded.effort)
 var stride=g.pos.distance_to(start)
 print("On foot, metres ",stride,", stamina ",g.stamina,", sprint ",g.winded.effort)
 for n in 70:move(Vector2.ZERO,false)
 var angle=g.hero.body.rotation.x
 print("At rest, tilt ",angle,", time ",g.winded.elapsed,", speed ",g.speed)
 move(Vector2.DOWN,false)
 var ok=stride>13. and g.stamina<86. and angle<-.68 and g.speed>.12 and g.winded.elapsed<0. and g.hero.body.rotation.x>-.45
 if ok:print("PASS sprint, recover, walk")
 else:printerr("FAIL On-foot recovery, speed ",g.speed," angle ",g.hero.body.rotation.x)
 g.leave_vehicle(start)
 g.pos=start
 var stopped=check_releases()
 if stopped:print("PASS shift, sprint, exhaustion, release, focus and fresh press")
 else:printerr("FAIL sprint release, speed ",g.speed," movement ",g._movement()," stamina ",g.stamina)
 quit(int(not ok or not stopped))
