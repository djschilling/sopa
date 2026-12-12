from edit import *
import json,re
def check(tok):
    movie=out/(names[tok]+'.mp4')
    cover=out/'Covers'/(names[tok]+'.jpg')
    data=json.loads(sp.check_output(['ffprobe','-v','error','-show_format','-show_streams','-of','json',str(movie)]))
    v,a=data['streams']
    n=len(timeline(tok))
    assert int(v['nb_frames'])==n and v['avg_frame_rate']=='30/1'
    assert v['codec_name']=='h264' and a['codec_name']=='aac'
    assert a['channels']==2 and a['sample_rate']=='48000'
    assert v['pix_fmt']=='yuv420p' and v['color_space']=='bt709' and v['sample_aspect_ratio']=='1:1'
    assert (v['width'],v['height'])==sizes[tok]==Image.open(cover).size
    assert abs(float(v['duration'])-n/30)<.001 and abs(float(a['duration'])-n/30)<.003
    assert v['tags']['language']==a['tags']['language']=='eng'
    with movie.open('rb') as fp:
        header=fp.read(500000)
        assert 0<header.index(b'moov')<header.index(b'mdat')
    log=sp.run(['ffmpeg','-hide_banner','-nostats','-xerror','-i',str(movie),'-vf','scale=360:-2,freezedetect=n=-55dB:d=0.65,blackdetect=d=0.16:pix_th=0.02','-af','ebur128=peak=true:framelog=verbose','-f','null','-'],capture_output=True,check=True,text=True).stderr
    (work/f'check-{tok}.log').write_text(log)
    assert 'black_start' not in log and 'freeze_start' not in log, log[-1200:]
    lu=float(re.findall(r'I:\s+(-?[\d.]+) LUFS',log)[-1])
    tp=float(re.findall(r'Peak:\s+(-?[\d.]+) dBFS',log)[-1])
    assert -18<lu<-12 and tp<-.5
    print(tok,sizes[tok],n,'frames',n/30,'s',lu,'LUFS',tp,'dBTP',movie.stat().st_size,flush=True)
if __name__=='__main__':
    for token in sys.argv[1:] or names:check(token)
