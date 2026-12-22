extends RefCounted
# The noticeboard stays up between events. The pandal and its collisions
# are temporary. Never build the performers in the distant village.
const Calendar=preload("res://village_calendar.gd")
const Craft=preload("res://craft.gd")
const Hosts=preload("res://celebrants.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WOOD=Color("713e25")
const CREAM=Color("ffe4a8")
var root
var board
var line1
var line2
var posted=-1
var closing=0
var art=preload("res://festival_pandal.gd").new()
var water=preload("res://thanneer.gd").new()
var party
var host
var kind=""
var stroke=-1
var last_time=-1.
const PANDAL_HALF=Vector3(5.,1.78,4.)
const SHADE_HALF=Vector3(1.13,1.25,.62)

func sheltered(point):
 if not root or not root.is_visible_in_tree():return false
 var d=point-root.global_position
 if art.root and art.root.visible and absf(d.x)<PANDAL_HALF.x and absf(d.z)<PANDAL_HALF.z:return true
 d-=Calendar.WATER
 return water.level==2 and absf(d.x)<SHADE_HALF.x and absf(d.z)<SHADE_HALF.z

func add_roofs(cover):
 if not root or not root.is_visible_in_tree():return
 if art.root and art.root.visible:cover.add_box(root.global_transform,U*1.64,PANDAL_HALF)
 if water.level==2:cover.add_box(water.root.global_transform,U*1.12,SHADE_HALF)

func _text(p,y,size,text,ink):
 var label=Label3D.new()
 label.text=text
 label.modulate=ink
 label.font_size=56
 label.pixel_size=size/56.
 label.outline_size=0
 label.position=Vector3(0.,y,.07)
 label.visibility_range_end=24.
 p.add_child(label)
 return label

func _build(g,frame):
 root=Node3D.new()
 g.add_child(root)
 root.name="Kadavu maidan"
 root.transform=frame
 board=StaticBody3D.new()
 root.add_child(board)
 board.position=Calendar.SIGN
 board.collision_mask=0
 var b=Craft.new()
 for side in [-1.,1.]:
  var at=X*.96*side
  b.box(at+U*.99,Vector3(.09,2.06,.1),WOOD)
  for y in [.78,1.79]:b.rod(at+U*y,at+U*y+Z*.073,.019,Color("e8b14e"))
 b.box(U*1.284,Vector3(2.09,1.17,.10),WOOD)
 b.box(U*1.284+Z*.054,Vector3(1.85,1.03,.012),Color("1b443b"))
 b.box(U*1.96,Vector3(2.32,.11,.44),Color("a44025"))
 b.box(U*1.472+Z*.062,Vector3(1.56,.009,.007),CREAM)
 b.flush(board)
 var hit=CollisionShape3D.new()
 hit.shape=BoxShape3D.new()
 hit.shape.size=Vector3(2.09,2.,.14)
 hit.position=U
 board.add_child(hit)
 _text(board,1.625,.148,"KADAVU  •  MAIDAN",CREAM)
 line1=_text(board,1.273,.114,"",Color("fffaf1"))
 line2=_text(board,.981,.106,"",CREAM)
 water.build(g,root)

func _hide_party():
 if art.root:art.root.hide()
 if party:party.hide()
 stroke=-1

func _performers(g,event):
 if kind==event.kind:return
 if party:
  party.hide()
  party.queue_free()
 party=Node3D.new()
 root.add_child(party)
 host=Hosts.new()
 host.build(g,party,event.kind)
 # Separate capsule contacts allow the audience to pass between the hosts.
 var body=StaticBody3D.new()
 party.add_child(body)
 body.collision_layer=4
 body.collision_mask=0
 for m in host.actors:
  var hit=CollisionShape3D.new()
  hit.shape=CapsuleShape3D.new()
  hit.shape.radius=.34
  hit.shape.height=1.77
  hit.position=m.root.position+U*.88
  body.add_child(hit)
 party.visibility_changed.connect(func():body.collision_layer=4 if body.get_parent().is_visible_in_tree() else 0)
 kind=event.kind

func tick(g,frame,event,petals,level,t):
 var d=g.actor.position.distance_squared_to(frame.origin)
 if d>3600.:
  if root and root.visible:
   _hide_party()
   root.hide()
   board.collision_layer=0
  return
 if not root:_build(g,frame)
 if not root.visible:root.show()
 if board.collision_layer!=4:board.collision_layer=4
 if water.level!=level:water.update(level)
 if posted<g.day or (posted==g.day and g.mins>=closing):
  var next=Calendar.next(g.day,g.mins)
  posted=next.day
  closing=next.end
  line1.text="HARVEST FAIR" if next.kind=="fair" else "WEDDING RECEPTION"
  line2.text=Calendar.date(next.day)+"   "+Calendar.stamp(next.start)
 if event.is_empty():
  _hide_party()
  return
 if not art.root:art.build(g,root)
 art.root.show()
 art.show_stage(event.kind,event.stage,petals,g.atmosphere.night>.25 or g.raining)
 if d>1350.:
  if party:party.hide()
  return
 _performers(g,event)
 party.show()
 host.tick(g,0. if last_time<0. else clampf(t-last_time,0.,.12),event.stage,event.progress,t)
 last_time=t
 if event.kind=="fair" and event.stage=="main":
  var index=floori(t*4.)
  if stroke!=index:
   stroke=index
   if not g.muted and d<27.*27. and not g.contacts.emitters.is_empty():
    var key=["chenda_accent","chenda_stick","chenda_open","chenda_stick"][index%4]
    if not g.contacts.bank.has(key):g.contacts.bank[key]=sample(index%4)
    g.contacts.emit(g,key,frame*Vector3(-.55,1.1,-1.55),-9. if index%2==0 else -14.)

# Short drum transients with a skin pitch drop. Metal rings on the two
# cymbal contacts per second. Use the village's positional audio pool.
static func sample(beat:int):
 var rate=24000
 var n=7440
 var data=PackedByteArray()
 data.resize(2*n)
 var rng=RandomNumberGenerator.new()
 rng.seed=3430+beat
 var last=0.
 for i in n:
  var t=float(i)/rate
  var noise=rng.randf_range(-1.,1.)
  var f=[164.,292.,211.,298.][beat]
  var phase=TAU*f*(t+.003*(1.-exp(-74.*t)))
  var v=sin(phase)*.55*exp(-18.*t)+sin(phase*1.56)*.19*exp(-36.*t)
  v+=(noise-last)*.29*exp(-94.*t)
  if beat%2==0:
   v+=(.087*sin(16590.*t)+.056*sin(23123.*t)+.045*sin(10189.*t))*exp(-15.*t)
  data.encode_s16(i*2,int(clampf(v,-1.,1.)*25300.*minf(1.,t*4100.)*minf(1.,(n-i)/450.)))
  last=noise
 var sound=AudioStreamWAV.new()
 sound.format=AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate=rate
 sound.data=data
 return sound
