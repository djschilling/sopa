from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from motion import *
dest=DIR/'assets'
w=3750
screen=Image.open(dest/'web.png').convert('RGB')
pic=Image.new('RGB',(w,screen.height+184),'#fffcf5')
pic.paste(screen,(0,184))
d=ImageDraw.Draw(pic)
for i,h in enumerate(('#ff7047','#ffbe38','#45c8af')):
    d.ellipse((70+i*82,68,118+i*82,116),h)
d.rounded_rectangle((1120,28,2630,156),48,'#f1ede9')
font=ImageFont.truetype(str(repo/'android/app/src/main/res/font/nunito_900.ttf'),72)
d.text((1876,88),'sopaapp.com',fill='#33213e',anchor='mm',font=font)
pic.save(dest/'browser.png')
