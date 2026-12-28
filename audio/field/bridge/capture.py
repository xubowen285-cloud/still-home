"""Capture only the isolated chapter. Does not record system output or the desktop."""
import sys, shutil, subprocess, os, json
from verify import HERE, WORK, EXE, stage, read, write_json

def call(args,**kwargs):
    return subprocess.run(args,check=True,cwd=WORK,capture_output=True,encoding='utf8',errors='replace',**kwargs).stdout

if __name__=='__main__':
    fps=30
    if '--reuse' not in sys.argv: stage()
    shutil.copyfile(HERE/'capture.gd',WORK/'capture.gd')
    env=os.environ.copy()
    env['APPDATA']=env['LOCALAPPDATA']=str(WORK/'capture_user')
    (WORK/'capture_user').mkdir(exist_ok=True)
    src=WORK/'kitchen.avi'
    output=HERE/'kitchen.mp4'
    cmd=[str(EXE),'--path',str(WORK),'--log-file',str(WORK/'movie.log'),'--windowed','--position','-3100,-3100','--resolution','960x540','--disable-vsync','--write-movie',str(src),'--fixed-fps',str(fps),'--script','res://capture.gd']
    result=subprocess.run(cmd,env=env,cwd=WORK,capture_output=True,encoding='utf8',errors='replace',timeout=190,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
    log=result.stdout+result.stderr
    (WORK/'movie_console.log').write_text(log,encoding='utf8')
    print(log[:560])
    result.check_returncode()
    assert 'ERROR:' not in log
    trace=json.loads(read(WORK/'movie_trace.json'))
    start=trace['turn_frame']-45
    call(['ffmpeg','-v','error','-y','-ss',str(start/fps),'-i',str(src),'-t',str((trace['end_frame']-start)/fps),'-c:v','libx264','-crf','17','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k','-movflags','+faststart',str(output)])
    probe=json.loads(call(['ffprobe','-v','error','-show_entries','stream=codec_type,width,height,r_frame_rate,duration,sample_rate,channels','-of','json',str(output)]))
    video,audio=probe['streams']
    assert video['codec_type']=='video' and audio['channels']==2 and abs(float(video['duration'])-float(audio['duration']))<.05
    call(['ffmpeg','-v','error','-i',str(output),'-f','null','-'])
    events=[{'event':e['key'],'frame':e['frame']-start,'at_s':round((e['frame']-start)/fps,4)} for e in trace['events'] if e['frame']>=start]
    write_json(HERE/'movie.json',{'streams':probe['streams'],'events':events,'missing':trace['misses'],'spoken':trace['spoken']})
    print(probe)
