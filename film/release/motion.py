from math import *
from pathlib import Path
import json
DIR=Path(__file__).resolve().parent
repo=DIR.parents[1]
fps=30
def clamp(x): return max(0.,min(1.,x))
def e(a,b,t):
    v=clamp((t-a)/(b-a))
    return v*v*(3-2*v)
def s5(a,b,t):
    v=clamp((t-a)/(b-a))
    return v**3*(10+v*(-15+6*v))
def lerp(a,b,p):return a+(b-a)*p
def pop(t,d=.35):
    x=t/d
    return e(0,.82,x)+(.13*exp(-5*(x-.82))*sin(10*(x-.82)) if x>.82 else 0)
levels=repo/'ios/SOPA/levels'
def play(n):
    rows=(levels/f'{n}.lv').read_text().splitlines()[4:]
    start=''.join(row[1:5] for row in rows[1:5])
    hint=json.loads((levels/'hints.json').read_text())[str(n)]
    states=[start];moves=[]
    while states[-1] in hint:
        a,d=hint[states[-1]];i=int(a)-1
        m=[4*i+j if d in 'LR' else i+4*j for j in range(4)]
        b=list(states[-1])
        for j,k in enumerate(m): b[k]=states[-1][m[(j+(-1 if d in 'RD' else 1))%4]]
        states.append(''.join(b));moves.append((i,d))
    return states,moves
def trace(state,n):
    x,y,d=(3,0,0) if n==100 else (0,1,2)
    order=[]
    while 0<=x<4 and 0<=y<4 and len(order)<16:
        k=x+4*y
        ends={'a':[0,2],'i':[1,3],'c':[1,2],'u':[0,1],'g':[2,3],'e':[0,3]}.get(state[k],[])
        if d not in ends:break
        order.append((k,d))
        d=ends[1-ends.index(d)]; x+=[1,0,-1,0][d];y+=[0,1,0,-1][d];d=(d+2)%4
    return order
if __name__=='__main__':
    for n in (1,100):
        st,mv=play(n)
        print(n,st,mv,trace(st[-1],n))
        assert len(trace(st[-1],n))==16-st[-1].count('o')
