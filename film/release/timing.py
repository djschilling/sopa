from math import sin,cos,pi,exp
FPS=60
def sat(x):return max(0.,min(1.,x))
def ease(a,b,t):
    v=sat((t-a)/(b-a))
    return v*v*(3-2*v)
def smooth(a,b,t):
    v=sat((t-a)/(b-a))
    return v*v*v*(10+v*(-15+6*v))
def lerp(a,b,x):return a+(b-a)*x
def move(t):
    return .35*ease(1.63,2.50,t)+.65*ease(2.40,3.30,t)
def old(t):
    # Camera measured in units of one SOPA tile, with board origin at its centre.
    chase=smooth(1.48,2.51,t)
    w=lerp(10.47-.43*t,1.58,chase)
    x=lerp(-.218*w,-.47+move(t)*.77,chase)
    y=lerp(0,-.496,chase)
    return w,x,y
def pull(t):return smooth(2.99,4.14,t)
