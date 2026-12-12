from edit import *
import zipfile
def preview():
    # Keep every cover uncropped, with one common baseline for the labels.
    widths=(252,252,304,330,446)
    canvas=Image.new('RGB',(sum(widths)+6*28,620),'#fff9ee')
    x=28
    for (tok,stem),w,description in zip(names.items(),widths,['Reels · TikTok · Shorts','Stories · Status','Instagram · Facebook','X · Threads · Bluesky','LinkedIn · YouTube']):
        im=Image.open(out/'Covers'/(stem+'.jpg'))
        h=round(w*im.height/im.width)
        top=251-h//2
        im=im.resize((w,h),Image.Resampling.LANCZOS)
        mask=Image.new('L',(w,h))
        ImageDraw.Draw(mask).rounded_rectangle((0,0,w-1,h-1),radius=15,fill=255)
        shadow=Image.new('RGBA',canvas.size,(45,21,30,0))
        ImageDraw.Draw(shadow).rounded_rectangle((x,top+7,x+w,top+h+7),radius=15,fill=(45,21,30,56))
        shadow=shadow.filter(ImageFilter.GaussianBlur(10))
        canvas.paste(shadow,(0,0),shadow)
        canvas.paste(im,(x,top),mask)
        txt(canvas,description,x+w/2,529,26,ink,w-4)
        txt(canvas,f"{sizes[tok][0]} × {sizes[tok][1]}   ·   {len(timeline(tok))//30} s",x+w/2,572,22,mint,w-8,1,900)
        x+=w+28
    canvas.save(out.parent/'SOPA-Social-Vorschau.jpg',quality=96,subsampling=0)
def package():
    bundle=out.parent/'SOPA-Social.zip'
    with zipfile.ZipFile(bundle,'w',compression=zipfile.ZIP_STORED) as z:
        for stem in names.values():
            for f in [out/(stem+'.mp4'),out/'Covers'/(stem+'.jpg')]:
                z.write(f,f.relative_to(out.parent))
        for f in sorted(out.glob('*.txt')):z.write(f,f.relative_to(out.parent))
    with zipfile.ZipFile(bundle) as z:
        assert len(z.namelist())==13 and z.testzip() is None
    print('ZIP verified',bundle.stat().st_size)
if __name__=='__main__':
    preview()
    if 'preview' not in sys.argv:package()
