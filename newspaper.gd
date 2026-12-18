extends RefCounted
# One shared print for the bench, café, readers and hand-held copies.
const READER="Kadavu Daily\nJune 1984"
const WIDTH=.44
const HEIGHT=WIDTH*.7
const DURATION=4.7
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BENCH=Vector3(-4.91,.525,-.58)
static var print_texture:ImageTexture
static var news_mesh:ArrayMesh
var bench_copy
var carried
var burning
var elapsed=0.
var focus
var tongues=[]
var ash=[]
var light
var grip
var centre
var angle
var speaker
var crackle
var source=""
var in_hand=false

static func texture():
 if print_texture==null:
  var page=Image.new()
  var err=page.load_png_from_buffer(FileAccess.get_file_as_bytes("res://fleet/newsprint.kv"))
  if err!=OK:
   push_error("Missing or unreadable Kadavu Daily print")
   return null
  page.generate_mipmaps()
  print_texture=ImageTexture.create_from_image(page)
 return print_texture

static func sheet():
 if news_mesh!=null:return news_mesh
 var points=PackedVector3Array()
 var normals=PackedVector3Array()
 var uv=PackedVector2Array()
 var ids=PackedInt32Array()
 # Three separate leaves. A shallow gutter, curled corner and staggered
 # page edges cast small shadows while keeping real print across the fold.
 const NX=24
 const NY=16
 for page in 3:
  for iy in NY+1:
   for ix in NX+1:
    var u=float(ix)/NX
    var v=float(iy)/NY
    var fold=absf(2.*u-1.)
    var curl=pow(maxf(0.,(u+v-1.68)/.32),2.)*.023
    var z=sin(fold*PI)*.006+curl*(1.-page*.24)+.001*sin(u*20.+v*4.)-.0026*page
    var a=points.size()
    points.append(Vector3((u-.5)*WIDTH+.0011*page,(.5-v)*HEIGHT-.0016*page,z))
    normals.append(Z)
    uv.append(Vector2(u,v))
    if ix<NX and iy<NY:
     var down=a+NX+1
     ids.append_array(PackedInt32Array([a,a+1,down,down,a+1,down+1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=ids
 news_mesh=ArrayMesh.new()
 news_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=texture()
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 mat.roughness=.97
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 news_mesh.surface_set_material(0,mat)
 return news_mesh

static func copy(parent,at=Vector3.ZERO,scale0=1.,basis=Basis.IDENTITY):
 var n=MeshInstance3D.new()
 n.mesh=sheet()
 n.name="KadavuDaily"
 parent.add_child(n)
 n.transform=Transform3D(basis.scaled_local(Vector3.ONE*scale0),at)
 n.visibility_range_end=30.
 return n

func setup(g):
 bench_copy=copy(g,BENCH,1.,Basis(Y,1.47)*Basis(X,-PI*.5))
 carried=copy(g)
 carried.hide()

func count(g):
 return int(g.stock.get("paper",0))

func available(g):
 return int(g.flags.get("edition_taken",0))!=g.day

func hint(g,key,default_hint):
 if key=="Paper":return default_hint if available(g) else "Sit on the bench"
 if count(g)>0 and source=="" and (key=="Kitchen" or g.flags.get("lamp",false)):
  return default_hint+"     J   Read or burn paper"
 return default_hint

func bench(g):
 if not available(g):
  g.sit_tea()
  return
 in_hand=false
 g.menu(READER,[["Sit on the bench",g.sit_tea],["Take the paper",_take.bind(g)],["Fold it",g.stay]])
 g.speak_time=0.

func _take(g):
 if not available(g):return
 if count(g)>=999:
  g.message("Your bag is full.")
  return
 g.stock["paper"]=count(g)+1
 g.flags["edition_taken"]=g.day
 bench_copy.hide()
 g.finished("J   Read the paper. At the stove or a lit lamp, J also lets you burn it.")

func _flame(g):
 if g.mode!="foot" or not g.board.is_empty() or g.swimming.wet:return ""
 var p=g.actor.position
 var stove=g.stove_flame.global_position
 var lamp=g.lamp_flame.global_position
 p.y=stove.y
 if g.inside(p) and p.distance_to(stove)<1.85:return "stove"
 p.y=lamp.y
 if not g.inside(p) and g.flags.get("lamp",false) and p.distance_to(lamp)<1.4:return "lamp"
 return ""

func read(g):
 if source!="":
  g.message("The paper is still burning.")
  return
 if count(g)==0:
  g.message("Find a newspaper on the bench outside Rajan’s tea shop." if available(g) else "Buy a paper at the grocery for ₹1 or wait for tomorrow’s copy.")
  return
 var options=[["Fold the paper",g.stay]]
 var fire=_flame(g)
 if fire!="":options.append(["Burn one at the "+fire,_ignite.bind(g,fire)])
 in_hand=true
 g.menu(READER,options)
 g.speak_time=0.

func reading(g):
 return g.dialogue==READER

func action_area(h,i):
 var w=clampf((h.size.x-64.)/h.g.actions.size(),120.,292.)
 return Rect2(h.size.x*.5+(i-.5*h.g.actions.size())*w+4.,h.size.y-69.,w-8.,46.)

func draw(h):
 var g=h.g
 if not reading(g) or g.playback.opened or g.wardrobe!=null:return false
 h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("121912ce"))
 var r=minf((h.size.x-54.)/1200.,(h.size.y-132.)/840.)
 var dims=Vector2(1200,840)*r
 var at=((h.size-dims-Vector2(0,98))*.5).round()
 h.draw_rect(Rect2(at+Vector2(6,9),dims),Color("0b100cac"))
 h.draw_rect(Rect2(at+Vector2(-3,4),dims),Color("b4ac94"))
 h.draw_texture_rect(texture(),Rect2(at,dims),false)
 var cue="Esc    Leave the paper on the bench"
 if in_hand:cue="Esc    Fold     •     %d in your bag     •     J near the home stove or a lit lamp to burn one"%count(g)
 h.line_text(h.size.x*.5,h.size.y-83,cue,16,h.white,null,true)
 for i in g.actions.size():
  var rect=action_area(h,i)
  var over=rect.has_point(h.get_local_mouse_position())
  h.box(rect,h.gold if over else h.ink,8)
  h.line_text(rect.get_center().x,rect.position.y+30,str(i+1)+"    "+g.actions[i][0],19,h.ink if over else h.white,null,true)
 return true

func _ignite(g,fire):
 # Check again at the moment of use. Merely opening the menu never spends a copy.
 if source!="" or count(g)<=0 or fire=="" or _flame(g)!=fire:return
 g.stock.paper=count(g)-1
 source=fire
 elapsed=0.
 focus=g.actor.position
 carried.hide()
 burning=copy(g)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://newsprint_burn.gdshader")
 mat.set_shader_parameter("newspaper",texture())
 mat.set_shader_parameter("spread",-.2)
 burning.material_override=mat
 var side=Basis(Y,PI*.5 if source=="lamp" else 0.)
 burning.basis=side*Basis(X,.39)*Basis(Z,.07)
 var pivot=g.lamp_flame.global_position if source=="lamp" else g.stove_flame.global_position+Vector3(.18,0.,.086)
 burning.position=pivot+Y*.064+burning.basis*Vector3(.22,.154,0.)
 centre=burning.position
 angle=burning.basis
 _effects()
 _hand(g.hero.profile.skin)
 _sound()
 g.left=0.
 g.save_game()

# Pinch the last dry corner, thumb on the front, fingers behind the page.
# This foreground hand is shown only during the close-up.
func _hand(skin):
 var c=preload("res://craft.gd").new()
 c.anatomical=true
 var wrist=Vector3(.316,.028,.058)
 c.rod(wrist,Vector3(.504,-.096,.342),.033,skin,.051,14)
 c.egg(wrist,Vector3(.037,.037,.04),skin,12,8)
 c.egg(Vector3(.271,.071,.011),Vector3(.055,.049,.03),skin,14,9)
 for i in 4:
  var base=Vector3(.252,.108-.02*i,-.002)
  var joint=base+Vector3(-.028,.009,-.021)
  var tip=joint+Vector3(-.034+.004*i,.004,-.003)
  c.rod(base,joint,.012,skin,.010,10)
  c.egg(joint,Vector3.ONE*.011,skin)
  c.rod(joint,tip,.011,skin,.009,10)
  c.egg(tip,Vector3.ONE*.009,skin)
 c.rod(Vector3(.295,.053,.036),Vector3(.232,.086,.039),.025,skin,.015,12)
 c.egg(Vector3(.232,.086,.039),Vector3.ONE*.016,skin)
 c.rod(Vector3(.232,.086,.039),Vector3(.199,.101,.022),.015,skin,.013,12)
 c.egg(Vector3(.199,.101,.022),Vector3(.016,.013,.014),skin,12,8)
 c.egg(Vector3(.202,.104,.033),Vector3(.009,.007,.004),skin.lightened(.21),10,6)
 grip=c.flush(burning)
 grip.hide()

# Short, seeded transients over a low filtered rush. Uses its own emitter
# so a fire never stops the current voice or changes a gameplay RNG stream.
func _sound():
 if crackle==null:
  crackle=AudioStreamWAV.new()
  crackle.format=AudioStreamWAV.FORMAT_16_BITS
  crackle.mix_rate=16000
  var data=PackedByteArray()
  var n=int(DURATION*crackle.mix_rate)
  data.resize(2*n)
  var rng=RandomNumberGenerator.new()
  rng.seed=19840601
  var pulse=0.
  var low=0.
  for i in n:
   var u=float(i)/n
   var sample=rng.randf_range(-1.,1.)
   low=lerpf(low,sample,.11)
   pulse=0.72 if rng.randf()<.00079 else pulse*.987
   var amp=smoothstep(.042,.14,u)*(1.-smoothstep(.78,.953,u))
   data.encode_s16(i*2,int(18000.*amp*(.47*low+pulse*sample)))
  crackle.data=data
 speaker=AudioStreamPlayer3D.new()
 burning.add_child(speaker)
 var bus=preload("res://road_voice.gd").BUS
 if AudioServer.get_bus_index(bus)>=0:speaker.bus=bus
 speaker.volume_db=-7.
 speaker.stream=crackle
 speaker.unit_size=1.1
 speaker.max_distance=12.
 speaker.play()

func _effects():
 var c=preload("res://craft.gd").new()
 c.rod(Vector3.ZERO,Vector3(.006,.07,0),.015,Color("f65f13"),.001,5)
 c.rod(Z*.009,Y*.044+Z*.01,.012,Color("ffce46"),.001,5)
 c.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var flame=c.flush(burning)
 for i in 13:
  var tip=flame if i==0 else flame.duplicate()
  if i>0:burning.add_child(tip)
  tip.hide()
  tongues.append(tip)
 c.box(Vector3.ZERO,Vector3(.004,.008,.002),Color("ff9a26"))
 var spark=c.flush(burning)
 for i in 21:
  var flake=spark if i==0 else spark.duplicate()
  if i>0:burning.add_child(flake)
  flake.hide()
  ash.append(flake)
 light=OmniLight3D.new()
 light.light_color=Color("ff842a")
 light.omni_range=1.08
 burning.add_child(light)

func _edge(dist,a):
 return Vector3(-.22+dist*.44*cos(a),-.154+dist*.44*sin(a),.037)

func _burn(g,dt):
 elapsed+=dt
 if elapsed>=DURATION:
  burning.queue_free()
  burning=null
  tongues.clear()
  ash.clear()
  light=null
  grip=null
  speaker=null
  source=""
  return
 var t=elapsed/DURATION
 speaker.volume_db=-80. if g.muted else -7.
 speaker.stream_paused=g.muted
 # Touch the low corner to the flame, then let the charred sheet fall.
 var approach=1.-smoothstep(0.,.082,t)
 var drop=smoothstep(.72,.96,t)
 var slip=smoothstep(.626,.726,t)
 burning.position=centre+Y*(.063*approach-.208*drop)
 burning.basis=angle*Basis(Z,.018*sin(6.*elapsed)-.36*drop)*Basis(X,.58*drop)
 grip.position=Vector3(.37,-.15,.19)*slip
 grip.hide()
 var dist=lerpf(-.12,1.34,t)
 burning.material_override.set_shader_parameter("spread",dist)
 burning.material_override.set_shader_parameter("seconds",elapsed)
 var first=acos(clampf(1./maxf(dist,.01),0.,1.))
 var last=asin(clampf(.7/maxf(dist,.01),0.,1.))
 var strength=smoothstep(.045,.13,t)*(1.-smoothstep(.83,.94,t))
 var up=burning.basis.inverse()*Y
 light.position=_edge(dist,(first+last)*.5)+Z*.09
 light.light_energy=strength*(.8+.17*sin(elapsed*27.))
 for i in tongues.size():
  var tip=tongues[i]
  var a=lerpf(first,last,(i+.5)/tongues.size())
  var p=_edge(dist+.009*sin(21.*elapsed+i),a)
  tip.visible=strength>.01 and absf(p.x)<.229 and absf(p.y)<.16
  tip.position=p
  var wave=sin(18.*elapsed+4.*i)
  tip.rotation=Vector3(-.4,.09,.21*wave)
  tip.scale=Vector3(1.,1.21+wave*.56,1.)*maxf(.001,strength)
 for i in ash.size():
  var flake=ash[i]
  var life=fposmod(elapsed*1.77+i*.618,1.)
  flake.position=_edge(maxf(0.,dist-.18*life),lerpf(first,last,fposmod(i*.42,1.)))+up*life*.24+X*(life*.062*sin(6.*life+i))
  flake.visible=strength>.03
  flake.rotation.z=life*8.+i
  flake.scale=Vector3.ONE*maxf(.001,strength*(1.-life))
 # A close-up while stationary. Walking away releases the view immediately.
 if g.mode=="foot" and focus.distance_to(g.actor.position)<.17:
  g.hero.root.hide()
  grip.visible=slip<1.
  var target=burning.position
  var side=Basis(Y,PI*.5 if source=="lamp" else 0.)
  g.cam.position=target+side*Vector3(.085,.09,.635)
  g.cam.look_at(target)

func tick(g,dt):
 bench_copy.visible=available(g)
 carried.visible=(count(g)>0 and source=="" and g.mode=="foot" and g.board.is_empty()
  and not g.swimming.wet and g.hero.hands[0].is_visible_in_tree()
  and not g.groves.holding and not g.cafe.locked() and not g.chaya.active
  and not g.well.busy and not g.village_dog.petting and g.fauna.handling.is_empty()
  and g.paddy.action.is_empty())
 if carried.visible:
  var hand=g.hero.hands[0].global_transform
  carried.global_transform=hand*Transform3D((Basis(Y,-1.35)*Basis(Z,-.21)).scaled_local(Vector3.ONE*.51),Vector3(-.022,-.088,-.052))
 if source!="":_burn(g,dt)
