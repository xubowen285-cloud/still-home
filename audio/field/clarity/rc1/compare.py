from pathlib import Path
import json, subprocess,re
import numpy as np
from scipy.signal import butter,sosfilt
T=Path(__file__).resolve().parent
old=T.parent
read=lambda p:json.loads(p.read_text(encoding='utf8'))
r={}
for case in read(T/'levels.json'):
    trial=r[case]={}
    for root,label,pre in [(old,'host',''),(T,'rc1',''),(T,'rc1_repeat','release_')]:
        base=root/'_probe'/(pre+case)
        f=str(base)+'_Master.f32'
        cmd=['ffmpeg','-hide_banner','-nostats','-f','f32le','-ar','48000','-ac','2','-i',f,'-af','ebur128=peak=true','-f','null','-']
        log=subprocess.run(cmd,check=True,capture_output=True,encoding='utf8',errors='replace').stderr.split('Summary:')[-1]
        lu=float(re.search(r'I:\s+([\d.-]+) LUFS',log)[1]);peak=float(re.search(r'Peak:\s+([\d.-]+) dBFS',log)[1])
        row=trial[label]={'LUFS_I':lu,'dBTP':peak}
        for band in ['wide','250-4000Hz']:
            def powers(k):
                x=np.fromfile(str(base)+'_'+k+'.f32',dtype='<f4').reshape(-1,2).astype(float)
                if band!='wide': x=sosfilt(butter(4,[250,4000],fs=48000,btype='bandpass',output='sos'),x,axis=0)
                return np.mean(x[:len(x)//2400*2400].reshape(-1,2400,2)**2,axis=(1,2))
            v=powers('voice');s=powers('space');act=v>v.max()*.001
            def compare(mask):
                m=10*np.log10((1e-16+v[mask])/(1e-16+s[mask]))
                return {'margin_dB':round(float(10*np.log10(v[mask].mean()/s[mask].mean())),2),'masked':int((m<0).sum()),'active':len(m),'p10':round(float(np.quantile(m,.1)),2)}
            row[band]=compare(act)
            if case.startswith('V01'): row[band+'_after_1.1s']=compare(act & (np.arange(len(act))>=22))
    print(case,[(k,x['LUFS_I'],x['dBTP'],x['wide']['margin_dB'],x['250-4000Hz']['masked'],x.get('250-4000Hz_after_1.1s',{}).get('margin_dB')) for k,x in trial.items()])
(T/'compare.json').write_text(json.dumps(r,indent=2),encoding='utf8')
