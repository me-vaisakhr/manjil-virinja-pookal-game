extends RefCounted
# The original cargo is part of each coachbuilder's model. Replacement
# loads share the same 2 x 3 m deck and a single mesh per filling level.
const Craft=preload("res://craft.gd")
const NATIVE={"goods":"rice","classic":"pepper","lorry":"produce"}
const EXTRA=["bricks","timber","sand"]
const KG={"bricks":3650.,"timber":2720.,"sand":4100.}
const TIES={"lorry":[262914,46020,74388],"goods":[373224,46200,92592],"classic":[173886,35688,58152]}
const DECK=.452
static var meshes={}

static func options(model):
 return [NATIVE[model]]+EXTRA+["empty"]

static func payload(model,kind):
 if kind=="empty":return 0.
 return KG.get(kind,preload("res://road_dynamics.gd").CHASSIS[model][1])

# Preserve the factory indices for livery masks and movable cab parts.
# Enamel can supply a new source mesh, including while previewing a load.
static func bed(art,key,bare):
 art.set_meta(&"bare_bed",bare)
 for path in ["Body/paint","DistanceShell"]:
  var part=art.get_node_or_null(path)
  if not part:continue
  var source=part.mesh
  if source.has_meta(&"bare"):
   if not bare:
    part.mesh=part.get_meta(&"laden")
    # A later paint eviction must also release this old cargo variant.
    part.remove_meta(&"laden")
   continue
  if not bare:continue
  if not source.has_meta(&"unladen"):
   var a=source.surface_get_arrays(0)
   var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   if path=="Body/paint":
    var span=TIES[key]
    if ids.size()!=span[0] and not source.has_meta("tie_range"):continue
    var ties=source.get_meta("tie_range",Vector2i(span[1],span[2]))
    for i in range(ties.x,ties.y):ids[i]=0
   else:
    # The distant mesh combines paint, fabric and chassis. Strip the
    # load above the sideboards and inside the bed, keeping the cab.
    var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
    var end=0
    for i in range(0,ids.size(),3):
     var p=(v[ids[i]]+v[ids[i+1]]+v[ids[i+2]])/3.
     if p.z<.59 and (p.y>1.395 or (p.z> -2.43 and p.y>.54 and absf(p.x)<.99)):continue
     for j in 3:ids[end+j]=ids[i+j]
     end+=3
    ids.resize(end)
   a[Mesh.ARRAY_INDEX]=ids
   var mesh=ArrayMesh.new()
   mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   mesh.surface_set_material(0,source.surface_get_material(0))
   if source.has_meta("source_triangles"):mesh.set_meta("source_triangles",source.get_meta("source_triangles"))
   mesh.set_meta(&"bare",true)
   source.set_meta(&"unladen",mesh)
  part.set_meta(&"laden",source)
  part.mesh=source.get_meta(&"unladen")

static func show_load(art,kind,level):
 var node=art.get_node_or_null("Body/Freight")
 if level==0 or not kind in EXTRA:
  if node:node.hide()
  return
 var key=kind+str(level)
 if not meshes.has(key):
  var b=Craft.new()
  match kind:
   "bricks":_bricks(b,level)
   "timber":_timber(b,level)
   "sand":_sand(b,level)
  var batch=Node3D.new()
  meshes[key]=b.flush(batch).mesh
  batch.free()
 if not node:
  node=MeshInstance3D.new()
  node.name="Freight"
  node.visibility_range_end=235.
  art.get_node("Body").add_child(node)
 node.mesh=meshes[key]
 node.show()

static func _ties(b,x,top):
 for z in [-1.93,-.1]:
  var rope=Color("8c622e")
  for side in [-1.,1.]:
   var knot=Vector3(side*1.03,1.4,z)
   b.rod(knot,Vector3(side*x,top,z),.022,rope,-1.,6)
   b.rod(knot,knot+Vector3(side*.07,-.35,.06),.022,rope,-1.,6)
   b.rod(knot-Vector3(0,0,.055),knot+Vector3(0,0,.055),.046,Color("b7955d"))
  b.rod(Vector3(x,top,z),Vector3(-x,top,z),.022,rope,-1.,6)

static func _timber(b,level):
 var bark=["60422c","47322a","735139","51372a","704430"]
 for row in level:
  var count=6-row
  for i in count:
   var id=i+row*7
   var p=Vector3((i-(count-1)*.5)*.32,DECK+.157+row*.277,-2.42+.041*sin(id*13.))
   var q=Vector3(p.x,p.y,.43+.048*cos(id*5.))
   b.rod(p,q,.157,Color(bark[id%5]),.149,10)
   for end in [p,q]:
    var v=Vector3.FORWARD*.004 if end==p else Vector3.BACK*.004
    b.rod(end,end+v,.137,Color("d5a16a"),-1.,10)
    b.rod(end+v,end+v*2.,.099,Color("b37644"),-1.,10)
    b.rod(end+v*2.,end+v*3.,.077,Color("c98d56"),-1.,9)
    var radial=Vector3(cos(id*2.),sin(id*2.),0.)
    b.rod(end+v*4.+radial*.04,end+v*4.+radial*.134,.003,Color("663a24"),.009,4)
 if level==5:_ties(b,.23,DECK+.32+.277*4)

static func _bricks(b,level):
 var shades=["ae5031","bc5131","b94c2b","cb6942","9c4028","cf5837","b45638"]
 var rows=level*3
 # Only the outer faces and upper course need brick detail.
 b.box(Vector3(0,DECK+rows*.047,-.99),Vector3(1.93,rows*.094-.018,2.88),Color("683426"))
 for row in rows:
  var y=DECK+.047+row*.094
  var last=row==rows-1
  var along=row%2==0
  var nx=8 if along else 16
  var nz=24 if along else 12
  var dx=1.97/nx
  var dz=2.92/nz
  for i in nx:
   for j in nz:
    if not last and i>0 and i<nx-1 and j>0 and j<nz-1:continue
    var c=Color(shades[(i*17+j*13+row*5+i*j)%shades.size()])
    var p=Vector3((i+.5)*dx-.985,y,(j+.5)*dz-2.45)
    if last:
     b.box(p,Vector3(dx-.007,.087,dz-.007),c)
    else:
     var u=Vector3((dx-.007)*.5,0,0)
     var v=Vector3.UP*.0435
     var w=Vector3(0,0,(dz-.007)*.5)
     if i==0:b.face(p-u-v-w,p-u-v+w,p-u+v+w,p-u+v-w,c)
     if i==nx-1:b.face(p+u-v+w,p+u-v-w,p+u+v-w,p+u+v+w,c)
     if j==0:b.face(p+u-v-w,p-u-v-w,p-u+v-w,p+u+v-w,c)
     if j==nz-1:b.face(p-u-v+w,p+u-v+w,p+u+v+w,p-u+v+w,c)
 if level==5:_ties(b,.99,DECK+rows*.094+.012)

static var grains:Texture2D
static func _sand_height(x,z):
 var base=(1.-x*x)*(1.-z*z)
 return base*(.62-.084*x+.073*z+.035*sin(x*6.+z*3.)+.054*cos(z*5.-x))

static func _sand(b,level):
 if not grains:
  var noise=RandomNumberGenerator.new()
  noise.seed=481
  var img=Image.create(128,128,false,Image.FORMAT_L8)
  for x in 128:
   for y in 128:
    var value=noise.randf_range(.67,1.)
    img.set_pixel(x,y,Color(value,value,value))
  img.generate_mipmaps()
  grains=ImageTexture.create_from_image(img)
 b.material.uv1_triplanar=true
 b.material.uv1_scale=Vector3.ONE*1.6
 b.material.albedo_texture=grains
 var fill=level*.2
 var rim=DECK+fill*.82
 b.box(Vector3(0,(rim+DECK)*.5,-.985),Vector3(1.98,rim-DECK,2.94),Color("b78348"))
 var prev=[]
 for j in 25:
  var line=[]
  for i in 17:
   var x=(i-8)/8.
   var z=(j-12)/12.
   var p=Vector3(x*.99,rim+fill*_sand_height(x,z),z*1.47-.985)
   line.append(p)
   if i and j:
    var tone=Color("b58146").lerp(Color("cc995d"),.43+.16*sin(i*5.+j*14.))
    b.face(prev[i-1],line[i-1],p,prev[i],tone)
    for n in range(b.vertices.size()-4,b.vertices.size()):
     var u=b.vertices[n].x/.99
     var v=(b.vertices[n].z+.985)/1.47
     var dx=(_sand_height(u+.02,v)-_sand_height(u-.02,v))/.0396
     var dz=(_sand_height(u,v+.02)-_sand_height(u,v-.02))/.0588
     b.normals[n]=Vector3(-dx*fill,1.,-dz*fill).normalized()
  prev=line
