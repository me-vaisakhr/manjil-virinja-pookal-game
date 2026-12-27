extends Node3D

# Studio models have independent pivots and material overrides.
const Fleet=preload("res://fleet.gd")
const Freight=preload("res://freight.gd")
const CARGO_BUTTON=Rect2(24,149,182,50)
var truck={}
const RECORDS=[
 ["taxi","Ambassador Mark 4 taxi","1982 Hindustan brochure   /   FIA 5840   ·   2,464 mm wheelbase",4.32,.34,-.49],
 ["saloon","Premier Padmini","Aamne Samne (1982)   /   FIA A-5283 (1985)   ·   2,340 mm wheelbase",3.96,.34,-.49],
 ["auto","Bajaj Type 24","Science Museum Group   ·   1982 vehicle, later photograph",2.68,.38,-.49],
 ["lorry","Tata 1210   ·   Goods carrier","Surviving Tata lorry   /   Round wings and woven grille",6.07,.91,-.49],
 ["bus","KSRTC ordinary bus",preload("res://places.gd").BUS_LINE+"    /    Single rear entrance and split screen",8.68,1.45,0.],
 ["jeep","Mahindra CJ-3B","Akalmand (1984)   ·   80-inch wheelbase and canvas hood",3.54,.432,-.471],
 ["bike","Roadster bicycle","1982 Atlas roadster   /   Science Museum Group   ·   1982-1363",1.92,.56,0.],
 ["canoe","Vallam","FAO, June 1984   ·   Coastal canoe adapted for the backwaters",6.17,.32,-.215],
 ["scooter","Bajaj Chetak","150 class   /   Step-through frame and single-sided front fork",1.85,.534,0.],
 ["bullet","Enfield Bullet 350","Cast-iron single   /   Spoked wheels and a long saddle",2.19,.533,0.],
 ["pinkauto","Pink auto","Photo study   /   Enclosed nose and passenger gate",2.77,.38,-.49],
 ["goods","Tata   ·   Goods lorry","Photo study   /   Hand-painted cab and tied sacks",6.07,.95,-.49],
 ["matador","Bajaj Tempo Matador","F307 photo study   /   Wide glass and a forward cab",4.66,.547,-.49],
 ["classic","Tata 1210   ·   Classic lorry","Earlier Malabar truck   /   Stalk lamps and covered bed",6.14,.91,-.49],
 ["privatebus","Kadavu Motors   ·   Comet","Private service   /   Panchavadi Palam, 1984   ·   Body study",8.79,1.45,0.]]
var index=0
var item
var model
var cam
var stage
var yaw=.71
var pitch=.21
var zoom=1.
var door_amount=0.
var doors=false
var service=false
var old_mouse
var sun_was_visible
var height=0.
var zoom_near=.21
var cabin=false
var angle_index=0
const ANGLES=["Orbit","Left","Rear","Right","Front","Top"]
const HEIGHTS=[1.67,1.55,1.96,3.34,3.88,1.99,1.18,1.75,1.34,1.37,1.98,3.49,2.33,3.34,3.88]
const WIDTHS=[1.91,1.74,1.47,2.62,2.86,1.91,.76,1.33,.79,.91,1.47,2.62,2.18,2.62,2.86]
var heading=0.
var angle_down=0.
const EYES=[Vector3(.222,.833,-.347),Vector3(.238,.854,-.326),Vector3(.321,.803,-.403),Vector3(.33,1.574,.854),Vector3(.069,2.129,1.567),Vector3(-.314,.994,.026),Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3(.321,.803,-.403),Vector3(.33,1.574,.854),Vector3(.42,1.012,.184),Vector3(.33,1.574,.854),Vector3(.069,2.129,1.567)]
const GAZE=[.419,.443,.347,.511,.28,.026,0.,0.,0.,0.,.347,.511,.202,.511,.28]

func _ready():
 preload("res://vehicle_finish.gd").update(get_parent(),true)
 old_mouse=Input.mouse_mode
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 sun_was_visible=get_parent().sun.visible
 get_parent().sun.visible=false
 position=Vector3(340.,40.,340.)
 cam=Camera3D.new()
 add_child(cam)
 cam.current=true
 cam.fov=34.
 cam.far=60.
 cam.near=.026
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("d2cdbf")
 env.sky=Sky.new()
 var sky=PanoramaSkyMaterial.new()
 var pixels=FileAccess.get_file_as_bytes("res://fleet/lightbox.kv")
 var lighting=Image.create_from_data(512,256,false,Image.FORMAT_RGBF,pixels)
 sky.panorama=ImageTexture.create_from_image(lighting)
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e1e8ef")
 env.ambient_light_energy=.6
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_white=3.6
 cam.environment=env
 var key=DirectionalLight3D.new()
 add_child(key)
 key.rotation_degrees=Vector3(-51,-39,0)
 key.light_energy=1.6
 key.light_color=Color("fff2db")
 key.shadow_enabled=true
 key.directional_shadow_max_distance=24
 key.shadow_normal_bias=.65
 var rim=DirectionalLight3D.new()
 add_child(rim)
 rim.rotation_degrees=Vector3(-35,141,0)
 rim.light_color=Color("caddff")
 rim.light_energy=.54
 stage=MeshInstance3D.new()
 stage.mesh=PlaneMesh.new()
 stage.mesh.size=Vector2(96,96)
 var surface=StandardMaterial3D.new()
 surface.albedo_color=Color("b1ada4")
 surface.roughness=.91
 stage.material_override=surface
 add_child(stage)
 display(4)
func display(n):
 if is_instance_valid(model):
  remove_child(model)
  model.queue_free()
 index=posmod(n,RECORDS.size())
 item=RECORDS[index]
 model=Fleet.mount(self,item[0])
 get_parent().livery.apply_one(model,item[0])
 truck={}
 var vehicle=get_parent().loan.choose(item[0])
 if vehicle and vehicle.has("vehicle_name"):
  preload("res://vehicle_names.gd").mount(model,item[0],vehicle.vehicle_name)
  item=item.duplicate()
  item[1]=item[1].get_slice("   ·   ",0)+"   ·   "+vehicle.vehicle_name
 if item[0] in Freight.NATIVE:
  var loan=get_parent().loan
  var kind=Freight.NATIVE[item[0]]
  if loan.key==item[0] and loan.car:kind=loan.car.get("cargo",kind)
  truck={"model":item[0],"art":model}
  get_parent().traffic_brain.jobs.set_load(truck,kind,5)
 if item[0]=="bike":
  preload("res://cycle_stand.gd").install(model)
  var lever=model.get_node("CrankL")
  var platform=model.get_node("PedalL")
  platform.reparent(lever,true)
  lever.rotation.x=PI
  platform.rotation.x=-PI
 if item[0]=="jeep":
  for obj in get_parent().jeep.get_children():
   if obj is MeshInstance3D:
    var copy=MeshInstance3D.new()
    copy.mesh=obj.mesh
    copy.transform=obj.transform
    model.add_child(copy)
 stage.position.y=item[5]-.003
 cabin=false
 angle_index=0
 door_amount=0.
 doors=false
 service=false
 zoom=1.
 height=0.
 yaw=[.68,-.72,1.05,.64,.59,-.7,-2.04,1.1,1.,1.11,.76,.81,.75,.74,.62][index]
 pitch=.39 if index==7 else .21
 adjust()
func adjust():
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE if cabin or angle_index==0 else Camera3D.PROJECTION_ORTHOGONAL
 if cabin:
  cam.position=EYES[index]
  cam.fov=69.
  cam.look_at(cam.global_position+Vector3(-sin(heading)*cos(angle_down),-sin(angle_down),cos(heading)*cos(angle_down)))
  return
 cam.fov=34.
 var aspect=get_viewport().get_visible_rect().size.aspect()
 var distance=maxf(item[3]*maxf(1.36,2.05/maxf(.45,aspect)),HEIGHTS[index]*2.31)*zoom
 var target=Vector3(0,item[4]+height,.31 if index in [3,11,13] else (-.815 if index in [4,14] else 0.))
 if angle_index>0:
  # Flat elevations share the same centre as the orbit. Put the nose at left in plan view.
  var top=angle_index==5
  var long_view=angle_index in [1,3,5]
  var span_x=item[3]+.26 if long_view else WIDTHS[index]+(.99 if doors else .08)
  var span_y=WIDTHS[index]+(.99 if doors else .06) if top else HEIGHTS[index]
  cam.size=maxf(span_y*1.62,span_x*1.19/maxf(.4,aspect))*zoom
  var up=Vector3.RIGHT*(1. if index in [6,7] else -1.) if top else Vector3.UP
  if top:target.y=item[4]
  target+=up*cam.size*.047
  cam.position=target+(Vector3.UP if top else Vector3(sin(yaw),0.,cos(yaw)))*item[3]*1.8
  cam.look_at(global_position+target,up)
  return
 cam.position=target+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
 cam.look_at(global_position+target)
# One source for the browse order, camera poses and full catalogue.
var list_open=false
var cursor=0
func cell(i):
 var middle=get_viewport().get_visible_rect().size/2.
 return Rect2(middle+Vector2(-505+(i%3)*340,-181+floori(i/3.)*79),Vector2(330,68))
func cycle_load():
 var loads=Freight.options(item[0])
 var selected=loads[(loads.find(truck.cargo)+1)%loads.size()]
 get_parent().traffic_brain.jobs.set_load(truck,selected,5)
 cabin=false
 angle_index=0
 yaw=2.37
 pitch=.43
 height=-.18
 zoom=1.19
 adjust()

func control(e):
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_TAB:
  list_open=not list_open
  cursor=index
  return
 if list_open:
  if e is InputEventKey and e.pressed and not e.echo:
   match e.keycode:
    KEY_LEFT,KEY_A:cursor=posmod(cursor-1,RECORDS.size())
    KEY_RIGHT,KEY_D:cursor=posmod(cursor+1,RECORDS.size())
    KEY_UP,KEY_W:cursor=posmod(cursor-3,RECORDS.size())
    KEY_DOWN,KEY_S:cursor=posmod(cursor+3,RECORDS.size())
    KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
     list_open=false
     display(cursor)
    KEY_ESCAPE:list_open=false
  if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
   for i in RECORDS.size():
    if cell(i).has_point(e.position):
     cursor=i
     if e is InputEventMouseButton:
      list_open=false
      display(cursor)
     break
  return
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not cabin:
  if not truck.is_empty() and CARGO_BUTTON.has_point(e.position):
   cycle_load()
   return
  if Rect2(get_viewport().get_visible_rect().size.x-253,24,229,56).has_point(e.position):
   list_open=true
   cursor=index
   return
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_L:
    if not truck.is_empty():cycle_load()
   KEY_RIGHT,KEY_D:display(index+1)
   KEY_LEFT,KEY_A:display(index-1)
   KEY_ENTER,KEY_KP_ENTER:
    if index in [4,14] and not cabin and not get_parent().loan.coach:
     get_parent().select_service(item[0])
     get_parent().save_game()
   KEY_V:
    if index<6 or index>=10:
     cabin=not cabin
     heading=GAZE[index]
     angle_down=.241
   KEY_C:
    cabin=false
    angle_index=(angle_index+1)%ANGLES.size()
    yaw=[.72,PI/2,PI,-PI/2,0.,PI/2][angle_index]
    if index in [6,7]:yaw+=PI
    pitch=1.47 if angle_index==5 else .173
    height=0.
    zoom=1.
   KEY_X:doors=not doors
   KEY_O:service=not service
   KEY_R:display(index)
   KEY_UP:height=minf(height+.13,item[3]*.33)
   KEY_DOWN:height=maxf(height-.13,-item[3]*.22)
   KEY_EQUAL,KEY_KP_ADD:zoom=maxf(zoom_near,zoom*.88)
   KEY_MINUS,KEY_KP_SUBTRACT:zoom=minf(1.7,zoom/.88)
   _:
    if e.keycode>=KEY_1 and e.keycode<=KEY_9:display(e.keycode-KEY_1)
    elif e.keycode==KEY_0:display(9)
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(zoom_near,zoom*.9)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(1.7,zoom/.9)
 if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
  if cabin:
   heading+=e.relative.x*.0065
   angle_down=clampf(angle_down+e.relative.y*.005,-1.34,1.42)
  else:
   angle_index=0
   yaw-=e.relative.x*.008
   pitch=clampf(pitch+e.relative.y*.006,.019,1.47)
 adjust()
func _process(dt):
 var game=get_parent()
 if OS.has_feature("web") and "vehicles" in game.distance_lod:
  game.distance_lod.vehicles.tick(game,game.distance_lod.phone,game.distance_lod.safe,false,model)
 for label in ["FrontL","FrontR","RearL","RearR","CabL"]:
  var hinge=model.get_node_or_null(label)
  if hinge:hinge.rotation.y=move_toward(hinge.rotation.y,(-1.09 if label.ends_with("L") else 1.09) if doors else 0.,dt*2.65)
 if index in [4,14]:
  door_amount=move_toward(door_amount,1. if doors else 0.,dt*1.45)
  preload("res://coach_door.gd").pose(model,door_amount)
 if index==5:
  var cap=model.get_node("Bonnet")
  cap.rotation.x=move_toward(cap.rotation.x,-1.17 if service else 0.,dt*2.27)
 adjust()
 if get_parent().livery.active:get_parent().livery.frame(self)
func close():
 preload("res://vehicle_finish.gd").update(get_parent())
 get_parent().sun.visible=sun_was_visible
 get_parent().cam.current=true
 Input.mouse_mode=old_mouse
 set_process(false)
 visible=false
 queue_free()

