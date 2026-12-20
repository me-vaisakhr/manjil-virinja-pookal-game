extends RefCounted

# The slate belongs to the tea shop. All prices, inventory and opening
# hours come from the current order, including Rajan's complimentary tea.
const WIDTH=508.
const TOP=145.
const ROW=62.
const FOOT=74.
const BOARD=Color("163933")
const CHALK=Color("fff6db")
const HONEY=Color("ffcd71")
const CELADON=Color("b9d5c6")
const WOOD=Color("75442d")
const DIM=Color("9bad9e")
const PENCIL=Color("15342e")
var active=false
var rows=[]
var title=""
var subtitle=""
var selected=-1
var _choice=Callable()
var _pointer=Input.MOUSE_MODE_VISIBLE
var _lettering:Font
var _malayalam:Font
var _grain:Texture2D
var _reason=""

func open(g,items:Array,heading:String,note:String,callback:Callable):
 if not active:_pointer=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 active=true
 rows=items
 title=heading
 subtitle=note
 _choice=callback
 _reason=""
 selected=-1
 _move(1)
 g.hud.queue_redraw()

func close(id=""):
 if not active:return
 active=false
 var cb=_choice
 _choice=Callable()
 rows=[]
 selected=-1
 Input.mouse_mode=_pointer
 if cb.is_valid():cb.call(id)

func _move(step:int):
 _reason=""
 for _i in rows.size():
  selected=posmod(selected+step,rows.size())
  if rows[selected].enabled:return
 selected=-1

func _pick(g,i:int):
 if i<0 or i>=rows.size():return
 var r=rows[i]
 if not r.enabled:
  if r.get("stock",1)<=0:
   _reason="Sold out today"
  elif r.price>g.cash:
   _reason="You need ₹%d more for %s"%[r.price-g.cash,r.label]
  else:
   _reason=r.detail if r.detail!="" else "Unavailable at this hour"
  return
 close(r.id)

func _area(size:Vector2)->Rect2:
 var height=TOP+ROW*rows.size()+FOOT
 var scale=minf(1.,minf((size.y-44.)/height,(size.x-44.)/WIDTH))
 var extent=Vector2(WIDTH,height)*scale
 return Rect2(Vector2(size.x-extent.x-34.*scale,(size.y-extent.y)*.5).round(),extent)

func _row_at(p:Vector2)->int:
 if p.x<20. or p.x>WIDTH-20.:return -1
 var index=floori((p.y-TOP)/ROW)
 return index if index>=0 and index<rows.size() else -1

func handle(g,e)->bool:
 if not active:return false
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE:close()
   KEY_UP,KEY_W:_move(-1)
   KEY_DOWN,KEY_S:_move(1)
   KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_pick(g,selected)
   KEY_0,KEY_KP_0:_pick(g,9)
   KEY_A:_pick(g,10)
   KEY_B:_pick(g,11)
   _:
    if e.keycode>=KEY_1 and e.keycode<=KEY_9:_pick(g,e.keycode-KEY_1)
    elif e.keycode>=KEY_KP_1 and e.keycode<=KEY_KP_9:_pick(g,e.keycode-KEY_KP_1)
 elif e is InputEventMouseMotion or e is InputEventMouseButton:
  var area=_area(g.hud.size)
  var at=(e.position-area.position)*(WIDTH/area.size.x)
  var over=_row_at(at)
  if e is InputEventMouseMotion:
   if over>=0 and rows[over].enabled and selected!=over:
    selected=over
    _reason=""
  elif e.pressed:
   match e.button_index:
    MOUSE_BUTTON_WHEEL_UP:_move(-1)
    MOUSE_BUTTON_WHEEL_DOWN:_move(1)
    MOUSE_BUTTON_RIGHT:close()
    MOUSE_BUTTON_LEFT:
     if Rect2(WIDTH-64,17,45,47).has_point(at):close()
     else:_pick(g,over)
 g.hud.queue_redraw()
 return true

func _init_art():
 if _lettering:return
 _lettering=SystemFont.new()
 _lettering.font_names=PackedStringArray(["Chalkboard SE","Chalkboard","Georgia","Noto Serif"])
 _lettering.font_weight=700
 _malayalam=preload("res://fonts/board.tres")
 # One seamless, low-contrast layer of slate dust. Nothing changes between draws.
 var rng=RandomNumberGenerator.new()
 rng.seed=1984
 var texture=Image.create(128,128,false,Image.FORMAT_RGBA8)
 for y in 128:
  for x in 128:
   texture.set_pixel(x,y,Color(1.,.97,.88,rng.randf_range(0.,.052)))
 _grain=ImageTexture.create_from_image(texture)

func _fit(h,font:Font,x,y,width,s,pt,col,align=HORIZONTAL_ALIGNMENT_LEFT):
 s=str(s)
 while pt>13 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width:pt-=1
 if font!=_malayalam and h.get("sharp"):
  var area=_area(h.size) if active else Rect2(0.,0.,WIDTH,h.size.y)
  var scale0=area.size.x/WIDTH
  if align==HORIZONTAL_ALIGNMENT_CENTER:x+=width*.5
  elif align==HORIZONTAL_ALIGNMENT_RIGHT:x+=width
  var at=area.position+Vector2(x,y)*scale0
  h.desktop_label(at.x,at.y,s,pt*scale0,col,["start","middle","end"][align])
  return
 h.draw_string(font,Vector2(x,y),s,align,width,pt,col)

func _frame(h,height):
 var slab=Rect2(0,0,WIDTH,height)
 h.box(slab.grow(6),Color("100c0844"),9)
 h.box(slab.grow(2),Color("100c0877"),6)
 h.box(slab,Color("4e2c1c"),4)
 h.box(slab.grow(-2),Color("b87644"),3)
 h.box(slab.grow(-4),WOOD,2)
 h.draw_rect(slab.grow(-10),Color("38231b"))
 h.draw_rect(slab.grow(-13),BOARD)
 h.draw_texture_rect(_grain,slab.grow(-13),true)
 for i in [7.,WIDTH-7.]:
  for j in [7.,height-7.]:
   h.draw_circle(Vector2(i,j),2.8,Color("452a1d"),true,-1.,true)
   h.draw_circle(Vector2(i,j-.5),1.9,Color("daa458"),true,-1.,true)
 h.draw_line(Vector2(14,15),Vector2(WIDTH-14,15),Color("051f1a80"),3.)
 h.draw_line(Vector2(16,height-14),Vector2(WIDTH-16,height-14),Color("ffdea547"),1.)

func _glass(h):
 # A fluted tea glass, foam line, steam and saucer, in two chalk colours.
 var bowl=PackedVector2Array([Vector2(44,60),Vector2(79,60),Vector2(74,97),Vector2(49,97)])
 h.draw_colored_polygon(bowl,Color("ce8041"))
 h.draw_polyline(PackedVector2Array([Vector2(42,54),Vector2(49,98),Vector2(74,98),Vector2(81,54),Vector2(42,54)]),CHALK,2.1,true)
 h.draw_line(Vector2(44,60),Vector2(79,60),CHALK,3.3,true)
 for i in range(-1,2):
  h.draw_line(Vector2(61+i*9,71),Vector2(61+i*7,91),Color("ffdda4"),1.8,true)
 for i in 2:
  var steam=PackedVector2Array()
  for j in 18:
   var t=j/17.
   steam.append(Vector2(54+i*13+2.2*sin(5.8*t),49-(19.+i*6.)*t))
  h.draw_polyline(steam,CHALK,1.9,true)
 h.draw_polyline(PackedVector2Array([Vector2(32,99),Vector2(48,104),Vector2(75,104),Vector2(90,99),Vector2(32,99)]),HONEY,1.8,true)

func _item(h,r,i):
 var y=TOP+i*ROW
 var focus=selected==i and r.enabled
 var ink=PENCIL if focus else CHALK if r.enabled else DIM
 var secondary=Color("365242") if focus else CELADON if r.enabled else DIM
 var price_ink=ink if focus or not r.enabled else HONEY
 var n=str((i+1)%10) if i<10 else ("A" if i==10 else "B")
 if focus:
  h.box(Rect2(23,y+1,WIDTH-46,ROW-2),HONEY,5)
 elif i>0 and selected!=i-1:
  h.draw_dashed_line(Vector2(34,y),Vector2(WIDTH-34,y),Color("e7f1d332"),1.,4.)
 _fit(h,h.body,32,y+36,24,n,15,price_ink,HORIZONTAL_ALIGNMENT_CENTER)
 var label_y=y+26 if r.detail!="" else y+38
 _fit(h,h.title,68,label_y,288,r.label,20,ink)
 _fit(h,h.body,68,y+48,328,r.detail,15,secondary)
 var amount="₹%d"%r.price if r.price>0 else r.get("free_label","Free") if r.price==0 else "→"
 var small=""
 if r.get("stock",-1)>=0:
  small="%d left"%r.stock if r.stock>0 else "Sold out"
 elif not r.enabled and r.price>h.g.cash:small="Short ₹%d"%(r.price-h.g.cash)
 _fit(h,h.body,363,y+(26 if small!="" else 37),104,amount,20,price_ink,HORIZONTAL_ALIGNMENT_RIGHT)
 if small!="":_fit(h,h.body,395,y+47,72,small,14,secondary,HORIZONTAL_ALIGNMENT_RIGHT)

func draw(h):
 _init_art()
 var area=_area(h.size)
 var height=TOP+ROW*rows.size()+FOOT
 h.draw_set_transform(area.position,0,Vector2.ONE*(area.size.x/WIDTH))
 _frame(h,height)
 _glass(h)
 if _malayalam:
  _fit(h,_malayalam,108,47,168,"ചായക്കട",18,HONEY)
 else:
  _fit(h,h.body,108,47,168,"KADAVU",15,HONEY)
 _fit(h,h.body,290,47,148,h.g.msg_time(),16,CELADON,HORIZONTAL_ALIGNMENT_RIGHT)
 h.draw_line(Vector2(WIDTH-49,32),Vector2(WIDTH-34,47),CHALK,2.,true)
 h.draw_line(Vector2(WIDTH-49,47),Vector2(WIDTH-34,32),CHALK,2.,true)
 _fit(h,_lettering,106,83,WIDTH-133,title,30,CHALK)
 _fit(h,h.body,108,112,258,subtitle,16,CELADON)
 _fit(h,h.body,368,112,102,"Purse  ₹%d"%h.g.cash,16,HONEY,HORIZONTAL_ALIGNMENT_RIGHT)
 h.draw_line(Vector2(33,130),Vector2(WIDTH-33,129),Color("f8dfadbd"),1.4,true)
 h.draw_line(Vector2(38,133),Vector2(WIDTH-38,132),Color("f8dfad70"),.9,true)
 for i in rows.size():_item(h,rows[i],i)
 h.draw_line(Vector2(33,height-63),Vector2(WIDTH-33,height-63),Color("f8dfad70"))
 var controls="↑ ↓   Choose       Enter   Select       Esc   Leave"
 var footer=controls if _reason.is_empty() else _reason
 _fit(h,h.body,28,height-32,WIDTH-56,footer,16,CELADON if _reason.is_empty() else HONEY,HORIZONTAL_ALIGNMENT_CENTER)
 h.draw_set_transform(Vector2.ZERO)

func service(h):
 var head=h.g.cafe.headline
 var hint=h.g.cafe.hint
 var y=h.size.y-106.
 var width=clampf(maxf(h.body.get_string_size(head,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x,h.body.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+70.,366.,h.size.x-64.)
 var x=(h.size.x-width)*.5
 h.box(Rect2(x,y,width,78.),h.panel,14)
 _fit(h,h.body,x+18.,y+(34. if hint!="" else 47.),width-36.,head,21,CHALK,HORIZONTAL_ALIGNMENT_CENTER)
 _fit(h,h.body,x+18.,y+60.,width-36.,hint,16,HONEY,HORIZONTAL_ALIGNMENT_CENTER)
