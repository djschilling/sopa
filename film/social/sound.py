"""Frame-synced, beat matched cuts from the original stereo score."""
from edit import *
import numpy as np
from scipy.io.wavfile import read,write
from scipy.ndimage import maximum_filter1d,uniform_filter1d
R,score=read(src/'build/score.wav')
assert R==48000
score=score.astype(float)/32768.
def mix(tok):
    n=len(timeline(tok))*1600
    buf=np.zeros((n,2))
    rand=np.random.default_rng(180)
    s=0
    for i,(a,b) in enumerate(edits[tok]):
        lo,hi=int(a*R),int(b*R)
        d=hi-lo
        buf[s:s+d]+=score[lo:hi]
        if i:
            # Very short attack preserves the downbeat. Let the outgoing sound decay over it.
            m=int(.009*R)
            buf[s:s+m]*=np.sin(np.linspace(0,np.pi/2,m))[:,None]**2
            old=int(edits[tok][i-1][1]*R)
            m=int(.069*R)
            buf[s:s+m]+=score[old:old+m]*np.cos(np.linspace(0,np.pi/2,m))[:,None]**2
            if a in (26,32,44,38,25):
                from scipy.signal import butter,sosfilt
                m=int(.303*R)
                wave=sosfilt(butter(3,(610,4900),fs=R,btype='bandpass',output='sos'),rand.normal(size=m))
                v=np.linspace(0,1,m)
                wave=wave*np.sin(pi*v)**3*.056
                buf[s-m//2:s+m//2+1 if m%2 else s+m//2]+=np.column_stack((wave*(1.3-v),wave*(.3+v)))
        s+=d
    assert n==s
    buf[:384]*=np.sin(np.linspace(0,pi/2,384))[:,None]**2
    env=maximum_filter1d(np.max(abs(buf),axis=1),3600)
    buf*=uniform_filter1d(.819/np.maximum(env,.819),1860)[:,None]
    write(work/(tok+'.wav'),R,(buf*32767).astype('<i2'))
if __name__=='__main__':
    for tok in names:mix(tok)
