from PIL import Image
import numpy as np
from scipy.ndimage import binary_dilation,distance_transform_edt
from pathlib import Path
import sys
im=Image.open(sys.argv[1]).convert('RGBA')
a=np.array(im)
for j in range(8):
 for i in range(8):
  tile=a[j*128:(j+1)*128,i*256:(i+1)*256]
  r,g,b=tile[:,:,:3].astype(float).transpose(2,0,1)
  mask=((r-g>12)&(b-g>12)&(b>r*.62)&(r>b*.62))
  mask=binary_dilation(mask,iterations=1)
  if (~mask).any():
   ind=distance_transform_edt(mask,return_distances=False,return_indices=True)
   tile[mask,:3]=tile[ind[0][mask],ind[1][mask],:3]
  else:tile[:,:,:3]=0
  tile[mask,3]=0
Image.fromarray(a).save(sys.argv[2],format='WEBP',lossless=True,method=6,exact=True)
print('Cleaned',Path(sys.argv[2]).stat().st_size, 'bytes')
