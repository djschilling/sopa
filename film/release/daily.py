from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from devices import *
setting('A8F0D8')
cal=group('Calendar',(0,0,0),(0,0,0))
block(cal,(0,0,-.12),3.35,.34,'157E73',.34,.08)
block(cal,(0,0,.06),3.30,.26,'FFFBEE',.30,.07)
rect(cal,(0,1.15,.202),3.313,1.04,.159,.254,.028,'37D3B1')
text3(cal,'DEC',(0,1.14,.29),.423,'203146')
for x in (-1.038,1.038):
    rect(cal,(x,1.60,.29),.166,.578,.192,.082,.043,'322042')
for j in range(3):text3(cal,str(10+j),(0,-.45,.218),1.24,'342041')
dates=[o for o in cal.children if o.type=='FONT' and o.data.body.isdigit()]
browser,_=device('browser',5.04)
ios,_=device('idaily',1.72)
android,_=device('daily',2.08)
winner,_=device('iwin',1.95)
stars=[star(None,.38,(0,0,0)) for j in range(3)]
props=[ball(None,(0,0,0),r,c) for r,c in [(.109,'FF7C4D'),(.139,'936ADC'),(.082,'FFC63E'),(.074,'059687'),(.09,'FF7851')]]
def pose(t):
    first=s5(17.92,18.63,t)
    people=s5(19.79,20.84,t)
    outro=s5(22.74,23.46,t)
    leave=s5(24.54,25.17,t)
    cam.data.ortho_scale=lerp(5.96,10.48,first)+.48*people-.8*outro-.21*e(20.85,22.86,t)*(1-outro)
    swing=e(18.14,18.79,t)*(1-e(19.81,20.56,t))
    cal.location=(2.18*first,-7*people+.078*sin((t-18.60)*4.7)*swing,.74+.63*(1-first))
    cal.rotation_euler=(.31*first+.52*people+.052*sin(5*t)*swing,1.53*(1-first)-.18*first+.135*cos(3.35*t)*swing,.09+.055*sin(4*t))
    for j,k in enumerate(dates):
        begin=e(18.47+(j-1)*.44,18.64+(j-1)*.44,t) if j else 1
        finish=e(18.47+j*.44,18.64+j*.44,t) if j!=2 else 0
        # Fold one number flat against the page before unfolding its successor.
        amount=max(0.,2*(begin-finish)-1)
        size(k,1. if amount>0. else .00001)
        k.scale.y=max(.00001,amount)
        k.scale.z=max(.00001,amount**.5)
    browser.location=(0,.48+5.9*(1-people)+6.15*outro,.27)
    browser.rotation_euler=(.48*(1-people)+.018,-.024+.028*sin(t*2.15),-.22*(1-people))
    for j,(phone,sgn) in enumerate(((ios,-1),(android,1))):
        a=s5(20.03+j*.12,20.88+j*.12,t)
        phone.location=(sgn*(4.04+(1-a)*5+outro*5),.40+.072*sin(3*t+j),.4)
        phone.rotation_euler=(.077,sgn*(.121+.75*(1-a)+.050*sin(t*3)),sgn*(-.068+.64*(1-a)))
    winner.location=(2.21,-5.95*(1-outro)+.073*sin(4*t)-6.3*leave,.38)
    winner.rotation_euler=(.085+.54*leave,-.14+.24*(1-outro),-.098+.32*(1-outro))
    for j,k in enumerate(stars):
        size(k,pop(t-23.38-.105*j)*(1-leave))
        k.location=(-3.16+.76*j,1.21-.15*abs(1-j),.51)
        k.rotation_euler=(.13,.14*sin(6*t+j),.18*(1-j))
    for i,o in enumerate(props):
        o.location=((-1 if i%2 else 1)*(.54+i*1.1),(-1 if i%3==0 else 1)*(2.29+.12*sin(t*2+i)),.72)
        size(o,first*(1-people+outro-leave))
render(18,25,pose)
