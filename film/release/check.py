"""Check both deliverables and the two genuine solutions shown in the film."""
from motion import DIR, play, trace
import json
import subprocess

assert play(100)[1]==[(2,'R'),(0,'D'),(1,'R'),(2,'U'),(0,'L'),(2,'R')]
assert play(1)[1]==[(1,'L')]
for n in [1,100]:
    last=play(n)[0][-1]
    assert len(set(i for i,d in trace(last,n)))==16-last.count('o')

chapters=['The Beginning','Meet SOPA','100 Levels','Daily Puzzle','SOPA Blitz',
          'Six Designs','The Final Move','SOPA']
for tag,size in [('4K',(3840,2160)),('HD',(1920,1080))]:
    movie=DIR.parent/('SOPA-Release-'+tag+'.mp4')
    probe=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_format','-show_streams',
        '-show_chapters','-of','json',str(movie)]))
    v,a=probe['streams'][:2]
    assert (v['width'],v['height'])==size and int(v['nb_frames'])==1440 and v['avg_frame_rate']=='30/1', v
    assert v['codec_name']=='h264' and v['pix_fmt']=='yuv420p' and v['color_space']=='bt709'
    assert a['channels']==2 and a['sample_rate']=='48000' and a['codec_name']=='aac'
    assert float(a['duration'])==float(v['duration'])==48
    assert v['tags']['language']==a['tags']['language']=='eng'
    assert probe['format']['tags']['title']=='SOPA – The Next Move'
    assert [float(c['start_time']) for c in probe['chapters']]==[0,5,11,18,25,32,39,44]
    assert [c['tags']['title'] for c in probe['chapters']]==chapters
    subprocess.run(['ffmpeg','-loglevel','error','-xerror','-i',str(movie),'-f','null','-'],check=True)
    print(tag,'OK · 1440 frames · 8 chapters · 48s stereo · moves verified', flush=True)
