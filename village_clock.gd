extends RefCounted
# One clock per world. Tick from the same whole minute the HUD displays,
# even if a time jump happens between physics frames or while an actor is idle.
var minute=-1
var faces=[]

static func display_minute(t:float)->int:
 return posmod(floori(t),1440)

static func set_pair(hour,minute_hand,axis,t):
 var m=display_minute(t)
 hour.basis=Basis(axis,-TAU*(m%720)/720.)
 minute_hand.basis=Basis(axis,-TAU*(m%60)/60.)

func bind_face(hour,minute_hand,axis:Vector3,where:String):
 faces.append({"hour":hour,"hand":minute_hand,"axis":axis,"where":where})
 set_pair(hour,minute_hand,axis,maxi(minute,0))

func sync(t):
 var m=display_minute(t)
 if m==minute:return
 minute=m
 for i in range(faces.size()-1,-1,-1):
  var d=faces[i]
  if not is_instance_valid(d.hour) or not is_instance_valid(d.hand):
   faces.remove_at(i)
   continue
  set_pair(d.hour,d.hand,d.axis,m)
