import numpy as np
from PIL import Image
import potrace

SRC='/downloads/image-62931c29.jpg'
a = np.asarray(Image.open(SRC).convert('L')).astype(float)
y0,y1,x0,x1 = 412,494,12,708
crop = a[y0:y1, x0:x1]
H,W = crop.shape
alpha = np.clip((crop-40)/60.0, 0, 1)
half = W//2
left = alpha[:, :half]; right = alpha[:, W-half:][:, ::-1]
sym = np.maximum(left, right)
alpha2 = np.concatenate([sym, sym[:, ::-1]], axis=1)
ny0, ny1 = 424-y0, 479-y0
nx0, nx1 = 268-x0, 452-x0
alpha2[ny0:ny1, nx0:nx1] = 0
img = Image.fromarray((alpha2*255).astype(np.uint8))
img.save('frame_mask.png')
img.resize((W*3,H*3), Image.LANCZOS).save('frame_mask3x.png')
# binary at 3x
big = np.asarray(img.resize((W*3,H*3), Image.LANCZOS)).astype(float)/255.0
bm = big > 0.42
print('coverage', bm.mean(), bm.shape)
bmp = potrace.Bitmap(bm)
path = bmp.trace(turdsize=6, alphamax=1.0, opttolerance=0.2)
def fmt(v): return ('%.2f'%v).rstrip('0').rstrip('.')
d=[]
for curve in path:
    s = curve.start_point
    d.append('M%s %s'%(fmt(s.x),fmt(s.y)))
    for seg in curve:
        if seg.is_corner:
            c=seg.c; e=seg.end_point
            d.append('L%s %sL%s %s'%(fmt(c.x),fmt(c.y),fmt(e.x),fmt(e.y)))
        else:
            c1,c2,e = seg.c1, seg.c2, seg.end_point
            d.append('C%s %s %s %s %s %s'%(fmt(c1.x),fmt(c1.y),fmt(c2.x),fmt(c2.y),fmt(e.x),fmt(e.y)))
    d.append('Z')
pathd=''.join(d)
print('path len', len(pathd), 'curves', len(list(path)))
svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><path d="%s" fill="#D9B66A" fill-rule="evenodd"/></svg>' % (W*3,H*3,W*3,H*3,pathd)
open('frame.svg','w').write(svg)
print('svg bytes', len(svg))
