extends RefCounted
# The item sits in an isolated world. Render only when the view changes.
const Gear=preload("res://keepsake.gd")
const Cloth=preload("res://textile_models.gd")
const Food=preload("res://provision_models.gd")
const Footwear=["shoes","sandal","chappal"]
const Wrist=["watch","watch_navy","watch_rose","bracelet","band"]
const Textile=["sari","lungi","kurta"]
const Services=["crop","part","shave","snack"]
var port:SubViewport
var rig:Node3D
var cam:Camera3D
var key=""
var choices=[]
var angle=Vector2.ZERO
var zoom=1.
var offset=Vector2.ZERO
var full_size=1.
var dragging=false
var panning=false
var active:bool:
 get:return is_instance_valid(port) and key!=""

func available(g):
 var list=[]
 for k in g.stalls.GOODS:
  if k not in Services and g.stalls.qty(g,k)>0:list.append(k)
 return list

func _create(g):
 port=SubViewport.new()
 port.own_world_3d=true
 port.transparent_bg=true
 port.msaa_3d=Viewport.MSAA_4X
 port.render_target_update_mode=SubViewport.UPDATE_DISABLED
 port.handle_input_locally=false
 g.add_child(port)
 cam=Camera3D.new()
 port.add_child(cam)
 cam.position.z=6.
 cam.set_orthogonal(4.,.1,15.)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f5f4ee")
 env.ambient_light_energy=.68
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_white=3.3
 var pixels=FileAccess.get_file_as_bytes("res://fleet/lightbox.kv")
 if pixels.size()==512*256*12:
  var sky=PanoramaSkyMaterial.new()
  sky.panorama=ImageTexture.create_from_image(Image.create_from_data(512,256,false,Image.FORMAT_RGBF,pixels))
  env.sky=Sky.new()
  env.sky.sky_material=sky
  env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 cam.environment=env
 for l in [[-38.,-34.,1.42,"fff1da"],[-14.,134.,.83,"d4eeff"],[25.,46.,.27,"edf5ff"]]:
  var sun=DirectionalLight3D.new()
  port.add_child(sun)
  sun.rotation_degrees=Vector3(l[0],l[1],0.)
  sun.light_energy=l[2]
  sun.light_color=Color(l[3])

func _bounds(node,base,boxes):
 if not (node is Node3D and node.visible):return
 var here=base*node.transform
 if node is VisualInstance3D:
  var b=here*node.get_aabb()
  if b.size.length_squared()>.0000000001:boxes.append(b)
 for child in node.get_children():_bounds(child,here,boxes)

func _model(g,k):
 var model
 if k in Footwear or k in Wrist:model=Gear.new().build(k,g.mins)
 elif k in Textile:model=Cloth.new().build(k,g.mins)
 else:model=Food.new().build("branch_rod" if k=="rod" and g.stalls.qty(g,k)==1 else k,g.mins)
 return model

func _display(g,k):
 var model=_model(g,k)
 if model==null:return false
 var boxes=[]
 _bounds(model,Transform3D.IDENTITY,boxes)
 if boxes.is_empty():
  model.free()
  return false
 var bounds=boxes[0]
 for b in boxes:bounds=bounds.merge(b)
 if rig:rig.free()
 rig=Node3D.new()
 port.add_child(rig)
 var centre=Node3D.new()
 rig.add_child(centre)
 centre.add_child(model)
 centre.position=-bounds.get_center()
 rig.scale=Vector3.ONE*(2.8/bounds.size.length())
 key=k
 reset(g.hud.size)
 return true

func open(g,requested=""):
 var items=available(g)
 if items.is_empty() or (requested!="" and requested not in items):return
 choices=items
 if not active:_create(g)
 if not _display(g,requested if requested!="" else choices[0]):
  close(g)
  return
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 g.hud.queue_redraw()

func close(g):
 if is_instance_valid(port):port.queue_free()
 port=null
 rig=null
 cam=null
 key=""
 choices=[]
 dragging=false
 panning=false
 g.hud.queue_redraw()

func reset(size):
 angle=Vector2(.26,-.43)
 if key in Footwear:angle=Vector2(.39,-.61)
 elif key in Wrist:angle=Vector2(.03,-.06) if key in Gear.WATCHES else Vector2(.27,-.36)
 elif key in Textile or key=="paper":angle=Vector2(.18,-.24)
 zoom=1.
 offset=Vector2.ZERO
 dragging=false
 panning=false
 # Fit the projected bounds at the opening angle. Keep that scale as
 # the object turns, so foreshortening stays visible.
 rig.rotation=Vector3(angle.x,angle.y,0.)
 var boxes=[]
 _bounds(rig,Transform3D.IDENTITY,boxes)
 var bounds=boxes[0]
 for b in boxes:bounds=bounds.merge(b)
 var area=layout(size).photo.size
 full_size=maxf(bounds.size.y,bounds.size.x*area.y/area.x)*1.17
 refresh(size)

func refresh(size):
 var area=layout(size).photo.size
 var target=Vector2i((area*minf(1.65,1650./area.x)).round())
 if port.size!=target:port.size=target
 zoom=clampf(zoom,.75,4.)
 angle.x=wrapf(angle.x,-PI,PI)
 angle.y=wrapf(angle.y,-PI,PI)
 rig.rotation=Vector3(angle.x,angle.y,0.)
 cam.size=full_size/zoom
 var edge=Vector2(area.x/area.y,1.)*.5*full_size
 offset=offset.clamp(-edge,edge)
 cam.position=Vector3(offset.x,offset.y,6.)
 port.render_target_update_mode=SubViewport.UPDATE_ONCE

func _cycle(g,dir):
 if choices.size()>1:_display(g,choices[posmod(choices.find(key)+dir,choices.size())])

func layout(size):
 var factor=clampf(minf(size.x/820.,size.y/520.),.48,1.25)
 var w=size.x/factor
 var h=size.y/factor
 var photo=Rect2(0.,84.,w,maxf(20.,h-183.))
 return {"scale":factor,"w":w,"h":h,"photo":photo,
 "back":Rect2(w-130,24,104,40),"prev":Rect2(26,h-80,104,42),
 "next":Rect2(w-130,h-80,104,42),"minus":Rect2(w*.5-147,h-80,48,42),
 "reset":Rect2(w*.5-8,h-80,83,42),"plus":Rect2(w*.5+99,h-80,48,42)}

func handle(g,e):
 var size=g.hud.size
 var l=layout(size)
 if e is InputEventKey and e.pressed:
  if e.echo and e.keycode not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_W,KEY_S]:return
  match e.keycode:
   KEY_I,KEY_ESCAPE,KEY_BACKSPACE:close(g);return
   KEY_TAB,KEY_Q,KEY_E:_cycle(g,-1 if e.keycode==KEY_Q or e.shift_pressed else 1);return
   KEY_R,KEY_0:reset(size);return
   KEY_LEFT,KEY_A:angle.y-=.13
   KEY_RIGHT,KEY_D:angle.y+=.13
   KEY_UP,KEY_W:angle.x-=.13
   KEY_DOWN,KEY_S:angle.x+=.13
   KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:zoom*=1.22
   KEY_MINUS,KEY_KP_SUBTRACT:zoom/=1.22
   _:return
 elif e is InputEventMouseButton:
  if e.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_LEFT]:
   dragging=false
   panning=false
   if not e.pressed:return
   var at=g.hud.get_local_mouse_position()/l.scale
   if l.back.has_point(at):close(g);return
   if l.prev.has_point(at):_cycle(g,-1);return
   if l.next.has_point(at):_cycle(g,1);return
   if l.reset.has_point(at):reset(size);return
   if l.plus.has_point(at):zoom*=1.25
   elif l.minus.has_point(at):zoom/=1.25
   elif l.photo.has_point(at):
    if e.double_click:reset(size);return
    panning=e.button_index==MOUSE_BUTTON_RIGHT or e.shift_pressed
    dragging=not panning
    return
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   zoom*=pow(1.14,clampf(e.factor,.1,3.)*(1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.))
  else:return
 elif e is InputEventMouseMotion:
  if dragging:angle+=Vector2(e.relative.y,e.relative.x)*.009/l.scale
  elif panning:offset+=Vector2(-e.relative.x,e.relative.y)*cam.size/(l.photo.size.y*l.scale)
  else:return
 elif e is InputEventMagnifyGesture:zoom*=e.factor
 elif e is InputEventPanGesture:zoom*=exp(-.07*e.delta.y)
 else:return
 refresh(size)
 g.hud.queue_redraw()

func draw(h):
 var g=h.g
 var l=layout(h.size)
 var w=l.w
 var height=l.h
 var photo=l.photo
 var scale0=l.scale
 var target=Vector2i((photo.size*minf(1.65,1650./photo.size.x)).round())
 if target!=port.size:refresh(h.size)
 var at=h.get_local_mouse_position()/scale0
 h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*scale0)
 h.draw_rect(Rect2(0,0,w,height),Color("122b25"))
 h.draw_rect(photo,Color("e7dfc9"))
 var n=g.stalls.qty(g,key)
 var name0=g.stalls.GOODS[key][0]
 if key=="rod" and n==1:name0="Branch fishing rod"
 var detail="IN YOUR BAG   /   %02d OF %02d"%[choices.find(key)+1,choices.size()]
 if key in Gear.WATCHES:detail+="     •     "+g.msg_time()
 elif key not in g.stalls.STYLES and key!="rod":detail+="     •     %d HELD"%n
 h.line_text(29,30,detail,14,h.mint)
 h.line_text(28,65,name0,29,h.gold,h.title)
 h.draw_texture_rect(port.get_texture(),photo,false)
 for id in ["prev","next","minus","plus","reset","back"]:
  if id in ["prev","next"] and choices.size()==1:continue
  var rect=l[id]
  var over=rect.has_point(at)
  h.box(rect,h.gold if over else Color("294a3e"),10)
  var text={"prev":"‹   Prev","next":"Next   ›","minus":"−","plus":"+","reset":"Reset","back":"Back   Esc"}[id]
  h.line_text(rect.get_center().x,rect.get_center().y+6,text,17,h.ink if over else h.white,null,true)
 h.line_text(w*.5-49,height-53,"%d%%"%roundi(zoom*100),17,h.gold,null,true)
 h.line_text(w*.5,height-13,"Drag to turn    ·    Scroll to zoom    ·    Shift + drag to pan    ·    R to reset",15,h.mint,null,true)
 h.draw_set_transform(Vector2.ZERO)
