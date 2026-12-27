extends Control
# North is -Z. The paper's local coordinates are independent of the stretch
# mode, camera rotation and the size of the window containing the game.
const EXTENT=Vector2(945.,990.)
const SEA=Color("388b91")
const LAND=Color("f2e7c6")
const FOREST=Color("183c31")
const BRICK=Color("bd4425")
const CREAM=Color("fff7df")
const SPICE=Color("f3b452")
const SKETCH=Color("766448")
const HIGHLIGHT=Color("72ddd4")
const SIDEBAR=364.
const MAX_ZOOM=32.
const Calendar=preload("res://village_calendar.gd")
const CART_NAME="Bullock cart"
const POLICE_NAME="Kadavu Police Station"
const TAGS={"Kadavu":"Village centre","Kallumala":"Hill Produce","Puthenchantha":"Market Hall","Kayalpuram":"Coir Society","Elamkulam":"Rice Mill","Vettukad":"Estate Office","Kurisumukku":"Parish Stores","Mukkavala":"Town Hall"}
var g
var body:Font
var title:Font
var sidebar=Rect2()
var panel_height=0.
var centre=Vector2.ZERO
var zoom=1.
var pin=Vector2.INF
var pin_name=""
var dragging=false
var dragged=false
var start=Vector2.ZERO
var original=Vector2.ZERO
var captured=false
var relief:Texture2D
var places=[]
const Settlements=preload("res://places.gd")
var transit=false
var bus_trace=PackedVector2Array()
const LINE=Color("c3451c")
var labels=[]
var active_index=-1
var hovered=""
var preset=0
var route=preload("res://atlas_route.gd").new()

var navigator=preload("res://road_navigation.gd").new()

func _cart_point():
 var beat=g.market_beat
 if beat.working:return planar(beat.haul.cart.global_position)
 return planar(preload("res://market_haul.gd").VISIT)

func _process(dt):
 if not g or not g.ready_to_play or g.test:return
 if pin_name==CART_NAME and pin.distance_squared_to(_cart_point())>.64:
  pin=_cart_point()
  queue_redraw()
 navigator.tick(self,dt)

func setup(h):
 g=h.g
 body=h.body
 title=h.title
 mouse_filter=MOUSE_FILTER_IGNORE

func planar(p):
 return Vector2(p.x,p.z)
func ratio():
 return size.y*zoom/(EXTENT.y*2.)
func paper(v):
 return size*.5+(v-centre)*ratio()
func real_point(v):
 return centre+(v-size*.5)/ratio()
func confine():
 var limit=EXTENT*(1.-1./zoom)
 centre=centre.clamp(-limit,limit)
func measure(d):
 return "%.2f km"%(d*.001) if d>=999.5 else "%d m"%roundi(d)
func district():
 return Settlements.nearest(g,planar(g.pos)).to_upper()

func heading():
 return Vector2(-sin(g.yaw),-cos(g.yaw))
func zoom_at(cursor,by):
 var before=real_point(cursor)
 zoom=clampf(zoom*by,1.,MAX_ZOOM)
 centre+=before-real_point(cursor)
 preset=0 if zoom<=1. else -1
 confine()
 queue_redraw()
func centre_on(i):
 preset=i
 zoom=[1.,13.,18.][i]
 centre=[Vector2.ZERO,planar(g.pos),Vector2(12.,0.)][i]
 confine()
 queue_redraw()

func choose(p,name0):
 pin=p.clamp(-EXTENT,EXTENT)
 # Walk to the work site even when its pin has moved to fit the map.
 if g.show_map and name0 in [g.sand.sites.PICKUP_NAME,g.sand.sites.SITE_NAME,CART_NAME,POLICE_NAME,Calendar.NAME]:g.stalls.guided=name0
 if name0!=pin_name or not g.stalls.tracking or g.show_map:navigator.priority=navigator.context(g)
 pin_name=name0
 navigator.refresh(self,true)
 queue_redraw()
func clear_pin():
 pin=Vector2.INF
 pin_name=""
 navigator.priority=""
 navigator.refresh(self,true)
 queue_redraw()

func close_chart():
 get_parent().hide()
 dragging=false
 if captured:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 captured=false

func tab(i):
 return Rect2(sidebar.position+Vector2(21.+i*109.,111.),Vector2(103.,39.))
func row_height():
 return (panel_height-428.)/maxi(1,g.districts.size())
func row(i):
 return Rect2(sidebar.position+Vector2(19.,208.+i*row_height()),Vector2(SIDEBAR-38.,row_height()-2.))
func clear_box():
 return Rect2(sidebar.end-Vector2(114.,202.),Vector2(86.,32.))
func close_box():
 return Rect2(sidebar.position+Vector2(SIDEBAR-70.,22.),Vector2(48.,40.))
func zoom_box(i):
 return Rect2(size.x-63.,size.y-119.+48.*i,43.,43.)

func handle(h,e):
 if g.viewer!=null:return false
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode in [KEY_ESCAPE,KEY_M,KEY_H,KEY_F,KEY_Y,KEY_N]:return false
  match e.keycode:
   KEY_B:
    transit=not transit
    if transit:centre_on(0)
    queue_redraw()
   KEY_TAB,KEY_0:centre_on(0)
   KEY_SPACE:centre_on(1)
   KEY_V:centre_on(2)
   KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:zoom_at(size*.5,1.4)
   KEY_MINUS,KEY_KP_SUBTRACT:zoom_at(size*.5,1./1.4)
   KEY_BACKSPACE,KEY_DELETE:clear_pin()
   KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
    var direction={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}
    centre+=direction[e.keycode]*95./ratio()
    confine()
    queue_redraw()
  return true
 if not get_parent().visible or not e is InputEventMouse:return true
 var cursor=get_global_transform_with_canvas().affine_inverse()*e.position
 var over=Rect2(Vector2.ZERO,size).has_point(cursor)
 var pointer=h.get_global_transform_with_canvas().affine_inverse()*e.position
 if e is InputEventMouseMotion:
  if dragging:
   if start.distance_to(cursor)>4.:dragged=true
   if dragged:
    centre=original+(start-cursor)/ratio()
    preset=0 if zoom==1. else -1
    confine()
    queue_redraw()
  else:
   var tag=""
   if over:
    for hit in places:
     if hit[0].has_point(cursor):tag=hit[2]
    for i in 2:
     if zoom_box(i).has_point(cursor):tag=str(i)
   if tag!=hovered:
    hovered=tag
    queue_redraw()
  return true
 if not (e is InputEventMouseButton):return true
 if not e.pressed:
  if e.button_index==MOUSE_BUTTON_LEFT and dragging:
   dragging=false
   if not dragged and over:
    for hit in places:
     if hit[0].has_point(cursor):
      choose(hit[1],hit[2])
      return true
    choose(real_point(cursor),"Map pin")
  return true
 if e.button_index==MOUSE_BUTTON_RIGHT:
  clear_pin()
 elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  zoom_at(cursor if over else size*.5,pow(1.32,clampf(e.factor,.2,2.)*(1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.)))
 elif e.button_index==MOUSE_BUTTON_LEFT:
  if over:
   for i in 2:
    if zoom_box(i).has_point(cursor):
     zoom_at(size*.5,1.5 if i==0 else 1./1.5)
     return true
   start=cursor
   original=centre
   dragging=true
   dragged=false
  elif close_box().has_point(pointer):
   g.show_map=false
   close_chart()
  elif clear_box().has_point(pointer):
   clear_pin()
  else:
   for i in 3:
    if tab(i).has_point(pointer):centre_on(i)
   for i in g.districts.size():
    if row(i).has_point(pointer):
     var d=g.districts[i]
     choose(d[1],d[0])
     if not Rect2(Vector2.ZERO,size).has_point(paper(pin)):centre_on(0)
 return true

var preview_roads=[]
var preview_origin=Vector2.INF

func _preview_line(h,origin,a,b,colour,width,radius):
 var delta=b-a
 var span=delta.length()
 if span<.01:return
 var dir=delta/span
 var along=-a.dot(dir)
 var perpendicular=a.cross(dir)
 if absf(perpendicular)>radius:return
 var reach=sqrt(maxf(0.,radius*radius-perpendicular*perpendicular))
 var lo=maxf(0.,along-reach)
 var hi=minf(span,along+reach)
 if hi>lo:h.draw_line(origin+a+dir*lo,origin+a+dir*hi,colour,width,true)

# The active view faces up. Keep the disc even when no destination is set.
var radar_centre=Vector2.INF
var radar_radius=0.

func nearby(a):
 return a.stars>0 and planar(a.officer).distance_to(planar(g.pos))<=maxf(80.,a.radius+22.)

func _patrol_icon(h,pt,mounted):
 var ink=Color("152524")
 if mounted:
  h.draw_rect(Rect2(pt-Vector2(10,8),Vector2(20,16)),ink)
  h.draw_rect(Rect2(pt-Vector2(8,6),Vector2(16,12)),CREAM)
  h.draw_rect(Rect2(pt-Vector2(7,5),Vector2(7,5)),Color("3078db"))
  h.draw_rect(Rect2(pt-Vector2(0,5),Vector2(7,5)),Color("dc4026"))
  h.draw_rect(Rect2(pt-Vector2(5,-2),Vector2(10,3)),ink)
 else:
  h.draw_circle(pt,8.,ink)
  h.draw_circle(pt,6.5,CREAM)
  h.draw_circle(pt,5.,Color("e44229"))

func _radar(h,origin,radius,a):
 radar_centre=origin
 radar_radius=radius
 var here=planar(g.pos)
 var driving=g.mode in ["jeep","drive","moto","ride","bus"]
 var close=nearby(a)
 var extent=74. if driving else 46.
 var rel=(planar(a.officer)-here).rotated(g.yaw)
 if close:extent=clampf(rel.length()*1.31,23.,90.)
 var scale0=radius/extent
 h.draw_circle(origin+Vector2(0,4),radius+13.,Color("050f1244"),true,-1.,true)
 h.draw_circle(origin,radius+9.,Color("0d2522f5"),true,-1.,true)
 h.draw_arc(origin,radius+8.,0.,TAU,112,Color("ffe1a486"),2.,true)
 h.draw_circle(origin,radius,Color("24493d"))
 h.draw_arc(origin,radius+2.,0.,TAU,64,Color("ff8869") if close else Color("a2bb9b"),2.,true)
 # Reuse world samples until we have moved more than twelve metres.
 if preview_origin.distance_squared_to(here)>144.:
  preview_origin=here
  _neighbourhood(here)
  preview_roads.clear()
  for axis in 2:
   for road_id in 5:
    var t=here[axis]
    if route._sample(g,axis,road_id,t).distance_to(here)>139.:continue
    var road=PackedVector2Array()
    for j in range(-12,13):road.append(route._sample(g,axis,road_id,t+j*9.))
    preview_roads.append(road)
 _landmarks(h,origin,here,radius,scale0)
 for road in preview_roads:
  for i in range(1,road.size()):
   _preview_line(h,origin,(road[i-1]-here).rotated(g.yaw)*scale0,(road[i]-here).rotated(g.yaw)*scale0,Color("92aa95"),clampf(6.*scale0,8.,18.),radius-2.)
 _service_pins(h,origin,here,radius,scale0)
 if navigator.visible_hint:
  var goal=(navigator.destination-here).rotated(g.yaw)*scale0
  var last=route.route.size()-1
  if last<1 or navigator.arrived:
   _preview_line(h,origin,Vector2.ZERO,goal,SPICE,5.,radius)
  else:
   var first=maxi(0,navigator.segment-8)
   var stop=mini(last,navigator.segment+32)
   var prev=(route.route[first]-here).rotated(g.yaw)*scale0
   for i in range(first+1,stop+1):
    var next=(route.route[i]-here).rotated(g.yaw)*scale0
    _preview_line(h,origin,prev,next,HIGHLIGHT if i>navigator.segment else Color("79948a"),6.,radius)
    prev=next
   if stop==last:_preview_line(h,origin,prev,goal,SPICE,5.,radius)
   if not navigator.on_road:
    _preview_line(h,origin,Vector2.ZERO,(route.route[navigator.segment]-here).rotated(g.yaw)*scale0,SPICE,5.,radius)
  if goal.length()<radius-4.:h.draw_circle(origin+goal,8.,SPICE)
  if not navigator.arrived:arrow(h,origin+navigator.heading.rotated(g.yaw)*(radius-10.),navigator.heading.rotated(g.yaw),11.,SPICE)
 var north=Vector2.UP.rotated(g.yaw)
 var compass=origin+north*(radius-5.)
 if north.y<.87 or not h.compact():
  h.draw_circle(compass,17.,Color("112823"),true,-1.,true)
  h.line_text(compass.x,compass.y+7.,"N",20,CREAM,h.body,true)
 h.draw_colored_polygon(PackedVector2Array([origin,origin+Vector2(-.36,-.52)*radius,origin+Vector2(0,-.64)*radius,origin+Vector2(.36,-.52)*radius]),Color("adfff035"))
 if close:
  # Separate very close targets from the player arrow. The caption gives
  # the real distance even when the symbols need a few pixels of padding.
  var dir=rel.normalized() if not rel.is_zero_approx() else Vector2.UP
  var pos=dir*clampf(rel.length()*scale0,33.,radius-14.)
  var jeep=(planar(a.jeep)-here).rotated(g.yaw)*scale0
  if not a.mounted and jeep.length()<radius-9. and jeep.length()>34. and jeep.distance_to(pos)>19.:
   _patrol_icon(h,origin+jeep,true)
  _patrol_icon(h,origin+pos,a.mounted)
 h.draw_circle(origin,20.,Color("092823dc"),true,-1.,true)
 arrow(h,origin,Vector2.UP,16.,CREAM)
 arrow(h,origin,Vector2.UP,10.,HIGHLIGHT)

var radar_label=Rect2()
var local_houses=[]
var local_river=[]

# Cache nearby world geometry alongside the road samples. The river follows
# the same bank survey as the full map and the houses use their real plots.
func _neighbourhood(here):
 local_houses.clear()
 local_river.clear()
 for i in g.house_sites.size():
  var at=planar(g.house_sites[i])
  if at.distance_squared_to(here)<112.*112.:
   local_houses.append([at,g.house_radii[i]*.74])
 for s in g.bazaar.sites.values():
  if planar(s.base).distance_squared_to(here)<112.*112.:
   local_houses.append([planar(s.base),Vector2(1.94,1.72)])
 for j in range(-15,16):
  var z=here.y+j*7.
  var l=g.bank_at(z,true)
  var r=g.bank_at(z,false)
  if here.x>minf(l,r)-110. and here.x<maxf(l,r)+110.:
   local_river.append([Vector2((l+r)*.5,z),absf(l-r)])

func _landmarks(h,origin,here,radius,k):
 var rot=Transform2D(g.yaw,Vector2.ZERO)
 for i in range(1,local_river.size()):
  var row=local_river[i]
  var p=(rot*(row[0]-here))*k
  var prev=(rot*(local_river[i-1][0]-here))*k
  # Narrow strips stop cleanly at the circular edge even in close pursuit.
  var width=row[1]*k
  var pieces=clampi(ceili(width/6.),1,40)
  for j in pieces:
   var shift=rot.x*width*((j+.5)/pieces-.5)
   _preview_line(h,origin,prev+shift,p+shift,Color("327681"),width/pieces+.8,radius-2.)
 for lot in local_houses:
  var p=(rot*(lot[0]-here))*k
  var half=lot[1]*k
  if p.length()+half.length()>radius-3.:continue
  var x=rot.x*half.x
  var y=rot.y*half.y
  h.draw_colored_polygon(PackedVector2Array([origin+p-x-y,origin+p+x-y,origin+p+x+y,origin+p-x+y]),Color("527361"))
  h.draw_line(origin+p-x*.8,origin+p+x*.8,Color("71917a"),1.6,true)

func _service_pins(h,origin,here,radius,k):
 for row in [[g.health.DOOR,true],[preload("res://police_station.gd").ENTRY,false]]:
  var d=(planar(row[0])-here).rotated(g.yaw)*k
  if d.length()>radius-18. or d.length()<36.:continue
  var at=origin+d
  h.draw_circle(at,15.,Color("142723"),true,-1.,true)
  h.draw_circle(at,12.5,Color("ae493d") if row[1] else Color("31619b"),true,-1.,true)
  if row[1]:
   for v in [Vector2.RIGHT,Vector2.UP]:h.draw_line(at-v*8.,at+v*8.,CREAM,4.2,true)
  else:
   h.draw_polyline(PackedVector2Array([at+Vector2(-6,-5),at+Vector2(0,-8),at+Vector2(6,-5),at+Vector2(5,3),at+Vector2(0,8),at+Vector2(-5,3),at+Vector2(-6,-5)]),CREAM,2.4,true)

func minimap(h,a):
 var touch=h.get("touch")
 var tall=h.size.y>h.size.x
 var radius=clampf(minf(h.size.x*.10,h.size.y*.119),96.,148.)
 var left=38.+float(h.get("safe_x") if touch else 0.)
 var bottom=h.size.y-50.
 if touch:
  # Leave the thumbstick and the pedal area clear on landscape devices.
  bottom=h.size.y-511.
  radius=clampf((bottom-203.)*.5,77.,106.)
 elif (not h.compact() and g.mode in ["drive","moto","jeep"]) or (g.mode in ["drive","moto","jeep"] and g.loan.detail>0):
  bottom-=152.
 var origin=Vector2(left+radius,bottom-radius)
 _radar(h,origin,radius,a)
 var chase=nearby(a)
 var label="Map" if touch else "M   Map"
 if chase:label=("Jeep" if a.mounted else "Officer")+"   "+measure(planar(a.officer).distance_to(planar(g.pos)))
 var pt=26 if tall or touch else 21
 var width=maxf(112.,h.body.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x+48.)
 radar_label=Rect2(origin.x-width*.5,bottom-13.,width,pt+23.)
 h.box(radar_label.grow(2.),Color("ea885c") if chase else Color("849d86"),22)
 h.box(radar_label,Color("4a241f") if chase else Color("0d2522"),21)
 h.line_text(origin.x,radar_label.get_center().y+pt*.35,label,pt,h.white,h.body,true)

func guidance(h):
 var a=g.incidents.alert()
 minimap(h,a)
 if not navigator.visible_hint:return
 var mid=h.size.x*.5
 var compact=h.size.x<1270.
 var width=268. if compact else 336.
 var left=mid-width*.5
 var x=left+69.
 var space=width-84.
 h.box(Rect2(left,22,width,90),h.panel,16)
 arrow(h,Vector2(left+34,67),navigator.heading.rotated(g.yaw),22.,SPICE)
 var driving=g.mode in ["jeep","drive","moto"]
 var pace=9. if driving else (4. if g.mode=="bike" else 1.55)
 var seconds=ceili(navigator.remaining/pace)
 var eta=("%d min"%ceili(seconds/60.)) if seconds>=60 else ("%d s"%seconds)
 var detail=measure(navigator.remaining)+"  ·  ~"+eta
 if navigator.arrived:detail="At destination"
 var instruction=navigator.instruction
 if instruction=="To destination":instruction="Follow the pointer"
 for j in 3:
  var words=[instruction,navigator.label,detail][j]
  var pt=[20,16,14][j]
  while pt>10 and h.title.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>space:pt-=1
  h.line_text(x,52+j*23,words,pt,[h.white,HIGHLIGHT,h.mint][j],h.title)

func arrow(canvas,pt,forward,n,colour):
 var side=forward.orthogonal()
 canvas.draw_colored_polygon(PackedVector2Array([pt+forward*n,pt-forward*n*.73+side*n*.72,pt-forward*n*.36,pt-forward*n*.73-side*n*.72]),colour)

func panel(h):
 var clip=get_parent()
 var height0=floorf(min(h.size.y-58.,(h.size.x-SIDEBAR-80.)*EXTENT.y/EXTENT.x,920.))
 var width0=height0*EXTENT.x/EXTENT.y
 var pad=(h.size-Vector2(width0+SIDEBAR,height0))*.5
 var map_size=Vector2(width0,height0)
 panel_height=height0
 sidebar=Rect2(pad,Vector2(SIDEBAR,height0))
 if not clip.visible:
  captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  clip.show()
  if preset==1 or nearby(g.incidents.alert()):centre_on(1)
  navigator.refresh(self,true)
  queue_redraw()
 if map_size!=size:
  clip.position=Vector2(sidebar.end.x,pad.y)
  clip.size=map_size
  size=map_size
  queue_redraw()
 var mouse=h.get_local_mouse_position()
 var x=pad.x+29.
 var y=pad.y
 var right=pad.x+SIDEBAR-29.
 var bottom=y+height0
 h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("081e1bdc"))
 h.box(Rect2(pad-Vector2(6.,6.),Vector2(width0+SIDEBAR+12.,height0+12.)),h.ink,11)
 h.draw_rect(sidebar,h.ink)
 var alert=g.incidents.alert()
 var header="KERALA   /   ROAD MAP"
 if alert.stars>0:
  header=alert.phase.to_upper()+"   /   "+("JEEP" if alert.mounted else "OFFICER")+"   "+measure(planar(g.pos).distance_to(planar(alert.officer)))
 elif alert.fee>0:
  header="ACCIDENTS   /   ₹ %d TOTAL DUE"%alert.fee
 h.line_text(x,y+40.,header,14,h.gold)
 h.line_text(x,y+84.,Settlements.BUS_LINE if transit else "Kadavu",22 if transit else 38,h.white,h.title)
 var close=close_box()
 h.box(close,Color("416359") if close.has_point(mouse) else Color("28463d"),10)
 for j in [-1,1]:
  var d0=Vector2(7.,j*7.)
  h.draw_line(close.get_center()-d0,close.get_center()+d0,h.white,2.,true)
 for i in 3:
  var t=tab(i)
  h.box(t,h.gold if i==preset else Color("416359") if t.has_point(mouse) else Color("28463d"),9)
  h.line_text(t.get_center().x,t.get_center().y+5.,["Region","Near me","Village"][i],16,h.ink if preset==i else h.white,null,true)
 h.line_text(x,y+192.,"PLACES",14,h.mint)
 h.line_text(right-79.,y+192.,"DISTANCE",14,h.mint)
 var seen=-1
 for i in g.districts.size():
  var q=row(i)
  var item=g.districts[i]
  var current=item[1]==pin
  if q.has_point(mouse):seen=i
  if current or seen==i:h.box(q,Color("2e584e") if current else Color("233f35"),9)
  var cp=q.get_center().y+6.
  var fg=HIGHLIGHT if current else h.white
  if row_height()>=43.:cp-=7.
  h.line_text(x,cp,"%02d"%(i+1),14,h.gold)
  h.line_text(x+36.,cp,item[0],18,fg)
  if row_height()>=43.:h.line_text(x+36.,cp+17.,TAGS.get(item[0],""),13,h.mint)
  var dist=measure(planar(g.pos).distance_to(item[1]))
  h.line_text(right-body.get_string_size(dist,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,cp,dist,16,h.mint)
 if seen!=active_index:
  active_index=seen
  queue_redraw()
 h.draw_line(Vector2(x,bottom-215.),Vector2(right,bottom-215.),Color("ffffff29"),1.)
 if pin==Vector2.INF or pin!=navigator.destination:
  if transit:
   var line=g.traffic_brain.service12
   h.line_text(x,bottom-180.,"%d calls    /    %s"%[line.order.size(),measure(line.path.get_baked_length())],17,h.gold)
   h.line_text(x,bottom-154.,"Next   "+line.label(g) if not g.loan.coach else "Select a stop for directions.",15,h.mint)
  elif navigator.destination!=Vector2.INF and (g.journal.target.is_empty() or pin!=Vector2.INF):
   h.line_text(x,bottom-180.,navigator.label+"   ·   "+navigator.cue,15,HIGHLIGHT)
   h.line_text(x,bottom-154.,"Pin paused for this trip" if pin!=Vector2.INF else "Click a place to change directions.",15,h.mint)
  elif not g.journal.target.is_empty() and g.journal.info.has("point"):
   g.journal.fit(h,x,bottom-180.,g.journal.target.who,16,h.white,303)
   g.journal.fit(h,x,bottom-154.,"Heading to   "+g.journal.info.place,15,h.mint,303)
  else:
   h.line_text(x,bottom-180.,"Click a place for directions.",16,h.white)
   h.line_text(x,bottom-154.,"Zoom in for smaller settlements.",15,h.mint)
 else:
  var a=clear_box()
  h.line_text(x,bottom-179.,pin_name,21,HIGHLIGHT,h.title)
  var desc=TAGS.get(pin_name,"Pinned point")+"   ·   "+measure(planar(g.pos).distance_to(pin))
  if not route.route.is_empty():
   desc="By road   "+measure(route.metres)
   if route.offroad>=6.:desc+="   +   "+measure(route.offroad)+" off road"
  for site in preload("res://courts.gd").SITES:
   if site[2]==pin_name:
    desc=preload("res://courts.gd").TIMES[preload("res://courts.gd").SITES.find(site)%3]+"   "+measure(planar(g.pos).distance_to(pin))
  if pin_name==Calendar.NAME:
   var next=Calendar.next(g.day,g.mins)
   desc=Calendar.label(next)+"   ·   "+Calendar.date(next.day)+"   "+Calendar.stamp(next.start)
  if pin_name==POLICE_NAME:desc="West road   ·   Duty desk   ·   "+measure(planar(g.pos).distance_to(pin))
  if pin_name==CART_NAME:desc=("Village route" if g.market_beat.working else "West Bazaar")+"   ·   6 am – 6 pm   ·   "+measure(planar(g.pos).distance_to(pin))
  h.line_text(x,bottom-153.,desc,15,h.mint)
  h.box(a,Color("416359") if a.has_point(mouse) else Color("28463d"),8)
  h.line_text(a.get_center().x,a.get_center().y+5.,"Clear",15,h.white,null,true)
 for i in 3:
  var pos0=Vector2(x+6.+i*110.,bottom-135.)
  h.draw_circle(pos0,5.,preload("res://courts.gd").COLORS[i])
  h.line_text(pos0.x+11.,pos0.y+5.,["Church","Temple","Mosque"][i],14,h.white)
 for i in 4:
  var u=Vector2(x+[7.,85.,165.,245.][i],bottom-112.)
  if i==0:arrow(h,u,Vector2.UP,9.,HIGHLIGHT)
  elif i==1:h.diamond(u,8,h.gold)
  else:h.draw_circle(u,5.,Color("ff9365") if i==2 else Color("c9eee3"))
  h.line_text(u.x+13.,u.y+5.,["You","Goal","Bus","Traffic"][i],14,h.white)
 h.line_text(x,bottom-64.,("B   Hide bus line" if transit else "B   Bus line")+"      Scroll   Zoom     M   Close",15,h.gold)
 h.line_text(x,bottom-34.,"Tab   Region     Space   Near me     V   Village",14,h.mint)

# A shaded relief sampled from the same terrain that supports the tyres.
# At village scale the survey is replaced by individual plots and landmarks.
func build_relief():
 const NX=127
 const NY=133
 var image=Image.create(NX,NY,false,Image.FORMAT_RGB8)
 var high=PackedFloat32Array()
 high.resize(NX*NY)
 var peak=1.
 for j in NY:
  for i in NX:
   var elevation=g.height_at(i*15.-EXTENT.x,j*15.-EXTENT.y)
   high[j*NX+i]=elevation
   peak=maxf(peak,elevation)
 for j in NY:
  for i in NX:
   var k=j*NX+i
   var relief0=high[k]
   var directional=high[k]-high[maxi(0,j-1)*NX+maxi(0,i-1)]
   var stain=smoothstep(.08,.83,relief0/peak)
   var ground=LAND.lerp(Color("a4be91"),.09+stain*.89)
   ground=ground.lerp(Color("688e66"),clampf(directional/19.,0.,.33))
   ground=ground.lerp(CREAM,clampf(-directional/19.,0.,.35))
   image.set_pixel(i,j,ground)
 relief=ImageTexture.create_from_image(image)

func ground_lines():
 if not relief:build_relief()
 var map_rect=Rect2(paper(-EXTENT),2.*EXTENT*ratio())
 draw_texture_rect(relief,map_rect,false)
 if zoom>3.:draw_rect(map_rect,Color(LAND,smoothstep(3.,10.,zoom)*.92))
 var step=200 if zoom<2. else (100 if zoom<4. else (50 if zoom<9. else 10))
 var grid=Color("3647311f")
 for axis in 2:
  var lo=ceili(real_point(Vector2.ZERO)[axis]/step)
  var hi=floori(real_point(size)[axis]/step)
  for i in range(lo,hi+1):
   var a=Vector2.ZERO
   a[axis]=i*step
   a[1-axis]=-EXTENT[1-axis]
   var b=a
   b[1-axis]*=-1.
   draw_line(paper(a),paper(b),grid,1.)
 if zoom>=5.:
  for x in [8.8,16.5]:
   for z in [6.45,17.55]:
    draw_rect(Rect2(paper(Vector2(x-3.53,z-4.32)),Vector2(7.06,8.64)*ratio()),Color("aabd7e"))
  for i in g.house_sites.size():
   var p=planar(g.house_sites[i])
   var half=g.house_radii[i]
   draw_rect(Rect2(paper(p-half),2.*half*ratio()),Color("bd8460"))
   draw_line(paper(p-half*.62),paper(p+half*.62),Color("885a42"),1.5)

func waterways(lo,hi,step):
 if lo.x>90. or hi.x< -30.:return
 var strand=PackedVector2Array()
 var count=ceili((hi.y-lo.y)/step)
 var left=PackedVector2Array()
 var right=PackedVector2Array()
 for i in range(count+1):
  var z=minf(hi.y,lo.y+step*i)
  var a=g.bank_at(z,true)
  var b=g.bank_at(z,false)
  left.append(paper(Vector2(a,z)))
  right.append(paper(Vector2(b,z)))
 strand.append_array(left)
 var back=right.duplicate()
 back.reverse()
 strand.append_array(back)
 draw_colored_polygon(strand,SEA)
 draw_polyline(left,Color("265f5b"),1.25,true)
 draw_polyline(right,Color("265f5b"),1.25,true)
 if ratio()>=1.4:
  for bank in [left,right]:
   var displaced=PackedVector2Array()
   for v in bank:displaced.append(v+Vector2(2.6 if bank==left else -2.6,0.))
   draw_polyline(displaced,Color("77bfb6"),1.3,true)

func roads(lo,hi,step):
 var tracks=[]
 for i in [0,1,3,4,2]:
  for axis in 2:
   var span=PackedVector2Array()
   var count=ceili((hi[axis]-lo[axis])/step)
   for j in range(count+1):
    var t=minf(hi[axis],lo[axis]+step*j)
    var p=Vector2(t,g.road_z(i,t)) if axis==0 else Vector2(g.road_x(i,t),t)
    span.append(paper(p))
   tracks.append([span,i==2])
 for edge in [true,false]:
  for lane in tracks:
   var width=maxf(6.7*ratio(),5. if lane[1] else 3.)
   var fill=Color("f6c163") if lane[1] else Color("fff7db")
   draw_polyline(lane[0],SKETCH if edge else fill,width+(2.4 if edge else 0.),true)
 for i in 5:
  var z=g.road_z(i,28.75)
  var l=paper(Vector2(g.bank_at(z,true),z))
  var r=paper(Vector2(g.bank_at(z,false),z))
  if (r.x<0 or l.x>size.x or l.y<0 or l.y>size.y):continue
  if ratio()<1.:
   var mid=(l+r)*.5
   l=mid-Vector2(6.,0.)
   r=mid+Vector2(6.,0.)
  for side in [-1.,1.]:
   var d=Vector2(0.,maxf(3.5,3.65*ratio())*side)
   draw_line(l+d,r+d,FOREST,1.7,true)

func frame_text(p,txt,sz,col=FOREST,font=null):
 if not font:font=body
 draw_string(font,p-Vector2(font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5,0.),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func north():
 var u=Vector2(size.x-43.,48.)
 draw_circle(u,29.,Color("fff8e2d3"))
 draw_arc(u,29.,0.,TAU,48,Color("42594599"),1.1,true)
 for i in 4:
  var v=Vector2.UP.rotated(i*PI*.5)
  var a=v.orthogonal()*4.
  draw_colored_polygon(PackedVector2Array([u+v*(16. if i%2==0 else 13.),u-a,u+a]),BRICK if i==0 else FOREST)
 draw_circle(u,3.,CREAM)
 frame_text(u+Vector2(0.,-15.),"N",13)
 var stride=200.
 for candidate in [200.,100.,50.,25.,10.,5.]:
  if candidate*ratio()<=120.:
   stride=candidate
   break
 var a=Vector2(27.,size.y-24.)
 var width=stride*ratio()
 draw_rect(Rect2(a-Vector2(10.,32.),Vector2(width+20.,43.)),Color("fff8e2d9"))
 draw_line(a,a+Vector2(width,0.),FOREST,2.)
 for i in 2:
  var p=a+Vector2(width*i,0.)
  draw_line(p,p-Vector2(0.,6.),FOREST,2.)
 frame_text(a+Vector2(width*.5,-10.),"%d m"%int(stride),14)
 for i in 2:
  var q=zoom_box(i)
  draw_rect(q,FOREST if q.has_point(get_local_mouse_position()) else Color("17382ee8"))
  var x=q.get_center()
  draw_line(x-Vector2(8,0),x+Vector2(8,0),CREAM,2.)
  if i==0:draw_line(x-Vector2(0,8),x+Vector2(0,8),CREAM,2.)

# Choose the closest unoccupied label position and reserve the rectangle.
# Labels live in pixels so the map remains legible at every zoom.
func free_space(q):
 if not Rect2(Vector2.ONE*4.,size-Vector2.ONE*8.).encloses(q):return false
 for hit in labels:
  if q.intersects(hit):return false
 return true

func place(p,text,category=0,strong=false,icon=Vector2.INF):
 var pt=paper(p) if icon==Vector2.INF else icon
 if not Rect2(Vector2.ONE*5.,size-Vector2.ONE*10.).has_point(pt):return
 var major=category==0
 var dock=category==2
 var font=title if major else body
 var sz=17 if major else 14
 var half=Vector2(7.+font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5,15. if major else 12.)
 var tone=FOREST if major else (Color("206c73") if dock else SKETCH)
 var selected=pin==p
 var gap=16.
 if icon==Vector2.INF:
  gap=12. if major else 8.
  var r=5. if major else 3.6
  draw_circle(pt,r+2.,CREAM)
  draw_circle(pt,r,BRICK if selected or strong else tone)
  if major:draw_circle(pt,2.,CREAM)
 var choice=[Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,Vector2(1.,-1.),Vector2(-1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]
 if dock:choice.push_front(Vector2.LEFT if p.x<28.75+g.reach_offset(p.y) else Vector2.RIGHT)
 for v in choice:
  var spot=pt+v*(half+Vector2.ONE*gap)
  var rect=Rect2(spot-half,half*2.)
  if not free_space(rect):continue
  labels.append(rect.grow(3.))
  places.append([rect,p,text])
  var hover=strong or rect.has_point(get_local_mouse_position())
  var bg=BRICK if selected else (tone if hover else Color("fff8e6e3"))
  draw_rect(rect,bg)
  frame_text(spot+Vector2(0.,6. if major else 5.),text,sz,CREAM if selected or hover else tone,font)
  break

func activity(p,colour,r):
 var at=paper(planar(p))
 if not Rect2(Vector2.ZERO,size).has_point(at):return
 draw_circle(at,r+1.,FOREST)
 draw_circle(at,r,colour)

# Sample the actual driving line once. Zoom/pan transform the same points
# as the roads and the clickable kerb markers, including the return lane.
func bus_line():
 var curve=g.traffic_brain.service12.path
 if bus_trace.is_empty():
  for d in range(0,ceili(curve.get_baked_length()),3):
   bus_trace.append(planar(curve.sample_baked(float(d))))
  if bus_trace.is_empty():return
  bus_trace.append(bus_trace[0])
 var line=PackedVector2Array()
 for p in bus_trace:line.append(paper(p))
 draw_polyline(line,CREAM,6.,true)
 draw_polyline(line,LINE,3.,true)

func special_places():
 if zoom>=6. and not transit:place(planar(g.cafe.stall.point),g.cafe.stall.NAME,1)
 if not g.journal.target.is_empty() and g.journal.info.has("point"):
  var npc=g.journal.target
  var end=planar(g.journal.info.point)
  var begin=planar(npc.node.global_position)
  if paper(begin).distance_to(paper(end))>28.:
   place(begin,npc.who.split(" · ")[0],1,true)
  place(end,g.journal.info.place,1,true)
  draw_arc(paper(end),9.,0.,TAU,24,Color("12635a"),2.5,true)
 if not transit:return
 var line=g.traffic_brain.service12
 var primary=line.next_stop(g)
 var seen={}
 for i in [primary]+line.order:
  var tag=line.name_of(i)
  var stop=planar(line.posts[i])
  if seen.has(tag) and paper(seen[tag]).distance_to(paper(stop))<52.:continue
  seen[tag]=stop
  place(stop,tag,1,true)
  draw_circle(paper(stop),5.7,LINE)
  draw_circle(paper(stop),3.,CREAM)

func landmarks():
 var here=paper(planar(g.pos))
 var job=paper(planar(g.goal_pos))
 var pin_pt=Vector2.ZERO if pin==Vector2.INF else paper(pin)
 var goal_on=g.goal_pos.distance_to(g.pos)>1.8
 labels=[Rect2(here-Vector2.ONE*17.,Vector2.ONE*34.),Rect2(size.x-80.,10.,75.,75.),Rect2(size.x-70.,size.y-126.,60.,125.),Rect2(13.,size.y-63.,150.,54.)]
 places=[]
 if goal_on:labels.append(Rect2(job-Vector2.ONE*10.,Vector2.ONE*20.))
 if pin!=Vector2.INF:labels.append(Rect2(pin_pt-Vector2(10,25),Vector2(20,28)))
 special_places()
 preload("res://courts.gd").pins(self)
 if not transit:service_pins()
 for c in g.traffic:
  if c.body.visible and not transit:activity(c.body.position,Color("c9eee3"),2.1 if zoom<2. else 3.6)
 if zoom>=3.:
  activity(g.jeep.position,Color("70bde2"),5.)
  for m in g.riding.machines:activity(m.art.position,SPICE,4.)
  activity(g.bicycle.position,HIGHLIGHT,4.)
  activity(g.canoe.position,Color("74d0fb"),5.)
 if g.bus.visible:activity(g.bus.position,Color("ff9365"),5.)
 for i in g.districts.size():
  var d=g.districts[i]
  if transit or (d[0]=="Kadavu" and zoom>=7.):continue
  place(d[1],d[0],0,i==active_index)
 if zoom>=1. and not transit:
  Settlements.build(g)
  for name0 in Settlements.centres:
   if not TAGS.has(name0):place(Settlements.centres[name0],name0,1)
 if zoom>=6.:
  for key in ["Rajan","Home","School","Market","Post office","Gopi","Leela"]:
   var name0={"Rajan":"Chayakada","Gopi":"Aal thara","Leela":"Paddy"}.get(key,key)
   place(planar(g.markers[key]),name0,1)
  place(planar(g.bazaar.sites.market.point),"West Bazaar",1,true)
  if zoom>=13.:
   for pet in g.fauna.herd:place(planar(pet.root.position),pet.title,2)
   place(planar(g.yard_dog.position),"Dog",2)
  for tree in g.groves.orchards:
   place(planar(tree.center),"Mango",2)
  for key in ["Well","Sluice"]:place(planar(g.new_markers[key]),key,1)
  place(planar(g.jeep.position),"Jeep",1)
 if zoom>=3. or g.mode=="boat":
  for i in g.PORTS.size():
   var dock=g.PORTS[i]
   place(planar(g.dock_point(i,false)),dock[2]+(" jetty" if i==0 else ""),2)
 if goal_on:
  var points=PackedVector2Array([job+Vector2.UP*11.,job+Vector2.RIGHT*8.,job+Vector2.DOWN*11.,job+Vector2.LEFT*8.])
  draw_colored_polygon(points,SPICE)
  points.append(points[0])
  draw_polyline(points,FOREST,1.8,true)
 if pin!=Vector2.INF:
  var q=pin_pt-Vector2(0.,15.)
  draw_colored_polygon(PackedVector2Array([pin_pt,q+Vector2(8.,2.),q-Vector2(8.,-2.)]),BRICK)
  draw_circle(q,9.,BRICK)
  draw_circle(q,4.,CREAM)
 var alert=g.incidents.alert()
 if alert.stars>0:
  var cop=paper(planar(alert.officer))
  var delta=cop-here
  if nearby(alert):
   draw_dashed_line(cop,here,Color("b6372a"),2.6,6.,true,true)
   if delta.length()<26.:
    cop=here+(delta.normalized() if delta.length_squared()>.01 else Vector2.UP)*26.
  if not alert.mounted:
   var jeep=paper(planar(alert.jeep))
   if jeep.distance_to(here)>24. and jeep.distance_to(cop)>21.:_patrol_icon(self,jeep,true)
  _patrol_icon(self,cop,alert.mounted)
 draw_circle(here,16.5,CREAM)
 draw_circle(here,14.5,FOREST)
 arrow(self,here,heading(),11.,HIGHLIGHT)

func _draw():
 if not g or size.y<=0.:return
 ground_lines()
 var lo=real_point(Vector2.ZERO)
 var hi=real_point(size)
 var step=clampf(2.7/ratio(),.4,4.)
 waterways(lo,hi,step)
 roads(lo,hi,step)
 if transit:bus_line()
 suggested_route()
 landmarks()
 north()

func suggested_route():
 if route.route.is_empty():return
 var path=PackedVector2Array()
 for p in route.route:path.append(paper(p))
 draw_polyline(path,Color("fff7e8"),6.4,true)
 draw_polyline(path,BRICK,3.8,true)
 for pair in [[paper(planar(g.pos)),path[0]],[path[-1],paper(navigator.destination)]]:
  if pair[0].distance_to(pair[1])>6.:
   draw_dashed_line(pair[0],pair[1],BRICK,2.6,5.)

# Keep the route target at the actual entrance even when icons fan out.
func service_pin(point,caption,symbol):
 var anchor=paper(point)
 if not Rect2(Vector2.ZERO,size).has_point(anchor):return
 for radius in [0.,32.,50.,68.]:
  for i in (1 if radius==0. else 16):
   var pt=anchor+Vector2.UP.rotated(i*TAU/16.)*radius
   var hit=Rect2(pt-Vector2.ONE*13.,Vector2.ONE*26.)
   if not free_space(hit):continue
   labels.append(hit.grow(1.))
   places.push_front([hit,point,caption])
   var focus=pin==point or hit.has_point(get_local_mouse_position())
   if radius>0.:draw_line(anchor,pt,Color("827050"),1.,true)
   if focus or zoom>=6.:place(point,caption,1,focus,pt if symbol in ["cart","pandal","police","hospital","accident"] else Vector2.INF)
   var ink={"tea":"934024","shop":"216345","home":"814465","school":"544a88","post":"b53922","boat":"175777","ferry":"12655c","garage":"465460","shovel":"205d56","masonry":"973f29","cart":"804118","hospital":"187757","accident":"ba3729","police":"183658","pandal":"ad4526"}[symbol]
   draw_circle(pt,12.,SPICE if focus else CREAM,true,-1.,true)
   draw_circle(pt,10.5,Color(ink),true,-1.,true)
   var lines=[]
   match symbol:
    "shop":lines=[[ -7,0,-5,-5,5,-5,7,0,-7,0],[-5,0,-5,5,5,5,5,0],[0,5,0,1]]
    "home":lines=[[-7,0,0,-6,7,0],[-4,-1,-4,5,4,5,4,-1],[0,5,0,1]]
    "post":lines=[[-6,-4,6,-4,6,4,-6,4,-6,-4,0,1,6,-4]]
    "school":lines=[[-7,-2,0,-6,7,-2,0,1,-7,-2],[-4,0,-4,3,0,5,4,3,4,0]]
    "tea":lines=[[-6,-2,3,-2,2,4,-5,4,-6,-2],[3,-2,6,-2,6,1,3,2],[-4,-4,-4,-6],[0,-4,0,-6]]
    "ferry":lines=[[-7,1,-4,4,4,4,7,1],[-6,0,6,0],[-3,0,-3,-4,3,-4,3,0],[-5,-4,5,-4],[-6,6,-3,5,0,6,3,5,6,6]]
    "boat":lines=[[-7,1,7,1,4,5,-4,5,-7,1],[0,1,0,-6,5,-2,0,-2]]
    "pandal":lines=[[-6,5,-6,-1,0,-4,6,-1,6,5],[-7,-1,7,-1],[0,-4,0,-7,4,-6,0,-5]]
    "hospital":lines=[[-5,0,5,0],[0,-5,0,5]]
    "accident":lines=[[0,-6,0,1],[0,4,0,6]]
    "police":lines=[[-6,-4,0,-6,6,-4,5,2,0,7,-5,2,-6,-4],[-2,-1,2,-1],[0,-3,0,2]]
    "cart":
     draw_arc(pt+Vector2(-2.,3.),3.1,0.,TAU,16,CREAM,1.6,true)
     lines=[[-7,-5,-5,0,3,0,5,-5,-7,-5],[3,0,7,0]]
    "garage":lines=[[-5,5,2,-2],[1,-6,0,-2,2,0,6,-1]]
    "shovel":lines=[[2,-6,6,-2,3,-2,2,-3,2,-6],[2,-2,-2,2],[-4,0,0,4,-2,6,-6,6,-6,2,-4,0]]
    "masonry":lines=[[-6,-5,6,-5,6,5,-6,5,-6,-5],[-6,-2,6,-2],[-6,2,6,2],[0,-5,0,-2],[-3,-2,-3,2],[3,-2,3,2],[0,2,0,5]]
   for path in lines:
    var points=PackedVector2Array()
    for j in range(0,path.size(),2):points.append(pt+Vector2(path[j],path[j+1]))
    draw_polyline(points,CREAM,1.65,true)
   return

func service_pins():
 var a=g.incidents.alert()
 if a.stars>0:
  var centre0=paper(planar(a.officer))
  var radius=a.radius*ratio()
  draw_circle(centre0,radius,Color("bf402317"))
  draw_arc(centre0,radius,0.,TAU,72,Color("b43327b0"),2.,true)
  service_pin(planar(a.report),"Reported crash","accident")
 service_pin(planar(g.health.DOOR),"Kadavu Hospital","hospital")
 service_pin(planar(preload("res://police_station.gd").ENTRY),POLICE_NAME,"police")
 service_pin(_cart_point(),CART_NAME,"cart")
 for item in [["Market","Grocery","shop"],["Rajan","Chayakada","tea"],["Home","Home","home"],["School","School","school"],["Post office","Post office","post"]]:
  service_pin(planar(g.markers[item[0]]),item[1],item[2])
 service_pin(planar(g.cafe.stall.point),g.cafe.stall.NAME,"tea")
 var works=g.sand.sites
 service_pin(planar(works.registration),works.PICKUP_NAME,"shovel")
 service_pin(planar(works.foreman),works.SITE_NAME,"masonry")
 if zoom<6.:
  service_pin(planar(g.bazaar.sites.market.point),"West Bazaar","shop")
 else:
  service_pin(planar(Calendar.ENTRY),Calendar.NAME,"pandal")
  for id in g.bazaar.sites:
   service_pin(planar(g.bazaar.sites[id].point),g.bazaar.ROW[id][0],"garage" if id=="repair" else "shop")
 for i in g.shuttle.entries.size():
  service_pin(planar(g.shuttle.boarding_point(i)),g.shuttle.NAMES[i]+" public ferry","ferry")
 for i in g.PORTS.size():
  service_pin(planar(g.dock_point(i,false)),g.PORTS[i][2]+" jetty","boat")
 var shown=[]
 for lot in g.frontages:
  if lot.kind!="shop":continue
  var at=planar(lot.entry)
  if zoom<6. and shown.any(func(other):return other.distance_to(paper(at))<70.):continue
  shown.append(paper(at))
  service_pin(at,lot.get("caption","Shop"),"shop")
