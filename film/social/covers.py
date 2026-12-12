from edit import *
def cover(tok):
    f={'reel':188,'story':1034,'feed':865,'square':213,'origin':990}[tok]
    if tok=='origin':
        pic=Image.open(src/f'build/cg/{f:04d}.jpg').resize(sizes[tok],Image.Resampling.LANCZOS)
        mark(pic,490,424,700)
        txt(pic,'12 years later.',492,681,106,ink,768)
    else:
        pic=Image.open(work/f'cg/{f:04d}.jpg')
        x=699
        first,second,top,accent={'reel':('One move.','Can you see it?',ink,mint),
            'story':('Level 100','in six designs',white,'#67f6db'),
            'feed':('SOPA Blitz','Beat the clock.',white,gold),
            'square':('Two gates.','One move.',ink,mint)}[tok]
        txt(pic,first,x,356,126,top,854)
        txt(pic,second,717 if tok=='feed' else x,463 if tok=='feed' else 477,102,accent,678 if tok=='feed' else 851)
        mark(pic,x,1553 if tok=='feed' else 1506,{'feed':332,'square':362}.get(tok,414))
        pic=pic.crop(gates[tok]).resize(sizes[tok],Image.Resampling.LANCZOS)
    pic.save(out/'Covers'/(names[tok]+'.jpg'),quality=96,subsampling=0)
if __name__=='__main__':
    for tok in sys.argv[1:] or names:cover(tok)
