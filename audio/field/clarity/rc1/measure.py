"""Compare synchronized voice and post-reverb world busses; preserve Master samples."""
from pathlib import Path
import json, subprocess
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt,stft
from PIL import Image,ImageDraw,ImageFont
T=Path(__file__).resolve().parent
W=T/'_probe'
cap=json.loads((T/'capture.json').read_text(encoding='utf8'))
sr=int(cap['sample_rate']); assert sr==48000 and not cap['drift']
labels=['灶房内，走近奶奶','退到院里，背向灶房','院里通话，走向院门','院里通话，折返堂屋']
measure={}; combined=[]; offset=0; cards=[]
def db(x): return float(10*np.log10(max(float(x),1e-17)))
def rms(x): return db(np.mean(x*x))
def font(size,bold=False): return ImageFont.truetype('C:/Windows/Fonts/msyh'+('bd' if bold else '')+'.ttc',size)
def text(draw,xy,content,size,color='#e6dfcd',bold=False): draw.text(xy,content,fill=color,font=font(size,bold))
for index,(case,d) in enumerate(cap['cases'].items()):
    assert len(set(d['frames'].values()))==1 and not any(d['discard'].values())
    raw={k:np.fromfile(W/f'{case}_{k}.f32',dtype='<f4').reshape(-1,2).astype('float64') for k in d['frames']}
    master=raw['Master']; assert np.max(np.abs(master))<1 and np.all(np.isfinite(master))
    combined.append(master); sample_end=offset+len(master)
    r=measure[case]={'start_s':round(offset/sr,4),'end_s':round(sample_end/sr,4),'master_peak_dBFS':round(db(np.max(np.abs(master))**2),2),'master_rms_dBFS':round(rms(master),2),'footsteps':len(d['steps'])}
    for kind in ['wide','250_4000Hz']:
        sig=raw if kind=='wide' else {k:sosfilt(butter(4,[250,4000],fs=sr,btype='bandpass',output='sos'),v,axis=0) for k,v in raw.items()}
        hop=sr//20
        powers={k:np.mean(v[:len(v)//hop*hop].reshape(-1,hop,2)**2,axis=(1,2)) for k,v in sig.items()}
        active=powers['voice']>np.max(powers['voice'])*.001
        assert active.sum()>=4
        level={k:round(db(np.mean(x[active])),2) for k,x in powers.items()}
        margin=10*np.log10((powers['voice'][active]+1e-16)/(powers['space'][active]+1e-16))
        r[kind]={'active_frames_50ms':int(active.sum()),'RMS_dBFS':level,'voice_over_space_dB':round(level['voice']-level['space'],2),'p10_dB':round(float(np.quantile(margin,.1)),2),'below_0dB_windows':int((margin<0).sum()),'below_0dB_preview_seconds':[round(offset/sr+int(i)*.05,4) for i in np.flatnonzero(active)[margin<0]]}
    print(case,r['wide']['voice_over_space_dB'],r['250_4000Hz']['voice_over_space_dB'],r['250_4000Hz']['below_0dB_windows'],flush=True)
    image=Image.new('RGB',(1280,720),'#10191c'); draw=ImageDraw.Draw(image)
    text(draw,(62,35),'她还在家    /    首章 RC1    /    对白与底声',23,'#b4bfad')
    text(draw,(62,83),case[:3]+'    '+labels[index],43,'#f4ebd7',True)
    text(draw,(932,50),'活跃语音高于底声',21,'#afc6b7'); text(draw,(932,80),f"{r['wide']['voice_over_space_dB']:+.2f} dB",42,'#ecc891',True)
    hz,t,z=stft(master.T,fs=sr,nperseg=1536,noverlap=1392,axis=-1)
    level=10*np.log10(np.mean(np.abs(z[:,hz<=8000,:])**2,axis=0)+1e-15)
    ramp=np.clip((level[::-1]+98)/80,0,1)
    palette=np.array([[16,25,28],[23,44,49],[42,86,88],[94,147,126],[219,181,113],[255,239,178]])
    rgb=np.stack([np.interp(ramp,np.linspace(0,1,len(palette)),c) for c in palette.T],axis=2)
    image.paste(Image.fromarray(rgb.astype('uint8')).resize((1100,348)),(110,194))
    for hz_k in (0,2,4,6,8):
        y=542-round(348*hz_k/8)
        text(draw,(44,y-13),f'{hz_k} k',18,'#acbcb4'); draw.line((90,y,103,y),fill='#577274')
    for tick in range(int(len(master)/sr)+1):
        px=110+round(tick*sr/len(master)*1100)
        text(draw,(px-8,554),f'{tick}s',18,'#acbcb4')
    text(draw,(62,618),'风、灶火、虫声与脚步均开启。频谱显示双声道总输出。',24)
    text(draw,(62,662),'内部回听    /    RC1 候选试配    /    数值只反映电平差，听辨需由玩家确认',19,'#94a69d')
    cards.append((offset,sample_end,image));offset=sample_end
(T/'levels.json').write_text(json.dumps(measure,ensure_ascii=False,indent=2),encoding='utf8')
combined=np.concatenate(combined).astype('<f4');wavfile.write(W/'master.wav',sr,combined)
# Raw float32 stays in the local project. The preview uses AAC for player compatibility.
cmd=['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','30','-i','-','-i',str(W/'master.wav'),'-c:v','libx264','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-c:a','aac','-b:a','320k','-movflags','+faststart',str(T/'clarity_rc1.mp4')]
p=subprocess.Popen(cmd,stdin=subprocess.PIPE)
for f in range(int(np.ceil(len(combined)*30/sr))):
    pt=f*sr//30
    left,right,im=next(v for v in cards if v[0]<=pt<v[1]); x=110+round(1100*(pt-left)/(right-left))
    img=im.copy(); dr=ImageDraw.Draw(img); dr.line((x,185,x,548),fill='#fff1c1',width=2);dr.polygon([(x-6,181),(x+6,181),(x,191)],fill='#fff1c1')
    p.stdin.write(img.tobytes())
p.stdin.close(); assert p.wait()==0
subprocess.run(['ffmpeg','-v','error','-i',str(T/'clarity_rc1.mp4'),'-f','null','-'],check=True)
print('duration',len(combined)/sr)



