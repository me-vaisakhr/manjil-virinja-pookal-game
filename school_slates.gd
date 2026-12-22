extends RefCounted

const Rooms=preload("res://campus_rooms.gd")
const Editor=preload("res://chalk_editor.gd")
const OFFICE=5
const STAFF=6
var boards=[]
var pending={}
var index=-1

func setup(g):
 boards=g.school.rooms.boards.duplicate()
 boards.append(g.office_slate)
 boards.append(g.school.rooms.duty)
 restore(pending)
 pending={}

func snapshot():
 var out={}
 for i in boards.size():
  if boards[i].marks.size():out[str(i)]=boards[i].snapshot()
 return out

func restore(data):
 if not data is Dictionary:return
 if boards.is_empty():
  pending=data
  return
 for i in boards.size():boards[i].restore(data.get(str(i),{}))

func tick(g):
 for i in boards.size():
  var b=boards[i]
  b.distance_update(g.pos)
  if b.written<0 or b.written>=g.day:continue
  # A class actually in view runs the duster animation when its teacher
  # arrives. Resolve missed mornings even after a sleep, save or weekend.
  var due=b.due_day()
  if g.day>due or (g.day==due and (g.mins>=610. or (g.mins>=565. and (i>=OFFICE or not g.school.nearby)))):
   b.cleaned()

func prompt(g):
 index=-1
 if boards.is_empty() or g.mode!="foot" or not g.board.is_empty() or g.school.playing:return
 var p=g.pos
 if p.z< -52.87 or p.z> -31. or p.x< -50. or p.x> -8. or p.y>2.35:return
 if p.z< -50.98:
  for r in OFFICE:
   if absf(p.x-Rooms.center_x(r))<2.33:
    index=r
    break
 elif p.z> -32.87 and absf(p.x-Rooms.STAFF_X)<1.52:index=STAFF
 if index<0:return
 if boards[index].wiped>0.:
  g.active="Closed"
  g.prompt="The teacher is cleaning the board"
 else:
  g.active="Chalk"
  g.prompt="Write or rub the blackboard"

func open(g,i):
 if g.slate_editor or i<0 or i>=boards.size() or boards[i].wiped>0.:return
 g.slate_editor=Editor.new()
 g.slate_editor.begin(g,i,boards[i])
