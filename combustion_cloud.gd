extends RefCounted
# Shared 64 x 96 procedural opacity tile: wisps have turbulent interiors,
# soft edges and irregular silhouettes, not solid spheres or round discs.
static var cloud:ImageTexture
static func texture()->ImageTexture:
 if cloud:return cloud
 var n=FastNoiseLite.new()
 n.seed=16084
 n.frequency=.075
 n.fractal_octaves=3
 var img=Image.create_empty(64,96,false,Image.FORMAT_RGBA8)
 for y in 96:
  for x in 64:
   var v=(y-47.5)/48.
   var u=(x-31.5)/32.+.15*sin(v*4.2)
   var swirl=n.get_noise_2d(x,y)
   var body=clampf(1.-u*u-v*v+.23*swirl,0.,1.)
   var curls=clampf(.63+.53*n.get_noise_2d(x*1.7+36.,y*1.7-15.),.22,1.)
   img.set_pixel(x,y,Color(1.,1.,1.,body*body*curls))
 img.generate_mipmaps()
 cloud=ImageTexture.create_from_image(img)
 return cloud
