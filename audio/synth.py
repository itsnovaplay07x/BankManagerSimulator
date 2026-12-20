"""Rebuild from project root using Python, numpy, scipy and FFmpeg with Vorbis."""
import subprocess
import numpy as np
from scipy import signal
rng = np.random.default_rng(123744)
sr = 24000
pi = np.pi
U = rng.uniform
def time(sec):
    return np.arange(round(sr*sec))/sr

def noise(t, lo, hi):
    v = signal.sosfilt(signal.butter(2, [lo, hi], 'bandpass', fs=sr, output='sos'),rng.standard_normal(len(t)))
    return v/v.std()

def env(t, duration, attack=.001):
    return (1-np.exp(-t/attack))*np.exp(-t/duration)
def add(a, pos, snd):
    index = round(pos*sr)%len(a)
    n = min(len(a)-index,len(snd))
    a[index:index+n] += snd[:n]
    if n<len(snd):
        a[:len(snd)-n] += snd[n:]
def space(a, mix):
    t = time(.8)
    impulse = noise(t, 100,5000)*env(t,.14,.026)
    impulse *= mix/np.linalg.norm(impulse)
    impulse[0]=1
    v = signal.fftconvolve(np.tile(a,2),impulse)
    return v[len(a):len(a)*2]
def render(name, a, peak=.7, loop=False):
    if not loop:
        a[-480:] *= np.linspace(1,0,480)
    m = peak/np.max(abs(a))
    print(name, len(a)/sr, round(20*np.log10(m*a.std())), 'dB rms')
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','audio/'+name+'.ogg'],input=(m*a).astype('<f').tobytes(),check=True)

def note(pitch, duration):
    t=time(duration+1.8)
    w=2*pi*(440*2**((pitch-69)/12))*t
    # Electric piano, decaying FM tine and softly detuned pickup
    a = np.sin(w + .65*np.exp(-t*6)*np.sin(2.01*w)) + .38*np.sin(w*1.003)+ .125*np.sin(w*2)
    return a*env(t,1.05,.007)*np.exp(-np.maximum(t-duration,0)*4)

beat = 60/80
song = np.zeros_like(time(64*beat))
chords = [(38,53,57,60,64),(36,52,55,59,62),(34,50,53,57,60),(31,48,53,57,62),
          (29,48,52,55,57),(33,48,52,55,59),(34,50,53,57,60),(36,50,53,55,60)]
for bar,ch in enumerate(chords*2):
    start = bar*4*beat
    for n,p in enumerate(ch[1:]):
        add(song,start+n*.017,note(p,U(1.5,2.2))*U(.36,.5))
    add(song,start,note(ch[0],2.1)*.72)
    if bar%4!=3:
        add(song,start+2.54*beat,note(ch[0]+7,.66)*.32)
    for i in range(4):
        t=time(.28)
        add(song,start+beat*i,.09*env(t,.027,.003)*noise(t,5000,9400))
        if i%2==1:
            add(song,start+beat*i+.01,.068*env(t,.049,.005)*noise(t,700,3500))
        if i==0 or (bar%4==2 and i==2):
            add(song,start+beat*i,.42*env(t,.085,.004)*np.sin(2*pi*(63*t-1.2*np.exp(-t*50))))
    if bar in (0,4,8,12):
        for b,p in [(1.55,69),(2.06,72),(3.54,67),(4.03,64),(6.54,62),(8,65),(9.55,64),(10,60),(13,62 if bar<8 else 67)]:
            add(song,start+b*beat,note(p,.63)*U(.26,.38))
render('ledger',space(song,.26),.71,True)
# Office air, keys and paper foley
t=time(28)
office=.012*noise(t,110,550)+.004*noise(t,1500,5500)+.008*np.sin(2*pi*100*t)
for pos in [1.32,6.6,11.18,16.23,21.32,25.5]:
    for n in range(rng.integers(4,13)):
        k=time(.11)
        w=k*U(380,500)*2*pi
        add(office,pos+n*.14+U(-.047,.047),U(.035,.078)*env(k,.013)*(.9*noise(k,1500,6200)+np.sin(w)+.5*np.sin(w*2.7)))
for pos in [4.8,16.05,19.32,24.66]:
    k=time(.74)
    add(office,pos,.046*noise(k,700,5300)*np.sin(k/.74*pi)**2*(.51+.5*np.sin(39*k)))
for pos in [9.15,9.46]:
    k=time(.36)
    add(office,pos,.035*env(k,.097,.012)*(np.sin(2*pi*675*k)+np.sin(2*pi*880*k)))
render('office',space(office,.48),.56,True)
# Strides, heel compression and toe contact
for i in range(4):
    a=time(.6)*0
    for delay,amp in [(0,1),(U(.058,.103),.64)]:
        t=time(.28)
        w=U(117,170)
        add(a,delay,amp*(env(t,.036)*(noise(t,74,380)*.48+np.sin(2*pi*w*t))+.39*env(t,.008)*noise(t,950,3600)))
    t=time(.27)
    add(a,.11,.15*noise(t,520,3500)*env(t,.046,.024))
    render('step'+str(i),space(a,.205),.73)
t=time(.18)
render('click',env(t,.019,.001)*(.68*np.sin(2*pi*890*t)+.23*np.sin(2*pi*1335*t)+.19*noise(t,1900,4700)),.58)
a=time(1.0)*0
t=time(.57)
glide=np.sin(t/.57*pi)
add(a,.042,glide*(noise(t,270,2700)*.065+.13*np.sin(np.cumsum(2*pi/sr*(240+95*glide)))))
for pos,amp in [(0,.64),(.531,1),(.591,.67)]:
    t=time(.29)
    add(a,pos,amp*(env(t,.045)*(noise(t,83,332)*.4+np.sin(2*pi*123*t))+.5*env(t,.016)*noise(t,1400,4100)))
render('door',space(a,.24))
