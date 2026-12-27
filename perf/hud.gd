extends "res://shared_hud.gd"

# One batch per changed draw. Keep the layout, controls and click regions
# in Godot and let the browser rasterize the letters at device resolution.
var typography
var sharp=false
var phone_ui
var labels=[]
var action=""
var notice=""
var previous=""
var touch=false
var safe_x=0
var previous_frozen=false
var studio_open=false
var next_play_draw=0
var play_focus=[]
const PLAY_INTERVAL_US=66666 # 15 Hz

# Keep the canvas commands (including compass and waypoint) between updates.
# Skipping inside _draw would erase them. Never gate input or simulation.
func play_redraw_due(now=Time.get_ticks_usec()):
 if not touch:return true
 if (g.viewer!=null or g.frozen or g.show_map or g.help or g.dialogue!="" or
  g.cafe.menu.active or g.cafe.locked() or g.chaya.active or g.inspection.active or
  not g.board.is_empty() or g.glance.weight>0. or g.catches.busy() or g.groves.busy() or
  g.events.rhythm or g.well.busy or not g.paddy.action.is_empty() or not g.fauna.handling.is_empty()):
  next_play_draw=0
  return true
 var focus=[g.mode,g.active,g.prompt,g.travel_view,g.swimming.wet and g.swimming.blend>.47,g.left>0.,g.notice]
 if focus!=play_focus:
  play_focus=focus
  next_play_draw=0
 if now<next_play_draw:return false
 # Carry sub-frame lateness across ticks, but never catch up after a stall.
 next_play_draw=(now if now-next_play_draw>=PLAY_INTERVAL_US else next_play_draw)+PLAY_INTERVAL_US
 return true

func _ready():
 super._ready()
 # Wrapped dialogue and options are shaped directly as TextParagraphs.
 # Include the bundled rupee glyph even on systems missing local fonts.
 body.fallbacks=[preload("res://fonts/board.tres")]
 title.fallbacks=body.fallbacks
 if OS.has_feature("web"):
  # Desktop loads the same page without installing the touch HUD.
  var browser=JavaScriptBridge.get_interface("window")
  if browser.hasOwnProperty("KadavuHUD"):
   phone_ui=browser.KadavuHUD
   touch=phone_ui!=null
   if touch and phone_ui.hasOwnProperty("leftInset"):
    resized.connect(_measure_inset)
    _measure_inset()
  elif browser.hasOwnProperty("KadavuType"):
   typography=browser.KadavuType

func _measure_inset():
 # Keep the full-width world. Only move the task and follow cards, with
 # enough room left for the centred navigation panel on narrower screens.
 safe_x=clampi(ceili(size.x*phone_ui.leftInset())-29,0,maxi(0,int(size.x*.5)-645))
 queue_redraw()

func _exit_tree():
 if typography:typography.clear()

func desktop_label(x,y,value,sz,color,anchor):
 labels.append([snappedf(x,.1),snappedf(y,.1),str(value),snappedf(sz,.1),color.to_html(),anchor])

func _draw():
 # The studio owns the full canvas, including the browser controls' usual
 # hit targets. Opening and closing it both request a redraw, even on pause.
 if g and g.ready_to_play and studio_open!=(g.wardrobe!=null):
  studio_open=g.wardrobe!=null
  var panel=g.distance_lod.panel
  if panel and panel.hasOwnProperty("studio"):panel.studio(studio_open)
 if g and g.ready_to_play and g.incidents.custody_time>=0.:
  labels.clear()
  sharp=false
  if typography:typography.clear()
  custody()
  previous=""
  if touch:phone_ui.paint(JSON.stringify([size.x,size.y,labels,"","","custody",null,safe_x]))
  return
 if g and g.ready_to_play and g.cinema.active:
  labels.clear()
  sharp=false
  if typography:typography.clear()
  if touch:
   var shot_frame=JSON.stringify([size.x,size.y,labels,"","","cinema",null,safe_x])
   if shot_frame!=previous:phone_ui.paint(shot_frame)
   previous=shot_frame
  else:super._draw()
  return
 if g and g.ready_to_play and g.school.playing:
  labels.clear()
  sharp=not touch and typography!=null
  g.school.draw(self)
  if sharp:
   var scores=JSON.stringify([size.x,size.y,labels])
   if previous!=scores:typography.paint(scores)
   previous=scores
   sharp=false
  if touch:
   var sport="football" if g.school.pitch.field=="Football" else "cricket"
   if g.school.watching:sport="spectator"
   var frame_match=JSON.stringify([size.x,size.y,labels,"","",sport,null,safe_x])
   if previous!=frame_match:phone_ui.paint(frame_match)
   previous=frame_match
  return
 if touch and g and (g.feast.scene_time>=0. or g.playback.opened or g.wardrobe!=null):next_play_draw=0
 if g and g.ready_to_play and (g.bedtime.active or g.arrival.active):
  next_play_draw=0
  if not touch and previous!="transition":
   if typography:typography.clear()
   previous="transition"
  labels.clear()
  draw_transition()
  if touch:
   var cut=JSON.stringify([size.x,size.y,labels,"E  Skip","","foot",null])
   if previous!=cut:phone_ui.paint(cut)
   previous=cut
  return
 if g and g.ready_to_play and g.feast.scene_time>=0.:
  if not touch and previous!="prayer":
   if typography:typography.clear()
   previous="prayer"
  labels.clear()
  g.feast.draw_scene(self)
  if touch:
   var prayer_frame=JSON.stringify([size.x,size.y,labels,"E  End prayer","","foot",null])
   if prayer_frame!=previous:phone_ui.paint(prayer_frame)
   previous=prayer_frame
  return
 if g and g.ready_to_play and g.distance_lod.panel and previous_frozen!=g.frozen:
  previous_frozen=g.frozen
  g.distance_lod.panel.pause(g.frozen)
 if not touch:
  # Custom canvas transforms in the map, help, inspection and dialogue
  # panels must stay in Godot. Empty the browser layer on those transitions.
  sharp=typography!=null and g!=null and g.ready_to_play and g.wardrobe==null and g.viewer==null and not g.show_map and not g.frozen and not g.help and not g.playback.opened and not g.inspection.active and g.dialogue==""
  labels.clear()
  super._draw()
  if typography:
   var batch=JSON.stringify([size.x,size.y,labels])
   if batch!=previous:
    previous=batch
    typography.paint(batch)
  sharp=false
  return
 labels.clear()
 action=""
 notice=""
 var ready=g and g.ready_to_play
 var state="foot"
 var menu=null
 if ready:
  state=g.mode if g.board.is_empty() else "boarding"
  if g.inspection.active:state="inspection"
  elif g.show_map:state="map"
  elif g.dialogue!="":state="dialogue"
  if state=="cart":state="ride"
  if state=="foot" and g.swimming.wet and g.swimming.blend>.47:state="swim"
 if ready and g.cafe.menu.active:
  var slate=g.cafe.menu
  state="slate"
  menu=[slate.title,slate.subtitle,g.cash,slate.rows]
 elif ready and g.dialogue.begins_with("Rajan chettan"):
  state="slate"
  var choices=[]
  for entry in g.actions:choices.append({"label":entry[0],"enabled":true})
  menu=["Rajan chettan",g.dialogue.get_slice("\n",1),g.cash,choices]
 elif ready and g.chaya.active:
  state="cooking"
  notice=g.chaya.phase_label()
  action="Space  Skip pour"
 elif ready and g.cafe.locked():
  state="cooking" if g.cafe.watching(g) else "serving"
  notice=g.cafe.headline
  action=_table_actions(g.cafe,state)
 else:super._draw()
 var frame=JSON.stringify([size.x,size.y,labels,action,notice,state,menu,safe_x])
 if frame!=previous:
  previous=frame
  phone_ui.paint(frame)

func _table_actions(c,state):
 if state=="cooking":return "Space  Skip cooking · Esc  Cancel order"
 match c.phase:
  "served":
   var use="Drink" if c.customer.id in c.Food.SIP else "Eat"
   if g.cash<c.customer.cost:return "Esc  Leave"
   return "E  "+use+" · V  View · Esc  Leave"
  "eat":return "V  View · Esc  Leave"
  "more":
   if c.customer.get("seat",c.COUNTER)==c.SHELF:return "E  Finish"
   return "E  Order again · Esc  "+("Stand up" if c.seated else "Leave")
  "service","waiting":return "Space  "+("Normal speed" if c.speed_up else "Hurry")+" · Esc  Cancel"
 return "Esc  Leave"

func line_text(x,y,text,sz=20,c=white,font=null,center=false):
 if not touch or g.inspection.active:
  # The compiled HUD predates the underwater camera.
  if g.swimming.wet and "Strong stroke" in str(text):text="WASD  Swim    Shift  Strong stroke    Ctrl  Look underwater"
  if sharp:desktop_label(x,y,text,sz,c,"middle" if center else "start")
  else:super.line_text(x,y,text,sz,c,font,center)
  return
 if center and sz==23 and str(text).ends_with(" m") and y<=231:
  x=marker_x(x,y-54)
 labels.append([roundi(x),roundi(y),str(text),roundi(sz),c.to_html(),center])

func hot_action(mid,w,h):
 if not touch or g.mode not in ["foot","fish","bike","boat","ferry","sit","jeep","drive","bus","ride","cart"] or g.dialogue!="":
  super.hot_action(mid,w,h)
  return
 if not g.board.is_empty():
  boarding_notice()
  return
 if g.mode=="foot" and g.groves.recovery>0.:return
 if g.prompt.begins_with("Wait") or g.prompt.begins_with("Riding") or g.prompt.begins_with("W S"):
  notice=g.prompt
 elif g.prompt!="" and g.active!="Closed":
  action=g.prompt
 elif g.prompt!="":
  notice=g.prompt
 elif g.swimming.wet:
  notice="Hold Look to see underwater" if g.swimming.blend>.47 else "Move to swim · Push to the rim for a stronger stroke"
 elif g.mode=="foot" and (g.raining or g.umbrellas.requested):
  action="4  "+("Stow umbrella" if g.umbrellas.requested else "Umbrella")
 if g.bonnet and g.mode=="foot" and g.jeep.position.distance_to(g.pos)<3.1:
  notice="Fuel %.1f L · Battery %d%% · %d°C"%[g.motor.fuel,roundi(g.motor.charge*100),roundi(g.motor.temp)]
 elif g.mode in ["bike","boat"]:
  line_text(mid,h-68,("Cycle" if g.mode=="bike" else "Canoe")+"   %d km/h"%roundi(absf(g.speed)*3.6),22,white,null,true)

func notice_line(h,mid):
 if touch:notice=g.notice
 else:super.notice_line(h,mid)

func marker_x(x,y):
 if y>=177.:return x
 return clampf(x,504.+safe_x,size.x-356.)

func diamond(p,r,col):
 if touch:p.x=marker_x(p.x,p.y)
 super.diamond(p,r,col)

func box(rect,color=panel,rad=15):
 if touch and safe_x and (rect.position==Vector2(29,27) or rect.position==Vector2(29,147) or rect.position==Vector2(182,108)):
  rect.position.x+=safe_x
 if touch and rect.size==Vector2(100,41) and rad==12:
  rect.position.x=marker_x(rect.position.x+50,rect.position.y-25)-50
 super.box(rect,color,rad)

func boarding_notice():
 var a=g.board
 var label="Stepping out" if a.out else "Getting in"
 if a.get("manual",false):label="Closing door" if a.closing else "Opening door"
 notice=label+" · %d%%"%clampi(roundi(100.*a.elapsed/maxf(.01,a.duration)),0,100)
 action=""

func motoring():
 if touch and not g.board.is_empty():return
 if not touch or g.mode=="moto":
  super.motoring()
  return
 var driving=g.mode=="drive"
 var m=g.loan.dyn if driving else g.motor
 var speed=m.speed if driving else g.car_velocity
 var gear="R" if m.gear<0 else ("N" if m.gear==0 else str(m.gear))
 var label=("Auto " if m.automatic else "Manual ")+gear if m.running else "Off"
 var h=size.y
 box(Rect2(29,h-106,304,78),ink,14)
 line_text(48,h-73,"%d km/h · %s"%[roundi(absf(speed)*3.6),label],20,white)
 line_text(48,h-45,"%.1f L · %d°C · %d rpm"%[m.fuel,roundi(m.temp),roundi(m.rpm/50.)*50],15,gold if m.temp>101 else mint)

func road_panel():
 if not touch:
  super.road_panel()
  return
 if not g.board.is_empty():
  boarding_notice()
  return
 var l=g.loan
 if g.left>0.:notice=g.notice
 if g.wading.prompt(g)!="":
  notice=g.wading.prompt(g)
  if g.wading.stalled:action="R  Recover"
 elif l.door_request or l.open:action="X  Close door"
 elif not l.dyn.running:action="I  Start · U  Service · E  Step out"
 elif l.stopped():action="Park · I  Ignition · V  View"
 else:action="SPACE  Brake · V  View"
