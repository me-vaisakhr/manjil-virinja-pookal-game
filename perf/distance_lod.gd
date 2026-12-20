extends "res://original_distance_lod.gd"

# Use the rendered frame counter: tick() runs at physics frequency, so its
# own interval can't distinguish a 30 fps browser from a 60 fps browser.
var tier=0
var stable=0
var late=0
var sample_time=0
var sample_frame=0
var smoothed_ms=0.
var last_change=0
var base_rate=0
var base_steps=0

func web_budget(g,low):
 if not (phone or safe):
  super.web_budget(g,low)
  return
 light_mode=true
 g.sun.shadow_enabled=false
 g.cam.far=72. if safe else [118.,96.,76.][tier]
 var v=g.get_viewport()
 var pixels=maxf(1.,v.size.x*v.size.y)
 var target=minf(pixels,340000. if safe else 700000.)*[1.,.74,.54][tier]
 # Switching between native and scaled targets on GLES changes the
 # tonemapping shader for every visible material. Keep one render path
 # across tiers, even on small phone viewports that fit the full budget.
 var ceiling=.995 if phone and not safe else 1.
 v.scaling_3d_scale=clampf(sqrt(target/pixels),.5,ceiling)

func setup(g):
 super.setup(g)
 if not web or not (phone or safe) or base_rate!=0:return
 base_rate=Engine.physics_ticks_per_second
 base_steps=Engine.max_physics_steps_per_frame
 g.tree_exiting.connect(restore_rate,CONNECT_ONE_SHOT)

func restore_rate():
 if base_rate:
  Engine.physics_ticks_per_second=base_rate
  Engine.max_physics_steps_per_frame=base_steps

func sample(g,ms,now):
 smoothed_ms=ms
 stable=stable+1 if ms<29. else 0
 late=late+1 if ms>40. else 0
 if now-last_change<2700:return
 var heavy=g.mode in ["jeep","drive","moto","ride","bus"] or g.chaya.busy
 var next=tier
 if ms>70.:next=2
 elif late>=(1 if heavy else 2):next=mini(2,tier+1)
 elif stable>=6:next=maxi(0,tier-1)
 if next==tier:return
 tier=next
 last_change=now
 late=0
 stable=0
 web_budget(g,true)
 # Limit back-to-back whole-world updates during severe stalls. Keep the
 # normal rate as soon as sustained headroom returns.
 if base_rate:
  if tier==2:
   Engine.physics_ticks_per_second=mini(24,base_rate)
   Engine.max_physics_steps_per_frame=1
  else:restore_rate()

func tick(g,dt):
 super.tick(g,dt)
 if not web or not (phone or safe):return
 var now=Time.get_ticks_msec()
 var elapsed=now-sample_time
 if sample_time and elapsed<1000:return
 var frame=Engine.get_frames_drawn()
 if sample_time and elapsed<2300 and frame>sample_frame:
  sample(g,float(elapsed)/(frame-sample_frame),now)
 sample_frame=frame
 sample_time=now

func select_meshes(g):
 if tier==0 or not web or not (phone or safe):
  super.select_meshes(g)
  return
 # Reuse the game's existing painted shells. Never mask the current ride,
 # a player-controlled vehicle, a boarding vehicle, or a nearby hailed car.
 var eye=g.cam.global_position
 full_count=0
 var radius=12. if tier==1 else 9.
 for item in entries:
  var c=item.car
  if not c.body.visible:
   item.d2=INF
   continue
  item.d2=c.art.global_position.distance_squared_to(eye)
  var threshold=radius+(2.5 if item.near else 0.)
  var live=item.d2<threshold*threshold or c==g.ride or c.get("borrowed",false) or c.get("clearing",false) or (c==g.hailed and item.d2<1024.) or g.board.get("art")==c.art
  if live:full_count+=1
  if live==item.near:continue
  item.near=live
  for i in item.parts.size():
   item.parts[i].layers=item.layers[i] if live else 0
  item.shell.visible=not live
