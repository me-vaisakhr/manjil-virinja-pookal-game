extends Control
var g
var body:Font
var title:Font
const ink=Color("11241ffe")
const panel=Color("11211be6")
const white=Color("fff5df")
const mint=Color("afd8bb")
const gold=Color("ffce78")
const dark=Color("171d1ae5")
const shadow=Color("0b120f99")

var styles={}
var atlas=preload("res://atlas.gd").new()
var map_clip=Control.new()
func _ready():
 mouse_filter=MOUSE_FILTER_IGNORE
 body=SystemFont.new()
 body.font_names=PackedStringArray(["Avenir Next","Noto Sans","Arial"])
 body.font_weight=550
 title=SystemFont.new()
 title.font_names=PackedStringArray(["Georgia","Palatino","Noto Serif"])
 title.font_weight=600
 # Wrapped dialogue and options are shaped directly as TextParagraphs.
 # Include the bundled rupee glyph even on systems missing local fonts.
 body.fallbacks=[preload("res://fonts/board.tres")]
 title.fallbacks=body.fallbacks
 map_clip.mouse_filter=MOUSE_FILTER_IGNORE
 map_clip.clip_contents=true
 map_clip.hide()
 add_child(map_clip)
 map_clip.add_child(atlas)
 atlas.setup(self)

func box(rect,color=panel,rad=15):
 var key=str(color)+str(rad)
 if not styles.has(key):
  var style=StyleBoxFlat.new()
  style.bg_color=color
  style.set_corner_radius_all(rad)
  styles[key]=style
 draw_style_box(styles[key],rect)

func line_text(x,y,text,sz=20,c=white,font=null,center=false):
 if font==null:font=body
 # Web exports may have no local font covering U+20B9.
 if "₹" in text and (OS.has_feature("web") or not font.has_char(0x20B9)):
  var parts=text.split("₹")
  var advance=.64*sz
  var width=advance*(parts.size()-1)
  for part in parts:width+=font.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
  var cursor=x-width*.5 if center else float(x)
  for i in parts.size():
   if i:
    var origin=Vector2(cursor,y)
    for h in [-.70,-.54]:
     draw_line(origin+Vector2(.07,h)*sz,origin+Vector2(.55,h)*sz,c,.084*sz,true)
    var stroke=PackedVector2Array()
    for pt in [Vector2(.20,-.70),Vector2(.32,-.67),Vector2(.39,-.59),Vector2(.39,-.48),Vector2(.32,-.39),Vector2(.21,-.35),Vector2(.12,-.35),Vector2(.46,-.01)]:
     stroke.append(origin+pt*sz)
    draw_polyline(stroke,c,.09*sz,true)
    cursor+=advance
   if parts[i]!="":
    line_text(cursor,y,parts[i],sz,c,font)
    cursor+=font.get_string_size(parts[i],HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
  return
 var p=Vector2(x,y)
 if center:p.x-=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2
 draw_string(font,p+Vector2(0,1),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,shadow)
 draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func diamond(p,r,col):
 var pts=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r*.77,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.77])
 draw_colored_polygon(pts,col)

func draw_transition():
 var home=g.bedtime.active
 var scene=g.bedtime if home else g.arrival
 var a=scene.elapsed
 var opacity=scene.fade() if home else 0.
 var edge=smoothstep(0.,.38,a)*(1.-smoothstep(scene.duration-.58,scene.duration,a)) if not home else 1.
 var border=clampf(size.y*.052,25.,48.)*edge
 for top in [0.,size.y-border]:draw_rect(Rect2(0.,top,size.x,border),Color("091512"))
 if border>22.:
  var label=("Home   ·   "+g.msg_time()) if home else (atlas.district()+"   ·   "+g.msg_time())
  line_text(26.,border*.5+6.,label,17,gold,title)
  if not get("touch"):line_text(size.x*.5,size.y-border*.5+5.,"Space   ·   Skip",15,white,null,true)
 if opacity>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(.021,.043,.041,opacity))

func _draw():
 if not g or not g.ready_to_play or g.wardrobe!=null:return
 if g.arrival.active or g.bedtime.active:draw_transition();return
 if g.school.playing:g.school.draw(self);return
 if g.feast.scene_time>=0.:g.feast.draw_scene(self);return
 if g.inspection.active:g.inspection.draw(self);return
 if g.paper.draw(self):return
 if map_clip.visible and (not g.show_map or g.viewer!=null or g.playback.opened):
  atlas.close_chart()
 if g.playback.opened:
  g.playback.draw(self)
  return
 var w=size.x
 var h=size.y
 var mid=w/2
 if g.viewer!=null:
  if g.livery.active:return
  var v=g.viewer
  if not v.list_open and v.item[0] not in ["canoe","bike"]:
   box(Rect2(mid-213,h-154,426,40),ink,12)
   var sound_hint="N   Unmute    ·    Shift N    Audio" if g.muted else "I   Rev engine      B   Horn      Shift N   Audio"
   line_text(mid,h-128,sound_hint,16,gold,null,true)
  if v.list_open:
   box(Rect2(0,0,w,h),Color("0b1a17ca"),0)
   box(Rect2(mid-536,h/2.-283,1072,566),ink,22)
   line_text(mid-504,h/2.-228,"Village vehicles",33,white,title)
   line_text(mid+176,h/2.-231,"15 MODELS     /     KADAVU   1984",15,gold)
   for i in v.RECORDS.size():
    var region=v.cell(i)
    var focus=i==v.cursor
    box(region,gold if focus else Color("294139"),10)
    var at=region.position
    line_text(at.x+16,at.y+41,"%02d"%(i+1),16,ink if focus else gold)
    line_text(at.x+55,at.y+41,v.RECORDS[i][1],17,ink if focus else white)
   line_text(mid,h/2.+247,"Click a vehicle     ·     Arrows to select     ·     Enter to inspect     ·     Tab to close",17,mint,null,true)
   return
  if v.cabin:
   box(Rect2(28,h-74,555,48),ink)
   line_text(47,h-44,"Drag    Look around       V    Outside       Esc    Village",18,white)
   return
  box(Rect2(24,24,604,114),ink)
  line_text(47,54,"KADAVU    /    VEHICLES                                     %02d    OF    %02d"%[v.index+1,v.RECORDS.size()],15,gold)
  line_text(47,92,v.item[1],30,white,title)
  if v.truck.is_empty():line_text(47,120,v.item[2],15,mint)
  else:
   line_text(47,120,"Cargo    /    %s     ·     %d kg"%[v.truck.cargo.capitalize(),roundi(v.truck.kg)],17,mint)
   studio_action(v.CARGO_BUTTON,"L","Change load",false,true)
  box(Rect2(w-253,24,229,56),ink,14)
  line_text(w-138,59,"Tab     All vehicles",19,gold,null,true)
  if v.index in [4,14]:
   var route_hint="On village service" if g.service_model==v.item[0] else ("Enter    Use this bus" if g.mode!="bus" and not g.loan.coach else "Return bus to switch")
   box(Rect2(w-253,88,229,48),ink)
   line_text(w-138,119,route_hint,16,mint,null,true)
  var actions="X    Doors" if v.index in [0,1,3,4,5,11,12,13,14] else ""
  if v.index==5:actions+="        O    Bonnet"
  if v.index<6 or v.index>=10:actions+="       V    Cabin"
  var tray=Rect2(mid-567,h-103,1134,78)
  box(tray,ink,17)
  line_text(tray.position.x+27,h-69,"A D    Browse        Drag    Orbit        Scroll    Zoom        Up / Down    Height        Esc    Village",17,white)
  line_text(tray.position.x+27,h-43,"1 – 0    Select       C    Angle  ·  "+v.ANGLES[v.angle_index]+"       R    Reset       "+actions,15,mint)
  var can=g.loan.can_pick()
  var verb={"bike":"Ride","canoe":"Paddle","scooter":"Ride","bullet":"Ride"}.get(v.item[0],"Drive")
  if g.loan.active and v.item[0]==g.loan.key:verb="Resume"
  if not can:verb="Stop first" if g.loan.active else "Exit to use"
  studio_action(paint_button(),"P","Paint",false,true)
  studio_action(drive_button(),"E",verb,true,can)
  return
 if g.show_map:
  atlas.panel(self)
  return
 if g.frozen or g.help:
  draw_help()
  return
 if g.cafe.menu.active:
  g.cafe.menu.draw(self)
  return
 if g.chaya.active:
  box(Rect2(mid-218,h-100,436,74),ink,16)
  line_text(mid,h-71,g.chaya.phase_label(),19,white,body,true)
  line_text(mid,h-46,"CHAYA ADI      /      E   Skip pour" if g.cafe.locked() else "CHAYA ADI      /      E   Finish",15,gold,body,true)
  return
 if g.cafe.locked():
  g.cafe.menu.service(self)
  return
 if (g.groves.contest.active or (g.groves.contest.end_time>0. and not g.groves.holding and g.mode=="foot")) and g.dialogue=="":
  g.groves.draw(self)
  if g.groves.holding or not g.groves.contest.active:hot_action(mid,w,h)
  return
 if g.dialogue=="":g.journal.draw(self)
 # Travel cue uses world bearing, even when the target is behind the camera.
 var diff=g.goal_pos-g.pos
 var t=wrapf(atan2(-diff.x,-diff.z)-g.yaw,-PI,PI)
 var at=g.goal_pos+Vector3.UP*(1.96+.13*sin(g.game_time*3))
 var target=g.cam.unproject_position(at)
 var visible_target=w>116. and h>347. and not g.cam.is_position_behind(at) and Rect2(58,175,w-116,h-347).has_point(target)
 if not visible_target:target=Vector2(mid-clampf(t/PI,-1,1)*(mid-90),119)
 if absf(target.x-mid)<196. and target.y<121. and atlas.navigator.visible_hint:target.y=121.
 if diff.length()>1.8 and g.dialogue=="" and not g.groves.holding and g.groves.contest.end_time<=0.:
  diamond(target,19,shadow)
  diamond(target,15,gold)
  diamond(target,8,dark)
  diamond(target,4,gold)
  box(Rect2(target.x-34,target.y+19,68,30),panel,10)
  line_text(target.x,target.y+41,"%d m"%ceili(diff.length()),16,white,null,true)
 box(Rect2(29,27,436,110))
 var task_size=15
 while task_size>11 and body.get_string_size(g.task,HORIZONTAL_ALIGNMENT_LEFT,-1,task_size).x>394.:task_size-=1
 line_text(50,57,g.task,task_size,gold)
 var objective_size=23
 while objective_size>14 and title.get_string_size(g.objective,HORIZONTAL_ALIGNMENT_LEFT,-1,objective_size).x>394.:objective_size-=1
 line_text(50,93,g.objective,objective_size,white,title)
 line_text(50,119,"Flask    %d s"%ceili(g.heat) if g.tea else ("M  Map    H  Help" if g.mode=="ferry" else "V  Cabin    8  Mirrors    M  Map    H  Help" if g.mode in ["drive","jeep"] else "V  Cabin    M  Map    H  Help" if g.mode in ["bus","ride"] else "I  Bag & shops    M  Map    H  Help    Y  Garage"),16,mint)
 if g.tea:
  box(Rect2(182,108,255,7),Color("ffffff30"),3)
  box(Rect2(182,108,255*g.heat/190,7),gold,3)
 box(Rect2(w-316,27,286,112))
 var day_label=atlas.district()+"   /   DAY %02d"%g.day
 var day_size=15
 while day_size>11 and body.get_string_size(day_label,HORIZONTAL_ALIGNMENT_LEFT,-1,day_size).x>165.:day_size-=1
 line_text(w-294,59,day_label,day_size,gold)
 line_text(w-294,94,g.msg_time(),27,white,title)
 var weather=g.atmosphere.label(g)
 var pt=16
 while pt>12 and body.get_string_size(weather,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>161.:pt-=1
 line_text(w-294,121,weather,pt,mint)
 g.playback.draw_badge(self)
 var c=Vector2(w-85,84)
 draw_arc(c,35,0,TAU,48,Color("efdebb80"),1.7,true)
 var n=Vector2(sin(g.yaw),-cos(g.yaw))
 var r=n.orthogonal()
 draw_colored_polygon(PackedVector2Array([c+n*19,c+r*5,c-r*5]),gold)
 draw_colored_polygon(PackedVector2Array([c-n*19,c+r*5,c-r*5]),mint)
 line_text(c.x+n.x*28,c.y+n.y*28+5,"N",12,white,null,true)
 if g.dialogue=="" and g.groves.contest.end_time<=0.:atlas.guidance(self)
 if g.mode in ["drive","jeep","moto"]:g.mirrors.draw(self)
 if g.mode in ["drive","ride","bus"]:fare_panel()
 if g.mode in ["drive","jeep","moto"]:
  motoring()
  g.atmosphere.lamps.draw(self)
 g.damage.draw(self)
 g.groves.draw(self)
 g.distance_lod.draw(self)
 if g.mode=="drive":
  road_panel()
  if g.glance.weight>.27:g.glance.draw(self)
  if g.loan.entry>0.:draw_rect(Rect2(Vector2.ZERO,size),Color(.035,.07,.06,smoothstep(0.,.33,g.loan.entry)))
  return
 if g.mode not in ["jeep","moto"]:
  reserves(h)
 if g.catches.busy():g.catches.draw(self);return
 if g.glance.weight>.27 and g.dialogue=="":g.glance.draw(self);return
 if g.events.rhythm and g.dialogue=="":
  g.events.draw(self,mid,h)
  hot_action(mid,w,h)
  return
 if g.left<=0. and g.dialogue=="":g.chatter.draw(self)
 if g.left>0:
  notice_line(h,mid)
 hot_action(mid,w,h)

func reserves(h):
 var recovery=g.incidents.recovery.player(g)
 var healing=recovery.hours>0
 box(Rect2(29,h-130 if healing else h-106,286,102 if healing else 78))
 if healing:
  line_text(48,h-104,"%s   ·   %dh to recover"%[recovery.severity,recovery.hours],15,gold)
 if g.fruit>0:line_text(47,h-73,"₹ %d   ·   %d fish   ·   %d mango%s"%[g.cash,g.fish,g.fruit,"es" if g.fruit!=1 else ""],17,white)
 else:line_text(50,h-73,"₹ %d     •     %d fish"%[g.cash,g.fish],21,white)
 line_text(50,h-47,"Energy",15,mint)
 box(Rect2(122,h-58,170,9),Color("ffffff22"),4)
 if g.stamina>0:box(Rect2(122,h-58,1.7*g.stamina,9),mint if g.stamina>20 else gold,4)
 
func notice_line(h,mid):
 var l=body.get_string_size(g.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+48
 box(Rect2(mid-l/2,h-176,l,45),panel,14)
 line_text(mid,h-146,g.notice,19,white,body,true)

func hot_action(mid,w,h):
 if g.swimming.air>0.:return
 if g.mode=="foot" and g.groves.recovery>0. and g.dialogue=="":return
 if g.prompt!="":
  var command=g.prompt
  if g.mode=="moto" and g.riding.active.state=="ride" and g.loan.detail==0 and "V   View" in command:command+="     Z   Controls"
  var use_key=g.active!="Closed" and not (command.begins_with("R ") or command.begins_with("Q ") or command.begins_with("SPACE") or command.begins_with("W S") or command.begins_with("Wait") or command.begins_with("Riding"))
  if g.mode=="moto" and (g.riding.active.state!="ride" or command.begins_with("Pull off")):use_key=false
  if g.mode=="foot" and g.active=="" and (g.swimming.on_bridge(g,g.pos) or "jump" in command):use_key=false
  var l=body.get_string_size(command,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+54+(47 if use_key else 0)
  box(Rect2(mid-l/2,h-96,l,64),ink,20)
  if use_key:
   box(Rect2(mid-l/2+15,h-84,40,40),gold,10)
   line_text(mid-l/2+35,h-56,"E",21,ink,null,true)
  line_text(mid+(20 if use_key else 0),h-56,command,22,gold if g.bite>0 and g.mode=="fish" else white,null,true)
 else:
  var controls=("WASD   Walk     Shift   Run     3   Trails" if g.incidents.recovery.player(g).sprint else "WASD   Walk     Rest at home to recover") if g.mode=="foot" else "W A S D    Walk      Shift    Run"
  if g.mode=="ferry":controls="Drag to look around     ·     Automatic landing"
  elif g.swimming.wet:
   controls="WASD  Swim    Shift  Strong stroke    Ctrl  Look underwater" if g.swimming.blend>.5 else "W A S D    Wade      ·      Shallow water"
  elif g.mode=="foot" and (g.raining or g.umbrellas.requested):
   controls+="      4    "+("Stow umbrella" if g.umbrellas.requested else "Umbrella")
  box(Rect2(mid-235,h-86,470,48),panel,14)
  line_text(mid,h-55,controls,17,white,null,true)
 if g.mode=="jeep" or (g.bonnet and g.jeep.position.distance_to(g.pos)<3.1):draw_dash()
 elif g.mode=="moto" and g.riding.active:
  var m=g.riding.active
  if g.travel_view or g.loan.detail!=0:return
  box(Rect2(w-260,h-123,231,98),ink)
  line_text(w-241,h-94,m.label.to_upper(),16,gold)
  line_text(w-241,h-61,"%02d km/h"%roundi(absf(m.speed)*3.6),24,white,title)
  line_text(w-89,h-62,("%s%d"%["A" if m.automatic else "M",m.gear]) if m.running else "OFF",18,mint)
  line_text(w-241,h-39,"%d rpm     ·     %.1f L"%[m.rpm,m.fuel],15,mint)
 elif g.mode in ["bike","boat"]:
  box(Rect2(w-240,h-89,211,55))
  line_text(w-134,h-54,"%s   %d km/h"%["Cycle" if g.mode=="bike" else ("Jeep" if g.mode=="jeep" else "Canoe"),abs(g.speed)*3.6],19,white,null,true)
 if g.dialogue!="":draw_menu()

# Shape once per menu or viewport change. Use the same shaped paragraphs
# to measure and draw, including platform font fallback and manual breaks.
const StockArt=preload("res://stock_art.gd")
var _menu_cache={}
func _menu_text(text,font,points,width):
 var par=TextParagraph.new()
 par.width=width
 par.break_flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
 par.line_spacing=2
 par.add_string(text,font,points)
 return par

func _menu_layout():
 var labels=g.actions.map(func(a):return a[0])
 var item=""
 if not g.actions.is_empty() and g.actions[0].size()>2 and g.actions[0][2] is Dictionary:
  item=g.actions[0][2].get("item","")
 if not _menu_cache.is_empty() and _menu_cache.view==size and _menu_cache.item==item and _menu_cache.text==g.dialogue and _menu_cache.labels==labels:
  return _menu_cache
 var parts=g.dialogue.split("\n",true,1)
 # Let a medium title such as Manju's stay together. Longer ones wrap.
 var natural=title.get_string_size(parts[0],HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
 var width=minf(clampf(ceilf(natural)+64.,620.,740.),maxf(360.,size.x-32.))
 if item!="":width=maxf(width,minf(694.,size.x-32.))
 var heading=_menu_text(parts[0],title,30,width-60.)
 var y=24.+heading.get_size().y
 var message=null
 var message_top=y+12.
 var art_top=message_top
 var indent=0.
 if item!="":
  if width>=494.:indent=158.
  else:message_top+=154.
 if parts.size()>1 and parts[1]!="":
  message=_menu_text(parts[1],body,20,width-60.-indent)
  y=message_top+message.get_size().y
  if indent>0.:
   y=maxf(y,art_top+136.)
   message_top=(art_top+y-message.get_size().y)*.5
   art_top=(art_top+y-136.)*.5
 var rows=[]
 y+=26.
 for label in labels:
  var option=_menu_text(label,body,19,width-132.)
  var rect=Rect2(27.,y,width-54.,maxf(49.,option.get_size().y+18.))
  rows.append({"rect":rect,"option":option})
  y=rect.end.y+10.
 var footer=_menu_text("Number keys or click     •     Esc    Leave",body,15,width-54.)
 footer.alignment=HORIZONTAL_ALIGNMENT_CENTER
 var footer_top=y+5.
 var extent=Vector2(width,footer_top+footer.get_size().y+16.)
 var fit=minf(1.,maxf(1.,size.y-32.)/extent.y)
 fit=minf(fit,maxf(1.,size.x-32.)/extent.x)
 var origin=((size-extent*fit)*.5).floor()
 _menu_cache={"view":size,"text":g.dialogue,"labels":labels,"origin":origin,"fit":fit,"extent":extent,
  "item":item,"indent":indent,"art_top":art_top,
  "heading":heading,"message":message,"message_top":message_top,"rows":rows,"footer":footer,"footer_top":footer_top}
 return _menu_cache

func action_area(i):
 if g.paper.reading(g):return g.paper.action_area(self,i)
 var layout=_menu_layout()
 var r=layout.rows[i].rect
 return Rect2(layout.origin+r.position*layout.fit,r.size*layout.fit)

func draw_menu():
 var layout=_menu_layout()
 draw_rect(Rect2(Vector2.ZERO,size),Color("07161166"))
 draw_set_transform(layout.origin,0.,Vector2.ONE*layout.fit)
 box(Rect2(Vector2.ZERO,layout.extent),ink,22)
 var canvas=get_canvas_item()
 layout.heading.draw(canvas,Vector2(30,24),gold)
 if layout.item!="":
  var card=Rect2(30. if layout.indent>0. else layout.extent.x*.5-68.,layout.art_top,136.,136.)
  box(card,Color("233f36"),15)
  draw_circle(card.get_center(),57.,Color("305246"),true,-1.,true)
  StockArt.draw(self,layout.item,card.get_center())
 if layout.message:layout.message.draw(canvas,Vector2(30+layout.indent,layout.message_top),white)
 var mouse=(get_local_mouse_position()-layout.origin)/layout.fit
 for i in layout.rows.size():
  var r=layout.rows[i].rect
  var option=layout.rows[i].option
  var over=r.has_point(mouse)
  var color=ink if over else white
  box(r,gold if over else Color("294238"),11)
  line_text(r.position.x+18,r.get_center().y+body.get_ascent(19)-body.get_height(19)*.5,str(i+1),19,color)
  option.draw(canvas,Vector2(r.position.x+58,r.get_center().y-option.get_size().y*.5),color)
 layout.footer.draw(canvas,Vector2(27,layout.footer_top),mint)
 draw_set_transform(Vector2.ZERO)

func draw_help():
 var x=size.x*.5
 var y=size.y*.5
 draw_rect(Rect2(Vector2.ZERO,size),Color("0d201aca"))
 box(Rect2(x-365,y-313,730,626),ink,25)
 line_text(x,y-255,"K A D A V U     /     K E R A L A     /     1 9 8 4",16,gold,null,true)
 line_text(x,y-195,"Paused" if g.frozen else "Village life",42,white,title,true)
 var rows=[
 ["W A S D   /   Shift","Walk/run. 3 Trails, K Studio, F7 School, F8 Dates."],
 ["Drag   /   Arrows","Look around. Right click locks the pointer."],
 ["E  /  Tab  /  Esc","Throw, switch, cancel. T starts Mango Toss."],
 ["I / L / Shift + L","Ignition, manual lights, automatic lights."],
 ["Parked   B / 6","Boot or side canvas. 6 inside. U repairs."],
 [" ,      .      /","Signal left, signal right, hazards."] if g.mode in ["jeep","moto"] else (["River   Space","Jump from a clear bank or bridge railing."] if g.mode=="foot" else ["River   G / E","Choose a landing. Slow down and moor."]),
 ["G  /  Q  /  B","Find trips, offer lifts or use the horn."],
 ["4    /    5    /    ]","Umbrella, follow a person, change clock rate."],
 ["I  /  J  /  7","Bag (5 inspects), paper, wristwatch."],
 ["V / Z / 8 / F3","Cab, controls, mirrors, FPS."] if g.mode in ["jeep","moto"] else ["M / Z / F / F3","Road route, pedals, full screen, FPS."],
 ["P / N / B / R","Pause, mute, bell, recover your trip."],
 ["Y   /   Tab","Select a vehicle. E drives, P opens paint."]]
 if g.loan.active:
  rows=[
   ["W   /   S","Automatic drive, brake and reverse."],
   ["A   /   D","Turn. Heavy trucks need room to swing."],
   ["Space   /   E","Brake, then park and step out."],
   ["I   /   U","Toggle ignition. Service with engine off."],
   ["T   /   J   /   K","Auto or manual. Shift down or up."],
   ["Shift + L    /    ]","Automatic lights or change the clock rate."],
   ["X   /   L   /   B","Door at rest, headlights and horn."],
   ["V / Z / 8 / 9","Cab, controls, mirrors, taxi or auto meter."],
   ["Y   /   Tab","Choose another vehicle while stopped."],
   ["Parked   O  /  U","Open the service cover, then top up."],
   ["M   /   5   /   R","Map, follow a driver or recover."],
   [" ,      .      /","Signal left, signal right, hazards."]]
 for i in rows.size():
  line_text(x-322,y-151+34*i,rows[i][0],18,gold)
  line_text(x-124,y-151+34*i,rows[i][1],18,white)
 line_text(x,y+262,"ESC    Resume       •       Shift N    Sound check       •       N    "+("Unmute" if g.muted else "Mute"),17,mint,null,true)

func map_input(event):
 return atlas.handle(self,event)

func draw_dash():
 var m=g.motor
 var pos=size.x-340.
 var y=size.y-191.
 var gear="R" if m.gear<0 else ("N" if m.gear==0 else str(m.gear))
 box(Rect2(pos,y,310,163),ink,17)
 var col=gold if m.temp>101 or not m.running else mint
 var title_text="BONNET OPEN" if g.bonnet else (("AUTO" if m.automatic else "MANUAL")+"   "+gear+"     %d km/h"%roundi(absf(g.speed)*3.6))
 line_text(pos+18,y+29,title_text,17,white)
 if m.four_wheel_drive and not g.bonnet:line_text(pos+236,y+29,"4L" if m.low_range else "4WD",17,gold)
 line_text(pos+18,y+54,"%s   ·   %d rpm"%[m.status,int(m.rpm)],16,col)
 box(Rect2(pos+18,y+65,271,5),Color("ffffff25"),2)
 if m.rpm>0:box(Rect2(pos+18,y+65,271*minf(m.rpm/4300.,1.),5),gold,2)
 line_text(pos+18,y+94,"Fuel  %.1f L     Battery  %d%%"%[m.fuel,m.charge*100],16,white)
 line_text(pos+18,y+120,"%d °C    Fan %s    Lights %s"%[roundi(m.temp),"on" if m.fan else "off","on" if m.lamps else "off"],16,col)
 line_text(pos+18,y+146,"U  Service    O  Close    L  Lights" if g.bonnet else "I  Ignition     T  Auto     J / K  Shift",15,gold)

func drive_button():
 return Rect2(size.x*.5+371,size.y-89,181,50)
func paint_button():
 return Rect2(size.x*.5+210,size.y-89,149,50)
func studio_action(region,key,label,primary,enabled):
 var over=region.has_point(get_local_mouse_position()) and enabled
 var light=enabled and (primary or over)
 var bg=(white if over else gold) if light else Color("2a433b")
 box(region,bg,11)
 var x=region.position.x
 var y=region.position.y
 var txt=ink if light else (white if enabled else mint)
 if enabled:
  box(Rect2(x+12,y+10,31,30),ink if light else mint,7)
  line_text(x+27.5,y+31,key,17,bg,null,true)
 line_text(region.get_center().x+(15 if enabled else 0),y+32,label,19,txt,null,true)

func road_panel():
 var l=g.loan
 var d=l.dyn
 var x=size.x*.5
 var h=size.y
 var y=h-135
 var hot=Color("ff9168")
 var xx=size.x-348
 box(Rect2(xx,y,318,109),ink,17)
 var state=d.status
 if l.door_request or l.open:state="Door open"
 elif not d.running:state=d.status
 elif d.braking:state="Braking"
 elif d.shift>0.:state="Shifting"
 elif d.lamps:state="Lights on"
 elif d.fan:state="Fan on"
 elif l.contact.grip<.81:state="Soft ground"
 elif g.raining:state="Wet road"
 line_text(xx+20,y+31,state.to_upper(),15,gold)
 line_text(xx+197,y+31,"%.1f L"%d.fuel,16,white)
 box(Rect2(xx+20,y+46,276,6),Color("375548"),3)
 if d.fuel>.001:box(Rect2(xx+20,y+46,276*clampf(d.fuel/d.capacity,0.,1.),6),gold if d.fuel<.12*d.capacity else mint,3)
 line_text(xx+20,y+84,("Head" if d.air_cooled else "Coolant")+"  %d°C"%int(d.temp),16,hot if d.temp>105. else white)
 line_text(xx+171,y+84,"Battery  %d%%"%int(d.charge*100.),16,hot if d.charge<.15 else white)
 var line1="Space   Brake       V   Cab       T   Gears       H   Controls"
 if l.stopped():line1="E   Park       I   Ignition       V   Cab       H   Controls"
 if not d.running:line1="I   Start       U   Service       E   Step out"
 if l.door_request or l.open:line1="X   Close door before moving"
 var line2="W S    Drive      A D    Steer      L    Lamps      B    Horn"
 if not d.automatic:line2="J   Down       K   Up       W   Throttle       S   Brake"
 if l.stopped() and (l.coach or l.door):line2="X   Door      A D   Steer      L   Lights      Y   Garage"
 if g.wading.prompt(g)!="":
  line1=g.wading.prompt(g)
  line2="R   Recover to dry ground" if g.wading.stalled else "Reverse before the engine floods"
 box(Rect2(x-270,y+25,540,84),panel)
 line_text(x,y+59,line1,19,white,null,true)
 line_text(x,y+89,line2,16,mint,null,true)
 if g.left>0.:
  var width=body.get_string_size(g.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+46.
  box(Rect2(x-width/2.,y-61,width,44),panel,14)
  line_text(x,y-32,g.notice,18,white,null,true)


# The same measured drivetrain values feed the cabin and the timepiece
# displayed in the third-person view. Scales are marked in km/h.
func motoring():
 var gbox=g.motor
 var speed=g.car_velocity
 var redline=4300.
 var scale_limit=120
 if g.mode=="drive":
  gbox=g.loan.dyn
  speed=gbox.speed
  redline=gbox.limit
  scale_limit=preload("res://instruments.gd").GAUGES[gbox.key][2]
 elif g.mode=="moto":
  gbox=g.riding.active
  if not gbox:return
  speed=gbox.speed
  redline=gbox.spec.limit
  scale_limit=preload("res://instruments.gd").GAUGES[gbox.kind][2]
 var kph=absf(speed)*3.6
 var tach=clampf(gbox.rpm/redline,0.,1.)
 var lit=Color("ff926a")
 var y=size.y-168
 var c=Vector2(103,y+71)
 var start=PI*.773
 var end=PI*2.227
 box(Rect2(29,y,308,142),ink,21)
 draw_circle(c,65.,Color("b49364"),true,-1,true)
 draw_circle(c,63.,Color("14221f"),true,-1,true)
 draw_arc(c,60.,start,end,56,Color("637c69"),1.4,true)
 draw_arc(c,60.,lerpf(start,end,.84),end,18,lit,2.,true)
 for i in 41:
  var p0=Vector2.from_angle(lerpf(start,end,i/40.))
  draw_line(c+52.*p0 if i%5==0 else c+56.*p0,c+59.*p0,white if i<34 else lit,1.75 if i%5==0 else .81,true)
  if i%10==0:
   var at=c+42.*p0
   line_text(at.x,at.y+4,str(roundi(scale_limit*i/40.)),12,white,body,true)
 var pointer=Vector2.from_angle(lerpf(start,end,clampf(kph/scale_limit,0.,1.)))
 draw_line(c-7.*pointer,c+51.*pointer,Color("ffa44b"),2.65,true)
 draw_circle(c,5.,gold,true,-1,true)
 draw_circle(c,2.,ink,true,-1,true)
 line_text(c.x,c.y+49,"km/h",12,mint,body,true)
 var gear="R" if gbox.gear==-1 else ("N" if gbox.gear==0 else str(gbox.gear))
 var state=("A" if gbox.automatic else "M")+gear if gbox.running else "OFF"
 box(Rect2(264,y+21,53,37),gold if gbox.running else Color("375548"),9)
 line_text(290,y+47,state,18,ink if gbox.running else white,body,true)
 line_text(182,y+59,"%02d"%roundi(kph),37,white,title)
 line_text(182,y+94,"%d rpm"%roundi(gbox.rpm),17,mint)
 for i in 17:
  var col=gold if i<14 else lit
  box(Rect2(183+i*8,y+105,5.9,12),col if i<tach*17. else Color("32473d"),2)

func fare_panel():
 var ticket=g.hire_meter.badge(g)
 if ticket.is_empty() or g.dialogue!="":return
 var x=size.x-304.
 var y=size.y-(211. if g.mode=="drive" else 101.)
 box(Rect2(x,y,274.,66.),ink,13)
 line_text(x+15,y+24,ticket.title,14,gold)
 line_text(x+15,y+49,ticket.hint,15,mint)
 var cost="₹%d"%ticket.fare
 var end=x+258.
 line_text(end-title.get_string_size(cost,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x,y+28,cost,25,white,title)
 line_text(end-body.get_string_size(ticket.distance,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x,y+50,ticket.distance,15,white)
