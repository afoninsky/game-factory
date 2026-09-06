"""Deterministic alpha extraction and controlled cutout animation export.

The owner authorized image processing on 2026-09-06. Requires Pillow and numpy
only as offline authoring tools; neither is a runtime game dependency.
"""
from pathlib import Path
from collections import deque
import hashlib
import json
import math
import numpy as np
from PIL import Image, ImageFilter

GAME = Path(__file__).resolve().parents[1]
SOURCE = GAME / 'art/production/2026-09-06'
OUT = GAME / 'assets/images'
OUT.mkdir(parents=True, exist_ok=True)
SIZE = 192

def cutout(image):
    rgb = np.asarray(image.convert('RGB')).copy()
    low, high = rgb.min(axis=2), rgb.max(axis=2)
    eligible = (low > 210) & ((high.astype(int)-low.astype(int)) < 20)
    h,w = low.shape
    outside = np.zeros((h,w),dtype=bool)
    queue = deque()
    def push(x,y):
        if 0<=x<w and 0<=y<h and eligible[y,x] and not outside[y,x]:
            outside[y,x]=True
            queue.append((x,y))
    for x in range(w): push(x,0);push(x,h-1)
    for y in range(h): push(0,y);push(w-1,y)
    while queue:
        x,y=queue.popleft()
        push(x-1,y);push(x+1,y);push(x,y-1);push(x,y+1)
    alpha = np.where(outside,0,255).astype(np.uint8)
    adjacent = np.asarray(Image.fromarray((outside*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)))>0
    edge = adjacent & ~outside & (low>140)
    a = np.clip((245-low.astype(float))/110,0.05,1)
    rgb[edge] = np.clip((rgb[edge].astype(float)-245*(1-a[edge,None]))/a[edge,None],0,255).astype(np.uint8)
    alpha[edge] = (a[edge]*255).astype(np.uint8)
    rgb[outside]=0
    result=Image.fromarray(np.dstack((rgb,alpha)))
    box=result.getbbox()
    if not box: raise ValueError('Empty cutout')
    return result.crop(box)

def fitted(sprite, height=166):
    sprite=sprite.copy()
    sprite.thumbnail((176,height),Image.Resampling.LANCZOS)
    result=Image.new('RGBA',(SIZE,SIZE))
    result.alpha_composite(sprite,((SIZE-sprite.width)//2,SIZE-12-sprite.height))
    return result

def shifted(layer,x,y):
    result=Image.new('RGBA',(SIZE,SIZE))
    result.alpha_composite(layer,(round(x),round(y)))
    return result

def frame(base,pose,phase,kind,direction):
    if pose=='idle': return base.copy()
    if pose=='walk':
        # The upper body remains a single coherent drawing; split only below
        # the coat/torso, keeping the joint overlapped beneath its silhouette.
        seam=147 if kind=='researcher' else 155
        upper=base.copy(); upper.paste((0,0,0,0),(0,seam+3,SIZE,SIZE))
        legs=[]
        for side in (0,1):
            leg=base.copy()
            leg.paste((0,0,0,0),(0,0,SIZE,seam))
            leg.paste((0,0,0,0),((SIZE//2 if side==0 else 0),seam,(SIZE if side==0 else SIZE//2),SIZE))
            swing=math.sin(phase*math.tau + side*math.pi)
            legs.append(shifted(leg,swing*(3 if direction in ('east','west') else 1.5),-max(0,swing)*4))
        result=Image.new('RGBA',(SIZE,SIZE))
        for leg in legs: result.alpha_composite(leg)
        result.alpha_composite(shifted(upper,0,-abs(math.sin(phase*math.tau))*1.5))
        return result
    if pose=='cast':
        lean=math.sin(phase*math.pi)*3
        return base.rotate(lean if direction!='west' else -lean,Image.Resampling.BICUBIC,center=(SIZE//2,SIZE-15))
    if pose=='hit':
        return shifted(base,math.sin(phase*math.tau)*4,0)
    if pose=='defeat':
        # Keep the whole silhouette inside each frame while falling.
        fallen=base.rotate(-70*phase,Image.Resampling.BICUBIC,expand=True)
        fallen=fallen.crop(fallen.getbbox())
        fallen.thumbnail((SIZE-12,SIZE-18),Image.Resampling.LANCZOS)
        result=Image.new('RGBA',(SIZE,SIZE))
        result.alpha_composite(fallen,((SIZE-fallen.width)//2,SIZE-12-fallen.height))
        return result
    raise ValueError(pose)

for kind in ('researcher','guardian'):
    path=SOURCE/f'{kind}-master.png'
    if not path.exists(): continue
    image=Image.open(path)
    halfx,halfy=image.width//2,image.height//2
    for direction,x,y in [('south',0,0),('west',1,0),('north',0,1),('east',1,1)]:
        sprite=cutout(image.crop((x*halfx,y*halfy,(x+1)*halfx,(y+1)*halfy)))
        sprite.save(OUT/f'{kind}_{direction}.png')
        base=fitted(sprite)
        atlas=Image.new('RGBA',(SIZE*8,SIZE*5))
        for row,pose in enumerate(('idle','walk','cast','hit','defeat')):
            for col in range(8):
                atlas.alpha_composite(frame(base,pose,col/7,kind,direction),(col*SIZE,row*SIZE))
        atlas.save(OUT/f'{kind}_{direction}_motion.png',optimize=True)
        alpha=np.asarray(atlas.getchannel('A'))
        assert alpha.min()==0 and alpha.max()==255

terrain=Image.open(SOURCE/'terrain-master.png')
for index,name in enumerate(('ground','ground_alt','wall','water','ice','fuel','roots','spent','paper')):
    x,y=index%3,index//3
    tile=terrain.crop((round(x*terrain.width/3),round(y*terrain.height/3),round((x+1)*terrain.width/3),round((y+1)*terrain.height/3)))
    tile.resize((256,256),Image.Resampling.LANCZOS).save(OUT/f'{name}.png')

props=SOURCE/'props-master.png'
if props.exists():
    image=Image.open(props)
    for index,name in enumerate(('fern','bench','briar','specimen','crates','entrance')):
        x,y=index%3,index//3
        sprite=cutout(image.crop((round(x*image.width/3),round(y*image.height/2),round((x+1)*image.width/3),round((y+1)*image.height/2))))
        sprite.thumbnail((384,384),Image.Resampling.LANCZOS)
        sprite.save(OUT/f'{name}.png')

manifest={'schemaVersion':1,'tool':'built-in image_gen plus owner-authorized deterministic export_art.py',
 'acceptedReference':'art/explorations/2026-09-05/concept-b-v1.png',
 'animation':{'cellSize':SIZE,'frames':8,'rows':['idle','walk','cast','hit','defeat'],'method':'controlled cutout layers from one directional master'},
 'assets':[{ 'path':str(p.relative_to(GAME)), 'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),
   'size':list(Image.open(p).size),'mode':Image.open(p).mode} for p in sorted(OUT.glob('*.png'))]}
(SOURCE/'export-manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Exported',len(manifest['assets']),'images with verified alpha on actor atlases.')
