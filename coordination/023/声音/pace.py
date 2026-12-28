"""Latest chase speed. Isolate possible tails through the jump from 2.07 to 2.64."""
from check import np, SR, D, json, clip, read, write, add
import math

source=[read(D/'wav'/p) for p in clip['slipper_fast']]
def repitch(x,p):
    return np.interp(np.arange(0,len(x),p),np.arange(len(x)),x)

def measure(fps,pace):
    dt=.49/pace
    gap=math.floor(dt*fps)/fps
    totals=[]
    for i,x in enumerate(source):
        y=repitch(x,.875)
        offset=int(gap*SR)
        tail=y[offset:]
        share=np.sum(tail**2)/np.sum(y**2)
        totals.append([i+1,round(max(0,len(y)-offset)/48,2),round(share*100,4)])
    return dict(fps=fps,rate=pace,nominal_step_ms=dt*1000,minimum_step_ms=gap*1000,
                files_number_tail_ms_energy_pct=totals)

def print_pass(fps):
    y=np.zeros(SR*4)
    stride=0
    i=0
    for frame in range(1,round(fps*3.55)):
        stride+=2.64/fps
        if stride>.49:
            stride-=.49
            clock=frame/fps
            p=.93+.055*np.sin(clock*4.)
            j=[0,3,1,2,5,4,1,5,2,4,0,3,1,0,3,5,4,2,0,3][i]
            add(y,clock,repitch(source[j],p),.94)
            i+=1
    return y

if __name__=='__main__':
    rows=[measure(f,2.64) for f in (60,30)]
    for row in rows:print(row)
    (D/'qa/pace.json').write_text(json.dumps(rows,indent=2),encoding='utf8')
    x=np.r_[print_pass(60),print_pass(30)]
    assert np.max(abs(x))<.7
    write(D/'qa/chase_264.wav',x,16)
