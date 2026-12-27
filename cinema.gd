extends RefCounted
# Director is an opt-in stopped-world camera. Ordinary gameplay and
# compact rendering do not allocate an additional camera or viewport.
const LENSES=[58.,42.,30.]
const LABELS=["Wide","Normal","Telephoto"]
var focus=preload("res://animal_focus.gd").new()
var active=false
var guide=true
var matte=true
var graded=true
var auto_pan=false
var lens=1
var yaw=0.
var elevation=.24
var radius=5.
var actual_radius=5.
var saved={}
var pivot=Vector3.ZERO
var layer:CanvasLayer
var grade:ColorRect
var top:ColorRect
var bottom:ColorRect
var material:ShaderMaterial

static func distance_for(old:float,new:float,dist:float)->float:
 return clampf(dist*tan(deg_to_rad(old*.5))/tan(deg_to_rad(new*.5)),1.7,15.)

static func direction(angle:float,tilt:float)->Vector3:
 return Vector3(sin(angle)*cos(tilt),sin(tilt),cos(angle)*cos(tilt))

func setup(g):
 layer=CanvasLayer.new()
 layer.layer=0
 layer.name="Director optical presentation"
 g.add_child(layer)
 grade=ColorRect.new()
 grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(grade)
 grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 material=ShaderMaterial.new()
 material.shader=preload("res://film_grade.gdshader")
 grade.material=material
 top=ColorRect.new()
 bottom=ColorRect.new()
 for bar in [top,bottom]:
  bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
  bar.color=Color("101412")
  layer.add_child(bar)
 layer.hide()
 g.get_viewport().size_changed.connect(func():layout(g))

func layout(g):
 var size=g.get_viewport().get_visible_rect().size
 var height=maxf(0.,(size.y-size.x/2.39)*.5)
 top.position=Vector2.ZERO
 top.size=Vector2(size.x,height)
 bottom.position=Vector2(0.,size.y-height)
 bottom.size=top.size

func present(g,enable:bool,bar:bool=true,use_grade:bool=true):
 if not layer:return
 layer.visible=enable
 focus.hint(g,self)
 if not enable:return
 # Native camera colour stays untouched on compact mode; matte is
 # two solid rectangles, no screen texture copy on the phone path.
 grade.visible=use_grade and not g.atmosphere.compact
 top.visible=bar
 bottom.visible=bar
 layout(g)
 var a=g.atmosphere
 material.set_shader_parameter("warmth",clampf(1.-absf(a.sun_axis.y-.15)*1.35,0.,1.)*(1.-a.night))
 material.set_shader_parameter("rain",a.cloud)
 material.set_shader_parameter("night",a.night)

func can_begin(g)->bool:
 return g.ready_to_play and g.mode=="foot" and g.board.is_empty() and not g.travel_view and not g.use_view and not g.swimming.wet and g.swimming.air<=0. and g.wading.depth<=0. and not (g.arrival.active or g.bedtime.active or g.frozen or g.help or g.show_map or g.wardrobe!=null or g.viewer!=null or g.inspection.active or g.playback.opened or g.cafe.menu.active or g.cafe.locked() or g.chaya.active or g.school.playing or g.feast.scene_time>=0. or g.dialogue!="" or g.well.busy or g.sand.busy() or g.groves.busy() or g.catches.busy() or g.village_dog.petting or not g.paddy.action.is_empty() or not g.fauna.handling.is_empty())

func begin(g)->bool:
 if active or not can_begin(g):return false
 saved={"transform":g.cam.global_transform,"fov":g.cam.fov,"mouse":Input.mouse_mode,"freeze":g.jeep.freeze}
 active=true
 guide=true
 matte=true
 graded=true
 auto_pan=false
 lens=1
 pivot=g.actor.position+Vector3.UP*1.13*g.hero.profile.height/178.
 var offset=g.cam.global_position-pivot
 radius=clampf(offset.length(),1.7,15.)
 var axis=offset.normalized() if offset.length()>.1 else Vector3.BACK
 yaw=atan2(axis.x,axis.z)
 elevation=clampf(asin(clampf(axis.y,-1.,1.)),-.05,1.18)
 radius=distance_for(g.cam.fov,LENSES[lens],radius)
 actual_radius=radius
 g.jeep.freeze=true
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 g.hud.queue_redraw()
 present(g,true,matte,graded)
 return true

func finish(g):
 if not active:return
 active=false
 focus.clear()
 present(g,false)
 g.cam.global_transform=saved.transform
 g.cam.fov=saved.fov
 g.jeep.freeze=saved.freeze
 Input.mouse_mode=saved.mouse
 saved.clear()
 g.hud.queue_redraw()

func change_lens():
 var next=(lens+1)%LENSES.size()
 radius=distance_for(LENSES[lens],LENSES[next],radius)
 lens=next

func tick(g,dt:float):
 if focus.target and (not focus.supported(g) or not is_instance_valid(focus.target.node)):focus.toggle(g,self)
 var step=minf(dt,.1)
 if auto_pan:
  var next=yaw+step*.22
  var clearance=g.sight.reach(g,pivot,direction(next,elevation),radius,1|2|4|32)
  # Pause the automatic dolly before a post or wall collapses the boom.
  # Manual orbit remains available to find a different angle.
  if clearance<maxf(1.1,minf(radius,actual_radius)*.72):auto_pan=false
  else:yaw=next
 yaw+=step*.76*(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)))
 elevation=clampf(elevation+step*.64*(float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))),-.05,1.18)
 radius=clampf(radius+step*4.*(float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))),.85 if focus.target else 1.7,15.)
 frame(g,step)

func frame(g,dt:float):
 present(g,true,matte,graded)
 var dir=direction(yaw,elevation)
 var safe=g.sight.reach(g,pivot,dir,radius,focus.SOLID|8 if focus.target else focus.SOLID)
 # Never push the camera through an obstacle. Retain the last safe
 # transform when the orbit cannot clear the subject's nearby wall.
 if safe<.65:return
 actual_radius=minf(safe,lerpf(actual_radius,safe,1.-exp(-dt*5.)))
 actual_radius=maxf(.65,actual_radius)
 g.cam.global_position=pivot+dir*actual_radius
 g.cam.look_at(pivot)
 g.cam.fov=lerpf(g.cam.fov,LENSES[lens],1.-exp(-dt*5.))

 g.contact_light.update(g)
 if focus.target:focus.show_at(g,actual_radius,.38*focus.target.span)

func handle(g,e):
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE,KEY_F10:finish(g)
   KEY_C:change_lens()
   KEY_F:focus.toggle(g,self)
   KEY_H:guide=not guide
   KEY_B:matte=not matte
   KEY_E:graded=not graded
   KEY_SPACE:auto_pan=not auto_pan
  g.hud.queue_redraw()
 elif e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
  yaw-=e.relative.x*.0042
  elevation=clampf(elevation+e.relative.y*.004,-.05,1.18)
 elif e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:radius=maxf(.85 if focus.target else 1.7,radius-.5)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:radius=minf(15.,radius+.5)
