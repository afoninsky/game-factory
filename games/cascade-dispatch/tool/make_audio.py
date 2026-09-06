"""Original deterministic PCM Foley/chimes and a quiet four-phrase music loop."""
from pathlib import Path
import math, random, struct, wave
RATE=22050
OUT=Path(__file__).resolve().parents[1]/'assets/audio'
def render(name,duration,notes,foley=0):
    data=[0.0]*int(duration*RATE)
    for start,freq,length,level in notes:
        start=int(start*RATE)
        for i in range(int(length*RATE)):
            t=i/RATE
            env=(1-math.exp(-t*160))*math.exp(-t*7/max(.35,length))
            tone=math.sin(2*math.pi*freq*t)+.24*math.sin(2*math.pi*freq*2.003*t)*math.exp(-t*8)+.08*math.sin(2*math.pi*freq*3*t)
            data[(start+i)%len(data)]+=tone*env*level
    rng=random.Random(name);smooth=0
    for i in range(min(len(data),int(.15*RATE))):
        t=i/RATE;smooth=.66*smooth+.34*rng.uniform(-1,1)
        data[i]+=foley*smooth*(1-math.exp(-t*500))*math.exp(-t*38)
    peak=max(abs(x) for x in data) or 1
    gain=min(1,.38/peak)
    with wave.open(str(OUT/(name+'.wav')),'wb') as f:
        f.setparams((1,2,RATE,0,'NONE','not compressed'))
        f.writeframes(b''.join(struct.pack('<h',round(max(-1,min(1,x*gain))*32767)) for x in data))
render('tap',.16,[(0,220,.12,.25)],.45)
render('hold',.32,[(0,196,.24,.28),(.055,392,.2,.13)],.48)
render('deliver',.6,[(0,659.25,.4,.28),(.08,987.77,.4,.16)],.16)
render('cascade',.95,[(0,523.25,.6,.23),(.085,659.25,.6,.23),(.17,783.99,.6,.23),(.25,1046.5,.65,.18)],.12)
render('clear',1.5,[(0,523.25,.6,.23),(.12,659.25,.6,.23),(.24,783.99,.8,.23),(.39,1046.5,1,.21),(.42,659.25,.9,.1)],.16)
render('jam',.6,[(0,196,.3,.25),(.1,164.81,.38,.21)],.38)
render('blocked',.22,[(0,146.83,.16,.23)],.5)
render('undo',.38,[(0,587.33,.25,.19),(.07,392,.3,.21)],.18)
render('start',.65,[(0,392,.4,.2),(.1,523.25,.5,.24)],.18)
beat=60/84;duration=32*beat;notes=[]
chords=[[261.63,329.63,392,493.88],[220,261.63,329.63,392],[174.61,261.63,349.23,440],[196,293.66,392,440]]
melody=[523.25,659.25,783.99,659.25,587.33,523.25,440,523.25]
for phrase,chord in enumerate(chords):
    for step in range(8):
        notes.append(((phrase*8+step)*beat,chord[step%4],2.4,.075 if step%2==0 else .045))
        if step in [1,4,6]:notes.append(((phrase*8+step+.5)*beat,melody[(phrase*2+step)%8],1.6,.036))
render('music',duration,notes)
print('Wrote 10 original local audio assets.')
