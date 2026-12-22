extends RefCounted
# Use the same width and bumper positions as the vehicle collision checks.
# The patrol remembers one warning and at most one ticket per market day.
const Hull=preload("res://separation.gd")
const POLICE="market/constable"
const LIMIT=4.5 # m/s
const GRACE=4. # village minutes
const FINE=2
var day=-1
var warned_at=-1.
var cited=false
var danger=false
var signal_left=0.

func snapshot():
 return {"day":day,"warning":warned_at,"cited":cited,"danger":danger}

func restore(data):
 if not data is Dictionary:data={}
 day=int(data.get("day",-1))
 warned_at=clampf(float(data.get("warning",-1.)),-1.,1440.)
 cited=bool(data.get("cited",false))
 danger=bool(data.get("danger",false))
 signal_left=0.

static func _in_court(p:Vector3):
 return p.x>=-63. and p.x<=-42. and p.z>=-5.8 and p.z<=6.

func _threat(g,officer,porter,cart):
 if g.mode not in ["jeep","moto","drive"] or not g.board.is_empty():return false
 if absf(g.speed)<LIMIT or not _in_court(g.actor.position):return false
 var body
 var art
 var half:Vector2
 var offset=0.
 var blocker
 match g.mode:
  "moto":
   var bike=g.riding.active
   if not bike or bike.state!="ride":return false
   body=bike.art
   art=body
   half=Hull.SMALL[bike.kind]
   blocker=bike.blocker
  "drive":
   if not g.loan.active:return false
   body=g.loan.body
   art=g.loan.art
   half=g.loan.contact.half_size
   offset=g.loan.contact.offset
   blocker=g.loan.blocker
  "jeep":
   body=g.jeep
   art=body
   half=Hull.SMALL.jeep
   blocker=body
 if not _in_court(body.global_position):return false
 var forward=Hull.flat(art.global_basis.z).normalized()
 var side=Vector2(forward.y,-forward.x)
 var center=Hull.flat(body.global_position)+forward*offset
 var travel=forward*signf(g.speed)*minf(2.7,.35*absf(g.speed))
 var sweep=half+Vector2(0.,travel.length()*.5)
 # Only new contact in the swept path counts. A vehicle already alongside
 # the team or reversing away from it must be free to leave.
 for target in [porter.root,officer.root,cart]:
  if not target.is_visible_in_tree() or not _in_court(target.global_position):continue
  var q=Hull.flat(target.global_position)
  var u=Hull.flat(target.global_basis.x).normalized()
  var size=Vector2(1.02,2.68) if target==cart else Vector2(.305,.305)
  if Hull.overlaps(center,side,half,q,u,size):continue
  if Hull.overlaps(center+travel*.5,side,sweep,q,u,size):return _witness(g,officer,blocker)
 return false

func _witness(g,officer,blocker):
 if not officer.root.is_visible_in_tree():return false
 var delta=Hull.flat(g.actor.position-officer.root.global_position)
 if delta.length_squared()>121. or delta.dot(-Hull.flat(officer.root.global_basis.z))<=0.:return false
 var origin=officer.root.global_position+Vector3.UP*1.5
 var end=g.actor.position+Vector3.UP*(1.3 if g.mode=="moto" else .68)
 var ray=PhysicsRayQueryParameters3D.create(origin,end,1|2|4,[blocker.get_rid()])
 return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func tick(g,dt,officer,porter,cart)->bool:
 if day!=g.day:
  restore({"day":g.day})
 signal_left=maxf(0.,signal_left-dt)
 if dt<=0. or cited:return signal_left>0.
 var prior=danger
 danger=_threat(g,officer,porter,cart)
 if not danger or prior or (warned_at>=0. and g.mins-warned_at<GRACE):return signal_left>0.
 signal_left=2.4
 g.social.remember(POLICE,"disrupted",g.day,g.mins)
 if warned_at<0.:
  warned_at=g.mins
  g.message("Constable   ·   Slow down near the workers and oxen! Next time there's a fine.",4.)
 else:
  cited=true
  var paid=clampi(g.cash,0,FINE)
  g.cash-=paid
  var outcome="Rs %d fine paid."%paid if paid else "Fine waived."
  g.message("Constable   ·   Another close call. "+outcome,4.)
  g.save_game()
 return true
