from pathlib import Path
import sys
from hashlib import sha256
from scipy import ndimage as nd
import numpy as np
from PIL import Image
src=Path(sys.argv[1])
assert sha256(src.read_bytes()).hexdigest()=='37fb3530a73769b3ba6c1799434ce885535efc95ac354fadb9b3371525e6e3c7'
im=np.asarray(Image.open(src).convert('RGB'))
atlas=Image.new('RGBA',(192,192))
for i,(x1,y1,x2,y2) in enumerate([(57,62,574,554),(682,62,1200,556),(69,655,565,1154),(693,655,1194,1154)]):
    a=im[y1:y2,x1:x2,:].copy()
    ar=a.astype('int16')
    sat=np.ptp(ar,axis=2); low=np.min(ar,axis=2); hi=np.max(ar,axis=2)
    seed=((low < 61)&(hi<85))|((sat>27)&(ar[:,:,1]>ar[:,:,2]+9))
    yy,xx=np.ogrid[-3:4,-3:4]
    binary=nd.binary_closing(seed,structure=xx*xx+yy*yy<=9)
    labels,n=nd.label(binary)
    counts=np.bincount(labels.ravel()); counts[0]=0
    mask=nd.binary_fill_holes(labels==counts.argmax())
    mask=nd.binary_opening(mask,structure=np.ones((3,3))).astype('uint8')*255
    rgba=Image.fromarray(np.dstack([a,mask]),'RGBA')
    rgba=rgba.crop(rgba.getbbox()); rgba.thumbnail((83,88),Image.Resampling.LANCZOS)
    atlas.paste(rgba,(i%2*96+(96-rgba.width)//2,i//2*96+93-rgba.height))
out=Path(sys.argv[2])
atlas.save(out,optimize=True)
