extends "res://item_inspection.gd"

# The counter borrows the bag viewer's isolated world. Merchandise here
# exists only in that world until the guarded trade is committed.
var handover=preload("res://shop_handover.gd").new()
var shop=""
var selected=0
var elapsed=-1.
var note=""
var paid=0
var after=0.
var rest=Vector2.ZERO
const SHOW=2.8
const FIELD=Color("112c28")
const PALE=Color("e9dfc6")
const CREAM=Color("fff8e8")
const GOLD=Color("ffcc79")
const DIM=Color("afd0bf")
const ETCH=Color("38594c")
const FINISHES={
 "watch":"Ivory dial  ·  Brass case  ·  Brown leather",
 "watch_navy":"Blue dial  ·  Silver case  ·  Navy leather",
 "watch_rose":"Cream dial  ·  Rose gold  ·  Tan leather",
 "band":"Hand-tied cotton  ·  Red and gold",
 "bracelet":"Polished bangles  ·  Gold finish",
 "crop":"Short at the sides and crown",
 "part":"A neat side part with a swept fringe",
 "shave":"Keep your hair, lose the beard",
 "rod":"Cane rod with a ready-tied line",
 "lungi":"Indigo checks with a pale border",
 "sari":"Gold border with a dark red blouse",
 "kurta":"Rust cotton with cream trousers"
}

func browse(g,id):
 if shop!="" or id not in g.stalls.PAGES:return
 if active:close(g)
 shop=id
 choices=g.stalls.PAGES[id].duplicate()
 _create(g)
 # A small dedicated target keeps WebGL memory down on the phone.
 port.msaa_3d=Viewport.MSAA_DISABLED
 _select(g,0)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _model(g,k):
 if k in ["crop","part","shave"]:
  # The seated customer's own profile, confined to a separate world.
  # Building a portrait directly avoids registering a village NPC.
  var p=g.hero.profile.duplicate(true)
  p.merge(g.stalls.STYLES[k],true)
  var model=Node3D.new()
  model.rotation.y=PI
  var m={"head":model}
  var builder={"b":preload("res://craft.gd").new()}
  preload("res://portrait.gd").build(builder,m,p)
  preload("res://hair14.gd").build(builder,m,p)
  var b=builder.b
  b.rod(Vector3.DOWN*.09,Vector3.UP*.066,.064,p.skin,.049,28)
  b.egg(Vector3.DOWN*.134,Vector3(.225,.09,.126),Color("345c53"),36,16)
  b.rod(Vector3.DOWN*.086,Vector3.DOWN*.041,.103,Color("f0e3cb"),.073,36)
  b.flush(model)
  return model
 if shop!="" and k=="rod":return Food.new().build(k,g.mins)
 return super._model(g,k)

func close(g):
 handover.stop(g)
 shop=""
 selected=0
 elapsed=-1.
 after=0.
 note=""
 super.close(g)

func leave(g):
 close(g)
 g.dialogue=""
 g.actions=[]
 g.update_goal()
 g.update_prompt()

func _select(g,i):
 var next=posmod(i,choices.size())
 var item=choices[next].trim_prefix("-")
 if not _display(g,item):
  # Return to the ordinary merchant if an asset could not be built.
  close(g)
  return
 selected=next
 note=""
 rest=angle
 g.hud.queue_redraw()

func _cycle(g,dir):
 if shop=="":super._cycle(g,dir)
 else:_select(g,selected+dir)

func _buy(g):
 if elapsed>=0. or after>0. or shop=="":return
 # Lock out held keys, repeated clicks and callbacks before charging.
 elapsed=0.
 var previous=g.hero
 var result=g.stalls.trade(g,shop,choices[selected],0,true)
 if result.has("error"):
  elapsed=-1.
  note=result.error
  g.hud.queue_redraw()
  return
 paid=result.price
 note=result.result
 handover.start(g,shop,key,paid,previous)
 reset(g.hud.size)
 rest=angle
 tick(g,0.)
 g.update_goal()
 g.update_prompt()

func service(g,amount,id="repair",product="repair"):
 if active:return
 shop=id
 _create(g)
 key=product
 paid=amount
 elapsed=0.
 handover.start(g,shop,key,paid,g.hero)
 tick(g,0.)

func _finish(g):
 handover.stop(g)
 if shop in ["repair","meena"]:
  leave(g)
  return
 elapsed=-1.
 after=.32
 reset(g.hud.size)
 g.hud.queue_redraw()

func tick(g,dt):
 after=maxf(0.,after-dt)
 if elapsed<0.:return
 elapsed+=dt
 var t=elapsed-handover.duration()
 if t<0.:
  handover.pose(g,elapsed,dt)
  return
 handover.stop(g)
 if shop in ["repair","meena"] or t>=SHOW:
  _finish(g)
  return
 # Product reveal, short push towards the detail, then the receipt.
 var opening=smoothstep(0.,1.42,t)
 var settle=smoothstep(1.13,2.28,t)
 angle=rest+Vector2(.10*(1.-opening),lerpf(-1.23,.19,opening)-.21*settle)
 zoom=.72+.40*opening-.16*settle
 refresh(g.hud.size)

func layout(size):
 if shop=="":return super.layout(size)
 var scale0=minf(size.x/966.,size.y/578.)
 scale0=maxf(scale0,.1)
 var w=size.x/scale0
 var h=size.y/scale0
 var x=(w-936.)*.5
 var y=(h-546.)*.5
 var origin=Vector2(x,y)
 return {"scale":scale0,"w":w,"h":h,"o":origin,
  "photo":Rect2(x+18,y+92,452,374),
  "back":Rect2(x+807,y+20,109,44),
  "minus":Rect2(x+25,y+479,61,48),
  "reset":Rect2(x+93,y+479,89,48),
  "plus":Rect2(x+189,y+479,61,48),
  "buy":Rect2(x+494,y+474,418,53),
  "prev":Rect2(x+316,y+479,70,48),"next":Rect2(x+394,y+479,70,48)}

func row(l,i):
 return Rect2(l.o+Vector2(494,95+i*47),Vector2(418,43))

func handle(g,e):
 if shop=="":super.handle(g,e);return
 if e is InputEventKey and e.pressed and e.echo and e.keycode not in [KEY_LEFT,KEY_RIGHT]:return
 var pressed=e is InputEventKey and e.pressed
 var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
 if elapsed>=0.:
  if (pressed and e.keycode in [KEY_E,KEY_ENTER,KEY_ESCAPE,KEY_SPACE,KEY_KP_ENTER]) or (click and elapsed>.18):_finish(g)
  return
 if pressed:
  var k=e.keycode
  if k in [KEY_ESCAPE,KEY_BACKSPACE,KEY_I]:leave(g);return
  if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_buy(g);return
  if k>=KEY_1 and k<KEY_1+choices.size():_select(g,k-KEY_1);return
  if k in [KEY_UP,KEY_DOWN]:_cycle(g,1 if k==KEY_DOWN else -1);return
 if click:
  var l=layout(g.hud.size)
  var p=g.hud.get_local_mouse_position()/l.scale
  if l.back.has_point(p):leave(g);return
  if l.buy.has_point(p):
   if not e.double_click:_buy(g)
   return
  for i in choices.size():
   if row(l,i).has_point(p):_select(g,i);return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
  if not layout(g.hud.size).photo.has_point(g.hud.get_local_mouse_position()/layout(g.hud.size).scale):return
 super.handle(g,e)

func _button(h,rect,label,over):
 h.box(rect,ETCH.lightened(.12) if over else ETCH,9)
 h.line_text(rect.get_center().x,rect.get_center().y+6,label,18,CREAM,h.body,true)

func _receipt(h,l):
 var time=elapsed-handover.duration()
 var t=smoothstep(.95,1.67,time)
 var mid=Vector2(l.w,l.h)*.5
 var g=h.g
 h.draw_rect(Rect2(0,0,l.w,l.h),Color("0a1f1cf4"))
 var paper=Rect2(mid+Vector2(38.,-133.+42.*(1.-t)),Vector2(382.,266.))
 var target=Rect2(mid+Vector2(-226.-206.*t,-187.),l.photo.size)
 h.box(target.grow(6),GOLD,15)
 h.box(target,PALE,11)
 h.draw_texture_rect(port.get_texture(),target,false)
 if t>0.:
  h.box(paper,Color("f9f0db"),5)
  var x=paper.position.x+24.
  var y=paper.position.y
  h.line_text(x,y+38,"WEST BAZAAR     /     "+g.bazaar.title(shop).to_upper(),14,ETCH,h.body)
  h.line_text(x,y+85,g.stalls.GOODS[key][0],24,FIELD,h.title)
  h.draw_dashed_line(Vector2(x,y+112),Vector2(x+333,y+112),ETCH,1.5,6.)
  h.line_text(x,y+149,"Received" if paid<0 else ("Paid" if paid else "Already owned"),18,FIELD)
  h.line_text(x+280,y+149,"₹%d"%absi(paid),21,FIELD,h.title)
  h.line_text(x,y+185,"Balance",18,FIELD)
  h.line_text(x+280,y+185,"₹%d"%g.cash,21,FIELD,h.title)
  var tag="Sold" if paid<0 else ("All done" if shop=="barber" else ("Now wearing" if key in g.stalls.STYLES else "Added to bag"))
  h.box(Rect2(x,y+205,334,43),Color("226854"),6)
  h.line_text(x+167,y+233,tag,19,CREAM,h.title,true)
 h.line_text(mid.x,mid.y+245,"Tap or press Esc to skip",17,DIM,h.body,true)
 h.draw_rect(Rect2(mid+Vector2(-150.,262.),Vector2(300.*time/SHOW,3.)),GOLD)

func draw(h):
 if shop=="":super.draw(h);return
 var g=h.g
 var l=layout(h.size)
 var o=l.o
 var x=o.x
 var y=o.y
 var at=h.get_local_mouse_position()/l.scale
 var photo=l.photo
 h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*l.scale)
 if elapsed>=0.:
  if handover.active:
   h.draw_rect(Rect2(0,l.h-43,l.w,43),Color("091e1aef"))
   h.line_text(24,l.h-15,"MEENA’S STORE" if shop=="meena" else g.bazaar.title(shop).to_upper(),15,GOLD,h.title)
   h.line_text(l.w*.5,l.h-15,handover.caption(g,elapsed),18,CREAM,h.body,true)
   h.line_text(l.w-88,l.h-15,"Tap to skip" if h.get("touch") else "Esc   ·   Skip",15,DIM,h.body,true)
  else:_receipt(h,l)
  h.draw_set_transform(Vector2.ZERO)
  return
 h.draw_rect(Rect2(0,0,l.w,l.h),Color("091e1acf"))
 h.box(Rect2(o,Vector2(936,546)),FIELD,17)
 h.line_text(x+24,y+27,"WEST BAZAAR    /    "+g.bazaar.hours(shop),14,DIM)
 h.line_text(x+24,y+63,g.bazaar.title(shop),29,CREAM,h.title)
 h.line_text(x+508,y+50,"In pocket   ₹%d"%g.cash,21,GOLD,h.title)
 _button(h,l.back,"Close",l.back.has_point(at))
 h.draw_line(o+Vector2(20,78),o+Vector2(915,78),ETCH,2.)
 h.box(photo,PALE,12)
 h.draw_texture_rect(port.get_texture(),photo,false)
 h.line_text(photo.position.x+14,photo.position.y+27,"%d%%"%roundi(zoom*100),15,FIELD)
 h.line_text(photo.position.x+13,photo.end.y-13,"Drag to turn",15,FIELD)
 for id in ["minus","reset","plus","prev","next"]:
  _button(h,l[id],{"minus":"−","reset":"Reset","plus":"+","prev":"‹","next":"›"}[id],l[id].has_point(at))
 var menu=g.stalls
 for i in choices.size():
  var offer=choices[i]
  var k=offer.trim_prefix("-")
  var r=row(l,i)
  var selected0=i==selected
  var owned=k in menu.STYLES and shop!="barber" and menu.qty(g,k)>0
  var label=menu.GOODS[k][0]
  var price="Owned" if owned else "₹%d"%menu.GOODS[k][1]
  if k!=offer:
   label="Sell "+label
   price="+₹%d"%menu.SELL[k]
  var color=FIELD if selected0 else CREAM
  h.box(r,GOLD if selected0 else (ETCH if r.has_point(at) else Color("1b3933")),7)
  h.line_text(r.position.x+18,r.position.y+28,str(i+1),16,FIELD if selected0 else DIM)
  h.line_text(r.position.x+48,r.position.y+28,label,18,color)
  h.line_text(r.end.x-51,r.position.y+28,price,17,color,h.title,true)
 var counter_x=x+495
 var for_sale=choices[selected].begins_with("-")
 var owned=key in menu.STYLES and shop!="barber" and menu.qty(g,key)>0
 var detail=FINISHES.get(key,"%d in your bag"%menu.qty(g,key))
 var prompt="Choose a style" if shop=="barber" else "Choose an item"
 if shop=="market":detail="%d fish    ·    %d chicken in your bag"%[g.fish,menu.qty(g,"chicken")]
 if key in Gear.WATCHES:prompt="Try the dial   ·   "+g.msg_time()
 h.line_text(counter_x,y+403,prompt,19,GOLD,h.title)
 h.line_text(counter_x,y+431,detail,16,CREAM)
 var hint="Q / E to browse     ·     Enter to choose" if not h.get("touch") else "Tap an item to preview it"
 if key in Gear.WATCHES and owned:hint="Press 7 on foot to check your watch"
 if note!="":hint=note
 h.line_text(counter_x,y+457,hint,15,DIM)
 var action="Buy and wear" if key in menu.STYLES else "Buy one"
 if owned:action="Wear again"
 if shop=="barber":action="Choose this style"
 if for_sale:action="Sell one"
 var price="Free" if owned else "₹%d"%menu.GOODS[key][1]
 if for_sale:price="+₹%d"%menu.SELL[key]
 h.box(l.buy,GOLD.lightened(.12) if l.buy.has_point(at) else GOLD,10)
 h.line_text(l.buy.get_center().x,l.buy.get_center().y+7,action+"    ·    "+price,21,FIELD,h.title,true)
 h.draw_set_transform(Vector2.ZERO)
