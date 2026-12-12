"""Small original sound mark, 48 kHz stereo. Times are seconds from frame 0."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io.wavfile import write
rng=np.random.default_rng(20261212)
R=48000
buf=np.zeros((5*R,2))
tau=2*np.pi
def T(d):return np.arange(int(d*R))/R
def add(start,x,pan=0):
    i=round(start*R)
    n=min(len(x),len(buf)-i)
    ang=(1+pan)*np.pi/4
    buf[i:i+n]+=x[:n,None]*np.array([np.cos(ang),np.sin(ang)])
def air(t,lo,hi):
    filt=signal.butter(3,(lo,hi),btype='band',fs=R,output='sos')
    x=signal.sosfilt(filt,rng.normal(size=len(t)))
    return x/np.std(x)
def note(at,f,gain,pan=0,life=.18,soft=0.003,metal=.11):
    t=T(life*6)
    y=tau*f*t
    body=np.sin(y+.29*np.exp(-25*t)*np.sin(2*y))
    body+=metal*np.sin(y*3.014)*np.exp(-8*t)+.06*np.sin(4.02*y)*np.exp(-14*t)
    add(at,gain*body*(1-np.exp(-t/soft))*np.exp(-t/life),pan)
def noise(at,d,a,b,amp,pan=0):
    t=T(d)
    add(at,amp*air(t,a,b)*np.sin(np.pi*t/d)**2,pan)
def click(at,pitch,amp,pan):
    t=T(.24)
    modes=sum(v*np.sin(tau*pitch*k*t)*np.exp(-r*t) for k,v,r in [(1,.8,46),(1.54,.34,65),(2.77,.61,110),(5.16,.22,124)])
    add(at,amp*(modes+.53*air(t,900,7300)*np.exp(-195*t))*(1-np.exp(-t*6500)),pan)
def thunk(at,f=55,amp=.37):
    t=T(.64)
    x=tau*(f*t+3.1*(1-np.exp(-t*42)))
    add(at,amp*(np.sin(x)+.29*np.sin(2*x))*np.exp(-9*t)*(1-np.exp(-1200*t)))
# Power-on and the four tones of the old game.
for i,f in enumerate((293.665,440,587.33,659.255)):
    note(.064+i*.126,f,.142,-.14+i*.16,.23,.004,.23)
    noise(.049+i*.126,.042,1100,5500,.021,.5-i*.1)
for f,pn in [(146.83,-.4),(220,.4),(293.66,-.1)]:
    note(.07,f,.09,pn,1.10,.202)
note(.81,880,.067,.2,.26)
note(1.05,739.99,.084,-.18,.34)
note(1.30,587.33,.092,.03,.45)
click(1.64,430,.18,.23)
noise(1.60,.67,150,1780,.044,.14)
noise(1.83,.77,80,480,.071,-.22)
noise(1.94,.76,1250,5000,.023,.17)
t=T(.74)
add(1.79,.105*np.sin(tau*(82*t+61*t*t))*np.sin(np.pi*t/.74)**2,-.25)
# Colour crosses the frame, resolving the digital motif into a warm chord.
for j,(f,pan) in enumerate([(587.33,-.57),(739.99,-.19),(880,.19),(1174.66,.57)]):
    note(2.34+j*.061,f,.075,pan,.295,.009,.08)
noise(2.29,.50,1900,9800,.024)
thunk(2.51,73.42,.235)
for f,pan in [(146.83,.2),(220,-.33),(293.66,.31),(369.99,-.22),(440,.28)]:
    note(2.52,f,.085,pan,.76,.072)
noise(2.76,.70,250,1380,.037,.24)
noise(3.00,.48,60,350,.069,-.31)
# Mechanical landing, small rebound, then S O P A.
thunk(3.30,73.42,.41)
click(3.297,352,.305,.12)
click(3.342,558,.145,.16)
note(3.31,293.66,.153,.12,.43)
noise(3.32,.56,155,1350,.036,-.1)
for i,f in enumerate((293.66,369.99,440,587.33)):
    at=3.935+i*.084
    click(at,407+i*49,.157,-.55+.18*i)
    note(at,f,.17,-.55+.18*i,.28,.002,.055)
thunk(4.193,73.42,.285)
note(4.35,1174.66,.081,.05,.22,.006,.056)
note(4.35,880,.06,.24,.22)
# Decorrelated early reflections followed by a quiet diffuse tail.
mix=buf.copy()
for ch in range(2):
    tr=T(.69)
    ir=rng.normal(size=len(tr))*np.exp(-tr*9)*(1-np.exp(-tr*80))
    ir=signal.sosfilt(signal.butter(2,6400,fs=R,output='sos'),ir)
    ir*=.148/np.linalg.norm(ir)
    mix[:,ch]+=signal.fftconvolve(buf[:,ch],ir)[:len(buf)]
    for off,g in [(.076,.097),(.163,.059),(.246,.042)]:
        n=int((off+.003*ch)*R)
        mix[n:,ch]+=buf[:-n,1-ch]*g
mix=np.tanh(1.88*mix)
mix[-11520:]*=np.cos(np.linspace(0,np.pi/2,11520))[:,None]**2
mix*=.83/np.abs(mix).max()
write(Path(__file__).parent/'build'/'sopa.wav',R,(mix*32767).astype('<i2'))
