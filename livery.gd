extends RefCounted
# Studio previews are transactions. Fleet resources are shared, but preview
# meshes are local to the studio until the owner confirms the batch.
const Enamel=preload("res://enamel.gd")
const COLOURS={
 "Jet":"191c21","Graphite":"424849","Pewter":"969d98","Ivory":"eee3c6",
 "Sand":"c19e70","Saffron":"ecad22","Ochre":"cc741e","Brick":"a33a2c",
 "Wine":"742538","Rose":"c88092","Cocoa":"593726","Pine":"244c3a",
 "Jade":"528e76","Lake":"296974","Sky":"96baca","Navy":"273f57"}
# Constrain commercial colours to plausible families. Values are artist
# choices for the village, not factory paint codes.
const PAIR={
 "taxi":[["13171b","1f2024","282723","171817"],["ec9f17","f2b627","f3c12a","eda414"]],
 "saloon":[["96bac6","e8dfcc","658983","ac5241","38536a","beac80","c4d0af"],[]],
 "auto":[["e5a317","f8be2b","df8b13","ffd041"],["977250","343433","604a39","ac9167"]],
 "pinkauto":[["d285a2","c57790","df98ae","ae617b"],["5a3e40","373135","2f2d2c","926e5e"]],
 "lorry":[["d67617","ec981d","f2a31b","cb681c"],["cb6b1b","e69d23","db8d20"]],
 "goods":[["dbaa27","e8c43d","f2bb20","e8a021"],["af3d29","8d332a","db9d2a"]],
 "classic":[["ce7c21","d1962f","dfa334","c6791a"],["24433b","28514b","bd7a29"]],
 "bus":[["922b24","ad362d","a32823","972720"],["efce84","eac375","e7d7a6","edc966"]],
 "privatebus":[["753133","642535","234d4c","275067","335549","934631"],["e7cf9a","d9c8a2","d3b386"]],
 "jeep":[["54603d","255263","825444","516050","30424d","b6a780","3a5f55"],["9f8e68","655d46","58544b","363630"]],
 "matador":[["da9a1f","89aea7","be7139","45727a","c5b590","9e4b3e"],["eadfbd","e4cf99","cac2ac"]],
 "scooter":[["91c5bf","628a94","b9c4ae","c2b186","9f3933","496680","d3c9ab"],[]],
 "bullet":[["202222","59252b","293e38","414543","243847"],[]],
 "bike":[["282823","1b3c33","223239","462529","1a1b19"],[]],
 "canoe":[["3b2b20","352b21","211e1c","4b3221","271b15"],[]]}
const LABEL={"body":"Body","roof":"Roof","rims":"Rims","seat":"Seats","trim":"Trim"}
const WEAR=[0.,.40,.82]
const INK=Color("142c26")
const IVORY=Color("fff5df")
const MINT=Color("b7d4c3")
const AMBER=Color("ffcf79")
const TILE=Color("244139")
const HOVER=Color("385c50")
const SUB=Color("0c211d")
const WIDTH=466.
const HEIGHT=824.
var active=false
var g
var panel:Control
var viewer
var saved={}
var draft={}
var undo_stack=[]
var dice=RandomNumberGenerator.new()
var selected=0
var key=""
var channels=[]
var defaults={}
var preview={}
var paste_hex=false
var typed=""
var hover=""
var buttons={}
var screen=Vector2.ZERO
var zoom=1.
var origin=Vector2.ZERO
var styles={}
var moving=false

func setup(game):
 g=game
 dice.randomize()
 var layer=CanvasLayer.new()
 layer.layer=18
 g.add_child(layer)
 panel=Control.new()
 panel.name="Coachworks"
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(panel)
 panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.draw.connect(_paint)
 panel.visible=false

static func _choice(r,pool):
 return pool[r.randi_range(0,pool.size()-1)]

static func scheme(k,entry,copy=0):
 var mix={}
 if not PAIR.has(k) or not entry is Dictionary:return mix
 var available=Enamel.channels(k)
 if entry.has("seed"):
  var r=RandomNumberGenerator.new()
  r.seed=int(entry.seed)+copy*709
  var pair=PAIR[k]
  var paint=_choice(r,pair[0])
  var roof=paint if pair[1].is_empty() or (k=="matador" and r.randf()<.55) else _choice(r,pair[1])
  var trim=["a18b62","433937","663e2c","6c624c"]
  if k in ["auto","pinkauto"]:trim=["231f22","282627","1d1e20"]
  if k in ["taxi","saloon"]:trim=["caccc3","adb4ab","c8c4b5","ddd6c5"]
  if k in ["bus","privatebus"]:trim=[roof]
  if k in ["bike","bullet"]:trim=["dfbd70","cd9a45","c0ac76","c4ba96"]
  if k in ["scooter","jeep","matador"]:trim=[Color(paint).darkened(.26).to_html(false)]
  if k=="canoe":trim=["7a5638","543c29","8b6741"]
  if k in ["lorry","classic","goods"]:trim=["225351","933529","486149"]
  var seat=["593427","957557","704537","41362e","3f4642","383434"]
  if k=="canoe":seat=["806444","77583b","694f3a"]
  if k in ["bus","privatebus"]:seat=["34504f","2b535c","3b4c41"]
  var rims=["493f37","444542","807d6c","262a2b"] if k in ["auto","pinkauto","lorry","goods","classic","privatebus","bus"] else ["9b9380","b3b2aa","717773","434845"]
  if k in ["taxi","saloon","bullet","bike"]:rims=["bbbbb0","d8cec2","aaa796","d7d6c7"]
  if k=="goods":rims=["b63520","a02b25","9c3a24"]
  var pick={"body":paint,"roof":roof,"trim":_choice(r,trim),"seat":_choice(r,seat),"rims":_choice(r,rims)}
  for ch in available:mix[ch]=Color(pick[ch])
  mix.wear=WEAR[r.randi_range(0,2)]
 else:
  for ch in available:
   if entry.has(ch):mix[ch]=Color(entry[ch])
  if entry.has("wear"):mix.wear=entry.wear
 return mix

func apply_one(art,k):
 var entry=(draft if active and art==viewer.model else saved).get(k,{})
 if not entry.is_empty():Enamel.apply(art,k,scheme(k,entry))

func _world(next):
 var previous=saved
 saved=next.duplicate(true)
 var copies={}
 for art in g.find_children("*","Node3D",true,false):
  if art.is_queued_for_deletion() or not art.has_meta("fleet_key"):continue
  var k=art.get_meta("fleet_key")
  if previous.get(k)==saved.get(k) or (active and art==viewer.model):continue
  var n=copies.get(k,0)
  Enamel.apply(art,k,scheme(k,saved.get(k,{}),n))
  copies[k]=n+1

func snapshot():
 return saved.duplicate(true)

static func _valid_hex(t):
 return t is String and t.length()==6 and t.is_valid_hex_number(false) and t.substr(0,1) not in ["-","+"]

func restore(data):
 var valid={}
 if data is Dictionary:
  for k in PAIR:
   var entry=data.get(k)
   if not entry is Dictionary:continue
   var seed_value=entry.get("seed")
   if (seed_value is int or seed_value is float) and is_finite(seed_value):
    valid[k]={"seed":clampi(int(seed_value),0,2147483647)}
    continue
   var clean={}
   for ch in Enamel.channels(k):
    if _valid_hex(entry.get(ch)):clean[ch]=entry[ch].to_lower()
   var amount=entry.get("wear")
   if (amount is float or amount is int) and is_finite(amount):
    clean.wear=clampf(amount,0.,1.)
   if not clean.is_empty():valid[k]=clean
 _world(valid)

func open(stage):
 if active or stage.list_open:return
 viewer=stage
 active=true
 panel.visible=true
 undo_stack=[]
 draft=snapshot()
 moving=false
 hover=""
 viewer.cabin=false
 viewer.zoom=1.
 viewer.height=0.
 _select(0)

func _select(step):
 buttons.clear()
 hover=""
 if step!=0:viewer.display(viewer.index+step)
 key=viewer.item[0]
 channels=Enamel.channels(key)
 defaults=Enamel.defaults(key)
 selected=0
 _preview()
 viewer.adjust()
 frame(viewer)

func _preview():
 paste_hex=false
 preview=scheme(key,draft.get(key,{}))
 Enamel.apply(viewer.model,key,preview)
 panel.queue_redraw()

func _close(commit):
 if commit:
  _world(draft)
  g.save_game()
 else:
  Enamel.apply(viewer.model,key,scheme(key,saved.get(key,{})))
 viewer.cam.h_offset=0.
 viewer.cam.v_offset=0.
 viewer.adjust()
 panel.visible=false
 active=false
 viewer=null
 buttons.clear()
 undo_stack.clear()
 draft.clear()

func _remember():
 undo_stack.append([viewer.index,draft.duplicate(true),selected])
 if undo_stack.size()>64:undo_stack.pop_front()

func _undo():
 if undo_stack.is_empty():return
 var u=undo_stack.pop_back()
 draft=u[1]
 _select(u[0]-viewer.index)
 selected=u[2]

func _custom():
 var copy={"wear":preview.get("wear",0.)}
 for ch in channels:
  if preview.has(ch):copy[ch]=preview[ch].to_html(false)
 return copy

func _variant(k):
 var before=scheme(k,draft.get(k,{})).get("body")
 var roll
 for attempt in 12:
  roll={"seed":dice.randi_range(1,2147483646)}
  if scheme(k,roll).get("body")!=before:break
 return roll

func _mode():
 if not draft.has(key):return "auth"
 return "random" if draft[key].has("seed") else "custom"

func _action(op):
 if op=="save" or op=="cancel":
  _close(op=="save")
  return
 if op=="next" or op=="prev":
  _select(1 if op=="next" else -1)
  return
 if op=="undo":
  _undo()
  return
 if op.begins_with("part"):
  selected=clampi(int(op.substr(4)),0,channels.size()-1)
  return
 if op=="hex":
  paste_hex=true
  typed=""
  return
 if op=="factory" or op=="shuffle":
  _remember()
  if op=="factory":draft.clear()
  else:
   for k in PAIR:draft[k]=_variant(k)
 elif op=="auth":
  if _mode()=="auth":return
  _remember()
  draft.erase(key)
 elif op=="random":
  _remember()
  draft[key]=_variant(key)
 elif op=="custom":
  if _mode()=="custom":return
  _remember()
  draft[key]=_custom()
 elif op.begins_with("wear"):
  _remember()
  draft[key]=_custom()
  draft[key].wear=WEAR[int(op.substr(4))]
 elif op.begins_with("swatch"):
  _remember()
  draft[key]=_custom()
  var s=op.substr(6)
  if s=="stock":draft[key].erase(channels[selected])
  elif _valid_hex(s):draft[key][channels[selected]]=s
 else:return
 _preview()

# This runs after the viewer has positioned its camera. Reserve the drawer
# without changing orbit angles, the model, the stage, or the user's zoom.
func frame(v):
 if not active:return
 var size=v.get_viewport().get_visible_rect().size
 if size!=screen:
  screen=size
  zoom=minf(1.,minf(screen.y/900.,screen.x/1440.))
  origin=Vector2(screen.x-(WIDTH+32)*zoom,(screen.y-HEIGHT*zoom)*.5)
  panel.queue_redraw()
 var camera=v.cam
 var room=origin.x-12.*zoom
 var scale_by=screen.x/room
 var vertical
 if camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
  camera.size*=scale_by
  vertical=camera.size
 else:
  var target=Vector3(0.,v.item[4]+v.height,.31 if v.index in [3,11,13] else (-.815 if v.index in [4,14] else 0.))
  var radius=camera.position.distance_to(target)
  camera.position+=camera.basis.z*radius*(scale_by-1.)
  vertical=2.*radius*scale_by*tan(deg_to_rad(camera.fov)*.5)
 camera.h_offset=vertical*.5*(screen.x-room)/screen.y

func _swatch_step(step):
 var list=COLOURS.values()
 var current=preview.get(channels[selected],defaults[channels[selected]]).to_html(false)
 var at=list.find(current)
 if at<0 and step<0:at=0
 _action("swatch"+list[posmod(at+step,list.size())])

func _key(e):
 if paste_hex:
  if e.keycode in [KEY_ESCAPE,KEY_TAB]:
   paste_hex=false
  elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]:
   if _valid_hex(typed):_action("swatch"+typed)
  elif e.keycode==KEY_BACKSPACE:
   typed=typed.left(maxi(0,typed.length()-1))
  elif e.unicode>0 and typed.length()<6:
   var c=String.chr(e.unicode).to_lower()
   if c in "abcdef0123456789":typed+=c
  return
 match e.keycode:
  KEY_ESCAPE,KEY_P:_action("cancel")
  KEY_ENTER,KEY_KP_ENTER:_action("save")
  KEY_BRACKETLEFT,KEY_PAGEUP:_action("prev")
  KEY_BRACKETRIGHT,KEY_PAGEDOWN:_action("next")
  KEY_Z:_action("undo")
  KEY_H:_action("hex")
  KEY_A:_action("factory" if e.shift_pressed else "auth")
  KEY_R:_action("random")
  KEY_F:_action("shuffle")
  KEY_W:_action("wear%d"%posmod(_wear_index()+1,3))
  KEY_DELETE,KEY_BACKSPACE:_action("swatchstock")
  KEY_UP:selected=posmod(selected-1,channels.size())
  KEY_DOWN,KEY_TAB:selected=posmod(selected+1,channels.size())
  KEY_LEFT:_swatch_step(-1)
  KEY_RIGHT:_swatch_step(1)
  KEY_C,KEY_EQUAL,KEY_MINUS,KEY_KP_ADD,KEY_KP_SUBTRACT,KEY_X:
   viewer.control(e)
   frame(viewer)

func handle(e):
 if not active:return
 if e is InputEventKey and e.pressed and not e.echo:
  _key(e)
  panel.queue_redraw()
  return
 if not(e is InputEventMouseMotion or e is InputEventMouseButton):return
 var cursor=(e.position-origin)/zoom
 var hit=""
 for op in buttons:
  if buttons[op].has_point(cursor):
   hit=op
   break
 if hover!=hit:
  hover=hit
  panel.queue_redraw()
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  moving=false
  if not e.pressed:return
  if paste_hex and hit!="hex":
   if _valid_hex(typed):_action("swatch"+typed)
   paste_hex=false
   panel.queue_redraw()
  if hit!="":
   _action(hit)
   panel.queue_redraw()
   return
  moving=cursor.x<0
 if cursor.x>=0 or (e is InputEventMouseMotion and not moving):return
 if e is InputEventMouseButton and e.button_index not in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:return
 viewer.control(e)
 frame(viewer)

func _wear_index():
 var amount=preview.get("wear",0.)
 return 0 if amount<.2 else (1 if amount<.6 else 2)

func _box(rect,color,r=10):
 var tag=str(color)+str(r)
 if not styles.has(tag):
  var bg=StyleBoxFlat.new()
  bg.bg_color=color
  bg.set_corner_radius_all(r)
  styles[tag]=bg
 panel.draw_style_box(styles[tag],rect)

func _text(x,y,text,sz=17,colour=IVORY,center=false,serif=false,limit=0.):
 var font=g.hud.title if serif else g.hud.body
 var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 if limit>0. and width>limit:
  sz=floori(sz*limit/width)
  width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 panel.draw_string(font,Vector2(roundf(x-width*.5) if center else roundf(x),roundf(y)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,colour)

func _button(op,label,x,y,w,h,on=false,sz=17,enabled=true):
 var rect=Rect2(x,y,w,h)
 if enabled:buttons[op]=rect
 var selected_fill=Color("ffde9c") if hover==op else AMBER
 var fill=selected_fill if on else (HOVER if hover==op and enabled else TILE)
 _box(rect,fill if enabled else SUB,9)
 _text(rect.get_center().x,rect.get_center().y+sz*.34,label,sz,INK if on else (IVORY if enabled else Color("809288")),true,false,w-12)

func _circle(x,y,c,r,marked):
 var pos=Vector2(x,y)
 panel.draw_circle(pos,r+1.5,Color("abc1b69c"),true,-1,true)
 panel.draw_circle(pos,r,c,true,-1,true)
 if marked:
  panel.draw_arc(pos,r+5,0.,TAU,48,AMBER,2.8,true)
  panel.draw_circle(pos,4.,INK if c.get_luminance()>.42 else IVORY,true,-1,true)

func _paint():
 if not active or channels.is_empty():return
 panel.draw_set_transform(origin,0.,Vector2.ONE*zoom)
 buttons.clear()
 var left=-origin.x/zoom+32.
 var top=-origin.y/zoom+32.
 var bottom=(screen.y-origin.y)/zoom-32.
 var col=channels[selected]
 var hex=preview.get(col,defaults[col]).to_html(false)
 var mode=_mode()
 # A clear stage on the left with a two-button pager.
 var header=minf(520.,-left-25.)
 _box(Rect2(left,top,header,102.),INK,16)
 _text(left+23,top+33,"KADAVU    /    COACHWORKS           %02d   OF   15"%(viewer.index+1),14,AMBER)
 _text(left+22,top+75,viewer.item[1],29,IVORY,false,true,header-141)
 _button("prev","‹",left+header-108,top+36,41,47,false,29)
 _button("next","›",left+header-58,top+36,41,47,false,29)
 var centre=left*.5
 _box(Rect2(centre-337.,bottom-65.,674.,65.),INK,14)
 _text(centre,bottom-38,"Drag to orbit     ·     Scroll to zoom     ·     C   View     ·     [   ]   Vehicle",17,IVORY,true)
 _text(centre,bottom-15,"↑ ↓   Part         ← →   Colour         W   Wear         H   Hex         Z   Undo",15,AMBER,true)
 _box(Rect2(1,5,WIDTH,HEIGHT),Color("18312626"),22)
 _box(Rect2(0,0,WIDTH,HEIGHT),INK,20)
 _text(26,37,"PAINT SHOP     /     1984",14,AMBER)
 _text(25,81,"Paint & trim",34,IVORY,false,true)
 _button("undo","Undo",358,37,82,41,false,16,not undo_stack.is_empty())
 for i in 3:
  var op=["auth","random","custom"][i]
  _button(op,["Authentic","Randomised","Custom"][i],26+140*i,108,134,47,mode==op)
 var hint="A   Factory colours      R   Shuffle this vehicle"
 if mode=="random":hint="R   Shuffle again     ·     Part edits switch to Custom"
 if mode=="custom":hint="Pick a part, then a colour or a six-digit hex code."
 _text(26,184,hint,16,MINT,false,false,413.)
 panel.draw_line(Vector2(26,208),Vector2(440,208),HOVER)
 _text(26,242,"PART",14,AMBER)
 _button("swatchstock","Reset part",327,219,113,32,false,15)
 var pitch=420./float(channels.size())
 for i in channels.size():
  var id=channels[i]
  var label=LABEL[id]
  if key=="canoe":label={"body":"Hull","seat":"Boards","trim":"Rails"}.get(id,label)
  if key=="bike" and id=="body":label="Frame"
  if key=="bullet" and id=="body":label="Tank"
  if key in ["auto","pinkauto","jeep"] and id=="roof":label="Canvas"
  if key in ["bike","bullet"] and id=="trim":label="Stripes"
  if key in ["taxi","saloon"] and id=="trim":label="Metal"
  if key in ["bike","scooter","bullet"] and id=="seat":label="Saddle"
  var region=Rect2(26+i*pitch,263,pitch-6,83)
  var op="part%d"%i
  buttons[op]=region
  var x=region.get_center().x
  _box(region,HOVER if selected==i or hover==op else TILE)
  _circle(x,291,preview.get(id,defaults[id]),13,selected==i)
  _text(x,332,label,16,AMBER if selected==i else IVORY,true,false,pitch-12)
 var name="Original finish" if not preview.has(col) else "Custom colour"
 for n in COLOURS:
  if hex==COLOURS[n]:name=n
 if hover.begins_with("swatch") and hover!="swatchstock":name=COLOURS.find_key(hover.substr(6))
 _text(27,388,name if not paste_hex else "Type hex and press Enter",20,IVORY,false,true,256.)
 _button("hex","#"+((typed+"______".substr(typed.length())).to_upper() if paste_hex else hex.to_upper()),304,360,136,39,paste_hex,17)
 for i in COLOURS.size():
  var s=COLOURS.values()[i]
  var pos=Vector2(49+i%8*52.5,434+floori(i/8.)*52)
  var op="swatch"+s
  buttons[op]=Rect2(pos-Vector2(25,25),Vector2(50,50))
  _circle(pos.x,pos.y,Color(s),20. if hover==op else 17.5,s==hex)
 _text(26,545,"WEAR",14,AMBER)
 for i in 3:
  _button("wear%d"%i,["Original","Sun-faded","Road-worn"][i],26+140*i,560,134,40,i==_wear_index(),16)
 panel.draw_line(Vector2(26,621),Vector2(440,621),HOVER)
 _text(26,649,"WHOLE FLEET",14,AMBER)
 _button("shuffle","F   Shuffle all 15",26,663,203,41,false,16)
 _button("factory","Restore all 15",237,663,203,41,false,16)
 var changes=0
 for k in PAIR:
  if draft.get(k)!=saved.get(k):changes+=1
 var status="Preview only until you save"
 if changes>0:status="%d pending change%s"%[changes,"" if changes==1 else "s"]
 _text(26,738,status,16,MINT)
 _button("cancel","Esc   Cancel",26,752,155,49)
 _button("save","Enter   Save colours",190,752,250,49,true,18)
 panel.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
