"""Paint ten original, static orbit horizons. A single atlas keeps arena scenery off the physics thread."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

CELL = 320
PALETTES = ((64,166,150),(198,104,63),(104,154,201),(109,160,83),(66,147,180),(175,141,68),(143,104,185),(109,98,166),(156,119,86),(93,141,167))


def cloud(rng, size):
    total = np.zeros((size, size))
    for n, weight in ((4,.38),(9,.27),(19,.19),(38,.10),(77,.06)):
        tile = Image.fromarray(rng.integers(0,255,(n,n),dtype=np.uint8))
        total += np.asarray(tile.resize((size,size),Image.Resampling.BICUBIC))/255*weight
    return total


def orbit(index):
    rng = np.random.default_rng(60171+index)
    y,x=np.mgrid[0:CELL,0:CELL]/CELL
    color=np.array(PALETTES[index])
    mist=cloud(rng,CELL)
    angle=index*.67+.32
    ribbon=np.exp(-((x-.5)*np.cos(angle)+(y-.35)*np.sin(angle)+.16*(mist-.5))**2/.044)
    center=np.minimum(1, ((x-.5)**2+(y-.5)**2)*6+.14)
    image=np.array([4,11,21])+color[None,None,:]*((.02+.38*np.maximum(0,mist-.24)*ribbon)*center)[:,:,None]
    px,py=((.19,.13),(.89,.22),(.77,.07),(.09,.32),(.89,.12),(.15,.10),(.83,.18),(.11,.12),(.91,.33),(.79,.09))[index]
    radius=.10+.022*(index%4)
    dx=(x-px)/radius; dy=(y-py)/radius; dist=dx*dx+dy*dy
    dz=np.sqrt(np.maximum(0,1-dist))
    light=np.maximum(0,dx*-.72+dy*-.58+dz*.1)
    rock=.15+.85*mist+.15*np.sin(44*dy+mist*12)
    planet=np.array([5,13,24])+color[None,None,:]*(light*rock*.52)[:,:,None]
    image=np.where((dist<1)[:,:,None],planet,image)
    rim=np.exp(-((np.sqrt(dist)-1)/.036)**2)*np.maximum(0,(-dx-dy)*.62)
    image+=rim[:,:,None]*color*.50
    im=Image.fromarray(np.clip(image,0,255).astype(np.uint8))
    draw=ImageDraw.Draw(im)
    for _ in range(175):
        a,b=rng.integers(CELL,size=2)
        if dist[b,a]<1:continue
        v=int(rng.integers(27,91))
        draw.point((a,b),fill=(v,int(v*1.14),int(v*1.28)))
        if v>88:
            draw.line((a-2,b,a+2,b),fill=(v//2,v//2,v//2+8))
            draw.point((a,b),fill=(147,164,173))
    return im


if __name__=="__main__":
    atlas=Image.new("RGB",(CELL*5,CELL*2))
    for i in range(10):atlas.paste(orbit(i),(i%5*CELL,i//5*CELL))
    atlas.save(Path(__file__).resolve().parents[1]/"assets/art/orbit_horizons.webp",lossless=True,method=6)
