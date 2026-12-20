extends "res://original_hud.gd"

# Keep desktop and native HUD paths untouched. Bridge one batch per changed
# draw, preserving Godot coordinates and click regions for the phone display.
var phone_ui
var labels=[]
var action=""
var notice=""
var previous=""
var touch=false
func _ready():
 super._ready()
 if OS.has_feature("web"):
  phone_ui=JavaScriptBridge.get_interface("KadavuHUD")
  touch=phone_ui!=null

func _draw():
 if not touch:
  super._draw()
  return
 labels.clear()
 action=""
 notice=""
 super._draw()
 var state="foot"
 if g and g.ready_to_play:
  state=g.mode if g.board.is_empty() else "boarding"
  if state=="foot" and g.swimming.wet and g.swimming.blend>.47:state="swim"
 var frame=JSON.stringify([size.x,size.y,labels,action,notice,state])
 if frame!=previous:
  previous=frame
  phone_ui.paint(frame)

func line_text(x,y,text,sz=20,c=white,font=null,center=false):
 if not touch:
  super.line_text(x,y,text,sz,c,font,center)
  return
 if center and sz==16 and str(text).ends_with(" m") and y<=219:
  x=marker_x(x,y-41)
 labels.append([roundi(x),roundi(y),str(text),roundi(sz),c.to_html(),center])

func hot_action(mid,w,h):
 if not touch or g.mode not in ["foot","fish","bike","boat","sit","jeep","drive","bus","ride"] or g.dialogue!="":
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
 return clampf(x,504.,size.x-356.)

func diamond(p,r,col):
 if touch:p.x=marker_x(p.x,p.y)
 super.diamond(p,r,col)

func box(rect,color=panel,rad=15):
 if touch and rect.size==Vector2(68,30) and rad==10:
  rect.position.x=marker_x(rect.position.x+34,rect.position.y-19)-34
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
