# godot --headless --script res://art/bake_ripples.gd
# Periodic wind waves. Store the signed horizontal gradient, not height.
# Integer wave vectors wrap exactly. Filtering slopes before normalizing
# keeps the far bank still, even on a low resolution render target.
extends SceneTree
const SIZE=256

func _initialize():
 var rng=RandomNumberGenerator.new()
 rng.seed=75043
 var tile=Image.create(SIZE,SIZE,false,Image.FORMAT_RG8)
 var field=PackedVector2Array()
 field.resize(SIZE*SIZE)
 # Cross ripples and wind aligned facets. Use the chain rule to get both
 # components from the same wave. Precompute each possible phase once.
 for i in 128:
  var f=exp(rng.randf_range(log(4.),log(54.)))
  var ray=Vector2.DOWN.rotated(rng.randfn(.06,.49 if i<96 else 1.23))
  var vector=(ray*f).round()
  var slope=vector.normalized()*(.025 if i<96 else .013)
  var phase=rng.randf_range(0.,TAU)
  var values=PackedVector2Array()
  for n in SIZE:values.append(slope*cos(phase+TAU*n/SIZE))
  var dx=int(vector.x)
  var dy=int(vector.y)
  for y in SIZE:
   var k=y*SIZE
   for x in SIZE:field[k+x]+=values[(x*dx+y*dy)&255]
 for y in SIZE:
  for x in SIZE:
   var v=field[y*SIZE+x]
   tile.set_pixel(x,y,Color(.5+v.x,.5+v.y,0.))
 var err=tile.generate_mipmaps()
 if err==OK:err=ResourceSaver.save(tile,"res://art/ripples.res",ResourceSaver.FLAG_COMPRESS)
 quit(err)
