extends Control
const Styles=preload("res://identity.gd")
class StudioRig extends "res://cast.gd":
 var mins=940.
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.

const TABS=["Build","Face","Hair","Dress","Drape","Details","Motion"]
const Air=preload("res://breeze.gd")
const SKY=["Still air","Breeze","Monsoon"]
var wind_mode=1
var wind_clock=0.
const ROWS=[
 ["life","female","age","height","build","skin"],
 ["face","eyes","brow","nose","mouth","expression","eye_color"],
 ["hair","hair_color","beard","flower","glasses","bindi","earring"],
 ["bottom","cloth","top","shirt","pattern","border","trim"],
 ["folded","towel","towel_color","dupatta","home_bare","weather"],
 ["footwear","wrist","chain","earring","glasses","flower","bindi"],
 ["manner","expression","habit","intensity","preview","speech","gesture"]]
const LABELS={
 "female":"Frame","age":"Age","height":"Height","build":"Build","skin":"Complexion","eye_color":"Eye colour",
 "face":"Face shape","eyes":"Eyes","brow":"Brows","nose":"Nose","mouth":"Lips","expression":"Expression",
 "hair":"Hairstyle","hair_color":"Hair colour","beard":"Facial hair","flower":"Jasmine","glasses":"Eyewear","bindi":"Bindi","earring":"Earrings",
 "top":"Upper garment","shirt":"Fabric colour","pattern":"Weave","bottom":"Lower garment","cloth":"Cloth colour","border":"Border","trim":"Border colour",
 "footwear":"Footwear","wrist":"Wrist","chain":"Necklace","life":"Life stage","folded":"Madakki kuthu","towel":"Melmundu","towel_color":"Melmundu colour","dupatta":"Dupatta","home_bare":"Shirtless at home","weather":"Preview wind","manner":"Manner","preview":"Movement","speech":"Talk preview","gesture":"Idle preview","intensity":"Gesture level","habit":"Favourite gesture"}
const MOTIONS=["Idle","Walk","Run"]
const INK=Color("102e2a")
const DEEP=Color("0c2623")
const WHITE=Color("fff7e8")
const GOLD=Color("f4c475")
const PALE=Color("c1d6c8")
const LEAF=Color("375c4e")
const MUTED=Color("86aa9b")
const STROKE=Color("35534a")
const PREVIEW=Rect2(0,0,658,900)
const FRAME=Rect2(0,0,1440,900)
var g
var draft
var original
var slots=[]
var history=[]
var tab=0
var row=0
var mannequin
var stage
var lens
var rig
var section=0
var zoom=0.
var turn=.31
var spin=0.
var tilt=.0
var pace=0.
var motion=0
var talking=false
var rotating=false
var cursor=Vector2(-100,-100)
var hits=[]
var offset:=Vector2.ZERO
var hex_field=""
var typed=""
var note=""
var remaining=0.
var saved_mouse
var body:Font
var title:Font
var styles={}
var random=RandomNumberGenerator.new()
var slider=""
var dirty=false
var demo_delay=0.
var ink_paper=Color("eae5cc")

func start(owner_game):
 g=owner_game
 mouse_filter=MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 saved_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 body=g.hud.body
 title=g.hud.title
 original=g.hero.profile.duplicate(true)
 draft=original.duplicate(true)
 slots=g.saved_looks.duplicate(true)
 random.randomize()
 stage=SubViewport.new()
 stage.size=Vector2i(904,1008)
 stage.own_world_3d=true
 stage.transparent_bg=true
 stage.msaa_3d=Viewport.MSAA_4X
 stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(stage)
 rig=StudioRig.new()
 rig.mins=g.mins
 stage.add_child(rig)
 lens=Camera3D.new()
 lens.near=.04
 lens.far=16.
 lens.fov=23.
 lens.environment=Environment.new()
 lens.environment.background_mode=Environment.BG_COLOR
 lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 lens.environment.ambient_light_color=Color("eee8e0")
 lens.environment.ambient_light_energy=.55
 stage.add_child(lens)
 lens.current=true
 light(Vector3(3.4,4.2,-4.7),Color("fff1e1"),.83)
 light(Vector3(-4,1,-2.6),Color("e1f1ff"),.41)
 light(Vector3(-1,2.6,3.8),Color("ffdeb1"),1.17)
 rebuild()
 render_pose(0.)
 queue_redraw()

func light(from:Vector3,dye:Color,energy:float):
 var lamp=DirectionalLight3D.new()
 lamp.light_color=dye
 lamp.light_energy=energy
 stage.add_child(lamp)
 lamp.position=from
 lamp.look_at(Vector3.ZERO)

func rebuild():
 var phase=1.12
 var path=0.
 if mannequin:
  phase=mannequin.phase
  path=mannequin.root.position.z
  mannequin.root.free()
 draft=Styles.derive(draft)
 var display=Styles.for_place(draft,home_preview())
 mannequin=rig.person(Vector3(0,0,path),draft.shirt,draft.cloth,0,draft.female,0.,display)
 rig.cast.pop_back()
 mannequin.avatar=true
 mannequin.phase=phase
 mannequin.pace=pace
 mannequin.stride=smoothstep(.07,.9,pace)
 dirty=false

func render_pose(dt):
 var m=mannequin
 if demo_delay>0.:
  demo_delay-=dt
  if demo_delay<=0. and m.has("nuance"):
   m.nuance.demo=true
   m.nuance.next=0.
 pace=move_toward(pace,[0.,1.43,4.24][motion],dt*6.5)
 m.root.position.z-=pace*dt
 if m.root.position.z< -120.:
  m.root.position.z=0.
  m.grounded=[null,null]
 rig.pose(m,dt,pace)
 wind_clock+=dt
 Air.update(m,wind_clock,float(wind_mode==2),0. if wind_mode==0 or home_preview() else 1.,dt,Vector3(0.,0.,-pace))
 rig.small_motion(m,dt,talking,talking,true)
 rig.finish_clothes(m)
 turn+=spin*dt
 spin*=exp(-6.*dt)
 zoom=lerpf(zoom,float(section),1.-exp(-10.*dt))
 var t=smoothstep(0.,1.,zoom)
 var height=draft.height/178.
 # Keep the soles on the plinth. Leave most of the height difference
 # visible while moving slightly closer for the youngest children.
 var frame=lerpf(1.,height,.28)
 var centre=m.root.position+Vector3(0.,lerpf(.895*frame,1.49*height,t),-.035)
 var range0=lerpf(5.17*frame,1.71*height,t)
 var elevation=lerpf(.047,-.006,t)+tilt
 lens.position=centre+Vector3(sin(turn)*cos(elevation),sin(elevation),-cos(turn)*cos(elevation))*range0
 lens.look_at(centre)

func _process(delta):
 if not g or not is_instance_valid(g) or g.wardrobe!=self:return
 if dirty:rebuild()
 render_pose(minf(delta,.055))
 if remaining>0.:
  remaining-=delta
  if remaining<=0.:note="";queue_redraw()

func flash(msg):
 note=msg
 remaining=2.6
 queue_redraw()

func remember():
 history.push_back([draft.duplicate(true),slots.duplicate(true)])
 if history.size()>56:history.pop_front()

func undo():
 if history.is_empty():return
 var state=history.pop_back()
 draft=state[0]
 slots=state[1]
 dirty=true
 flash("Last change undone")

func close(apply):
 if apply:
  if draft!=original:g.apply_appearance(draft)
  g.saved_looks=slots.duplicate(true)
  g.save_game()
  g.message("Appearance saved     •     K   Character studio",2.7)
 g.wardrobe=null
 g.hud.queue_redraw()
 Input.mouse_mode=saved_mouse
 hide()
 queue_free()

func home_preview():
 return tab==TABS.find("Drape") and draft.home_bare

func pick_tab(i):
 var at_home=home_preview()
 tab=posmod(i,TABS.size())
 if at_home!=home_preview():dirty=true
 row=0
 section=1 if tab in [1,2] else 0
 tilt=0.
 talking=false
 if section==1:motion=0
 queue_redraw()

func reason(key):
 if key in ["towel","folded"] and not Styles.can_tuck(draft):return "Choose a mundu or lungi"
 if key=="towel_color" and not draft.towel:return "Turn on the melmundu first"
 if key=="dupatta" and draft.top!=6:return "Choose a kameez"
 if key=="home_bare" and (draft.child or draft.female):return "Adult men only"
 if key=="beard" and draft.child:return "Adult looks only"
 if key=="flower" and draft.hair==9:return "Choose a hairstyle"
 if key=="weather" and home_preview():return "Sheltered indoors"
 return ""

func pair_garments():
 if draft.bottom==3:
  draft.top=4
 elif draft.bottom in [6,7]:
  draft.top=6
  draft.dupatta=true
 elif draft.bottom in [8,9]:
  draft.top=7 if draft.bottom==9 else 5
 elif draft.top in [4,6]:draft.top=0
 if draft.bottom in [2,5] and maxf(draft.cloth.r,draft.cloth.g)>.86 and draft.cloth.b>.68:
  draft.cloth=Color("36536c")
 if draft.bottom==1:
  draft.cloth=Color("fff3d6")
  draft.tuck=false

func edit(key,direction,amount=null,record=true):
 var unavailable=reason(key)
 if unavailable!="":
  flash(unavailable)
  return
 if key=="weather":
  wind_mode=posmod(wind_mode+direction,3)
 elif key=="preview":
  motion=posmod(motion+direction,3)
  section=0
 elif key=="speech":
  talking=not talking
  if talking:section=1;motion=0
 elif key=="gesture":
  motion=0
  section=0
  talking=false
  demo_delay=.96 if pace>1. else .35
  flash("Watch the shoulders, head and hands")
 else:
  if record:remember()
  if key in Styles.PALETTE:
   draft[key]=amount
  elif key=="life":Styles.set_age(draft,32 if draft.child else 10)
  elif key=="folded":Styles.switch_fold(draft)
  elif key in Styles.FLAGS:
   draft[key]=not draft[key]
   if key=="female" and draft.child:Styles.schoolwear(draft)
   if key=="dupatta" and draft.dupatta:draft.towel=false
   if key=="towel" and draft.towel:draft.dupatta=false
  elif key=="age":Styles.set_age(draft,int(amount) if amount!=null else draft.age+direction)
  elif key=="height":draft.height=int(amount) if amount!=null else draft.height+direction
  elif key=="bottom":
   # The two saved mundu lengths share one selection in Dress.
   draft.bottom=1+posmod(maxi(1,draft.bottom)-1+direction,Styles.LIST.bottom.size()-1)
   pair_garments()
  elif key=="top":
   draft.top=posmod(draft.top+direction,8)
   if draft.top==4:draft.bottom=3
   elif draft.top==6:
    if draft.bottom not in [6,7]:draft.bottom=6
    draft.dupatta=true
   elif draft.bottom in [3,6,7]:draft.bottom=9 if draft.top==7 else 1
  else:
   draft[key]=posmod(draft[key]+direction,Styles.LIST[key].size())
  Styles.derive(draft)
  if key=="habit" or key=="intensity":
   motion=0
   talking=false
   section=0
   demo_delay=.96 if pace>1. else .35
  dirty=true
 queue_redraw()

func slide(key,x):
 var t=clampf((x-942.)/276.,0.,1.)
 var limits=Styles.limits(draft.age)
 var value=roundi(lerpf(6.,78.,t)) if key=="age" else roundi(lerpf(limits[0],limits[1],t))
 if value!=draft[key]:edit(key,0,value,false)

func step_row(direction):
 var key=ROWS[tab][row]
 if key in Styles.PALETTE:
  var palette=Styles.PALETTE[key]
  var current=palette.find(draft[key].to_html(false))
  edit(key,0,Color(palette[posmod(current+direction,palette.size())]))
 else:edit(key,direction)

func choose(action):
 var command=action[0]
 match command:
  "tab":pick_tab(action[1])
  "weather":edit("weather",1)
  "look":
   section=action[1]
   tilt=0.
  "motion":
   motion=action[1]
   if motion>0:section=0;talking=false
  "spin":turn+=action[1]*PI*.25;spin=0.
  "edit":
   row=action[1]
   step_row(action[2])
  "dye":
   row=action[1]
   edit(ROWS[tab][row],0,Color(action[2]))
  "slider":
   row=action[1]
   slider=ROWS[tab][row]
   remember()
   slide(slider,cursor.x)
  "hex":
   row=action[1]
   hex_field=ROWS[tab][row]
   typed=""
  "undo":undo()
  "reset":remember();draft=original.duplicate(true);dirty=true;flash("Restored your current appearance")
  "random":remember();draft=Styles.shuffle_look(random,draft.child);dirty=true
  "store":
   remember()
   slots[action[1]]=draft.duplicate(true)
   flash("Look %d stored. Apply to keep it."%(action[1]+1))
  "recall":
   if slots[action[1]]!=null:
    remember()
    draft=slots[action[1]].duplicate(true)
    dirty=true
    flash("Wearing look %d"%(action[1]+1))
   else:flash("Use Save to fill this slot")
  "apply":close(true)
  "cancel":close(false)
 queue_redraw()

func accept_hex():
 if typed.length()==6 and Color.html_is_valid(typed):
  edit(hex_field,0,Color(typed))
  hex_field=""
 elif typed.length()==0:hex_field=""
 else:flash("Enter six digits, for example 296A67")
 queue_redraw()

func handle(e):
 if e is InputEventKey and e.pressed:
  if hex_field!="":
   match e.keycode:
    KEY_ESCAPE:hex_field=""
    KEY_ENTER,KEY_KP_ENTER:accept_hex()
    KEY_BACKSPACE:typed=typed.left(maxi(0,typed.length()-1))
    _:
     if e.unicode>0 and typed.length()<6 and "0123456789abcdefABCDEF".contains(String.chr(e.unicode)):typed+=String.chr(e.unicode)
   queue_redraw()
   return
  if e.echo and e.keycode not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return
  match e.keycode:
   KEY_ESCAPE,KEY_K:close(false)
   KEY_ENTER,KEY_KP_ENTER:close(true)
   KEY_TAB:pick_tab(tab+(-1 if e.shift_pressed else 1))
   KEY_UP,KEY_DOWN:row=posmod(row+(-1 if e.keycode==KEY_UP else 1),ROWS[tab].size())
   KEY_LEFT,KEY_RIGHT:step_row(-1 if e.keycode==KEY_LEFT else 1)
   KEY_A,KEY_D:turn+=.19*(-1 if e.keycode==KEY_A else 1)
   KEY_Z:undo()
   KEY_B:edit("weather",1)
   KEY_SPACE:choose(["random"])
   KEY_1,KEY_2:section=e.keycode-KEY_1
   KEY_3:motion=(motion+1)%3;section=0
  queue_redraw()
 if e is InputEventMouse:
  cursor=e.position-offset
  queue_redraw()
 if e is InputEventMouseMotion:
  if rotating:
   turn+=e.relative.x*.009
   spin=clampf(e.relative.x*.055,-2.,2.)
   tilt=clampf(tilt+e.relative.y*.004,-.21,.25)
  elif slider!="":slide(slider,cursor.x)
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
   rotating=false
   slider=""
  if not e.pressed:return
  if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and PREVIEW.has_point(cursor):
   section=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 0
  if e.button_index!=MOUSE_BUTTON_LEFT:return
  if hex_field!="":
   accept_hex()
   if hex_field!="":return
  for region in hits:
   if region[0].has_point(cursor):
    choose(region[1])
    return
  if PREVIEW.has_point(cursor):rotating=true

func box(rect,c,r=10):
 var key=str(c)+str(r)
 if not styles.has(key):
  var boxstyle=StyleBoxFlat.new()
  boxstyle.bg_color=c
  boxstyle.set_corner_radius_all(r)
  styles[key]=boxstyle
 draw_style_box(styles[key],rect)

func label(x,y,s,sz=19,c=WHITE,font=null,center=false):
 if font==null:font=body
 if center:x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
 draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func hot(rect,action):
 hits.append([rect,action])
 return rect.has_point(cursor)

func button(rect,s,action,fill=STROKE,ink=WHITE,sz=17,radius=10):
 var hover=hot(rect,action)
 box(rect,fill.lerp(ink,.12) if hover else fill,radius)
 var pivot=rect.get_center()
 label(pivot.x,pivot.y+sz*.34,s,sz,ink,body,true)

func arrow(x,y,d,action,light_bg=false):
 var hover=hot(Rect2(x-22,y-22,44,44),action)
 var c=LEAF if light_bg else GOLD
 if hover:draw_circle(Vector2(x,y),20,Color(c,.18))
 var pts=PackedVector2Array([Vector2(x-3*d,y-6),Vector2(x+3*d,y),Vector2(x-3*d,y+6)])
 draw_polyline(pts,c,2.3,true)

func palm(root:Vector2,tip:Vector2,bend:Vector2,dye:Color):
 # A faint pressed frond at each corner of the photographic backdrop.
 var start=root
 for i in range(1,29):
  var t=i/28.
  var point=root.lerp(tip,t)+bend*(t*(1.-t))
  draw_line(start,point,dye,(1.-t)*3.+.8,true)
  var dir=(point-start).normalized()
  for j in [-1.,1.]:
   var end=point+(dir*.8+dir.orthogonal()*j)*sin(t*2.72+.34)*88.*(1.-t*.75)
   var middle=point.lerp(end,.6)+Vector2(0,-11.*(1.-t))
   draw_colored_polygon(PackedVector2Array([point,middle+dir*4.,end,middle-dir*3.]),dye)
  start=point

func preview_back():
 draw_rect(PREVIEW,ink_paper)
 box(Rect2(71,105,516,628),Color("d9dfc9"),250)
 draw_arc(Vector2(329,361),245,PI,TAU,92,Color("c1cbb5"),1.6,true)
 for j in [-1.,1.]:
  draw_line(Vector2(329+j*245,361),Vector2(329+j*245,562),Color("c1cbb5"),1.6,true)
 palm(Vector2(-58,12),Vector2(200,220),Vector2(130,-150),Color("78947633"))
 palm(Vector2(720,470),Vector2(510,714),Vector2(-150,-165),Color("78947627"))
 palm(Vector2(703,533),Vector2(494,737),Vector2(15,-168),Color("7894761a"))
 for k in 26:
  var points=PackedVector2Array()
  for i in 64:
   var a=i*TAU/64.
   points.append(Vector2(329+cos(a)*(55+4.7*k),713+sin(a)*(6+.82*k)))
  draw_colored_polygon(points,Color(.165,.25,.165,.014*(1.-zoom)))
 draw_texture_rect(stage.get_texture(),Rect2(0,35,658,734),false)
 label(329,52,"K A D A V U    /    1 9 8 4",17,INK,body,true)
 if home_preview():label(550,52,"At home",17,LEAF,body,true)
 else:button(Rect2(478,24,150,42),"B   "+SKY[wind_mode],["weather"],Color("d3d4bc"),INK,16,21)
 arrow(55,419,-1,["spin",-1],true)
 arrow(603,419,1,["spin",1],true)
 if zoom>.01:
  for j in 23:draw_rect(Rect2(0,766-j,658,3),Color(ink_paper,zoom*(1.-j/23.)))
 var text="Drag to turn    •    Scroll to zoom"
 if note!="":text=note
 label(329,790,text,17,LEAF,body,true)
 box(Rect2(46,819,236,52),Color("d3d4bc"),26)
 for i in 2:
  button(Rect2(50+114*i,823,114,44),["Full body","Portrait"][i],["look",i],INK if i==section else Color("d3d4bc"),WHITE if i==section else LEAF,17,22)
 box(Rect2(303,819,309,52),Color("d3d4bc"),26)
 for i in 3:
  button(Rect2(307+100*i,823,100,44),MOTIONS[i],["motion",i],INK if i==motion else Color("d3d4bc"),WHITE if i==motion else LEAF,17,22)

func line_row(i,key,y):
 var selected=i==row
 var rect=Rect2(694,y-30,709,60)
 if selected:box(rect,Color("213f38"),9)
 var why=reason(key)
 label(711,y+7,LABELS[key],19,MUTED if why!="" else (GOLD if selected else PALE))
 if why!="":
  label(1140,y+6,why,17,MUTED,body,true)
  return
 if key in Styles.PALETTE:
  var list=Styles.PALETTE[key]
  var current=draft[key].to_html(false)
  for k in list.size():
   var at=Vector2(925+35*k,y)
   var hover=hot(Rect2(at.x-17,y-22,34,44),["dye",i,list[k]])
   if current==list[k] or hover:draw_arc(at,15.,0.,TAU,28,GOLD if current==list[k] else PALE,2.4,true)
   draw_circle(at,11.8,Color(list[k]),true,-1.,true)
  var field=Rect2(1268,y-20,122,40)
  var active=key==hex_field
  var over=hot(field,["hex",i])
  box(field,STROKE if over or active else DEEP,8)
  draw_circle(Vector2(1285,y),7,draft[key])
  label(1341,y+6,"#"+((typed+"|") if active else current).to_upper(),16,GOLD if active else WHITE,body,true)
 elif key in ["height","age"]:
  var limits=Styles.limits(draft.age)
  var fraction=(draft[key]-6)/72. if key=="age" else inverse_lerp(limits[0],limits[1],draft.height)
  var end=942+276*fraction
  arrow(913,y,-1,["edit",i,-1])
  arrow(1368,y,1,["edit",i,1])
  draw_line(Vector2(942,y),Vector2(1218,y),STROKE,5,true)
  draw_line(Vector2(942,y),Vector2(end,y),GOLD,5,true)
  draw_circle(Vector2(end,y),9.5,GOLD,true,-1.,true)
  label(1283,y+7,str(draft[key])+(" yrs" if key=="age" else " cm"),19,WHITE,body,true)
  hot(Rect2(936,y-24,289,48),["slider",i])
 elif (key in Styles.FLAGS and key!="female") or key in ["speech","folded"]:
  var on=talking if key=="speech" else draft[key]
  var switch_rect=Rect2(1320,y-15,60,30)
  if hot(Rect2(895,y-26,496,52),["edit",i,1]):box(switch_rect.grow(3),Color("557566"))
  box(switch_rect,GOLD if on else STROKE,15)
  draw_circle(Vector2(1365 if on else 1335,y),11,INK if on else PALE,true,-1.,true)
  label(1282,y+6,"On" if on else "Off",17,WHITE if on else MUTED,body,true)
 elif key=="gesture":
  button(Rect2(1155,y-21,228,42),"Play a gesture",["edit",i,1])
 else:
  var choice=""
  if key=="life":choice="Child" if draft.child else "Adult"
  elif key=="female":choice=("Girl" if draft.female else "Boy") if draft.child else ("Woman" if draft.female else "Man")
  elif key=="bottom" and draft.bottom in [0,1]:choice="Mundu"
  elif key=="hair" and draft.hair==6 and draft.child:choice="Tied plaits"
  elif key=="weather":choice=SKY[wind_mode]
  elif key=="preview":choice=MOTIONS[motion]
  else:choice=Styles.LIST[key][draft[key]]
  arrow(913,y,-1,["edit",i,-1])
  arrow(1368,y,1,["edit",i,1])
  var hover=hot(Rect2(940,y-25,392,50),["edit",i,1])
  label(1140,y+7,choice,20,GOLD if hover else WHITE,body,true)

func _draw():
 if not draft:return
 hits.clear()
 offset=(size-FRAME.size)*.5
 draw_rect(Rect2(Vector2.ZERO,size),DEEP)
 draw_set_transform(offset)
 draw_rect(FRAME,INK)
 preview_back()
 draw_rect(Rect2(658,0,782,900),INK)
 label(703,42,"P L A Y E R     /     0 1",14,GOLD)
 label(701,94,"Character studio",43,WHITE,title)
 button(Rect2(1104,43,113,46),"Undo",["undo"],STROKE,WHITE if not history.is_empty() else MUTED,17)
 button(Rect2(1231,43,165,46),"Shuffle look",["random"],Color("dfe6ce"),INK,17)
 draw_line(Vector2(702,168),Vector2(1396,168),STROKE,1.5)
 for i in TABS.size():
  var x=702+i*99
  var over=hot(Rect2(x,115,99,52),["tab",i])
  if tab==i:draw_line(Vector2(x,167),Vector2(x+95,167),GOLD,3.4,true)
  label(x+48,149,TABS[i],19,GOLD if tab==i else (WHITE if over else PALE),body,true)
 for i in ROWS[tab].size():line_row(i,ROWS[tab][i],213+i*64)
 if tab==0:
  label(711,613,"Choose a frame for a school outfit, then edit it in Dress." if draft.child else "Choose Child for ages 6–17 and school outfits.",17,MUTED)
 if tab==4:
  var text="Z   Fold or unfold your mundu or lungi on foot."
  if home_preview():text="At home only. Your shirt goes back on when you leave."
  elif draft.sari:text="Turn the model to see the mundani fall from the shoulder."
  elif draft.top==6:text="The dupatta picks up the colour of the lower garment."
  elif not Styles.can_tuck(draft):text="B   Compare the effect of still air, a breeze and monsoon wind."
  label(711,613,text,17,MUTED)
 draw_line(Vector2(702,647),Vector2(1396,647),STROKE,1.5)
 label(705,683,"S A V E D   L O O K S",15,GOLD)
 button(Rect2(1250,654,146,42),"Reset look",["reset"],INK,PALE,16)
 for i in 3:
  var x=702+i*235
  var p=slots[i]
  var rect=Rect2(x,706,222,60)
  var over=hot(Rect2(x,706,138,60),["recall",i])
  box(rect,STROKE if over else DEEP,11)
  if p:
   for k in 3:
    draw_circle(Vector2(x+24+k*13,736),11,INK)
    draw_circle(Vector2(x+24+k*13,736),9,p[["skin","shirt","cloth"][k]])
   label(x+72,742,"Wear "+str(i+1),16,WHITE)
  else:label(x+14,742,"0"+str(i+1)+"    Empty",16,MUTED)
  button(Rect2(x+140,715,72,42),"Save",["store",i],STROKE,WHITE,16)
 button(Rect2(702,805,260,59),"Cancel   ·   Esc",["cancel"],STROKE,WHITE,19)
 button(Rect2(980,805,416,59),"Apply look   ·   Enter",["apply"],GOLD,DEEP,20)
