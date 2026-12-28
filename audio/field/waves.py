from pathlib import Path
import numpy as np,json,subprocess
B=Path(__file__).resolve().parent
waves=[]
for p in ['demo/pillow.wav','demo/stereo.wav','longrun/east_window.mp3','vehicle/demos/self.wav','vehicle/demos/hold.wav']:
    a=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(B/p),'-ac','1','-ar','8000','-f','f32le','-']),dtype='<f4')
    x=np.array([np.mean(y*y)**.5 for y in np.array_split(a,340)])
    waves.append(np.rint((x/x.max())**.46*100).astype(int).tolist())
(B/'qa/waves.js').write_text('const ENV='+json.dumps(waves)+';',encoding='utf8')
