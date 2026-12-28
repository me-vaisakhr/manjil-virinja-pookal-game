extends RefCounted
# Keep all of a building's finishes in the existing Craft batch. UV2.x
# selects the finish and y is the local floor datum, even on sloping lots.
# Roof planes use UV1 for clay courses and carry tag 1 in tiled_roof.gd.
enum { PLAIN, TILE, LIME, TEAK, RAIL, OXIDE, LATERITE, BRASS, IRON, SHEET, PLINTH, RIDGE }

# Safe iPhone mode fixes relief and water quality at zero for the session.
# Give the WebGL compiler that constant up front, so it can eliminate the
# unused parallax and screen trace branches on the first material draw.
# No variation across frames and no change to weather or surface maps.
static var phone_variants={}
static func for_profile(source:Shader)->Shader:
 if not OS.get_cmdline_user_args().has("--iphone-start"):return source
 if not phone_variants.has(source):
  var variant=Shader.new()
  variant.code="#define KADAVU_FIXED_DETAIL\n"+source.code
  phone_variants[source]=variant
 return phone_variants[source]

static func material():
 var mat=ShaderMaterial.new()
 mat.shader=for_profile(preload("res://building.gdshader"))
 mat.set_shader_parameter("clay",ImageTexture.create_from_image(preload("res://art/roof_tiles.res")))
 mat.set_shader_parameter("finish",ImageTexture.create_from_image(preload("res://art/finishes.res")))
 mat.set_shader_parameter("patina_map",ImageTexture.create_from_image(preload("res://art/patina.res")))
 return mat

# Centre each quad at the UV origin. The shader interpolates abs(UV)
# separately, giving the distance to each edge in metres. No extra vertex
# attributes, materials or tessellation. Rod meshes can contain shared
# cap vertices on the web path, so only pass uninterrupted quads here.
static func _edge_uv(c,start:int,end:int):
 for i in range(start,end,4):
  var a:Vector3=c.vertices[i]
  var b:Vector3=c.vertices[i+1]
  var d:Vector3=c.vertices[i+2]
  var e:Vector3=c.vertices[i+3]
  var w=.5*a.distance_to(b)
  var h=.5*b.distance_to(d)
  var w2=.5*d.distance_to(e)
  var h2=.5*e.distance_to(a)
  c.bend[i]=Vector2(-w,-h2)
  c.bend[i+1]=Vector2(w,-h)
  c.bend[i+2]=Vector2(w2,h)
  c.bend[i+3]=Vector2(-w2,h2)

# Only exterior faces get sill stains. Carry distance from the centre of
# the opening in half widths, and height relative to the sill in metres.
static func reveal(c,start:int,p:Vector3,r:Basis,half:float):
 for i in range(start,c.vertices.size()):
  if c.normals[i].dot(r.z)>.99:
   var local:Vector3=c.vertices[i]-p
   c.bend[i]=Vector2(local.dot(r.x)/half,local.y+.677)

static func mark(c,start:int,kind:int,floor_y:float=0.,edged:bool=true):
 var end=c.vertices.size()
 if end==start:return
 c.bend.resize(end)
 c.axis.resize(end)
 var tag=Vector2(kind,floor_y)
 for i in range(start,end):c.axis[i]=tag
 if edged and kind in [TEAK,RAIL,IRON,PLINTH] and (end-start)%4==0:_edge_uv(c,start,end)

# On a routed timber panel UV2.y is free. Bake the signed turning
# angle of the profile into it, ring by ring. A proud lip is positive,
# a recess is negative. Each bevel has four quads ordered outside-in.
static func routed(c,first:int,rings:int,front:Vector3):
 for side in 4:
  var slope=0.
  for j in rings+1:
   var k=first+16*j+4*side
   var previous=slope
   slope=0.
   if j<rings:
    var edge:Vector3=c.vertices[k+1]-c.vertices[k]
    var depth:Vector3=c.vertices[k+2]-c.vertices[k+1]
    var run=absf(depth.dot(front.cross(edge.normalized())))
    slope=atan2(depth.dot(front),run)
   var turn=clampf((previous-slope)*.84,-1.,1.)
   if j<rings:
    c.axis[k].y=turn
    c.axis[k+1].y=turn
   if j>0:
    c.axis[k-14].y=turn
    c.axis[k-13].y=turn

# Box dimensions are authored before rotation, hence a rail runs along
# the longest horizontal edge of the board even on a side wall.
static func board(c,p:Vector3,size:Vector3,tint:Color,r:Basis=Basis.IDENTITY):
 var start=c.vertices.size()
 c.box(p,size,tint,r)
 mark(c,start,RAIL if size.y<maxf(size.x,size.z) else TEAK)

static func wash(c,p:Vector3,size:Vector3,tint:Color,r:Basis=Basis.IDENTITY,floor_y=.34):
 var start=c.vertices.size()
 c.box(p,size,tint,r)
 mark(c,start,LIME,floor_y)
