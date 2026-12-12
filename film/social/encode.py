from edit import *
def encode(tok):
    video=out/(names[tok]+'.mp4')
    n=len(timeline(tok))
    title={'reel':'Which row would you slide?', 'feed':'Can you solve it in one move?', 'story':'Six designs. One level.', 'square':'Two gates. One move.', 'origin':'The puzzle I started in 2014'}[tok]
    cmd=['ffmpeg','-v','error','-y','-framerate','30','-start_number','0','-i',str(work/tok/'%04d.jpg'),'-i',str(work/(tok+'.wav')),
        '-vf','scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,setsar=1',
        '-c:v','libx264','-preset','fast','-threads','8','-crf','16','-profile:v','high','-level:v','4.1','-g','60','-maxrate','13M','-bufsize','18M',
        '-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709','-c:a','aac','-b:a','224k','-ar','48000',
        '-metadata','title=SOPA – '+title, '-metadata:s:v:0','language=eng','-metadata:s:a:0','language=eng',
        '-movflags','+faststart','-t',str(n/30),str(video)]
    sp.run(cmd,check=True)
    print(video.name,video.stat().st_size,flush=True)
if __name__=='__main__':
    for tok in sys.argv[1:]:encode(tok)
