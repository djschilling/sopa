"""SOPA, The Next Move. 120 BPM. 48 kHz stereo, timings in seconds."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io.wavfile import write
rng=np.random.default_rng(20261212)
R=48000
buf=np.zeros((48*R,2))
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
from scipy.io.wavfile import read
from pathlib import Path
from scipy.ndimage import maximum_filter1d,uniform_filter1d
def hz(n):return 440*2**((n-69)/12)
def chordplate(at,notes,length,amp):
    t=T(length+.42)
    env=(1-np.exp(-t*8))*np.exp(-2.2*t/(length+.2))*np.minimum(1,np.maximum(0,(length+.42-t)/.4))
    pump=1-.56*np.exp(-(t%.5)*12)
    for j,k in enumerate(notes):
        for side in (-1,1):
            p=tau*t*hz(k)*(1+side*.0019)+.064*np.sin(tau*(1.74+.13*j)*t)
            wave=np.sin(p)+.21*np.sin(2*p)+.14*np.sin(3*p)+.04*np.sin(4*p)
            add(at,amp*wave*env*pump,.75*side)
def bass(at,k,d,v=.22):
    t=T(d)
    f=hz(k)
    x=tau*f*t+.4*(1-np.exp(-40*t))
    q=np.sin(x)+.35*np.sin(2*x)+.21*np.sin(3*x)*np.exp(-4*t)
    env=(1-np.exp(-160*t))*np.minimum(1,(d-t)*29)*np.exp(-1.3*t)
    add(at,v*env*q)
def lead(at,k,a,length=.3,pan=.05):
    t=T(length*5)
    y=tau*hz(k)*t
    sig=np.sin(y+1.12*np.exp(-23*t)*np.sin(2*y))+.15*np.sin(y*.998)+.14*np.sin(2*y)*np.exp(-8*t)
    add(at,a*sig*np.exp(-t/length)*(1-np.exp(-180*t)),pan)
def kick(at,v):
    t=T(.45);x=tau*(49*t+2.6*(1-np.exp(-38*t))+.24*(1-np.exp(-220*t)))
    add(at,v*np.tanh(1.35*np.sin(x))*np.exp(-10*t)*(1-np.exp(-2200*t)))
    noise(at,.013,820,5100,v*.11)
def hat(at,v,d=.073):
    t=T(d)
    add(at,v*air(t,7100,15000)*np.exp(-t*5.7/d)*(1-np.exp(-t*6500)),.22)
def clap(at,v):
    for j in range(3):noise(at+.009*j,.012,1050,5200,v*.58,(-1)**j*.32)
    t=T(.22)
    add(at+.019,v*air(t,880,9760)*np.exp(-20*t)*(1-np.exp(-t*860)),-.1)
    note(at+.019,186,v*.7,-.11,.041,.002)
def sweep(at,d,gain,pan=0):
    noise(at-.70*d,d,95,790,.084*gain,pan)
    noise(at-.55*d,d*.87,750,4500,.029*gain,-pan)
    t=T(d)
    add(at-.73*d,gain*.067*np.sin(tau*(85*t+65*t*t/d))*np.sin(np.pi*t/d)**2)
def bubble(at,f,pan,v):
    t=T(.145)
    add(at,v*np.sin(tau*f*(t+.004*(np.exp(-t*85)-1)))*(1-np.exp(-1250*t))*np.exp(-39*t),pan)
def water(at,d):
    for j in range(39):
        u=(j+rng.random())/40
        bubble(at+u*d,315+u*380+rng.random()*830,u*1.1-.55,.045+rng.random()*.038)
    noise(at-.05,d+.1,245,2390,.017)
    noise(at+.09,d*.9,3700,9900,.006)
def shimmer(at,pitch,pan):
    note(at,hz(pitch),.136,pan,.295,.003,.34)
    note(at+.003,hz(pitch+12),.048,pan,.152,.003,.59)
    click(at,741,.09,pan)
# 120 BPM. The first seven bars grow from the four notes of the intro.
D=(38,[54,57,61,64]);G=(31,[50,54,57,59]);B=(35,[50,54,57,61]);A=(33,[52,57,59,61]);E=(40,[55,59,62,66])
bars=[(5,D),(7,A),(9,G),(11,B),(13,A),(15,D),(17,G),(19,D),(21,E),(23,A),(26,B),(28,G),(30,A),(32,D),(34,B),(36,G),(38,A),(40.5,D),(42.5,G),(44,D)]
for i,(at,(root,ch)) in enumerate(bars):
    length={23:1.75,38:1.32,42.5:1.28,44:3.52}.get(at,1.98)
    mode='rush' if 26<=at<32 else 'groove' if 11<=at<=17 or 32<=at<38 else 'quiet'
    chordplate(at,ch,length,.021 if mode=='rush' else .026)
    if at==44:
        bass(at+.04,root,1.04,.21)
        bass(45.25,root,1.87,.165)
        continue
    for j,u in enumerate([0,.75,1,1.625]):
        if u>length-.1 or (mode=='quiet' and j%2==1):continue
        bass(at+u+.03,root+[0,12,0,7][j],min(length-u,[.57,.18,.46,.24][j]),.177 if not j%2 else .098)
    if at in (38,40.5,42.5):continue
    for j in range(8):
        if j*.25>=length:break
        q=at+j*.25
        if mode!='quiet' and j in [0,2,4,6]:kick(q,.30 if mode=='rush' else .273)
        elif mode=='quiet' and not j%4:kick(q,.235)
        if mode!='quiet' and j in (2,6):clap(q,.085)
        if mode=='quiet' and j in (2,6):click(q,472,.075,-.22)
        if j%2:hat(q+.006,.048 if mode!='quiet' else .023,.104 if j==7 else .064)
        if mode=='rush':
            hat(q+.126,.029)
            if j in (3,7):kick(q,.17)
        if (mode=='rush' or mode=='groove') and j in (0,1,3,4,6,7):
            k=ch[[1,2,3,2,1,0,2,3][j]]+12
            note(q+.01,k,.048,(-1)**j*.42,.10,.003,.05)
# A little pentatonic call and response, with space for the clicks and chimes.
for at,phrase in [
(5,[(.25,74),(.63,69),(1,66),(1.75,64)]),
(7,[(.0,64),(.5,69),(1.38,71)]),
(10.98,[(0,71),(.75,74),(1.25,78),(1.50,76)]),
(13,[(0,73),(.25,71),(.75,69),(1.38,64)]),
(15,[(0,66),(.75,69),(1,74),(1.75,76)]),
(17,[(0,74),(.5,71)]),
(19,[(.5,69),(.75,71),(1,74),(1.75,78)]),
(21,[(0,76),(.75,71),(1.5,67)]),
(23,[(0,69),(.5,73),(.75,76)]),
(32,[(0,74),(.38,69),(.75,66),(1.38,69)]),
(34,[(0,71),(.38,74),(1,78),(1.50,76)]),
(36,[(0,74),(.38,71),(.75,69),(1.0,67),(1.75,66)]),
(38,[(0,64),(.5,69)]),
(45.25,[(0,74),(.38,69),(.75,78),(1,76),(1.5,74)])]:
    for j,(u,k) in enumerate(phrase):
        lead(at+u,k,.084,.19 if at<44 else .31,.23*(-1)**j)
# Hit points are tied to the shots and the screen recording.
for at,d,v in [(5.41,.63,.63),(5.82,.54,.51),(7.81,.68,.65),(10.95,.81,.94),(11.38,.58,.68),(13.32,1.41,.84),(17.36,1.12,.91),(18,.51,.84),(20.49,.76,.76),(23.17,.54,.73),(24.90,.40,.96),(26,.5,.74),(32,.68,1.1),(39.36,1.05,.72),(40.31,.45,.36),(42.08,.82,.62),(44,.85,.96)]:
    sweep(at,d,v)
for at,pitch,power,pan in [(6.11,376,.18,.27),(7.39,546,.14,.4),(8.08,285,.27,.15),(11.42,436,.17,-.12),(17.92,427,.22,.11),(18.56,564,.17,.22),(19.0,512,.16,.28),(20.72,366,.17,.04),(20.94,478,.124,-.43),(21.03,562,.14,.46),(23.43,477,.15,.25),(38.53,493,.18,.04),(40.5,283,.37,0)]:
    click(at,pitch,power,pan);click(at+.041,pitch*1.44,.076,pan)
water(8.12,1.20);water(40.53,1.64)
for at in [9.38,23.38,42.18]:
    for j,k in enumerate([74,78,81]):shimmer(at+j*(.16 if at<10 else .115),k,-.45+j*.28)
for j in range(19):
    click(11.42+j*.16,477+j*25,.056,-.6+j*.065)
for at,k in [(14.15,76),(14.51,81),(17.77,76),(18.14,74),(19.57,78)]:note(at,hz(k),.073,.28,.21)
for j in range(3):
    note(25+j/3,hz(71+j*2),.178,0,.079,.003,.32)
    thunk(25+j/3,63,.26)
for at,k in [(26,86),(27.3,78),(28.77,81),(30.75,86)]:
    shimmer(at,k,.31)
    click(at-.045,410,.18,.28)
for k in range(23):
    click(26.04+k*.25,750 if k%2 else 1050,.030+.014*k/22,-.26)
for j in range(5):
    at=33+j
    sweep(at-.17,.55,.49)
    click(at,[389,612,705,265,513][j],.243,.26)
    note(at+.267,hz([74,71,69,67,66][j]),.106,-.15,.22)
# The final move breathes. The last chord shares the intro's four tones.
for at in (40.50,42.23,44.38,45.23):thunk(at,73,.285)
for i,f in enumerate((293.66,369.99,440,587.33)):
    at=44.4+i/12
    click(at,407+i*49,.19,-.55+.18*i)
    note(at,f,.17,-.55+.18*i,.35,.002,.055)
for k in [62,66,69,74,78]:note(46.75,hz(k),.091,.02,.57,.012)
# The toy tray and the materials have their own short resonances.
def slide(at,d,lo,hi,amount,pan):
    t=T(d)
    grain=air(t,lo,hi)*(np.sin(t*np.pi/d)**1.8)
    pulse=.63+.37*np.sin(tau*(3*t/d+4*(t/d)**2))
    add(at,amount*pulse*grain,pan)
slide(7.38,.65,270,1200,.048,.29)
slide(19.89,.84,430,1680,.026,-.15)
for sec in (18.54,18.98):
    slide(sec-.075,.137,1300,6200,.049,.24)
for sec in (8.07,33.0,34.,35.,36.,37.,40.5):
    click(sec+.032,304,.064,.30)
    note(sec,154,.092,.26,.061,.001,.1)
slide(35.43,.57,320,1315,.066,.30)
for sec,pitch in [(35.992,358),(36.025,510)]:
    note(sec,pitch,.091,.31,.069,.002)
for n in (71,78,83):
    note(37.268+(n-71)*.022,hz(n),.071,.39,.33,.001,.38)
for t0 in (8.15,40.55):
    for j in range(7):
        bubble(t0+.055*j,329+j*31,-.23+.085*j,.058)
# Draw back the score before the last latch. Use cosine slopes to avoid clicks.
t=np.arange(len(buf))/R
def smoothstep(t0,t1):
    q=np.clip((t-t0)/(t1-t0),0,1)
    return q*q*(3-2*q)
buf*= (1-.90*smoothstep(39.47,39.86)*(1-smoothstep(40.27,40.48)))[:,None]
slide(40.04,.428,160,965,.029,.21)
for when in (9.33,42.22):
    note(when,1174.66,.076,.25,.257,.002,.2)
    note(when+.022,880,.051,.23,.234,.003,.13)
slide(43.71,.56,350,2400,.037,.24)
# Stereo room and a low-ratio master limiter.
mix=buf.copy()
for ch in range(2):
    tr=T(.8)
    ir=rng.normal(size=len(tr))*np.exp(-tr*7)*(1-np.exp(-tr*60))
    ir=signal.sosfilt(signal.butter(2,5400,fs=R,output='sos'),ir)
    ir*=.124/np.linalg.norm(ir)
    mix[:,ch]+=signal.fftconvolve(buf[:,ch],ir)[:len(buf)]
    for off,g in [(.0833,.045),(.25,.069),(.375,.027)]:
        n=int((off+.003*ch)*R)
        mix[n:,ch]+=buf[:-n,1-ch]*g
mix=signal.sosfilt(signal.butter(2,31,fs=R,btype='highpass',output='sos'),mix,axis=0)
mix=np.tanh(1.92*mix)
r,first=read(Path(__file__).parent.parent/'intro/build/sopa.wav')
mix[:len(first)]+=first/32768.
mix[-R:]*=np.cos(np.linspace(0,np.pi/2,R))[:,None]**2
env=maximum_filter1d(abs(mix).max(axis=1),3840)
mix*=uniform_filter1d(.85/np.maximum(env,.82),2000)[:,None]
print('peak',abs(mix).max(),'dB rms by second',np.round(10*np.log10(np.mean(mix.reshape(48,-1)**2,axis=1)),1))
write(Path(__file__).parent/'build'/'score.wav',R,(mix*32767).astype('<i2'))
