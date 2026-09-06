"""Owner-authorized deterministic sizing and background extraction.

The image generator returned RGB despite the transparent-background request.
Neutral light checker cells are removed; colored painted details are retained.
This authoring script is never included in the game runtime.
"""
from pathlib import Path
from collections import deque
import hashlib
import json
from PIL import Image, ImageFilter
import numpy as np

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[2]
OUT = GAME / 'assets/images'

def cutout(image, seeds=()):
    rgb = np.asarray(image.convert('RGB')).copy()
    low, high = rgb.min(axis=2), rgb.max(axis=2)
    eligible = (low > 210) & ((high.astype(int)-low.astype(int)) < 20)
    h, w = low.shape
    outside = np.zeros((h,w), dtype=bool)
    queue = deque()
    def push(x,y):
        if 0<=x<w and 0<=y<h and eligible[y,x] and not outside[y,x]:
            outside[y,x] = True
            queue.append((x,y))
    for x in range(w): push(x,0); push(x,h-1)
    for y in range(h): push(0,y); push(w-1,y)
    for x,y in seeds: push(x,y)
    while queue:
        x,y = queue.popleft()
        push(x-1,y); push(x+1,y); push(x,y-1); push(x,y+1)
    alpha = np.where(outside,0,255).astype(np.uint8)
    adjacent = np.asarray(Image.fromarray((outside*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
    edge = adjacent & ~outside & (low > 140)
    a = np.clip((245-low.astype(float))/110,.05,1)
    rgb[edge] = np.clip((rgb[edge].astype(float)-245*(1-a[edge,None]))/a[edge,None],0,255).astype(np.uint8)
    alpha[edge] = (a[edge]*255).astype(np.uint8)
    rgb[outside] = 0
    result = Image.fromarray(np.dstack((rgb,alpha)))
    return result.crop(result.getbbox())

menu = Image.open(HERE/'menu-master.png').convert('RGB')
menu.save(OUT/'training_menu.webp',quality=90,method=6)
master = Image.open(HERE/'creatures-master.png')
# A clear horizontal gutter lies above the mathematical halfway line.
# Use the observed row boundary so antlers and feet remain intact.
boundaries = [(0,0,627,548),(627,0,1254,548),(0,548,627,1254),(627,548,1254,1254)]
for name,box in zip(('pursuer','charger','sentinel','warden'),boundaries):
    sprite = cutout(master.crop(box), ((242,231),(449,227),(266,197),(428,202)) if name=='sentinel' else ())
    sprite.thumbnail((384,384),Image.Resampling.LANCZOS)
    assert sprite.getchannel('A').getextrema() == (0,255)
    sprite.save(OUT/f'training_{name}.png',optimize=True)

assets = [OUT/'training_menu.webp',*[OUT/f'training_{name}.png' for name in ('pursuer','charger','sentinel','warden')]]
manifest = {
  'schemaVersion':1,
  'generator':'built-in image_gen',
  'reference':'assets/images/guardian_south.png; art/explorations/2026-09-05/concept-b-v1.png',
  'export':'Owner-authorized deterministic crop, neutral-background extraction and downscale via export.py. Menu is static and respects reduced motion.',
  'assets':[{'path':str(p.relative_to(GAME)),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'size':list(Image.open(p).size),'mode':Image.open(p).mode} for p in assets],
}
(HERE/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Exported',len(assets),'training assets.')
