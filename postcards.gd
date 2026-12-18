extends RefCounted
# Desktop counterpart of web/gallery.js. Shared illustrations and gameplay tips.
const DURATION = 5.8
var slides: Array
var textures: Array[Texture2D] = []
var shade := GradientTexture2D.new()

func _init():
 slides = load("res://branding/postcards/features.json").data
 for slide in slides:
  var folder = "res://branding/" if slide.image == "chayakada" else "res://branding/postcards/"
  textures.append(load(folder + slide.image + ".webp"))
 shade.gradient = Gradient.new()
 shade.gradient.offsets = PackedFloat32Array([0.,0.46,1.])
 shade.gradient.colors = PackedColorArray([Color("0419190a"),Color("04191945"),Color("041919fc")])
 shade.fill_to = Vector2(0,1)

func picture(view, i, zoom, opacity):
 var tex = textures[i]
 var dims = tex.get_size()
 dims *= maxf(view.size.x/dims.x, view.size.y/dims.y)*zoom
 var corner = (view.size-dims)*Vector2(.68,.5)
 view.draw_texture_rect(tex,Rect2(corner,dims),false,Color(1,1,1,opacity))

func paint(view, seconds, progress, status):
 var idx = int(seconds / DURATION) % slides.size()
 var phase = fmod(seconds,DURATION)/DURATION
 picture(view,idx,1.+.045*phase,1.)
 var blend = smoothstep(.87,1.,phase)
 if blend>0.:picture(view,(idx+1)%slides.size(),1.,blend)
 view.draw_texture_rect(shade,Rect2(Vector2.ZERO,view.size),false)
 var scale_ui = minf(view.size.x/900.,view.size.y/900.)
 var w = view.size.x/scale_ui
 var h = view.size.y/scale_ui
 var x = w*.055
 view.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_ui)
 view.draw_texture_rect(view.LOGO,Rect2(x,45,252,168),false)
 var card = slides[idx]
 view.text_at(Vector2(x,h-412),"%02d   /   %02d     •     %s" % [idx+1,slides.size(),card.tag.to_upper()],21,view.GOLD,true)
 view.text_at(Vector2(x,h-317),card.title,72,view.CREAM,true)
 view.draw_multiline_string(view.font,Vector2(x,h-262),card.detail,HORIZONTAL_ALIGNMENT_LEFT,minf(w-2*x,600.),26,3,view.CREAM)
 view.text_at(Vector2(x,h-147),"[ %s ]   %s" % [card.key,card.action],22,view.GOLD,true)
 var span = w-2*x
 view.draw_rect(Rect2(x,h-92,span,5),Color("fff0cc44"))
 view.draw_rect(Rect2(x,h-92,span*progress,5),view.GOLD)
 view.draw_circle(Vector2(x+span*progress,h-89.5),7,view.GOLD)
 view.text_at(Vector2(x,h-43),status,22,view.CREAM,true)
 view.text_at(Vector2(w-x-75,h-43),"%d%%" % floori(progress*100),24,view.GOLD,true)
