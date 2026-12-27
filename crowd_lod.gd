extends RefCounted
# Distance budgets use renderer ranges per camera, including mirror views.
# Keep the joint tree and its visibility, prop ownership and collision intact.
# The portrait, cap and small face parts change at the same head centre.
const Craft=preload("res://craft.gd")
const Portrait=preload("res://portrait.gd")
const Hair=preload("res://hair14.gd")
const CENTRE=Vector3(0.,.15,0.)
const BOUNDS=AABB(CENTRE-Vector3.ONE*.32,Vector3.ONE*.64)

static func reach(lod):
 if lod.get("safe"):return 7.5
 if lod.get("phone"):return 8.5
 return 14.

static func _head(b,p,compact):
 var dye=p.hair_color.lerp(Hair.FILM,.72*smoothstep(37.,79.,p.age))
 # Reuse the true jaw and crown profile. Under the hair the same curve
 # keeps the neck, ears, part and braid sockets aligned on child rigs too.
 var rows=[-.024+Portrait.CHIN[p.face],.004,.047,.10,.15,.193,.23,.264,.303,.323]
 var n=12 if compact else 16
 for y in rows:
  for j in n:
   var a=j*TAU/n
   var v=Portrait.scalp(p,y,a)
   b.vertices.append(v)
   var shade=Portrait._beard_mask(p,v.x,y,cos(a)) if p.beard>=4 else 0.
   b.colors.append(p.skin.lerp(dye,shade*(.44 if p.beard==4 else .91)))
 Hair._strip(b,0,rows.size(),n)
 # Keep even a bun with jasmine below the recovery triangle budget.
 var sides=5 if compact else 6
 var rows_eye=2 if compact else 3
 for side in [-1.,1.]:
  b.egg(Vector3(.116*side,.126,.002),Vector3(.025,.039,.026),p.skin,sides,rows_eye+1)
  b.egg(Vector3(.046*side,.15,-.147),Vector3(.02,.009,.008),p.eye_color.darkened(.22),sides,rows_eye)
  b.egg(Vector3(.046*side,.173,-.146),Vector3(.03,.005,.006),dye,sides,rows_eye)
  if p.glasses and not compact:
   var col=Portrait.GOLD if p.glasses==1 else Portrait.IRON
   var centre=Vector3(side*.054,.15,-.17)
   for j in 8:
    var a=TAU*j/8.
    var c=TAU*(j+1)/8.
    b.rod(centre+Vector3(.046*cos(a),.032*sin(a),0.),centre+Vector3(.046*cos(c),.032*sin(c),0.),.004,col,.004,4)
 b.egg(Vector3(0.,.114,-.151),Vector3(.019,.033,.023),p.skin,7,4)
 b.egg(Vector3(0.,.059,-.139),Vector3(.034,.006,.009),p.skin.darkened(.47),6,3)
 if p.beard and p.beard!=4:b.egg(Vector3(0.,.078,-.146),Vector3(.047,.011,.009),dye,8,3)
 if p.bindi:b.egg(Vector3(0.,.19,-.156),Vector3.ONE*.007,Color("9e3829"),5,3)
 if p.hair==Hair.BALD:return
 Hair._cap(b,p,dye,smoothstep(31.,67.,p.age)*.6,16 if compact else 20,6 if compact else 7)
 if p.hair==Hair.BUN:b.egg(Vector3(0.,.069,.146),Vector3(.078,.067,.07),dye,10,6)
 elif p.hair in [Hair.PART,Hair.WAVES,Hair.CURL,Hair.SWEEP]:
  var thick=.059 if p.hair==Hair.CURL else .043
  b.egg(Vector3(-.009,.267,-.087),Vector3(.112,thick,.064),dye,10,5)
 if p.flower:b.egg(Vector3(0.,.126,.146),Vector3(.085,.017,.026),Color("fff5dc"),9,4)

static func _end_at(node,reach_m,box):
 node.visibility_range_end=reach_m
 node.custom_aabb=box

static func install(m,lod):
 var limit=reach(lod)
 var p=m.profile
 var face=m.head.get_node("Portrait")
 _end_at(face,limit,BOUNDS)
 for detail in face.find_children("*","GeometryInstance3D",true,false):
  var local=detail.transform
  var parent=detail.get_parent()
  while parent!=face:
   local=parent.transform*local
   parent=parent.get_parent()
  _end_at(detail,limit,local.affine_inverse()*BOUNDS)
 var cap=m.head.get_node_or_null("Hair")
 if cap:
  _end_at(cap,limit,BOUNDS)
  # Preserve the long moving hair sections well beyond the face budget.
  if m.fringe:_end_at(m.fringe,limit,m.fringe.transform.affine_inverse()*BOUNDS)
 var b=Craft.new()
 b.anatomical=true
 _head(b,p,lod.get("safe"))
 var proxy=b.flush(m.head)
 proxy.name="DistantPortrait"
 proxy.transform=face.transform
 proxy.custom_aabb=BOUNDS
 proxy.visibility_range_begin=limit
 m.portrait_range=limit
 # Hand meshes have two flex targets, separate fingernails and knuckles.
 # Anchor the distance shape to the actual hand so hidden or replaced
 # grips keep their own visibility. Leave changeable footwear alone.
 for i in 2:
  var hand=m.hands[i]
  var side=2.*i-1.
  b.egg(Vector3(-.008*side,-.062,0.),Vector3(.025,.08,.042),p.skin,8,5)
  b.egg(Vector3(-.022*side,-.057,-.034),Vector3(.016,.036,.018),p.skin,6,4)
  var far_hand=b.flush(hand)
  far_hand.name="DistantHand"
  far_hand.custom_aabb=hand.get_aabb()
  far_hand.visibility_range_begin=limit
  hand.visibility_range_end=limit

# Only skip secondary acting. Pose, ground contacts, held objects and
# timetable remain live. Returning to view or entering reach is immediate.
static func detail_step(g,m,dt):
 if m==g.hero or not m.has("portrait_range"):return dt
 if m.get("ride_active",false) or m.has("chat_point") or m.has("street_exchange") or m.has("passing_ack") or m.get("replying",false) or not is_instance_valid(g.cam) or not g.cam.is_inside_tree():
  m.detail_debt=0.
  m.detail_far=false
  return dt
 var chest=m.root.global_position+Vector3.UP*m.root.scale.y
 var distance=g.cam.global_position.distance_squared_to(chest)
 var elapsed=dt+m.get("detail_debt",0.)
 var limit=m.portrait_range
 m.detail_far=distance>limit*limit
 if m.detail_far:
  var mobile=g.distance_lod.get("phone") or g.distance_lod.get("safe")
  var pressure=mobile and g.distance_lod.get("tier")
  var interval=.10 if pressure else (.066 if mobile else .05)
  if not g.cam.is_position_in_frustum(chest):interval=.20
  elif distance>900.:interval=.125
  # 6 or 12 equal steps can sum to just under 0.2 in floating point.
  # Keep the intended beat and include the last step in the sample.
  if elapsed+.000001<interval:
   m.detail_debt=elapsed
   return 0.
 m.detail_debt=0.
 return minf(elapsed,.25)
