extends RefCounted

# One set of chalk marks is used by both the 3D face and the editing surface.
# Keep only compact commands when nobody is close enough to read the board.
const Hand=preload("res://chalk_hand.gd")
const Hours=preload("res://school_hours.gd")
const BLACK=Color("161718")
const CHALK=[Color("f9f7ec"),Color("ffdc75"),Color("8dd3fe"),Color("ffa296")]
const MAX_MARKS=128
const MAX_POINTS=4200
const HEIGHT=352.
var size=Vector2(1000,HEIGHT)
var text=""
var marks=[]
var written=-1
var wiped=0.
var face:Sprite3D
var viewport:SubViewport
var strokes
var width=4.43
var title=""

class Surface extends Node2D:
 var board
 func _draw():board.paint(self)

func mount(root,at,angle,span,name):
 width=span.x
 title=name
 size.x=roundf(span.x/span.y*HEIGHT)
 face=Sprite3D.new()
 face.name="Slate • "+name
 face.position=at
 face.rotation.y=angle
 face.pixel_size=span.y/HEIGHT
 face.double_sided=false
 face.transparent=false
 face.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
 face.hide()
 root.add_child(face)

func distance_update(at):
 var d=at.distance_squared_to(face.global_position)
 if viewport:
  if d>16.*16.:
   face.hide()
   face.texture=null
   viewport.queue_free()
   viewport=null
   strokes=null
 elif d<12.*12.:
  viewport=SubViewport.new()
  viewport.disable_3d=true
  viewport.gui_disable_input=true
  viewport.size=Vector2i(size)
  viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
  face.add_child(viewport)
  strokes=Surface.new()
  strokes.board=self
  viewport.add_child(strokes)
  face.texture=viewport.get_texture()
  face.show()

func refresh():
 if viewport:
  strokes.queue_redraw()
  viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func lesson(value):
 if text==value:return
 text=value
 refresh()

func due_day():
 if written<0:return -1
 var d=written+1
 while not Hours.weekday(d):d+=1
 return d

func cleaned():
 marks=[]
 written=-1
 wiped=0.
 refresh()

func snapshot():
 if marks.is_empty():return {}
 # A clear command supersedes the previous strokes once the editor closes.
 var start=0
 for i in marks.size():
  if marks[i][0]=="clear":start=i
 return {"day":written,"marks":marks.slice(start)}

func restore(data):
 cleaned()
 if not data is Dictionary or not data.get("marks") is Array or not str(data.get("day","")).is_valid_float():return
 var count=0
 for row in data.marks.slice(0,MAX_MARKS):
  if not row is Array or row.is_empty():continue
  if row[0]=="clear":marks.append(["clear"]);continue
  if row.size()!=3 or not str(row[1]).is_valid_float() or not row[2] is Array:continue
  var ink=clampi(int(row[1]),0,CHALK.size()-1)
  var coords=row[2]
  if coords.size()<2 or coords.size()%2 or count+coords.size()>2*MAX_POINTS:continue
  var p=[]
  for v in coords:
   if not str(v).is_valid_float():break
   p.append(clampi(int(v),0,int(size.x) if p.size()%2==0 else int(HEIGHT)))
  if p.size()!=coords.size():continue
  var kind=row[0]
  if kind is String and (kind in ["draw","rub"] or (kind.begins_with("t:") and p.size()==2)):
   marks.append([kind.left(82),ink,p])
   count+=p.size()
 if not marks.is_empty():written=maxi(1,int(data.day))

func _line(c,line,mid_y,pt,ink):
 var scale=pt*minf(1.,(size.x-64.)/maxf(1.,Hand.measure(line,pt)))
 Hand.write(c,Vector2(.5*(size.x-Hand.measure(line,scale)),mid_y-scale*.5),line,scale,ink)

func _stroke(c,mark):
 var p=mark[2]
 var start=Vector2(p[0],p[1])
 var colour=CHALK[mark[1]]
 if mark[0].begins_with("t:"):
  var words=mark[0].substr(2)
  var pt=56.*minf(1.,(size.x-26.)/maxf(1.,Hand.measure(words,56.)))
  var span=Hand.measure(words,pt)
  start.x=clampf(start.x,10.,maxf(10.,size.x-span-10.))
  start.y=clampf(start.y-pt*.5,5.,HEIGHT-pt-5.)
  Hand.write(c,start,words,pt,colour)
  return
 var rub=mark[0]=="rub"
 var r=24. if rub else 2.42
 if rub:colour=BLACK
 var dots=PackedVector2Array()
 for j in range(0,p.size(),2):dots.append(Vector2(p[j],p[j+1]))
 if dots.size()>1:c.draw_polyline(dots,colour,2.*r,true)
 c.draw_circle(start,r,colour,true,-1.,true)
 c.draw_circle(dots[-1],r,colour,true,-1.,true)
 if rub:
  for j in range(1,dots.size()-1):
   c.draw_circle(dots[j],r,colour)

func paint(c):
 c.draw_rect(Rect2(Vector2.ZERO,size),BLACK)
 var start=-1
 for j in marks.size():
  if marks[j][0]=="clear":start=j
 if start<0 and text!="":
  var lines=text.split("\n")
  for i in lines.size():
   var height=72. if lines.size()<=2 else 53.
   var y=HEIGHT*.48+(i-(lines.size()-1)*.5)*height*1.29
   _line(c,lines[i],y,height,CHALK[1 if i==0 else 0])
 for i in range(start+1,marks.size()):_stroke(c,marks[i])
 if wiped>0.:
  var x=wiped*size.x
  c.draw_rect(Rect2(0,0,x,HEIGHT),BLACK)
  for i in 10:
   c.draw_rect(Rect2(x-12,i*35.2,12+sin(float(i)*7.)*6.,35.2),BLACK)
 # The fine streaks of a cloth remain visible on blank slate.
 for j in 36:
  var p=Vector2(fposmod(j*137.,size.x*.85),fposmod(j*54.7,HEIGHT))
  c.draw_line(p,p+Vector2(size.x*.15,2.*sin(j)),Color(1.,1.,.89,.021),.9+j%5,true)
