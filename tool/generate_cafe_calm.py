"""Original deterministic synthetic sounds; no external samples or recordings."""
import array
import math
from pathlib import Path
import random
import wave
RATE=22050

def write(name,seconds,sample):
    pcm=array.array('h')
    rng=random.Random(221123)
    low=0.
    for i in range(int(RATE*seconds)):
        t=i/RATE
        low=.95*low+.05*rng.uniform(-1,1)
        envelope=min(1,t/.02,(seconds-t)/.08)
        value=sample(t,low,rng)*envelope
        pcm.append(round(max(-.8,min(.8,value))*32767))
    peak=max(map(abs,pcm)) or 1
    level={'bell':.32,'tea':.38,'water':.45,'yard-pond':.30,'yard-step':.33}[name]
    pcm=array.array('h',(round(v*32767*level/peak) for v in pcm))
    with wave.open(str(Path('assets/audio')/f'cafe-{name}.wav'),'wb') as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes(pcm.tobytes())

write('bell',5,lambda t,n,r: sum(a*math.exp(-t*d)*math.sin(2*math.pi*freq*t) for freq,a,d in [(660,.18,.85),(1327,.07,1.4),(1881,.035,2.5),(2772,.02,3.8)]))
write('tea',2.2,lambda t,n,r: (.07*n+.018*r.uniform(-1,1))*(.7+.3*math.sin(t*18))+.014*math.sin(2*math.pi*(800*t+25*math.sin(t*8)))*math.sin(t*35)**12)
write('water',8,lambda t,n,r: .07*n+.006*math.sin(2*math.pi*1200*t)*max(0,math.sin(t*6))**20)

# Water swells are sparse and dark. The spaces between them remain quiet.
def pond(t, low, rng):
    ripple = 0.0
    for start, span, pitch, level in [
        (0, 1.35, 245, .88), (.85, 1.2, 315, .76),
        (2.10, 1.45, 225, 1.0), (3.50, 1.7, 275, .82),
        (4.95, 1.3, 210, .60),
    ]:
        age = t - start
        if 0 < age < span:
            swell = math.sin(math.pi * age / span) ** 2
            phase = 2 * math.pi * (pitch * age - 39 * age * age)
            ripple += level * swell * (
                .034 * low + .011 * math.sin(phase)
                + .005 * math.sin(1.42 * phase)
            )
    return ripple


def clay(t, low, rng):
    contact = (1 - math.exp(-t / .006)) * math.exp(-t / .028)
    weight = .063 * math.sin(2 * math.pi * (118 * t - 90 * t * t))
    return contact * (weight + .085 * low)


write('yard-pond', 6.4, pond)
write('yard-step', .18, clay)
