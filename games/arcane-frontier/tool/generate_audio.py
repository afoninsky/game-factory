"""Small deterministic original Foley/synth cues, peak-normalized for a six-voice pool."""
from pathlib import Path
import math, random, struct, wave
OUT=Path(__file__).resolve().parents[1]/'assets/audio'
OUT.mkdir(parents=True,exist_ok=True)
RATE=22050
specs={'ui':(.09,620),'step':(.12,150),'heat':(.42,110),'cold':(.48,880),'force':(.32,210),'impact':(.16,85),'pickup':(.44,530),'return':(.70,440),'failure':(.60,220)}
for index,(name,(duration,hz)) in enumerate(specs.items()):
    rng=random.Random(904+index)
    samples=[]
    for i in range(round(duration*RATE)):
        t=i/RATE; phase=t/duration
        envelope=min(1,t/.008)*math.exp(-phase*5)*(1-phase)
        noise=rng.uniform(-1,1)
        tone=math.sin(math.tau*hz*t*(1+(.25*phase if name=='cold' else -.12*phase)))
        if name in ('heat','impact','step'):
            value=(noise*.6+tone*.4)*envelope
        elif name in ('pickup','return'):
            value=(tone*.5+math.sin(math.tau*hz*1.5*t)*.3+math.sin(math.tau*hz*2*t)*.2)*envelope
        elif name=='force': value=(tone+math.sin(math.tau*hz*.5*t))*.5*envelope
        else: value=(tone*.85+noise*.15)*envelope
        samples.append(value)
    peak=max(abs(x) for x in samples)
    with wave.open(str(OUT/f'{name}.wav'),'wb') as out:
        out.setnchannels(1);out.setsampwidth(2);out.setframerate(RATE)
        out.writeframes(b''.join(struct.pack('<h',round(x/peak*.16*32767)) for x in samples))
print('Generated nine original cues; each peaks at -15.9 dBFS; six voices at maximum SFX gain stay below -2.2 dBFS.')
