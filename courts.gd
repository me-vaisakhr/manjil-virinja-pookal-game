extends RefCounted
# Kallumala – Vettukad leg, road coordinate, local name. Keep stop IDs 0–17 stable.
const SITES=[
 [7,-185.,"St Mary's Church"],[0,-548.,"Kallumala Krishna Temple"],[2,-535.,"Chembakam Juma Masjid"],
 [1,-570.,"St George Church"],[7,185.,"Kadavu Krishna Temple"],[4,165.,"Kanjiraveli Juma Masjid"],
 [5,575.,"St Thomas Church"],[0,-151.,"Kurinjimedu Krishna Temple"],[2,-177.,"Kottappadi Juma Masjid"]]
const LOCAL=["സെന്റ് മേരീസ് പള്ളി","കല്ലുമല ശ്രീകൃഷ്ണ ക്ഷേത്രം","ചെമ്പകം ജുമാ മസ്ജിദ്",
 "സെന്റ് ജോർജ് പള്ളി","കടവ് ശ്രീകൃഷ്ണ ക്ഷേത്രം","കാഞ്ഞിരവേലി ജുമാ മസ്ജിദ്",
 "സെന്റ് തോമസ് പള്ളി","കുറിഞ്ഞിമേട് ശ്രീകൃഷ്ണ ക്ഷേത്രം","കോട്ടപ്പടി ജുമാ മസ്ജിദ്"]
const START=18

static func lettering(label,text,width,height):
 label.font=preload("res://fonts/board.tres")
 label.language="ml"
 label.text=text
 label.font_size=64
 label.outline_size=0
 var bounds=label.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,64)
 label.pixel_size=minf(width/maxf(bounds.x,1.),height/maxf(bounds.y,1.))
 label.set_meta("paint_width",width)

const TIMES=["05:00–20:00","05:00–11:30 / 17:00–20:00","04:45–21:15"]
const COLORS=[Color("82423d"),Color("a14e08"),Color("076462")]
var plots=[]
var grid={}
func prepare(g):
 for i in SITES.size():
  var leg=SITES[i][0]
  var a=SITES[i][1]
  var horizontal=leg in [0,2,4]
  var row={0:0,2:1,4:4,1:0,5:3,7:2}[leg]
  var p=Vector2(a,g.road_z(row,a)) if horizontal else Vector2(g.road_x(row,a),a)
  var f=Vector2(1.,g.road_z(row,a+.5)-g.road_z(row,a-.5)) if horizontal else Vector2(g.road_x(row,a+.5)-g.road_x(row,a-.5),1.)
  if leg in [0,5,7]:f=-f
  var side=f.normalized().orthogonal()
  var center=p+side*44.
  var plot={"kind":i%3,"road":p,"p":center,"angle":deg_to_rad(68.) if i%3==2 else atan2(-side.x,-side.y),"level":g.height_at(center.x,center.y)}
  # Houses belong to the public lane, outside the worship precinct.
  # Keep the mosque facing Mecca and use its road-side flank.
  plot.homes=[]
  var offsets=[Vector2(-14.,14.),Vector2(14.,14.),Vector2(-24.,11.),Vector2(24.,11.)] if i==0 else [Vector2(-14.,14.)]
  if plot.kind==2:offsets=[Vector2(-16.,12.)]
  for offset in offsets:
   var turn=-PI*.5 if plot.kind==2 else 0.
   var front=Vector2(sin(turn),cos(turn))
   var door=offset+front*3.3
   var start=center+door.rotated(-plot.angle)
   var heading=front.rotated(-plot.angle)
   var end=start
   for step in 100:
    if g.road_distance(end.x,end.y)<3.65:break
    end+=heading*.5
   plot.homes.append({"at":offset,"turn":turn,"start":start,"end":end})
  plots.append(plot)
  for x in range(-1,2):
   for z in range(-1,2):grid[Vector2i((center/48.).floor())+Vector2i(x,z)]=plot

static func staff_lane(plot):
 var lane=[Vector3(-2.8,0.,12.),Vector3(-5.,0.,19.),Vector3(-10.,0.,19.)]
 if plot.kind==2:
  lane.append(Vector3(-20.5,0.,19.))
  lane.append(Vector3(-20.5,0.,12.))
 else:
  lane.append(Vector3(-14.,0.,19.))
  lane.append(Vector3(-14.,0.,18.))
 return lane

func grade(x,z,h):
 var plot=grid.get(Vector2i(floori(x/48.),floori(z/48.)))
 if not plot:return h
 var d=plot.p.distance_to(Vector2(x,z))
 return lerpf(plot.level,h,smoothstep(31.,39.,d))

static func pins(chart):
 if not chart.g.feast or chart.g.feast.sites.is_empty():return
 for i in SITES.size():
  var site=chart.g.feast.sites[i]
  var aim=chart.planar(site.to_global(Vector3(0,0,8.)))
  var pt=chart.paper(aim)
  if not Rect2(Vector2.ONE*11.,chart.size-Vector2.ONE*22.).has_point(pt):continue
  var k=i%3
  var name0=SITES[i][2]
  var hit=Rect2(pt-Vector2.ONE*15.,Vector2.ONE*30.)
  var focus=chart.pin==aim or hit.has_point(chart.get_local_mouse_position())
  chart.places.push_front([hit,aim,name0])
  chart.labels.append(hit)
  if chart.zoom>2.4 or focus:chart.place(aim,name0,1,focus)
  chart.draw_circle(pt,14. if focus else 12.,Color("ffcf63") if focus else Color("fff6d7"),true,-1.,true)
  chart.draw_circle(pt,10.5,COLORS[k],true,-1.,true)
  var ink=Color("fff7df")
  if k==0:
   chart.draw_line(pt+Vector2(0,-7),pt+Vector2(0,7),ink,2.7,true)
   chart.draw_line(pt+Vector2(-5,-2),pt+Vector2(5,-2),ink,2.7,true)
  elif k==1:
   for j in 3:chart.draw_line(pt+Vector2(-3-j*2,j*3-1),pt+Vector2(3+j*2,j*3-1),ink,2.,true)
   chart.draw_circle(pt+Vector2(0,-5),1.7,ink)
  else:
   chart.draw_circle(pt,6.8,ink,true,-1.,true)
   chart.draw_circle(pt+Vector2(3,-2),5.8,COLORS[k],true,-1.,true)
   chart.draw_circle(pt+Vector2(4,-2),1.55,ink)

static func decorate(g,site,i):
 var k=i%3
 var b=preload("res://craft.gd").new()
 for child in site.get_children():
  if child is Label3D and child.text in ["കടവ് ക്ഷേത്രം","കടവ് ജുമാ മസ്ജിദ്"]:
   lettering(child,LOCAL[i],2.71,.36)
 var board=Vector3(-5.25,1.7,7.3)
 for x in [-1.3,1.3]:b.rod(board+Vector3(x,-1.76,0),board+Vector3(x,.4,0),.054,Color("663c24"))
 b.box(board,Vector3(3.12,.91,.085),Color("f4c16c"))
 b.box(board+Vector3.BACK*.04,Vector3(3.,.8,.041),COLORS[k])
 for j in 2:
  var label=g.text3(site,board+Vector3(0,.15-.31*j,.076),[SITES[i][2],TIMES[k]][j],.0043 if j==0 else .0035,0.,Color("fff6de"))
  lettering(label,LOCAL[i] if j==0 else TIMES[k],2.77,.34 if j==0 else .23)
  label.visibility_range_end=32.
 # Raised pad and a separate pedestrian path through the court.
 b.box(Vector3(0,-.094,6),Vector3(13.,.20,28.),Color("ad825c") if k!=1 else Color("bd9369"))
 b.flush(site)
 if k==1:
  preload("res://krishna.gd").new().place(site)
 var hinge=Vector3(0,.74,.065) if k==1 else Vector3(0,0,5.18 if k==0 else 4.64)
 var width=[1.47,.626,1.58][k]
 for side in [-1,1]:
  var pivot=Node3D.new()
  site.add_child(pivot)
  pivot.position=hinge+Vector3.RIGHT*side*width
  pivot.name="Leaf"+str(side)
  b=preload("res://craft.gd").new()
  var h=1.88 if k==1 else 2.84
  var center=Vector3(-side*width*.5,h*.5,0)
  b.box(center,Vector3(width,h,.083),Color("562e20"))
  for row in 4:
   var p=center+Vector3.UP*h*(row-1.5)*.24
   b.box(p,Vector3(width*.81,h*.19,.11),Color("874927"))
   for dx in [-.34,.34]:b.egg(p+Vector3(width*dx,0,.063),Vector3.ONE*.033,Color("dfa54b"))
  b.flush(pivot)
 var gate=CollisionShape3D.new()
 gate.name="Gate"
 gate.shape=BoxShape3D.new()
 gate.shape.size=Vector3(2.*width,2.85,.13)
 gate.position=hinge+Vector3.UP*1.4
 site.get_node("Walls").add_child(gate)

static func opened(k,m):
 return (m>=300 and m<1200) if k==0 else ((m>=300 and m<690) or (m>=1020 and m<1200)) if k==1 else (m>=285 and m<1275)

const TEMPLE_HOURS=[330,660,1110]
const PUJA_MINUTES=17

static func service(k,m,day):
 # Monday is day one. Times are a fictional local December timetable.
 var hours=[[360,1020],TEMPLE_HOURS,[330,750,945,1095,1200]][k]
 if k==0 and day%7==0:hours=[345,420,540,630,1020]
 if k==2 and day%7==5:hours=[330,780,945,1095,1200]
 for h in hours:
  if m>=h and m<h+[38,PUJA_MINUTES,14][k]:return true
 return false

static func update(site,k,m,dt,raining,player=null):
 var on=opened(k,m)
 if site.get_meta("opened",-1)!=int(on):
  site.set_meta("opened",int(on))
  if k==1:site.get_node("Krishna").visible=on
 # A prayer can run past closing. Let anyone still inside leave before
 # latching the exit. The temple gate only encloses the inner sanctum.
 var door=on
 if not on and k!=1 and player!=null and site.global_position.distance_squared_to(player)<100.:
  var at=site.to_local(player)
  var gate=site.get_node("Walls/Gate").position.z
  var outside_margin=.65 if site.get_meta("door_open",false) else 0.
  door=absf(at.x)<5.25 and at.z> -5. and at.z<gate+outside_margin
 if site.get_meta("door_open",-1)!=int(door):
  site.set_meta("door_open",int(door))
  site.get_node("Walls/Gate").set_deferred("disabled",door)
 var lit=on and (m<435 or m>=1050)
 if k==1:
  var exposed=site.get_node("ExposedWicks")
  var burning=lit and not raining
  if exposed.visible!=burning:exposed.visible=burning
 if site.get_meta("lit",-1)!=int(lit):
  site.set_meta("lit",int(lit))
  for node in site.get_children():
   if node is Light3D or node.name in ["LampBloom","Lamplight","StarLanterns"]:node.visible=lit
 for side in [-1,1]:
  var leaf=site.get_node("Leaf"+str(side))
  var goal=side*1.56 if door else 0.
  leaf.rotation.y=move_toward(leaf.rotation.y,goal,dt*1.6) if dt>0 else goal
