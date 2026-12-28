extends "res://school_distance.gd"

# The same jointed school models can follow a household's walking schedule.
# The slots are sparse and indexed by pupil, independent of campus residents.
const School=preload("res://school_cast.gd")
var people=[]
var active={}
var lab_light=0
var built=0

func _init():
 people.resize(School.PUPILS)

func prepare(g,a,p):
 var started=Time.get_ticks_usec()
 var m=build(g,p)
 g.school.people._sanji(m,a.variant)
 m.pedestrian=true
 m.grounded=[null,null]
 m.root.name="Family · "+a.who
 m.root.show()
 people[a.pupil]=m
 active[a.pupil]=a
 a.m=m
 a.last=-1.
 lab_light+=1
 built+=1
 peak_us=maxi(peak_us,Time.get_ticks_usec()-started)

func tick(g):
 if active.is_empty() or frame==Engine.get_process_frames():return
 # Passers-by cross the 5 m threshold. Reserve uncached close-ups for
 # approaches from either side of the camera, with room to back away.
 update(g,self,false,3.5,5.5,2)
 for id in active:active[id].m=people[id]

func release(id):
 if pending.get("id",-1)==id:_cancel()
 # Both bodies share the root that Households is about to free.
 if not compact.erase(id):lab_light-=1
 people[id]=null
 active.erase(id)
