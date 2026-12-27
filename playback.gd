extends RefCounted

# The test and garage use the same bank, gain, limiter and output as the village,
# but don't depend on a running simulation or an active 3D listener.
const Source=preload("res://soundscape.gd")
var opened=false
var focused=true
var auto_paused=false
var restore_pointer=false
var gain=80
var amplifier
var samples=[]
var devices=PackedStringArray(["Default"])
var device="Default"
var driver=""
var meters=[-80.,-80.]
var refresh=0.
var phase=-1.
var current=""
var garage=false
var with_horn=false
var last_peak=-80.
var last_test=false
var online=false
var status=""
var note_left=0.

func setup(g):
 var road=g.loan.voice
 if not road.online or online:return
 var bus=AudioServer.get_bus_index(road.BUS)
 if bus<0:return
 # Keep the limiter last and the gain before it.
 amplifier=AudioEffectAmplify.new()
 AudioServer.add_bus_effect(bus,amplifier,0)
 for src in [g.motor_sound,g.exhaust.voice,g.village_dog.voice]:
  if src:src.bus=road.BUS
 for i in 4:
  var p=AudioStreamPlayer.new()
  p.bus=road.BUS
  g.add_child(p)
  samples.append(p)
 online=true
 sync(g)
 refresh_devices()

func sync(g):
 if not online:return
 amplifier.volume_db=linear_to_db(clampf(gain/100.,.01,1.))
 AudioServer.set_bus_mute(AudioServer.get_bus_index(g.loan.voice.BUS),g.muted or not focused)
 if g.muted:stop()

func refresh_devices():
 driver=AudioServer.get_driver_name()
 devices=AudioServer.get_output_device_list()
 if not devices.has("Default"):devices.insert(0,"Default")
 if not devices.has(device):
  device="Default"
  AudioServer.output_device=device
 var selected=AudioServer.output_device
 if devices.has(selected):device=selected
 refresh=2.

func available():
 return driver!="" and driver!="Dummy"

func stop():
 for p in samples:p.stop()
 current=""
 phase=-1.
 garage=false

func engine_key(g):
 if g.viewer and not g.viewer.item.is_empty():return g.viewer.item[0]
 if g.loan.active:return g.loan.key
 if g.mode=="moto" and g.riding.active:return g.riding.active.kind
 if g.mode=="jeep":return "jeep"
 return "taxi"

func horn(key):
 if key in ["lorry","classic","goods","bus","privatebus"]:return "airhorn"
 if key in ["auto","scooter","pinkauto"]:return "beep"
 return "horn"

func play_one(g,key,volume):
 if not online or not focused or g.muted:return
 var p=samples[3]
 p.stream=g.loan.voice.bank.effect(key)
 p.volume_db=volume
 p.play()

func sample_motor(g,showroom=false):
 if not online or not focused or g.muted:return
 stop()
 current=engine_key(g)
 if not current in Source.TYPES:current="taxi"
 garage=showroom
 with_horn=not showroom
 var bank=g.loan.voice.bank
 for i in 2:
  var p=samples[i]
  p.stream=bank.motor(current,i==1)
  p.volume_db=-80.
  p.pitch_scale=1.
  p.play()
 samples[2].stream=bank.effect("kick" if current in ["bullet","scooter"] else "starter")
 samples[2].volume_db=-8.
 samples[2].play()
 phase=0.
 last_test=false
 last_peak=-80.

func step_preview(g,dt):
 if phase<0.:return
 if g.muted or not focused or (garage and (not g.viewer or g.viewer.list_open or g.livery.active or engine_key(g)!=current)) or (not garage and not opened):
  stop()
  return
 var before=phase
 phase+=dt
 var spec=Source.TYPES[current]
 var accel=smoothstep(.79,1.68,phase)*(1.-smoothstep(1.73,2.62,phase))
 var rev=lerpf(spec[0],spec[1]*1.12,accel)
 var f=g.loan.voice.crossfade(current,rev)
 var amp=(.41+.19*accel)*smoothstep(.29,.52,phase)*(1.-smoothstep(3.,3.38,phase))
 for i in 2:
  samples[i].pitch_scale=clampf(rev/spec[i],.43,2.36)
  samples[i].volume_db=linear_to_db(maxf(.0001,amp*sqrt(f if i else 1.-f)))
 if with_horn and before<2.21 and phase>=2.21:play_one(g,horn(current),-7.5)
 last_peak=maxf(last_peak,maxf(meters[0],meters[1]))
 if phase>=3.45:
  last_test=not garage
  stop()

func tick(g,dt):
 if not online:return
 note_left=maxf(0.,note_left-dt)
 if opened or g.viewer!=null or note_left>0.:
  refresh-=dt
  if refresh<=0.:refresh_devices()
  var l=AudioServer.get_bus_peak_volume_left_db(0,0)
  var r=AudioServer.get_bus_peak_volume_right_db(0,0)
  meters[0]=clampf(maxf(l,meters[0]-dt*45.),-80.,0.)
  meters[1]=clampf(maxf(r,meters[1]-dt*45.),-80.,0.)
 step_preview(g,dt)

func focus(g,on):
 if on==focused:return
 focused=on
 if not on:
  auto_paused=not g.frozen
  g.frozen=true
  stop()
 else:
  if online:refresh_devices()
  # Resume only a focus pause. Never start a vehicle moving on app switch.
  if auto_paused and g.mode=="foot":g.frozen=false
  auto_paused=false
 sync(g)

func set_mute(g):
 g.muted=not g.muted
 sync(g)
 if g.muted:
  g.motor_sound.stop()
  if g.audio:g.audio.stop()
 else:
  play_one(g,"clack",-9.)
 g.save_game()
 note_left=2.6
 status="Sound off" if g.muted else "Sound on"
 last_test=false
 g.hud.queue_redraw()

func toggle(g):
 opened=not opened
 stop()
 if opened:
  if g.hud.map_clip.visible:g.hud.atlas.close_chart()
  restore_pointer=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  refresh_devices()
  last_test=false
  meters=[-80.,-80.]
  sample_motor(g)
 elif restore_pointer and focused:
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 g.hud.queue_redraw()

func select_device(g,delta):
 refresh_devices()
 var next=devices[posmod(devices.find(device)+delta,devices.size())]
 AudioServer.output_device=next
 device=next
 last_test=false
 sample_motor(g)

func adjust(g,step):
 gain=clampi(gain+step,5,100)
 sync(g)
 g.save_game()

func badge(size):
 return Rect2(size.x-216,147,185,36)

func buttons(size):
 var a=size/2.-Vector2(313.,176.)
 return [Rect2(a+Vector2(0,0),Vector2(50,54)),Rect2(a+Vector2(576,0),Vector2(50,54)),
  Rect2(a+Vector2(0,108),Vector2(50,54)),Rect2(a+Vector2(576,108),Vector2(50,54)),
  Rect2(a+Vector2(0,354),Vector2(248,56)),Rect2(a+Vector2(264,354),Vector2(170,56)),Rect2(a+Vector2(450,354),Vector2(176,56))]

func handle(g,e):
 var pressed=e is InputEventKey and e.pressed and not e.echo
 var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
 if not opened:
  if g.wardrobe or g.livery.active:return false
  if (pressed and e.keycode==KEY_N and e.shift_pressed) or (click and g.flags.get("full_hud",false) and not g.viewer and not g.show_map and not g.help and not g.frozen and badge(g.hud.size).has_point(e.position)):
   toggle(g)
   return true
  if pressed and e.keycode==KEY_N:
   set_mute(g)
   return true
  if g.viewer and not g.viewer.list_open and pressed and e.keycode in [KEY_I,KEY_B]:
   var key=engine_key(g)
   if key in Source.TYPES:
    if e.keycode==KEY_B:play_one(g,horn(key),-6.)
    else:sample_motor(g,true)
    return true
  return false
 var action=-1
 if pressed:
  match e.keycode:
   KEY_ESCAPE:action=6
   KEY_N:action=6 if e.shift_pressed else 5
   KEY_LEFT:action=0
   KEY_RIGHT:action=1
   KEY_MINUS,KEY_KP_SUBTRACT,KEY_DOWN:action=2
   KEY_EQUAL,KEY_KP_ADD,KEY_UP:action=3
   KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:action=4
 if click:
  var areas=buttons(g.hud.size)
  for i in areas.size():
   if areas[i].has_point(e.position):action=i
 match action:
  0,1:select_device(g,-1 if action==0 else 1)
  2,3:adjust(g,-5 if action==2 else 5)
  4:
   if g.muted:set_mute(g)
   sample_motor(g)
  5:set_mute(g)
  6:toggle(g)
 return true

func draw_badge(h):
 var area=badge(h.size)
 var g=h.g
 h.box(area,h.panel,12)
 var text="Shift N   Audio"
 if g.muted:text="N   Sound off"
 elif not available():text="No audio device"
 elif note_left>0.:text=status
 h.line_text(area.position.x+40,area.position.y+24,text,16,h.gold if g.muted or not available() else h.mint)
 var p=area.position+Vector2(21.,18.)
 for i in 4:
  var l=2. if g.muted or not available() else [3.,7.,5.,9.][i]
  var at=p+Vector2(4.*i-6.,0)
  h.draw_line(at-Vector2(0,l),at+Vector2(0,l),h.gold,2.2,true)

func draw(h):
 var g=h.g
 var c=h.size*.5
 var x=c.x-313.
 var y=c.y-176.
 h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("071a15c1"))
 h.box(Rect2(c-Vector2(356.,310.),Vector2(712.,620.)),h.ink,25)
 h.line_text(x,y-88,"K A D A V U     /     S O U N D",15,h.gold)
 h.line_text(x+626.-h.body.get_string_size(driver,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,y-88,driver,16,h.mint)
 h.line_text(x,y-35,"Playback",34,h.white,h.title)
 var areas=buttons(h.size)
 var labels=["‹","›","−","+","Enable & play" if g.muted else ("Play again" if phase>=0. or last_test else "Test engine + horn"),"N   Unmute" if g.muted else "N   Mute","Esc   Done"]
 for i in areas.size():
  var r=areas[i]
  h.box(r,h.gold if i==4 else Color("29473d"),12)
  h.line_text(r.get_center().x,r.get_center().y+(9. if i<4 else 7.),labels[i],28 if i<4 else 19,h.ink if i==4 else h.white,null,true)
 var title="System default" if device=="Default" else device
 if not available():title="No playback driver"
 var font_size=21
 while font_size>12 and h.body.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>505.:font_size-=1
 if title.length()>60:title=title.left(57)+"…"
 h.line_text(c.x,y+34,title,font_size,h.white,null,true)
 h.line_text(x,y+92,"Game volume",17,h.mint)
 h.line_text(x+568,y+92,"%d%%"%gain,17,h.gold)
 h.box(Rect2(x+72,y+130,482,10),Color("38564a"),5)
 h.box(Rect2(x+72,y+130,482.*gain/100.,10),h.gold,5)
 for i in 2:
  h.line_text(x,y+207+i*28,"L" if not i else "R",15,h.mint)
  var z=clampf((meters[i]+55.)/55.,0.,1.)
  for j in 49:
   var col=Color("305044")
   if z>(j+.5)/49.:col=h.mint if j<40 else h.gold
   h.box(Rect2(x+29.+j*12.2,y+194.+i*28.,9.,14.),col,2)
 var caption="Press Enter to play the engine and horn."
 if not available():caption="No output driver. Reopen the game with speakers connected."
 elif g.muted:caption="Game muted. Press N to enable sound."
 elif phase>=0.:caption="Listening test     /     "+("Starter" if phase<.55 else ("Engine" if phase<2.21 else "Horn and idle"))
 elif last_test:caption="Game signal detected. Try another output if it’s silent." if last_peak> -64. else "No game signal. Try selecting another output."
 h.line_text(c.x,y+284,caption,19,h.white,null,true)
 h.line_text(c.x,y+318,"←  →    Change output        ↑  ↓    Volume        Enter    Test",16,h.mint,null,true)
